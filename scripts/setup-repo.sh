#!/usr/bin/env bash
# Usage: scripts/setup-repo.sh <owner/repo | https://github.com/owner/repo[...]>
# Clones the repo into repos/<owner>/<repo> (or reuses it), sets remotes, installs the commit guard,
# checks git identity, and creates contributions/<owner>__<repo>/CONTEXT.md from the template.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
arg="${1:?usage: setup-repo.sh <owner/repo or GitHub URL>}"
slug="$(printf '%s' "$arg" | sed -E 's#^(https?://)?(www\.)?github\.com/##; s#\.git$##; s#[?\#].*$##' | cut -d/ -f1-2)"
owner="${slug%%/*}"; repo="${slug##*/}"
[[ "$slug" == */* && -n "$owner" && -n "$repo" ]] ||{ echo "can't parse repo from: $arg" >&2; exit 1; }

me="$(gh api user -q .login 2>/dev/null || echo zrajesh)"
dir="$root/repos/$owner/$repo"
ctx="$root/contributions/${owner}__${repo}"

if [[ ! -d "$dir/.git" ]]; then
  mkdir -p "$root/repos/$owner"
  git clone "https://github.com/$owner/$repo.git" "$dir"
  git -C "$dir" remote rename origin upstream
fi
git -C "$dir" remote get-url upstream >/dev/null 2>&1 || git -C "$dir" remote add upstream "https://github.com/$owner/$repo.git"
if gh repo view "$me/$repo" --json parent -q '.parent.owner.login' 2>/dev/null | grep -qx "$owner"; then
  git -C "$dir" remote get-url fork >/dev/null 2>&1 || git -C "$dir" remote add fork "https://github.com/$me/$repo.git"
fi

# Commit guard: wrapper in .git/hooks that calls the workbench hook, chaining any existing one.
hooks="$(git -C "$dir" rev-parse --absolute-git-dir)/hooks"
mkdir -p "$hooks"
if [[ -f "$hooks/commit-msg" ]] && ! grep -q oss-workbench "$hooks/commit-msg"; then
  mv "$hooks/commit-msg" "$hooks/commit-msg.local"
fi
cat > "$hooks/commit-msg" <<EOF
#!/usr/bin/env bash
# oss-workbench guard
exec "$root/scripts/git-hooks/commit-msg" "\$@"
EOF
chmod +x "$hooks/commit-msg"
if hp="$(git -C "$dir" config --get core.hooksPath)"; then
  echo "WARNING: repo sets core.hooksPath=$hp, so .git/hooks is ignored. The commit guard won't run;" >&2
  echo "         rely on the Claude Code guard and check commit messages by hand." >&2
fi

# Identity check
name="$(git -C "$dir" config user.name || true)"; email="$(git -C "$dir" config user.email || true)"
echo "git identity: $name <$email>"
[[ "$name" == "zrajesh" ]] || echo "WARNING: git user.name is not zrajesh" >&2

# Per-repo context
mkdir -p "$ctx"
if [[ ! -f "$ctx/CONTEXT.md" ]]; then
  sed "s#{{OWNER}}#$owner#g; s#{{REPO}}#$repo#g" "$root/contributions/_TEMPLATE_CONTEXT.md" > "$ctx/CONTEXT.md"
  echo "created $ctx/CONTEXT.md (fill it in)"
fi

default="$(git -C "$dir" remote show upstream 2>/dev/null | sed -n 's/.*HEAD branch: //p')"
echo "ready: $dir (upstream default branch: ${default:-unknown})"
git -C "$dir" remote -v | sed 's/^/  /' | sort -u
