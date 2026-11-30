#!/usr/bin/env bash
# Install, remove or inspect the oss-workbench commit-msg guard in a local clone.
#
# Usage: scripts/install-hooks.sh [--dry-run] <install|uninstall|status> <clone-dir>
#
# install    Writes a small wrapper as <hooks>/commit-msg that execs scripts/git-hooks/commit-msg
#            from this workbench. An existing commit-msg hook that isn't ours is kept as
#            commit-msg.local and runs after the check. Nothing is ever overwritten: if both
#            commit-msg and commit-msg.local already exist and aren't ours, it stops.
# uninstall  Removes our wrapper and moves commit-msg.local back to commit-msg if it exists.
# status     Says whether the guard is installed and whether git will actually run it.
#
# core.hooksPath: if it's set (locally or globally), git ignores .git/hooks and the hooks directory
# usually belongs to the project or another tool (husky, lefthook, pre-commit). This script won't
# write there. It reports the conflict and exits 3; the AI guard for agents still works, and commit
# messages must be checked by hand in that clone.
#
# Exit codes: 0 ok, 1 usage or environment error, 3 core.hooksPath set (guard not active),
# 4 conflicting existing hooks (nothing changed).
# Platform: bash 3.2+ and git; tested on Linux. macOS paths are expected to work but untested.
set -euo pipefail

die() { echo "install-hooks: $*" >&2; exit 1; }
usage() { sed -n '2,4p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' >&2; exit 1; }

dry=0
if [[ "${1:-}" == "--dry-run" ]]; then dry=1; shift; fi
[[ $# -eq 2 ]] || usage
action="$1"; clone="$2"
case "$action" in install|uninstall|status) ;; *) usage ;; esac

command -v git >/dev/null 2>&1 || die "git is not installed"
[[ -d "$clone" ]] || die "not a directory: $clone"
git -C "$clone" rev-parse --git-dir >/dev/null 2>&1 || die "not a git repository: $clone"

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
target="$root/scripts/git-hooks/commit-msg"
[[ -x "$target" ]] || die "guard hook missing or not executable: $target"

marker="# oss-workbench commit-msg wrapper"
legacy_marker="# oss-workbench guard"   # wrappers written by the first setup-repo.sh

run() {
  if [[ $dry -eq 1 ]]; then echo "would: $*"; else "$@"; fi
}
ours() { [[ -f "$1" ]] && grep -qE "^($marker|$legacy_marker)" "$1"; }

hooks_path="$(git -C "$clone" config --get core.hooksPath || true)"
git_dir="$(cd "$clone" && cd "$(git rev-parse --git-common-dir)" && pwd)"
hooks="$git_dir/hooks"
hook="$hooks/commit-msg"
local_hook="$hooks/commit-msg.local"

wrapper() {
  printf '#!/usr/bin/env bash\n'
  printf '%s (managed by %s/scripts/install-hooks.sh)\n' "$marker" "$root"
  printf 'guard=%q\n' "$target"
  printf 'if [[ ! -x "$guard" ]]; then\n'
  printf '  echo "commit-msg: oss-workbench guard not found at $guard; the workbench may have moved." >&2\n'
  printf '  echo "Re-run scripts/install-hooks.sh install <clone> from the workbench." >&2\n'
  printf '  exit 1\n'
  printf 'fi\n'
  printf 'exec "$guard" "$@"\n'
}

status() {
  if [[ -n "$hooks_path" ]]; then
    echo "NOT ACTIVE: core.hooksPath=$hooks_path, so git ignores $hooks."
    ours "$hook" && echo "  (a stale oss-workbench wrapper exists in $hooks; it never runs)"
    return 3
  fi
  if ours "$hook"; then
    if [[ "$(cat "$hook")" == "$(wrapper)" ]]; then
      echo "ACTIVE: $hook -> $target"
    elif grep -qF "$target" "$hook"; then
      echo "ACTIVE (old wrapper format): $hook -> $target; re-run install to upgrade it."
    else
      echo "STALE: $hook is an oss-workbench wrapper for a different workbench path; re-run install."
    fi
    [[ -e "$local_hook" ]] && echo "  chains: $local_hook"
    return 0
  fi
  if [[ -e "$hook" ]]; then
    echo "NOT INSTALLED: $hook exists and is not ours."
  else
    echo "NOT INSTALLED: no commit-msg hook in $hooks."
  fi
  return 0
}

case "$action" in
  status)
    set +e; status; rc=$?; set -e
    exit $rc
    ;;

  install)
    if [[ -n "$hooks_path" ]]; then
      echo "install-hooks: core.hooksPath is set to '$hooks_path' for $clone." >&2
      echo "  Git ignores $hooks there, and that directory belongs to the project or another tool," >&2
      echo "  so the guard was NOT installed. The agent guard still applies; check commit messages by" >&2
      echo "  hand in this clone, or chain scripts/git-hooks/commit-msg from that hook manager yourself." >&2
      exit 3
    fi
    run mkdir -p "$hooks"
    if [[ -e "$hook" || -L "$hook" ]] && ! ours "$hook"; then
      if [[ -e "$local_hook" || -L "$local_hook" ]]; then
        echo "install-hooks: both $hook and $local_hook exist and neither is ours. Nothing changed." >&2
        echo "  Merge them by hand, then re-run." >&2
        exit 4
      fi
      echo "keeping the existing hook as $local_hook (it runs after the guard)"
      run mv "$hook" "$local_hook"
    fi
    if ours "$hook" && [[ "$(cat "$hook")" == "$(wrapper)" ]]; then
      echo "already installed: $hook"
    elif [[ $dry -eq 1 ]]; then
      echo "would: write wrapper $hook -> $target"
    else
      tmp="$(mktemp "$hooks/.commit-msg.XXXXXX")"
      wrapper > "$tmp"
      chmod +x "$tmp"
      mv "$tmp" "$hook"
      echo "installed: $hook -> $target"
    fi
    [[ $dry -eq 1 ]] || status
    ;;

  uninstall)
    if [[ -e "$hook" || -L "$hook" ]] && ! ours "$hook"; then
      echo "install-hooks: $hook is not ours; leaving it alone." >&2
      exit 4
    fi
    if ours "$hook"; then
      run rm "$hook"
      [[ $dry -eq 1 ]] || echo "removed: $hook"
    else
      echo "not installed: $hook"
    fi
    if [[ -e "$local_hook" || -L "$local_hook" ]]; then
      run mv "$local_hook" "$hook"
      [[ $dry -eq 1 ]] || echo "restored the original hook: $hook"
    fi
    ;;
esac
