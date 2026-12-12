#!/usr/bin/env bash
# Offline tests for scripts/discover.py (decision logic only; no network).
# Usage: scripts/tests/test-discover.sh
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
out="$(python3 -I "$here/test_discover.py" 2>&1)" && rc=0 || rc=$?
ran="$(printf '%s\n' "$out" | sed -n 's/^Ran \([0-9]*\) tests.*/\1/p')"
if [[ $rc -eq 0 ]]; then
  echo "test-discover: ${ran:-0} passed, 0 failed"
else
  printf '%s\n' "$out"
  echo "test-discover: failed"
  exit 1
fi
