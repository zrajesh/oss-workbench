#!/usr/bin/env bash
# Tests for scripts/guard-pr-gate.sh (agent hook) and scripts/check-ui-verification.sh (P11 gate).
# Usage: scripts/tests/test-pr-gate.sh        (exit 0 when every case passes)
# Needs bash, git, python3. Builds a throwaway workbench in a temp dir and removes it afterwards.
set -euo pipefail

src="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/xdg"
mkdir -p "$HOME" "$XDG_CONFIG_HOME"

pass=0; fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $*"; }

# A workbench with the two scripts, a contributions dir and a clone of "acme/widget".
wb="$tmp/work bench"
mkdir -p "$wb/scripts" "$wb/contributions/acme__widget" "$wb/repos/acme"
cp "$src/scripts/guard-pr-gate.sh" "$src/scripts/check-ui-verification.sh" "$wb/scripts/"
gate="$wb/scripts/guard-pr-gate.sh"
checker="$wb/scripts/check-ui-verification.sh"
clone="$wb/repos/acme/widget"
git init -q -b main "$clone"
git -C "$clone" -c user.name=t -c user.email=t@example.invalid commit -q --allow-empty -m init
git -C "$clone" remote add upstream https://github.com/acme/widget.git
git -C "$clone" switch -q -c fix-toast
git -C "$clone" -c user.name=t -c user.email=t@example.invalid commit -q --allow-empty -m fix
sha="$(git -C "$clone" rev-parse HEAD)"
log="$wb/contributions/acme__widget/12.md"

json() { python3 -c 'import json,sys; print(json.dumps({"tool_input":{"command":sys.argv[1]},"cwd":sys.argv[2]}))' "$1" "${2:-$tmp}"; }

# expect <allow|block> <description> <command> [cwd]
expect() {
  local want="$1" desc="$2" cmd="$3" cwd="${4:-$tmp}" got
  set +e; json "$cmd" "$cwd" | "$gate" 2>/dev/null; got=$?; set -e
  case "$want:$got" in
    allow:0|block:2) ok ;;
    *) bad "$desc (want $want, exit $got)";;
  esac
}

write_log() { # <change type or "none"> [ui section]
  {
    echo "# acme/widget#12: Toast"
    echo
    echo '- Branch: `fix-toast` (on fork `me/widget`)'
    [[ "$1" == none ]] || echo "- Change type: $1"
    echo
    echo "## Investigation"
    echo
    echo "Notes."
    [[ -z "${2:-}" ]] || printf '\n%s\n' "$2"
  } > "$log"
}

ui() { # <result> <commit>
  printf '## UI verification (2026-12-07)\n\n- Surface: web\n- How: pnpm web, Chrome\n- Steps: open image, Download image\n- Result: %s\n- Evidence: shots/after.jpg\n- Commit: `%s`\n' "$1" "$2"
}

create='gh pr create -R acme/widget --head me:fix-toast --title "Fix toast" --body-file b.md'
api='gh api -X POST repos/acme/widget/pulls -f title=t -f head=me:fix-toast -f base=main -F body=@b.md'

expect allow "unrelated command" 'ls -la'
expect allow "gh text inside an echo string" 'echo "gh pr create -R acme/widget"'
expect allow "listing PRs is not opening one" 'gh api repos/acme/widget/pulls --jq ".[].number"'
expect block "no log names the branch" "$create"

write_log none
expect block "log without a Change type line" "$create"

write_log backend
expect allow "backend change needs no UI record" "$create"
expect allow "backend via gh api" "$api"

write_log "frontend (web)"
expect block "frontend without a UI verification section" "$create"

write_log "frontend (web)" "$(ui FAILED "$sha")"
expect block "UI verification not PASSED" "$create"

write_log "frontend (web)" "$(ui PASSED "$sha")"
expect allow "frontend verified on the branch tip" "$create"
expect allow "frontend verified, gh api form" "$api"
expect allow "repo and branch taken from the clone" 'gh pr create --title t --body b' "$clone"
expect allow "leading cd into the clone" "cd \"$clone\" && gh pr create --title t --body b"

write_log "frontend (web)" "$(ui PASSED "${sha:0:9}")"
expect allow "abbreviated commit matches" "$create"

git -C "$clone" -c user.name=t -c user.email=t@example.invalid commit -q --allow-empty -m "later change"
expect block "branch moved on after verification" "$create"

write_log "frontend (mobile)" "$(ui PASSED "$(git -C "$clone" rev-parse HEAD)")"
expect allow "mobile frontend verified on the new tip" "$api"

ui_missing_evidence="$(ui PASSED "$(git -C "$clone" rev-parse HEAD)" | grep -v '^- Evidence')"
write_log "frontend (web)" "$ui_missing_evidence"
expect block "UI verification without evidence" "$create"

expect block "gh api POST without a head field" 'gh api -X POST repos/acme/widget/pulls -f title=t -f base=main'

# A PR body written in a heredoc with apostrophes, then a quoted head (a real false block, 2026-12-12).
heredoc_pr=$'cat > b.md <<\'EOF\'\nIt\'s the agent\'s token, that\'s all.\nEOF\n'"gh api -X POST repos/acme/widget/pulls -f title='Fix it' -f head='me:fix-toast' -f base=main -F body=@b.md"
write_log backend
expect allow "heredoc with apostrophes, backend" "$heredoc_pr"
write_log "frontend (web)"
expect block "heredoc with apostrophes, frontend unverified" "$heredoc_pr"
write_log "frontend (web)" "$(ui PASSED "$(git -C "$clone" rev-parse HEAD)")"
expect allow "heredoc with apostrophes, frontend verified" "$heredoc_pr"

# The checker on its own.
set +e
"$checker" >/dev/null 2>&1; [[ $? -eq 64 ]] && ok || bad "checker usage error exit code"
"$checker" "$tmp/missing.md" >/dev/null 2>&1; [[ $? -eq 1 ]] && ok || bad "checker missing log"
write_log backend
"$checker" "$log" >/dev/null 2>&1; [[ $? -eq 0 ]] && ok || bad "checker backend log"
write_log "frontend (web)" "$(ui PASSED "$sha")"
"$checker" "$log" >/dev/null 2>&1; [[ $? -eq 0 ]] && ok || bad "checker frontend without commit argument"
"$checker" "$log" deadbeefcafe >/dev/null 2>&1; [[ $? -eq 1 ]] && ok || bad "checker commit mismatch"
set -e

echo "test-pr-gate: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
