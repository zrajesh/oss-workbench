#!/usr/bin/env bash
# PreToolUse hook (wired in .claude/settings.json) that enforces POLICIES.md P11: a pull request for
# a frontend change can't be opened until its issue log records a passing UI verification on the
# commit being submitted. It runs scripts/check-ui-verification.sh on the matching log.
#
# Recognised PR-opening commands:
#   gh pr create [-R|--repo owner/repo] [-H|--head [login:]branch]
#   gh api [-X|--method POST] repos/<owner>/<repo>/pulls ... -f head=<login>:<branch>
# The repo defaults to the clone's upstream remote and the branch to its current branch, using the
# hook's cwd or a leading `cd`. The log is the one under contributions/<owner>__<repo>/ whose
# "- Branch:" line names the branch; the commit checked is that branch's tip in repos/<owner>/<repo>.
#
# Contract: hook JSON on stdin; exit 0 allows, exit 2 blocks with the reason on stderr.
# Like the AI guard this is a safeguard, not a security boundary: other ways of opening a PR (the
# web UI, curl) aren't seen. If python3 is missing, PR-opening commands are blocked.
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/.." && pwd)"
input="$(cat)"

if ! command -v python3 >/dev/null 2>&1; then
  if grep -Eq 'gh[[:space:]]+(pr[[:space:]]+create|api[^;&|]*/pulls)' <<<"$input"; then
    echo "Blocked by the PR gate: python3 is missing, so P11 (UI verification) can't be checked." >&2
    exit 2
  fi
  exit 0
fi

GATE_INPUT="$input" GATE_ROOT="$root" GATE_CHECK="$here/check-ui-verification.sh" python3 -I - <<'PY'
import json, os, re, shlex, subprocess, sys

try:
    data = json.loads(os.environ["GATE_INPUT"])
except Exception:
    sys.exit(0)
cmd = (data.get("tool_input") or {}).get("command") or ""
if not isinstance(cmd, str) or "gh" not in cmd:
    sys.exit(0)
root, check = os.environ["GATE_ROOT"], os.environ["GATE_CHECK"]
cwd = data.get("cwd") or os.getcwd()

def block(msg):
    sys.stderr.write("Blocked by the PR gate (POLICIES.md P11): " + msg + "\n")
    sys.exit(2)

def git(args, where):
    try:
        out = subprocess.run(["git", "-C", where] + args, capture_output=True, text=True, timeout=10)
        return out.stdout.strip() if out.returncode == 0 else ""
    except Exception:
        return ""

def repo_from_clone(where):
    for remote in ("upstream", "origin"):
        url = git(["remote", "get-url", remote], where)
        m = re.search(r"github\.com[:/]([^/]+)/([^/]+?)(?:\.git)?$", url)
        if m:
            return m.group(1) + "/" + m.group(2)
    return ""

# Heredoc bodies are text, not commands, and an apostrophe in one breaks shlex.
cmd = re.sub(r"<<-?\s*([\x27\x22]?)(\w+)\1[^\n]*\n.*?\n\s*\2\s*(\n|$)", "\n", cmd, flags=re.S)
try:
    lex = shlex.shlex(cmd, posix=True, punctuation_chars=";&|")
    lex.whitespace_split = True
    tokens = list(lex)
except ValueError:
    tokens = [t.strip("\x27\x22") for t in cmd.split()]

segments, cur = [], []
for t in tokens:
    if t and set(t) <= set(";&|"):
        segments.append(cur); cur = []
    else:
        cur.append(t)
segments.append(cur)

where = cwd
for seg in segments:
    if len(seg) >= 2 and seg[0] == "cd":
        where = os.path.normpath(os.path.join(where, os.path.expanduser(seg[1])))
        continue
    if "gh" not in seg:
        continue
    seg = seg[seg.index("gh") + 1:]
    repo = head = ""
    if seg[:2] == ["pr", "create"]:
        rest = seg[2:]
        for i, t in enumerate(rest):
            nxt = rest[i + 1] if i + 1 < len(rest) else ""
            if t in ("-R", "--repo"): repo = nxt
            elif t.startswith("--repo="): repo = t.split("=", 1)[1]
            elif t in ("-H", "--head"): head = nxt
            elif t.startswith("--head="): head = t.split("=", 1)[1]
    elif seg[:1] == ["api"]:
        rest = seg[1:]
        path = next((t for t in rest if re.match(r"^/?repos/[^/]+/[^/]+/pulls/?$", t)), "")
        if not path:
            continue
        method = ""
        for i, t in enumerate(rest):
            nxt = rest[i + 1] if i + 1 < len(rest) else ""
            if t in ("-X", "--method"): method = nxt.upper()
            elif t.startswith("--method="): method = t.split("=", 1)[1].upper()
        fields = [rest[i + 1] for i, t in enumerate(rest[:-1]) if t in ("-f", "-F", "--field", "--raw-field")]
        if method not in ("POST",) and not (method == "" and fields):
            continue
        repo = "/".join(path.strip("/").split("/")[1:3])
        for f in fields:
            if f.startswith("head="):
                head = f.split("=", 1)[1]
        if not head:
            block("couldn't find head=<login>:<branch> in the PR request")
    else:
        continue

    repo = repo or repo_from_clone(where)
    if not repo:
        block("couldn't tell which repository the PR is for; pass -R owner/repo")
    owner, name = repo.split("/", 1)
    branch = head.split(":", 1)[-1] if head else git(["rev-parse", "--abbrev-ref", "HEAD"], where)
    if not branch:
        block("couldn't tell which branch the PR is from; pass --head")

    logdir = os.path.join(root, "contributions", owner + "__" + name)
    logs = []
    if os.path.isdir(logdir):
        for fn in sorted(os.listdir(logdir)):
            if not fn.endswith(".md") or fn == "CONTEXT.md":
                continue
            p = os.path.join(logdir, fn)
            with open(p, encoding="utf-8") as fh:
                if re.search(r"^- Branch:.*`" + re.escape(branch) + r"`", fh.read(), re.M):
                    logs.append(p)
    if not logs:
        block(f"no issue log in contributions/{owner}__{name}/ has \"- Branch:\" naming `{branch}`; "
              "start the log from templates/contribution-log.md first")

    clone = os.path.join(root, "repos", owner, name)
    commit = git(["rev-parse", branch], clone) if os.path.isdir(clone) else ""
    for p in logs:
        res = subprocess.run([check, p] + ([commit] if commit else []), capture_output=True, text=True)
        if res.returncode != 0:
            block(res.stderr.strip() or "check-ui-verification.sh failed")
sys.exit(0)
PY
