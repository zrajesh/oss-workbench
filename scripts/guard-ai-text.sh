#!/usr/bin/env bash
# Claude Code PreToolUse hook for Bash. Blocks git and gh commands that would publish text
# containing AI signatures: commit messages, PR and issue bodies, comments, reviews.
# Exit 2 blocks the tool call and shows the reason to Claude.
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export GUARD_PATTERNS="$here/ai-patterns.txt"

python3 -I -c '
import json, os, re, shlex, sys

try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(0)
cmd = (data.get("tool_input") or {}).get("command") or ""
if not re.search(r"\b(git\s+(commit|tag|notes)|gh\s+(pr|issue|api|release|gist))\b", cmd):
    sys.exit(0)

texts = [cmd]
try:
    toks = shlex.split(cmd, posix=True)
except ValueError:
    toks = cmd.split()
file_flags = {"--body-file", "-F", "--file", "--input"}
for i, t in enumerate(toks):
    path = None
    if t in file_flags and i + 1 < len(toks):
        path = toks[i + 1]
    elif t.startswith("--body-file="):
        path = t.split("=", 1)[1]
    if path and path != "-":
        if path.startswith("@"):
            path = path[1:]
        try:
            with open(os.path.expanduser(path), encoding="utf-8", errors="ignore") as f:
                texts.append(f.read())
        except OSError:
            pass

pats = []
with open(os.environ["GUARD_PATTERNS"], encoding="utf-8") as f:
    for line in f:
        line = line.strip()
        if line and not line.startswith("#"):
            pats.append(line)

blob = "\n".join(texts)
for p in pats:
    if re.search(p, blob, re.IGNORECASE):
        print(f"Blocked by oss-workbench rule 1: text matches AI-signature pattern /{p}/. "
              "Remove AI attribution and write it in the user\x27s own voice.", file=sys.stderr)
        sys.exit(2)
sys.exit(0)
'
