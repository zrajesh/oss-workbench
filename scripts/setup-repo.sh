#!/usr/bin/env bash
# Prepare a local clone for contributing.
#
# Usage: scripts/setup-repo.sh [--dry-run] [--login <github-login>] <owner/repo | GitHub URL>
#        scripts/setup-repo.sh --parse <owner/repo | GitHub URL>     (print owner/repo and exit)
#
# Accepts owner/repo, https://github.com/owner/repo[.git][/anything], or git@github.com:owner/repo.git.
#
# What it does, all local (POLICIES.md P3: no forking or pushing here):
#   1. Clones into repos/<owner>/<repo> with the remote named `upstream`, or reuses an existing clone.
#   2. Checks remotes. Missing ones are added; existing ones are never renamed or rewritten. A remote
#      that points somewhere unexpected is reported as a conflict.
#   3. Adds a `fork` remote if <login>/<repo> exists on GitHub and is a fork of owner/repo.
#      The login comes from --login or `gh api user`; it is never assumed.
#   4. Installs the commit-msg guard with scripts/install-hooks.sh.
#   5. Reports the git identity the clone will commit with (it doesn't change it).
#   6. Creates contributions/<owner>__<repo>/CONTEXT.md from the template if it doesn't exist.
#
# --dry-run prints what would change and changes nothing.
# Exit codes: 0 ready (warnings may be printed), 1 usage or environment error, 4 remote conflict.
# Env: OSS_WORKBENCH_GIT_BASE overrides https://github.com for clone URLs (used by the tests).
set -euo pipefail

die() { echo "setup-repo: $*" >&2; exit 1; }
usage() { sed -n '4,5p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' >&2; exit 1; }

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
base="${OSS_WORKBENCH_GIT_BASE:-https://github.com}"

dry=0; login=""; parse_only=0; arg=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) dry=1 ;;
    --login) [[ $# -ge 2 ]] || usage; login="$2"; shift ;;
    --login=*) login="${1#--login=}" ;;
    --parse) parse_only=1 ;;
    -h|--help) usage ;;
    -*) echo "setup-repo: unknown option: $1" >&2; usage ;;
    *) [[ -z "$arg" ]] || usage; arg="$1" ;;
  esac
  shift
done
[[ -n "$arg" ]] || usage

