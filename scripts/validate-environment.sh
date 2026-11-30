#!/usr/bin/env bash
# Checks that this machine can run the workbench. Read-only: it changes nothing.
#
# Usage: scripts/validate-environment.sh
#
# Required (exit 1 if missing): bash 3.2+, git, a working python3 (without it the agent guard blocks
# git/gh publishing commands).
# Recommended (warnings): gh installed and logged in, git identity set, no global core.hooksPath,
# the .claude/skills symlink checked out as a symlink.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
errors=0; warnings=0
ok()   { echo "OK    $*"; }
warn() { echo "WARN  $*"; warnings=$((warnings + 1)); }
err()  { echo "FAIL  $*"; errors=$((errors + 1)); }

if (( BASH_VERSINFO[0] > 3 || (BASH_VERSINFO[0] == 3 && BASH_VERSINFO[1] >= 2) )); then
  ok "bash $BASH_VERSION"
else
  err "bash 3.2 or newer is needed (found $BASH_VERSION)"
fi

if command -v git >/dev/null 2>&1; then ok "$(git --version)"; else err "git is not installed"; fi

if ! command -v python3 >/dev/null 2>&1; then
  err "python3 is not installed; the agent guard blocks git/gh publishing commands without it"
elif pyver="$(python3 -c 'import sys; print(sys.version.split()[0])' 2>/dev/null)"; then
  ok "python3 $pyver"
else
  # e.g. the macOS /usr/bin/python3 stub before the developer tools are installed
  err "python3 is on PATH but doesn't run (on macOS: xcode-select --install); the agent guard blocks git/gh publishing commands until it does"
fi

if command -v gh >/dev/null 2>&1; then
  ok "gh $(gh --version | head -1 | awk '{print $3}')"
  if login="$(gh api user --jq .login 2>/dev/null)" && [[ -n "$login" ]]; then
    ok "gh is authenticated as $login"
  else
    warn "gh can't reach the API as a logged-in user (run 'gh auth login'); discovery and PR work need it"
  fi
else
  warn "gh is not installed; discovery, PR and status workflows need it"
fi

if command -v git >/dev/null 2>&1; then
  name="$(git -C "$root" config user.name || true)"
  email="$(git -C "$root" config user.email || true)"
  if [[ -n "$name" && -n "$email" ]]; then
    ok "git identity is set (user.name: $name; user.email is set)"
  else
    warn "git user.name and/or user.email are not set; set them before committing (POLICIES.md P2)"
  fi
  if hp="$(git config --global --get core.hooksPath)"; then
    warn "global core.hooksPath is $hp; the commit-msg guard can't be installed in clones (see scripts/install-hooks.sh)"
  else
    ok "no global core.hooksPath"
  fi
fi

if [[ -L "$root/.claude/skills" && -d "$root/.claude/skills" ]]; then
  ok ".claude/skills is a working symlink"
else
  warn ".claude/skills is not a working symlink; Claude Code won't find the skills (see adapters/claude/README.md)"
fi

echo
echo "validate-environment: $errors error(s), $warnings warning(s)"
[[ $errors -eq 0 ]]
