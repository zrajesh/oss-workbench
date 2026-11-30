#!/usr/bin/env bash
# Tests for scripts/install-hooks.sh. Runs against throwaway repos in a temp dir, including a copy of
# the workbench at a path with spaces.
# Usage: scripts/tests/test-hooks.sh        (exit 0 when every case passes)
set -euo pipefail

src_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
# Isolate git from the user's real config on every git version (GIT_CONFIG_GLOBAL needs git 2.32+;
# HOME and XDG_CONFIG_HOME cover older ones).
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/xdg"
mkdir -p "$HOME" "$XDG_CONFIG_HOME"
export GIT_CONFIG_GLOBAL="$tmp/gitconfig"   # isolate from the user's global core.hooksPath etc.
: > "$GIT_CONFIG_GLOBAL"

# A copy of the workbench scripts at a path with spaces.
wb="$tmp/work bench"
mkdir -p "$wb"
cp -R "$src_root/scripts" "$wb/scripts"
inst="$wb/scripts/install-hooks.sh"

pass=0; fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $*"; }
check() { if eval "$2"; then ok; else bad "$1"; fi; }
rc_of() { set +e; "$@" >"$tmp/out" 2>&1; echo $?; set -e; }

newrepo() {
  local d="$tmp/$1"
  git init -q "$d"
  git -C "$d" config user.name "Test"
  git -C "$d" config user.email "test@example.invalid"
  git -C "$d" config commit.gpgsign false
  echo "$d"
}
try_commit() { git -C "$1" commit -q --allow-empty -m "$2" >/dev/null 2>&1; }

# 1. fresh install into a clone whose path has spaces
r="$(newrepo "clone one")"
check "install exits 0" '[[ $(rc_of "$inst" install "$r") -eq 0 ]]'
check "wrapper is executable" '[[ -x "$r/.git/hooks/commit-msg" ]]'
check "status ACTIVE" '"$inst" status "$r" | grep -q "^ACTIVE"'
check "plain commit allowed" 'try_commit "$r" "Fix the parser"'
check "branded commit blocked" '! try_commit "$r" $'"'"'Fix\n\nCo-Authored-By: Claude <noreply@anthropic.com>'"'"
# 2. idempotent
before="$(cat "$r/.git/hooks/commit-msg")"
check "second install exits 0" '[[ $(rc_of "$inst" install "$r") -eq 0 ]]'
check "second install says already installed" 'grep -q "already installed" "$tmp/out"'
check "wrapper unchanged" '[[ "$(cat "$r/.git/hooks/commit-msg")" == "$before" ]]'
check "no .local created" '[[ ! -e "$r/.git/hooks/commit-msg.local" ]]'

# 3. existing project hook is kept and chained
r="$(newrepo two)"
printf '#!/usr/bin/env bash\ngrep -q "Signed-off-by" "$1" || { echo "needs DCO" >&2; exit 1; }\n' > "$r/.git/hooks/commit-msg"
chmod +x "$r/.git/hooks/commit-msg"
orig="$(cat "$r/.git/hooks/commit-msg")"
check "install with existing hook exits 0" '[[ $(rc_of "$inst" install "$r") -eq 0 ]]'
check "original kept as .local" '[[ "$(cat "$r/.git/hooks/commit-msg.local")" == "$orig" ]]'
check "status mentions chain" '"$inst" status "$r" | grep -q "chains:"'
check "chained hook rejects" '! try_commit "$r" "Fix x"'
check "chained hook accepts" 'try_commit "$r" $'"'"'Fix x\n\nSigned-off-by: Test <test@example.invalid>'"'"
check "guard still runs before chained hook" '! try_commit "$r" $'"'"'Fix x\n\nSigned-off-by: T <t@e.x>\nGenerated with Claude Code'"'"
# uninstall restores the original
check "uninstall exits 0" '[[ $(rc_of "$inst" uninstall "$r") -eq 0 ]]'
check "original restored" '[[ "$(cat "$r/.git/hooks/commit-msg")" == "$orig" ]]'
check "no .local left" '[[ ! -e "$r/.git/hooks/commit-msg.local" ]]'
check "uninstall twice is harmless" '[[ $(rc_of "$inst" uninstall "$r") -eq 4 ]]'
check "second uninstall leaves the user hook alone" '[[ "$(cat "$r/.git/hooks/commit-msg")" == "$orig" ]]'

# 4. both commit-msg and commit-msg.local exist and aren't ours -> refuse, change nothing
r="$(newrepo three)"
printf '#!/bin/sh\nexit 0\n' > "$r/.git/hooks/commit-msg"
printf '#!/bin/sh\necho local\n' > "$r/.git/hooks/commit-msg.local"
a="$(cat "$r/.git/hooks/commit-msg")"; b="$(cat "$r/.git/hooks/commit-msg.local")"
check "conflict exits 4" '[[ $(rc_of "$inst" install "$r") -eq 4 ]]'
check "commit-msg untouched" '[[ "$(cat "$r/.git/hooks/commit-msg")" == "$a" ]]'
check "commit-msg.local untouched" '[[ "$(cat "$r/.git/hooks/commit-msg.local")" == "$b" ]]'
check "uninstall refuses foreign hook" '[[ $(rc_of "$inst" uninstall "$r") -eq 4 ]]'

