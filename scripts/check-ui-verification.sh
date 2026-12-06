#!/usr/bin/env bash
# Checks that an issue log meets POLICIES.md P11 before its PR is opened: a frontend change must
# record a passing UI verification on the running app, made on the commit being submitted.
#
# Usage: scripts/check-ui-verification.sh <issue-log.md> [<commit-sha>]
#
# The log needs a header line "- Change type: <type>". For types starting with "frontend" it also
# needs a "## UI verification" section with these lines:
#   - Surface: web | android | ios | desktop | <other app surface>
#   - How: <browser/emulator/simulator/device and how the app was started>
#   - Steps: <what was done in the UI>
#   - Result: PASSED
#   - Evidence: <screenshot or recording paths/URLs>
#   - Commit: <sha the verification ran on>
# When <commit-sha> is given, the recorded Commit must match it (either may be abbreviated).
#
# Exit 0: allowed. Exit 1: requirement not met (reason on stderr). Exit 64: usage error.
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "usage: $(basename "$0") <issue-log.md> [<commit-sha>]" >&2
  exit 64
fi
log="$1"
commit="${2:-}"

if [[ ! -f "$log" ]]; then
  echo "UI verification gate: issue log not found: $log" >&2
  exit 1
fi
command -v python3 >/dev/null 2>&1 || { echo "UI verification gate: python3 is required" >&2; exit 1; }

python3 -I - "$log" "$commit" <<'PY'
import re, sys

path, commit = sys.argv[1], sys.argv[2]
text = open(path, encoding="utf-8").read()

def fail(msg):
    sys.stderr.write(f"UI verification gate ({path}): {msg}\n"
                     "See POLICIES.md P11 and templates/validation-report.md.\n")
    sys.exit(1)

m = re.search(r"^- Change type:[ \t]*(.+)$", text, re.M)
if not m:
    fail('no "- Change type:" line in the log header (frontend (web), frontend (mobile), backend, docs, ...)')
change = m.group(1).strip().lower()
if not change.startswith("frontend"):
    sys.exit(0)

sec = re.search(r"^## UI verification[^\n]*\n(.*?)(?=^## |\Z)", text, re.M | re.S)
if not sec:
    fail('frontend change without a "## UI verification" section')
body = sec.group(1)

def field(name):
    f = re.search(rf"^- {name}:[ \t]*(.*)$", body, re.M)
    value = f.group(1).strip() if f else ""
    if not value or value.startswith("<"):
        fail(f'"## UI verification" is missing "- {name}:"')
    return value

for name in ("Surface", "How", "Steps", "Evidence"):
    field(name)
result = field("Result")
if not result.upper().startswith("PASSED"):
    fail(f'UI verification result is "{result}", not PASSED')
recorded = field("Commit").strip("`").split()[0]
if commit:
    a, b = recorded.lower(), commit.lower()
    if len(a) < 7 or not (a.startswith(b) or b.startswith(a)):
        fail(f"UI verification was recorded on {recorded}, but the branch is at {commit}; "
             "verify the final code again")
PY
