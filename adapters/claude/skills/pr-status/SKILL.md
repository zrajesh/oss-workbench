---
name: pr-status
description: Check the status of Rajesh's open source PRs tracked in contributions/, summarise reviews, CI and maintainer activity, and draft follow-up replies or fixes. Use when asked about PR status, review comments, or "any updates".
---

# Check open contribution PRs

1. List open PRs: `gh search prs --author zrajesh --state open --json url,title,repository,updatedAt`.
   Cross-check against the `contributions/*/*.md` files.
2. For each PR, check:
   - review comments: `gh pr view <n> -R <repo> --comments`, plus the reviews
   - CI: `gh pr checks <n> -R <repo>`. For first-time contributors, CI may be waiting for the
     maintainer to approve it.
   - mergeable state, and whether the branch is behind upstream
3. Summarise each PR in a line or two: waiting on whom, and what's needed.
4. If there's feedback, make the change in `repos/<owner>/<repo>` on the same branch, test, and
   commit in the repo's style. Draft a short reply to the reviewer. Show me both before pushing or
   posting.
5. If a PR has had no response for more than ~2 weeks, draft one polite, short nudge for me to
   approve. Never send more than one nudge without me asking.
6. Update each `<issue>.md` status line. When a PR is merged or closed, note the outcome and any
   lesson in CONTEXT.md.
