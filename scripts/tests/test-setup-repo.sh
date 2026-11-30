#!/usr/bin/env bash
# Tests for scripts/setup-repo.sh. Fully offline: "GitHub" is a directory of local bare repos and
# `gh` is a stub on PATH. The workbench is copied to a path with spaces.
# Usage: scripts/tests/test-setup-repo.sh        (exit 0 when every case passes)
set -euo pipefail

src_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
# Isolate git from the user's real config on every git version (GIT_CONFIG_GLOBAL needs git 2.32+;
# HOME and XDG_CONFIG_HOME cover older ones).
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/xdg"
mkdir -p "$HOME" "$XDG_CONFIG_HOME"
export GIT_CONFIG_GLOBAL="$tmp/gitconfig"
printf '[user]\n\tname = Test User\n\temail = test@example.invalid\n[init]\n\tdefaultBranch = main\n' > "$GIT_CONFIG_GLOBAL"

wb="$tmp/work bench"
mkdir -p "$wb/contributions" "$wb/templates"
cp -R "$src_root/scripts" "$wb/scripts"
cp "$src_root/templates/repository-context.md" "$wb/templates/"
setup="$wb/scripts/setup-repo.sh"

# Fake GitHub: bare repos with one commit on main.
gh_root="$tmp/gh"
mkbare() {
  local o="$1" r="$2" w="$tmp/seed-$1-$2"
  git init -q "$w"; git -C "$w" commit -q --allow-empty -m "init"
  mkdir -p "$gh_root/$o"; git clone -q --bare "$w" "$gh_root/$o/$r.git"
}
mkbare acme widget
mkbare acme gadget
mkbare me widget
mkbare other widget
export OSS_WORKBENCH_GIT_BASE="file://$gh_root"

