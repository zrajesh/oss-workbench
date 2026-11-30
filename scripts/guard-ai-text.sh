#!/usr/bin/env bash
# PreToolUse hook for an agent's shell tool (wired in .claude/settings.json). Blocks git and gh
# commands that would publish AI branding: commit messages, tags, PR and issue bodies, comments,
# reviews, releases. Patterns: scripts/ai-patterns.txt. Policy: POLICIES.md.
#
# Contract: reads the hook JSON on stdin ({"tool_input": {"command": ...}, "cwd": ...}).
# Exit 0 allows the command, exit 2 blocks it and shows stderr to the agent.
#
# This is a convenience safeguard against accidental boilerplate, not a security boundary: it sees
# only the command text and files passed with --body-file/-F/--file/--input/@file, so text built at
# run time (variables, command substitution, editors) can slip past. The git commit-msg hook is the
# second layer for commits.
#
# Required disclosures: exact text recorded with `git config oss-workbench.aiDisclosure` in the
# clone being committed to (found through the hook's cwd, `git -C`, a leading `cd`, or gh's
# -R/--repo owner/repo mapped to repos/owner/repo) is removed before matching.
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export GUARD_PATTERNS="$here/ai-patterns.txt"
GUARD_ROOT="$(cd "$here/.." && pwd)"
export GUARD_ROOT

input="$(cat)"

# Fail closed for publishing commands if python3 is missing; stay out of the way otherwise.
if ! command -v python3 >/dev/null 2>&1; then
  if printf '%s' "$input" | grep -Eq '(^|[^[:alnum:]_-])(git|gh)[[:space:]]'; then
    echo "Blocked by the oss-workbench AI guard: python3 is not installed, so this git/gh command" \
         "can't be checked for AI branding. Install python3 (see scripts/validate-environment.sh)." >&2
    exit 2
  fi
  exit 0
fi

printf '%s' "$input" | python3 -I -c '
import json, os, re, shlex, subprocess, sys

try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(0)
cmd = (data.get("tool_input") or {}).get("command") or ""
if not isinstance(cmd, str):
    sys.exit(0)

# git [global opts] commit|tag|notes|merge   and   gh [global opts] pr|issue|api|release|gist
GIT = r"\bgit(\s+(-C\s+\S+|-c\s+\S+|--[\w-]+(=\S+)?))*\s+(commit|tag|notes|merge)\b"
GH = r"\bgh(\s+(-R\s+\S+|--repo\s+\S+|--[\w-]+(=\S+)?))*\s+(pr|issue|api|release|gist)\b"
if not (re.search(GIT, cmd) or re.search(GH, cmd)):
    sys.exit(0)

try:
    toks = shlex.split(cmd, posix=True)
except ValueError:
    toks = cmd.split()

texts = [cmd]
base = data.get("cwd") or os.getcwd()
file_flags = {"--body-file", "-F", "--file", "--input", "--field"}
for i, t in enumerate(toks):
    path = None
    if t in file_flags and i + 1 < len(toks):
        path = toks[i + 1]
    elif t.startswith(("--body-file=", "--file=", "--input=", "--field=")):
        path = t.split("=", 1)[1]
    if not path or path == "-":
        continue
    if "=@" in path:  # gh api -F key=@file reads the value from a file
        path = path.split("=@", 1)[1]
    elif "=" in path and t in ("-F", "--field") or t.startswith("--field="):
        continue  # a plain key=value field, already in the command text
    if path.startswith("@"):
        path = path[1:]
    path = os.path.join(base, os.path.expanduser(path))
    try:
        with open(path, encoding="utf-8", errors="ignore") as f:
            texts.append(f.read())
    except OSError:
        pass

# Directories whose git config may hold an approved disclosure.
dirs = [base]
for i, t in enumerate(toks):
    if i + 1 >= len(toks):
        break
    nxt = toks[i + 1]
    if t == "-C" or (t == "cd" and (i == 0 or toks[i - 1] in ("&&", ";", "||"))):
        dirs.append(os.path.join(base, os.path.expanduser(nxt)))
    elif t in ("-R", "--repo") and re.fullmatch(r"[\w.-]+/[\w.-]+", nxt):
        dirs.append(os.path.join(os.environ["GUARD_ROOT"], "repos", nxt))
disclosures = set()
for d in dirs:
    if not os.path.isdir(d):
        continue
    try:
        out = subprocess.run(["git", "-C", d, "config", "--get-all", "oss-workbench.aiDisclosure"],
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
        hit = re.search(p, blob, re.IGNORECASE)
    except re.error:
        print(f"oss-workbench AI guard: invalid pattern skipped: {p}", file=sys.stderr)
        continue
    if hit:
        print(f"Blocked by the oss-workbench AI guard: text matches AI-branding pattern /{p}/ "
              f"(matched {hit.group(0)!r}). Remove the attribution and write it in the owner\x27s voice. "
              "If the target project requires an AI disclosure, see POLICIES.md.", file=sys.stderr)
        sys.exit(2)
sys.exit(0)
'
status=$?
# Anything other than 0 or 2 means the checker itself crashed. Block publishing rather than fail open.
if [[ $status -ne 0 && $status -ne 2 ]]; then
  echo "Blocked by the oss-workbench AI guard: the checker failed (exit $status)." >&2
  exit 2
fi
exit "$status"
