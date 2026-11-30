#!/usr/bin/env bash
# PreToolUse hook for an agent's shell tool (wired in .claude/settings.json). Blocks git and gh
# commands that would publish AI branding: commit messages, tags, notes, PR and issue bodies,
# comments, reviews, releases, gists. Patterns: scripts/ai-patterns.txt. Policy: POLICIES.md.
#
# Contract: reads the hook JSON on stdin ({"tool_input": {"command": ...}, "cwd": ...}).
# Exit 0 allows the command, exit 2 blocks it and shows stderr to the agent.
#
# This is a convenience safeguard against accidental boilerplate, not a security boundary: it sees
# the command text and the files the command names (--body-file, -F/--file, --notes-file, --input,
# -F key=@file, gist files), so text built at run time (variables, command substitution, editors) can
# slip past. The git commit-msg hook is the second layer for commits.
#
# Required disclosures: exact text recorded with `git config --local oss-workbench.aiDisclosure` in
# the clone being committed to (found through the hook's cwd, a leading `cd`, `git -C`, or gh's
# -R/--repo owner/repo mapped to repos/owner/repo) is removed before matching.
#
# Failure modes: if python3 is missing or crashes, git/gh commands that look like they publish are
# blocked and everything else is allowed. If this script itself is missing or not executable, the
# agent treats the hook error as non-blocking and commands run unguarded; validate-workbench.sh checks
# that it exists and is executable.
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export GUARD_PATTERNS="$here/ai-patterns.txt"
GUARD_ROOT="$(cd "$here/.." && pwd)"
export GUARD_ROOT

input="$(cat)"

# Rough check without python3: a git or gh publishing subcommand anywhere in the input.
looks_publishing() {
  grep -Eq '(^|[^[:alnum:]_-])(git|gh)[[:space:]]+([^;&|]*[[:space:]])?(commit|tag|notes|merge|pr|issue|api|release|gist)([[:space:]]|\\|"|$)' <<<"$input"
}

if ! command -v python3 >/dev/null 2>&1; then
  if looks_publishing; then
    echo "Blocked by the oss-workbench AI guard: python3 is not installed, so this git/gh command" \
         "can't be checked for AI branding. Install python3 (see scripts/validate-environment.sh)." >&2
    exit 2
  fi
  exit 0
fi

python3 -I -c '
import json, os, re, shlex, subprocess, sys

try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(0)
cmd = (data.get("tool_input") or {}).get("command") or ""
if not isinstance(cmd, str) or not cmd.strip():
    sys.exit(0)
cwd = data.get("cwd") or os.getcwd()

GIT_SUBS = {"commit", "tag", "notes", "merge"}
GH_SUBS = {"pr", "issue", "api", "release", "gist"}
GIT_VALUE_OPTS = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--super-prefix",
                  "--config-env", "--exec-path", "--list-cmds"}
GH_VALUE_OPTS = {"-R", "--repo", "--hostname"}
WRAPPERS = {"sudo", "command", "env", "exec", "time", "nice", "nohup", "builtin"}
OPS = {";", "&&", "||", "|", "&", "(", ")", "\n", "|&", ";;"}

# A coarse regex as a safety net, so a command the tokenizer misreads is still scanned.
GIT_RE = r"(^|[^\w.-])git(\s+\S+)*?\s+(commit|tag|notes|merge)(\s|$)"
GH_RE = r"(^|[^\w.-])gh(\s+\S+)*?\s+(pr|issue|api|release|gist)(\s|$)"

flat = cmd.replace("\\\n", " ")
try:
    lex = shlex.shlex(flat.replace("\n", " ; "), posix=True, punctuation_chars=";&|()")
    lex.whitespace_split = True
    toks = list(lex)
except ValueError:
    toks = None

def expand(base, p):
    return os.path.normpath(os.path.join(base, os.path.expanduser(p)))

publishing = bool(re.search(GIT_RE, flat) or re.search(GH_RE, flat))
files = []            # (list of candidate paths) per named file
dirs = {cwd}          # where an approved disclosure may be configured
base = cwd