# 5. core.hooksPath set locally -> nothing written, exit 3, status NOT ACTIVE
r="$(newrepo four)"
mkdir -p "$r/.husky"
git -C "$r" config core.hooksPath .husky
check "hooksPath install exits 3" '[[ $(rc_of "$inst" install "$r") -eq 3 ]]'
check "nothing in .husky" '[[ -z "$(ls -A "$r/.husky")" ]]'
check "nothing in .git/hooks" '[[ ! -e "$r/.git/hooks/commit-msg" ]]'
check "status NOT ACTIVE" '[[ $(rc_of "$inst" status "$r") -eq 3 ]] && grep -q "NOT ACTIVE" "$tmp/out"'

# 6. core.hooksPath set globally
r="$(newrepo five)"
git config --global core.hooksPath "$tmp/global-hooks"
check "global hooksPath install exits 3" '[[ $(rc_of "$inst" install "$r") -eq 3 ]]'
git config --global --unset core.hooksPath

# 7. dry run changes nothing
r="$(newrepo six)"
printf '#!/bin/sh\nexit 0\n' > "$r/.git/hooks/commit-msg"
check "dry run exits 0" '[[ $(rc_of "$inst" --dry-run install "$r") -eq 0 ]]'
check "dry run prints plan" 'grep -q "^would:" "$tmp/out"'
check "dry run left hook alone" '! grep -q oss-workbench "$r/.git/hooks/commit-msg" && [[ ! -e "$r/.git/hooks/commit-msg.local" ]]'

# 8. legacy wrapper from the old setup-repo.sh is recognised and upgraded, not chained
r="$(newrepo seven)"
printf '#!/usr/bin/env bash\n# oss-workbench guard\nexec "%s" "$@"\n' "$wb/scripts/git-hooks/commit-msg" > "$r/.git/hooks/commit-msg"
chmod +x "$r/.git/hooks/commit-msg"
check "legacy upgrade exits 0" '[[ $(rc_of "$inst" install "$r") -eq 0 ]]'
check "legacy wrapper not chained" '[[ ! -e "$r/.git/hooks/commit-msg.local" ]]'
check "new marker written" 'grep -q "oss-workbench commit-msg wrapper" "$r/.git/hooks/commit-msg"'

# 9. moved workbench -> wrapper fails clearly instead of silently passing
r="$(newrepo eight)"
"$inst" install "$r" >/dev/null
mv "$wb" "$tmp/moved"
check "commit blocked when guard is gone" '! try_commit "$r" "Fix x"'
set +e; git -C "$r" commit -q --allow-empty -m "Fix x" 2>"$tmp/err"; set -e
check "message explains the move" 'grep -q "may have moved" "$tmp/err"'
mv "$tmp/moved" "$wb"

# 10. worktrees share the main repo's hooks
r="$(newrepo nine)"
try_commit "$r" "init"
git -C "$r" worktree add -q "$tmp/nine-wt" -b wt >/dev/null 2>&1
check "install from a worktree exits 0" '[[ $(rc_of "$inst" install "$tmp/nine-wt") -eq 0 ]]'
check "hook landed in the common dir" '[[ -x "$r/.git/hooks/commit-msg" ]]'
check "worktree commit is guarded" '! try_commit "$tmp/nine-wt" $'"'"'x\n\nGenerated with Copilot'"'"

# 11. bad input
check "no args exits 1" '[[ $(rc_of "$inst") -eq 1 ]]'
check "bad action exits 1" '[[ $(rc_of "$inst" frobnicate "$r") -eq 1 ]]'
check "missing dir exits 1" '[[ $(rc_of "$inst" install "$tmp/nope") -eq 1 ]]'
mkdir -p "$tmp/plain"
check "non-repo exits 1" '[[ $(rc_of "$inst" install "$tmp/plain") -eq 1 ]]'

# 12. git missing
nogit="$tmp/nogit"; mkdir -p "$nogit"
for t in bash dirname sed cat; do ln -s "$(command -v "$t")" "$nogit/$t"; done
check "missing git exits 1 with message" '[[ $(rc_of env PATH="$nogit" bash "$inst" install "$r") -eq 1 ]] && grep -q "git is not installed" "$tmp/out"'

# dry-run uninstall changes nothing and doesn't claim it did
r="$(newrepo dryuninstall)"
"$inst" install "$r" >/dev/null 2>&1
check "dry-run uninstall exits 0" '[[ $(rc_of "$inst" --dry-run uninstall "$r") -eq 0 ]]'
check "dry-run uninstall says would" 'grep -q "^would: rm" "$tmp/out"'
check "dry-run uninstall doesn't say removed" '! grep -q "^removed:" "$tmp/out"'
check "dry-run uninstall leaves the hook" '"$inst" status "$r" | grep -q "^ACTIVE"'

echo "test-hooks: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
