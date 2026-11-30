#!/usr/bin/env bash
# Runs every read-only `gh api` call the workflows document, against a real public PR, and reports
# whether each one works and its --jq filter fits the response. Read-only: it never posts, pushes or
# forks. Use it after editing a workflow's gh commands, or when a gh or GitHub API change is suspected.
#
# Usage: scripts/check-github-api.sh [<owner/repo> <pr-number> <issue-number> <login> <branch>]
#        Defaults to the ntfy PR in contributions/binwiederhier__ntfy/1063.md.
#
# Needs gh (logged in, or GH_TOKEN set) and network access. Exit 0 when every call works, 1 otherwise.
# `gh api user` needs a user token; with an Actions or app token it's reported as SKIP.
set -uo pipefail

repo="${1:-binwiederhier/ntfy}"
pr="${2:-2255}"
issue="${3:-1063}"
login="${4:-zrajesh}"
branch="${5:-fix-log-override-spaces}"
since="$(python3 -c 'import datetime; print((datetime.date.today() - datetime.timedelta(days=90)).isoformat())')"

command -v gh >/dev/null 2>&1 || { echo "FAIL  gh is not installed"; exit 1; }
failures=0
out="$(mktemp)"; trap 'rm -f "$out"' EXIT

# check <label> <gh api args...>: passes when the request succeeds and the --jq filter runs (an empty
# result is fine: an issue can have no linked PRs).
check() {
  local label="$1"; shift
  if gh api "$@" >"$out" 2>&1; then
    echo "PASS  $label: $(head -c 150 "$out" | tr '\n' ' ')"
  else
    echo "FAIL  $label: $(head -c 300 "$out" | tr '\n' ' ')"
    failures=$((failures + 1))
  fi
}

if gh api user --jq .login >"$out" 2>&1; then
  echo "PASS  user login (prepare-pr, follow-up): $(cat "$out")"
else
  echo "SKIP  user login: this token can't read /user ($(head -c 120 "$out" | tr '\n' ' '))"
fi

# gh prints the error body on stdout when a call fails, so check the exit code, not the output.
default="$(gh api "repos/$repo" --jq .default_branch 2>/dev/null)" || default=main
sha="$(gh api "repos/$repo/pulls/$pr" --jq .head.sha 2>/dev/null)" || sha=""
[[ "$sha" =~ ^[0-9a-f]{40}$ ]] || sha=""

echo "== understand-repository.md"
check "repo summary" "repos/$repo" --jq '{default_branch, pushed_at, archived, license: .license.spdx_id}'
check "community profile" "repos/$repo/community/profile" --jq '.files | map_values(. != null)'
check "releases" "repos/$repo/releases?per_page=5" --jq '.[] | [.tag_name, .published_at] | @tsv'
check "default-branch CI runs" "repos/$repo/actions/runs?branch=$default&per_page=10" --jq '.workflow_runs[] | [.name, .conclusion, .created_at] | @tsv'
check "closed PRs" "repos/$repo/pulls?state=closed&per_page=30" --jq '.[] | [.number, .author_association, (.merged_at // "closed"), .created_at] | @tsv'
check "merged PR count" -X GET search/issues -f q="repo:$repo is:pr is:merged merged:>=$since" --jq .total_count
check "unreviewed open PR count" -X GET search/issues -f q="repo:$repo is:pr is:open review:none" --jq .total_count

echo "== discover-issues.md and evaluate-issue.md"
check "open issues without linked PR" -X GET search/issues -f per_page=30 -f q="repo:$repo is:issue is:open -linked:pr updated:>=$since" --jq '.items[] | [.number, .title, .comments, .created_at, .updated_at, ([.labels[].name]|join(","))] | @tsv'
check "cross-repo search" -X GET search/issues -f per_page=5 -f q='is:issue is:open language:go label:"help wanted" -linked:pr archived:false' --jq '.total_count'
check "recently closed issues" -X GET search/issues -f q="repo:$repo is:issue is:closed reason:completed closed:>=$since" --jq .total_count
check "PRs mentioning the issue" -X GET search/issues -f q="repo:$repo is:pr $issue" --jq '.items[] | .html_url'
check "PRs citing #N in body" -X GET search/issues -f q="repo:$repo is:pr \"#$issue\" in:body" --jq '.total_count'
check "issue timeline" "repos/$repo/issues/$issue/timeline?per_page=100" --jq '[.[] | select(.event=="cross-referenced" or .event=="connected") | .source.issue.html_url // .event] | length'

echo "== follow-up.md and handle-review.md"
check "open PRs by author" -X GET search/issues -f q="author:$login type:pr state:open" --jq '.items[] | {html_url,title,updated_at}'
check "PR state" "repos/$repo/pulls/$pr" --jq '{state,merged,draft,mergeable_state,updated_at,head: .head.sha}'
check "reviews" "repos/$repo/pulls/$pr/reviews" --jq 'length'
check "inline comments" "repos/$repo/pulls/$pr/comments" --jq 'length'
check "conversation" "repos/$repo/issues/$pr/comments" --jq 'length'
if [[ -n "$sha" ]]; then
  check "check runs" "repos/$repo/commits/$sha/check-runs" --jq '[.check_runs[] | {name,status,conclusion}] | length'
  check "workflow runs for head" "repos/$repo/actions/runs?head_sha=$sha" --jq '[.workflow_runs[] | {name,status,conclusion}] | length'
else
  echo "FAIL  PR head SHA: couldn't read repos/$repo/pulls/$pr"; failures=$((failures + 1))
fi
check "behind upstream" "repos/$repo/compare/$default...$login:$branch" --jq .behind_by

echo "== prepare-pr.md"
check "recent closed PRs" "repos/$repo/pulls?state=closed&per_page=20" --jq '[.[] | select(.merged_at)] | length'

echo
if [[ $failures -eq 0 ]]; then echo "check-github-api: all calls work"; exit 0; fi
echo "check-github-api: $failures call(s) failed"; exit 1
