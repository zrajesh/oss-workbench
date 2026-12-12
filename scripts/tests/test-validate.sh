#!/usr/bin/env bash
# Tests for scripts/validate-workbench.sh: a clean copy passes, and each kind of breakage fails.
# Works on a throwaway clone of the current working tree, so nothing here is touched.
# Usage: scripts/tests/test-validate.sh        (exit 0 when every case passes)
set -euo pipefail

src_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
# Isolate git from the user's real config on every git version (GIT_CONFIG_GLOBAL needs git 2.32+;
# HOME and XDG_CONFIG_HOME cover older ones).
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/xdg"
mkdir -p "$HOME" "$XDG_CONFIG_HOME"
export GIT_CONFIG_GLOBAL="$tmp/gitconfig"
printf '[user]\n\tname = Test\n\temail = test@example.invalid\n' > "$GIT_CONFIG_GLOBAL"

pass=0; fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $*"; }

# Fresh copy of the working tree (tracked + untracked, not ignored), as its own git repo.
fresh() {
  local d="$tmp/wb-$1"
  mkdir -p "$d"
  (cd "$src_root" && git ls-files -co --exclude-standard -z | xargs -0 tar cf - 2>/dev/null) | (cd "$d" && tar xf -)
  git -C "$d" init -q && git -C "$d" add -A >/dev/null
  echo "$d"
}
validate() { set +e; "$1/scripts/validate-workbench.sh" --no-tests >"$tmp/out" 2>&1; local rc=$?; set -e; echo $rc; }
expect_fail() {
  local desc="$1" d="$2" pattern="$3"
  if [[ $(validate "$d") -eq 1 ]] && grep -q -- "$pattern" "$tmp/out"; then ok; else bad "$desc"; sed 's/^/    /' "$tmp/out"; fi
}

d="$(fresh clean)"
[[ $(validate "$d") -eq 0 ]] && ok || { bad "clean copy should pass"; cat "$tmp/out"; }

d="$(fresh link)"; echo "See [x](does/not/exist.md)." >> "$d/AGENTS.md"
expect_fail "broken link" "$d" "broken links"

d="$(fresh ref)"; echo 'Use `workflows/nope.md`.' >> "$d/POLICIES.md"
expect_fail "missing referenced file" "$d" "missing referenced files"

d="$(fresh email)"; echo "mail someone.real@""gmail.com" >> "$d/README.md"; git -C "$d" add README.md
expect_fail "personal email" "$d" "personal email"

d="$(fresh spacedname)"; mkdir -p "$d/notes"; echo "mail someone.real@""gmail.com" > "$d/notes/my notes.md"; git -C "$d" add "notes/my notes.md"
expect_fail "personal email in a file name with spaces" "$d" "personal email"

d="$(fresh gitemail)"; e="owner@""corp.example"; git -C "$d" config user.email "$e"; echo "$e" >> "$d/README.md"
expect_fail "configured git email" "$d" "configured git user.email"

d="$(fresh token)"; echo "token ghp_""abcdefghijklmnopqrstuvwxyz0123" >> "$d/README.md"
expect_fail "token" "$d" "token-like"

d="$(fresh exec)"; chmod -x "$d/scripts/setup-repo.sh"
expect_fail "exec bit" "$d" "not executable"

d="$(fresh syntax)"; echo 'if then fi (' >> "$d/scripts/setup-repo.sh"
expect_fail "syntax" "$d" "syntax errors"

d="$(fresh symlink)"; rm "$d/.claude/skills"; mkdir "$d/.claude/skills"
expect_fail "symlink" "$d" ".claude/skills is not a working symlink"

d="$(fresh skill)"; sed -i.bak 's/^name: pr-status/name: other/' "$d/adapters/claude/skills/pr-status/SKILL.md"
expect_fail "skill name mismatch" "$d" "front matter name"

d="$(fresh settings)"; printf '{"hooks": {}}\n' > "$d/.claude/settings.json"
expect_fail "settings without guard" "$d" "settings.json"

d="$(fresh gitignore)"; printf '.DS_Store\n' > "$d/.gitignore"
expect_fail "gitignore" "$d" "doesn't ignore repos/"

d="$(fresh import)"; echo "@NOPE.md" >> "$d/CLAUDE.md"
expect_fail "CLAUDE.md import" "$d" "imports missing"

d="$(fresh learning)"; mkdir -p "$d/contributions/acme__widget"
printf '# acme/widget#1: x\n\n- Status: **merged**. Merged 2026-12-01.\n\n## Learning\n\n- Root cause and fix: <...>\n' > "$d/contributions/acme__widget/1.md"
expect_fail "finished contribution without learning" "$d" "without a ## Learning"

d="$(fresh required)"; rm "$d/POLICIES.md"
expect_fail "required file" "$d" "missing: POLICIES.md"

echo "test-validate: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