if toks is not None:
    segments, cur = [], []
    for t in toks:
        if t in OPS:
            if cur:
                segments.append(cur)
            cur = []
        else:
            cur.append(t)
    if cur:
        segments.append(cur)

    for seg in segments:
        i = 0
        while i < len(seg) and (re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*=.*", seg[i]) or seg[i] in WRAPPERS):
            i += 1
        if i >= len(seg):
            continue
        word = os.path.basename(seg[i])
        rest = seg[i + 1:]
        if word in ("cd", "pushd"):
            target = next((a for a in rest if not a.startswith("-")), None)
            if target:
                base = expand(base, target)
                dirs.add(base)
            continue
        if word not in ("git", "gh"):
            continue
        value_opts = GIT_VALUE_OPTS if word == "git" else GH_VALUE_OPTS
        run_dirs = [base]
        j = 0
        while j < len(rest) and rest[j].startswith("-"):
            opt = rest[j]
            if opt in value_opts and j + 1 < len(rest):
                val = rest[j + 1]
                if word == "git" and opt == "-C":
                    run_dirs.append(expand(run_dirs[-1], val))
                elif word == "git" and opt == "--work-tree":
                    run_dirs.append(expand(base, val))
                elif word == "gh" and opt in ("-R", "--repo") and re.fullmatch(r"[\w.-]+/[\w.-]+", val):
                    dirs.add(os.path.join(os.environ["GUARD_ROOT"], "repos", val))
                j += 2
            else:
                j += 1
        if j >= len(rest):
            continue
        sub, args = rest[j], rest[j + 1:]
        if (word == "git" and sub not in GIT_SUBS) or (word == "gh" and sub not in GH_SUBS):
            continue
        publishing = True
        dirs.update(run_dirs)
        if word == "gh":
            for k, a in enumerate(args):
                if a in ("-R", "--repo") and k + 1 < len(args) and re.fullmatch(r"[\w.-]+/[\w.-]+", args[k + 1]):
                    dirs.add(os.path.join(os.environ["GUARD_ROOT"], "repos", args[k + 1]))
                elif a.startswith("--repo=") and re.fullmatch(r"[\w.-]+/[\w.-]+", a[7:]):
                    dirs.add(os.path.join(os.environ["GUARD_ROOT"], "repos", a[7:]))

        named = []
        for k, a in enumerate(args):
            nxt = args[k + 1] if k + 1 < len(args) else None
            if a in ("--body-file", "--notes-file", "--input", "--file", "-F", "--field", "--raw-field-file") and nxt:
                named.append((a, nxt))
            elif "=" in a and a.split("=", 1)[0] in ("--body-file", "--notes-file", "--input", "--file", "--field"):
                named.append(tuple(a.split("=", 1)))
            elif word == "git" and a.startswith("-F") and len(a) > 2:
                named.append(("-F", a[2:]))
            elif word == "gh" and a.startswith("-F") and len(a) > 2:
                named.append(("-F", a[2:]))
        if word == "gh" and sub == "gist" and args[:1] in (["create"], ["new"]):
            for a in args[1:]:
                if not a.startswith("-") and a != "-":
                    named.append(("positional", a))
        for flag, p in named:
            if p == "-":
                continue
            if word == "gh" and flag in ("-F", "--field"):
                if "=@" in p:
                    p = p.split("=@", 1)[1]
                elif "=" in p:
                    continue  # a plain key=value field, already in the command text
            if p.startswith("@"):
                p = p[1:]
            if not p or p == "-":
                continue
            files.append([expand(d, p) for d in run_dirs] + [expand(cwd, p)])

if not publishing:
    sys.exit(0)

texts = [cmd]
for cands in files:
    for path in dict.fromkeys(cands):
        try:
            with open(path, encoding="utf-8", errors="ignore") as f:
                texts.append(f.read())
            break
        except OSError:
            continue

disclosures = set()
for d in dirs:
    if not os.path.isdir(d):
        continue
    try:
        out = subprocess.run(["git", "-C", d, "config", "--local", "--get-all", "oss-workbench.aiDisclosure"],
                             capture_output=True, text=True, timeout=5).stdout
    except Exception:
        continue
    disclosures.update(line for line in out.splitlines() if line.strip())

blob = "\n".join(texts)
for d in sorted(disclosures, key=len, reverse=True):
    blob = blob.replace(d, "")

try:
    with open(os.environ["GUARD_PATTERNS"], encoding="utf-8") as f:
        pats = [l.strip() for l in f if l.strip() and not l.lstrip().startswith("#")]
except OSError:
    print("Blocked by the oss-workbench AI guard: pattern file missing: " + os.environ["GUARD_PATTERNS"],
          file=sys.stderr)
    sys.exit(2)

for p in pats:
    try:
        hit = re.search(p, blob, re.IGNORECASE | re.MULTILINE)
    except re.error:
        print(f"oss-workbench AI guard: invalid pattern skipped: {p}", file=sys.stderr)
        continue
    if hit:
        print(f"Blocked by the oss-workbench AI guard: text matches AI-branding pattern /{p}/ "
              f"(matched {hit.group(0)!r}). Remove the attribution and write it in the owner\x27s voice. "
              "If the target project requires an AI disclosure, see POLICIES.md.", file=sys.stderr)
        sys.exit(2)
sys.exit(0)
' <<<"$input"
status=$?
# Anything other than 0 or 2 means python3 or the checker failed (for example the macOS python3 stub
# without developer tools). Block what looks like publishing; don't take every other command down.
if [[ $status -ne 0 && $status -ne 2 ]]; then
  if looks_publishing; then
    echo "Blocked by the oss-workbench AI guard: the checker failed (exit $status), so this git/gh" \
         "command can't be checked. Run scripts/validate-environment.sh." >&2
    exit 2
  fi
  exit 0
fi
exit "$status"