# --- parse owner/repo
slug="$arg"
slug="${slug#git@github.com:}"
slug="$(printf '%s' "$slug" | sed -E 's#^(https?://)?(www\.)?github\.com/##; s#[?\#].*$##')"
owner="$(printf '%s' "$slug" | cut -d/ -f1)"
repo="$(printf '%s' "$slug" | cut -d/ -f2)"
repo="${repo%.git}"
name_re='^[A-Za-z0-9._-]+$'
if [[ "$slug" != */* || ! "$owner" =~ $name_re || ! "$repo" =~ $name_re || "$owner" == .* || "$repo" == .* ]]; then
  die "can't parse owner/repo from: $arg"
fi
if [[ $parse_only -eq 1 ]]; then echo "$owner/$repo"; exit 0; fi

command -v git >/dev/null 2>&1 || die "git is not installed"
[[ -z "$login" || "$login" =~ $name_re ]] || die "invalid --login: $login"

dir="$root/repos/$owner/$repo"
ctx_dir="$root/contributions/${owner}__${repo}"
up_url="$base/$owner/$repo.git"
warnings=()
warn() { warnings+=("$*"); echo "WARNING: $*" >&2; }
run() { if [[ $dry -eq 1 ]]; then echo "would: $*"; else "$@"; fi; }

# owner/repo from a remote URL, lower-cased, or empty.
url_slug() {
  printf '%s' "$1" | sed -E 's#^git@[^:]+:##; s#^[a-z+]+://[^/]*/##; s#^file://##; s#\.git/?$##; s#/$##' |
    awk -F/ 'NF>=2 {print tolower($(NF-1) "/" $NF)}'
}
lc() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
# "<host> <owner/repo>" from a remote URL, lower-cased. File URLs and plain paths have host "local".
url_key() {
  local u="$1" host
  case "$u" in
    file://*) host=local ;;
    *://*) host="${u#*://}"; host="${host%%/*}"; host="${host##*@}"; host="${host%%:*}" ;;
    /*|./*|../*) host=local ;;
    *:*) host="${u%%:*}"; host="${host##*@}" ;;
    *) host=local ;;
  esac
  printf '%s %s' "$(lc "$host")" "$(url_slug "$u")"
}

echo "repo: $owner/$repo"
echo "clone: $dir"

# --- 1. clone or reuse
if [[ -e "$dir" && ! -d "$dir/.git" && ! -f "$dir/.git" ]]; then
  die "$dir exists but is not a git clone; move it aside first"
fi
if [[ ! -e "$dir" ]]; then
  run mkdir -p "$root/repos/$owner"
  run git clone --origin upstream "$up_url" "$dir" || die "git clone of $up_url failed"
else
  echo "reusing existing clone"
  if [[ -n "$(git -C "$dir" status --porcelain 2>/dev/null)" ]]; then
    echo "note: the clone has uncommitted changes; they were left untouched"
  fi
fi

# --- 2. remotes
conflict=0
if [[ -d "$dir" ]]; then
  if cur="$(git -C "$dir" remote get-url upstream 2>/dev/null)"; then
    if [[ "$(url_key "$cur")" != "$(url_key "$up_url")" ]]; then
      echo "CONFLICT: remote 'upstream' is $cur, expected $up_url. Left unchanged." >&2
      conflict=1
    fi
  else
    origin="$(git -C "$dir" remote get-url origin 2>/dev/null || true)"
    if [[ -n "$origin" && "$(url_slug "$origin")" == "$(lc "$owner/$repo")" ]]; then
      echo "note: 'origin' already points at upstream; adding 'upstream' too and leaving 'origin' as is"
    fi
    run git -C "$dir" remote add upstream "$up_url"
    # Fetch so upstream/<default> exists to branch from, and record the default branch.
    run git -C "$dir" fetch --quiet upstream || warn "couldn't fetch upstream; run 'git fetch upstream' in the clone"
    run git -C "$dir" remote set-head upstream --auto >/dev/null 2>&1 || true
  fi
fi

# --- 3. fork remote
if [[ -z "$login" ]]; then
  if command -v gh >/dev/null 2>&1; then
    login="$(gh api user --jq .login 2>/dev/null || true)"
  fi
fi
if [[ -z "$login" ]]; then
  warn "GitHub login unknown (no --login and 'gh api user' failed); skipped the fork remote"
elif [[ "$(lc "$login")" == "$(lc "$owner")" ]]; then
  echo "note: you own $owner/$repo; no fork remote needed"
else
  parent=""; fork_err=""
  if ! command -v gh >/dev/null 2>&1; then
    fork_err="gh is not installed"
  elif ! out="$(gh api "repos/$login/$repo" --jq 'select(.fork) | .parent.full_name' 2>&1)"; then
    # 404 means there's no such repository, so no fork. Anything else (auth, rate limit, network) means
    # we don't know, and saying "no fork yet" would mislead.
    if [[ "$out" != *"HTTP 404"* ]]; then
      fork_err="$(printf '%s\n' "$out" | grep -o 'gh: .*' | tail -1 | cut -c1-200 || true)"
      [[ -n "$fork_err" ]] || fork_err="gh api failed"
    fi
  else
    parent="$out"
  fi
  if [[ -n "$fork_err" ]]; then
    warn "couldn't check whether $login/$repo is a fork ($fork_err); skipped the fork remote"
  elif [[ "$(lc "$parent")" == "$(lc "$owner/$repo")" ]]; then
    fork_url="$base/$login/$repo.git"
    if cur="$(git -C "$dir" remote get-url fork 2>/dev/null)"; then
      if [[ "$(url_key "$cur")" != "$(url_key "$fork_url")" ]]; then
        echo "CONFLICT: remote 'fork' is $cur, expected $fork_url. Left unchanged." >&2
        conflict=1
      fi
    else
      run git -C "$dir" remote add fork "$fork_url"
    fi
  else
    echo "no fork of $owner/$repo under $login yet (forking is a public action; ask first, POLICIES.md P3)"
  fi
fi

# --- 4. commit guard
if [[ -d "$dir" ]]; then
  flag=(); [[ $dry -eq 1 ]] && flag=(--dry-run)
  set +e; "$root/scripts/install-hooks.sh" "${flag[@]+"${flag[@]}"}" install "$dir"; rc=$?; set -e
  case $rc in
    0) ;;
    3) warn "commit guard not active in this clone (core.hooksPath is set); check commit messages by hand" ;;
    4) warn "commit guard not installed: conflicting existing hooks (see above)" ;;
    *) warn "install-hooks.sh failed with exit $rc" ;;
  esac
else
  echo "would: install the commit guard with scripts/install-hooks.sh"
fi

# --- 5. identity (report only; POLICIES.md P2)
if [[ -d "$dir" ]]; then
  name="$(git -C "$dir" config user.name || true)"
  email="$(git -C "$dir" config user.email || true)"
  [[ -n "$name" ]] || warn "git user.name is not set for this clone; set it before committing"
  [[ -n "$email" ]] || warn "git user.email is not set for this clone; set it before committing"
  if [[ -n "$name" && -n "$email" ]]; then
    echo "git identity: $name <$email> (check this is yours before the first commit)"
  fi
fi

# --- 6. context file
if [[ -f "$ctx_dir/CONTEXT.md" ]]; then
  echo "context: $ctx_dir/CONTEXT.md exists; read it before anything else"
elif [[ $dry -eq 1 ]]; then
  echo "would: create $ctx_dir/CONTEXT.md from templates/repository-context.md"
else
  mkdir -p "$ctx_dir"
  sed "s#{{OWNER}}#$owner#g; s#{{REPO}}#$repo#g" "$root/templates/repository-context.md" > "$ctx_dir/CONTEXT.md"
  echo "context: created $ctx_dir/CONTEXT.md (fill it in)"
fi

# --- summary
if [[ -d "$dir" ]]; then
  default="$(git -C "$dir" symbolic-ref --short refs/remotes/upstream/HEAD 2>/dev/null || true)"
  echo "upstream default branch: ${default#upstream/}"
  git -C "$dir" remote -v | sed 's/^/  /' | sort -u
fi
[[ ${#warnings[@]} -eq 0 ]] || echo "${#warnings[@]} warning(s); see above"
[[ $conflict -eq 0 ]] || exit 4
[[ $dry -eq 1 ]] && echo "dry run: nothing was changed"
exit 0