# Stub gh: login from FAKE_LOGIN, fork parent from FAKE_PARENT.
bin="$tmp/bin"; mkdir -p "$bin"
cat > "$bin/gh" <<'EOF'
#!/usr/bin/env bash
if [[ "$1 $2" == "api user" ]]; then [[ -n "${FAKE_LOGIN:-}" ]] && echo "$FAKE_LOGIN" && exit 0; exit 1; fi
if [[ "$1" == "api" && "$2" == repos/* ]]; then
  if [[ -n "${FAKE_API_ERROR:-}" ]]; then echo "gh: $FAKE_API_ERROR" >&2; exit 1; fi
  if [[ -n "${FAKE_PARENT:-}" ]]; then echo "$FAKE_PARENT"; exit 0; fi
  echo '{"message":"Not Found"}'; echo "gh: Not Found (HTTP 404)" >&2; exit 1
fi
exit 1
EOF
chmod +x "$bin/gh"
export PATH="$bin:$PATH"

pass=0; fail=0
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $*"; }
check() { if eval "$2"; then ok; else bad "$1"; fi; }
rc_of() { set +e; "$@" >"$tmp/out" 2>&1; echo $?; set -e; }
out_has() { grep -q -- "$1" "$tmp/out"; }

# --- parsing
for in in acme/widget https://github.com/acme/widget https://github.com/acme/widget.git \
          https://github.com/acme/widget/issues/12 github.com/acme/widget git@github.com:acme/widget.git \
          'https://github.com/acme/widget?tab=readme'; do
  check "parse $in" '[[ "$("$setup" --parse "$in")" == "acme/widget" ]]'
done
for in in acme 'acme/' '/widget' 'a b/c' '../etc/passwd' 'acme/.git' ''; do
  check "reject '$in'" '[[ $(rc_of "$setup" --parse "$in") -eq 1 ]]'
done
check "unknown option exits 1" '[[ $(rc_of "$setup" --frob acme/widget) -eq 1 ]]'

# --- dry run on a new repo changes nothing
check "dry run exits 0" '[[ $(rc_of env FAKE_LOGIN=me FAKE_PARENT=acme/widget "$setup" --dry-run acme/widget) -eq 0 ]]'
check "dry run prints clone" 'out_has "would: git clone --origin upstream"'
check "dry run says nothing changed" 'out_has "dry run: nothing was changed"'
# an API error isn't reported as "no fork yet"
check "api error exits 0" '[[ $(rc_of env FAKE_LOGIN=me FAKE_API_ERROR="Bad credentials (HTTP 401)" "$setup" --dry-run acme/widget) -eq 0 ]]'
check "api error warns" 'out_has "couldn.t check whether me/widget is a fork"'
check "api error doesn't claim no fork" '! out_has "no fork of acme/widget"'
check "dry run made no clone" '[[ ! -e "$wb/repos/acme/widget" ]]'
check "dry run made no context" '[[ ! -e "$wb/contributions/acme__widget" ]]'

# --- fresh setup with a fork
check "setup exits 0" '[[ $(rc_of env FAKE_LOGIN=me FAKE_PARENT=acme/widget "$setup" https://github.com/acme/widget/issues/3) -eq 0 ]]'
c="$wb/repos/acme/widget"
check "clone exists" '[[ -d "$c/.git" ]]'
check "upstream remote" '[[ "$(git -C "$c" remote get-url upstream)" == "file://$gh_root/acme/widget.git" ]]'
check "no origin remote" '! git -C "$c" remote get-url origin >/dev/null 2>&1'
check "fork remote" '[[ "$(git -C "$c" remote get-url fork)" == "file://$gh_root/me/widget.git" ]]'
check "hook installed" '"$wb/scripts/install-hooks.sh" status "$c" | grep -q "^ACTIVE"'
check "identity reported" 'out_has "git identity: Test User <test@example.invalid>"'
check "default branch reported" 'out_has "upstream default branch: main"'
check "context created" 'grep -q "^# acme/widget" "$wb/contributions/acme__widget/CONTEXT.md"'

# --- re-run is idempotent and keeps context edits and local work
echo "my notes" >> "$wb/contributions/acme__widget/CONTEXT.md"
echo "wip" > "$c/wip.txt"
before="$(git -C "$c" remote -v)"
check "re-run exits 0" '[[ $(rc_of env FAKE_LOGIN=me FAKE_PARENT=acme/widget "$setup" acme/widget) -eq 0 ]]'
check "re-run says reusing" 'out_has "reusing existing clone"'
check "re-run notes uncommitted work" 'out_has "uncommitted changes"'
check "remotes unchanged" '[[ "$(git -C "$c" remote -v)" == "$before" ]]'
check "context edits kept" 'grep -q "my notes" "$wb/contributions/acme__widget/CONTEXT.md"'
check "local work kept" '[[ "$(cat "$c/wip.txt")" == "wip" ]]'

# --- existing clone with origin -> upstream: origin left alone, upstream added
mkdir -p "$wb/repos/acme"
git clone -q "file://$gh_root/acme/gadget.git" "$wb/repos/acme/gadget"
g="$wb/repos/acme/gadget"
check "origin clone exits 0" '[[ $(rc_of env FAKE_LOGIN=me "$setup" acme/gadget) -eq 0 ]]'
check "origin kept" '[[ "$(git -C "$g" remote get-url origin)" == "file://$gh_root/acme/gadget.git" ]]'
check "upstream added" 'git -C "$g" remote get-url upstream >/dev/null'
check "upstream fetched" 'git -C "$g" rev-parse --verify -q upstream/main >/dev/null'
check "upstream default branch known" 'out_has "upstream default branch: main"'
check "origin note printed" 'out_has "already points at upstream"'
check "no fork message" 'out_has "no fork of acme/gadget under me"'

# --- conflicting upstream remote is reported, not rewritten
git -C "$g" remote set-url upstream "file://$gh_root/other/widget.git"
check "upstream conflict exits 4" '[[ $(rc_of env FAKE_LOGIN=me "$setup" acme/gadget) -eq 4 ]]'
check "conflict reported" 'out_has "CONFLICT: remote '"'"'upstream'"'"'"'
check "upstream not rewritten" '[[ "$(git -C "$g" remote get-url upstream)" == "file://$gh_root/other/widget.git" ]]'
# same owner/repo on a different host is still a conflict
git -C "$g" remote set-url upstream "https://gitlab.com/acme/gadget.git"
check "other host is a conflict" '[[ $(rc_of env FAKE_LOGIN=me "$setup" acme/gadget) -eq 4 ]]'
git -C "$g" remote set-url upstream "file://$gh_root/acme/gadget.git"

# --- conflicting fork remote
git -C "$c" remote set-url fork "file://$gh_root/other/widget.git"
check "fork conflict exits 4" '[[ $(rc_of env FAKE_LOGIN=me FAKE_PARENT=acme/widget "$setup" acme/widget) -eq 4 ]]'
check "fork not rewritten" '[[ "$(git -C "$c" remote get-url fork)" == "file://$gh_root/other/widget.git" ]]'
git -C "$c" remote set-url fork "file://$gh_root/me/widget.git"

# --- unknown login: no assumption, warning, still exits 0
check "no login exits 0" '[[ $(rc_of env -u FAKE_LOGIN "$setup" acme/widget) -eq 0 ]]'
check "no login warning" 'out_has "GitHub login unknown"'
check "--login overrides gh" '[[ $(rc_of env FAKE_PARENT=acme/widget "$setup" --login me acme/widget) -eq 0 ]] && ! out_has "login unknown"'
check "bad --login rejected" '[[ $(rc_of "$setup" --login "a b" acme/widget) -eq 1 ]]'

# --- core.hooksPath set: warns, still exits 0, writes nothing there
git -C "$g" remote set-url upstream "file://$gh_root/acme/gadget.git"
mkdir -p "$g/.husky"; git -C "$g" config core.hooksPath .husky
check "hooksPath exits 0" '[[ $(rc_of env FAKE_LOGIN=me "$setup" acme/gadget) -eq 0 ]]'
check "hooksPath warning" 'out_has "commit guard not active"'
check "nothing written to .husky" '[[ -z "$(ls -A "$g/.husky")" ]]'

# --- missing identity is warned about, never set
GIT_CONFIG_GLOBAL="$tmp/empty-gitconfig"; : > "$GIT_CONFIG_GLOBAL"
check "no identity exits 0" '[[ $(rc_of env FAKE_LOGIN=me FAKE_PARENT=acme/widget "$setup" acme/widget) -eq 0 ]]'
check "no identity warns about name" 'out_has "user.name is not set"'
check "no identity warns about email" 'out_has "user.email is not set"'
check "identity not written" '[[ -z "$(git -C "$c" config user.email || true)" ]]'
GIT_CONFIG_GLOBAL="$tmp/gitconfig"

# --- non-git directory in the way
mkdir -p "$wb/repos/acme/blocked"; echo x > "$wb/repos/acme/blocked/file"
check "non-git dir exits 1" '[[ $(rc_of env FAKE_LOGIN=me "$setup" acme/blocked) -eq 1 ]]'
check "non-git dir untouched" '[[ "$(cat "$wb/repos/acme/blocked/file")" == "x" ]]'

# --- clone failure (repo doesn't exist) is an error, no context left behind
check "missing upstream fails" '[[ $(rc_of env FAKE_LOGIN=me "$setup" acme/nothere) -ne 0 ]]'
check "no context for failed clone" '[[ ! -e "$wb/contributions/acme__nothere" ]]'

# --- you own the repo
check "own repo exits 0" '[[ $(rc_of env FAKE_LOGIN=acme "$setup" acme/widget) -eq 0 ]] && out_has "no fork remote needed"'

echo "test-setup-repo: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
