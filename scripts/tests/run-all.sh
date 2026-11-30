#!/usr/bin/env bash
# Runs every scripts/tests/test-*.sh and reports each result. Exit 0 only if all pass.
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
failed=0
for t in "$here"/test-*.sh; do
  if out="$("$t" 2>&1)"; then
    printf '%s\n' "$out" | tail -1
  else
    printf '%s\n' "$out"
    echo "FAILED: $(basename "$t")"
    failed=1
  fi
done
exit $failed
