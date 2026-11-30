# Follow up on open contributions

Track every open PR and claimed issue until it ends, without pestering maintainers, and close the loop
when it ends: merged, closed, or abandoned on purpose.

**Inputs:** the issue logs in `contributions/*/<N>.md` with an open status, each repository's
CONTEXT.md (response times, CI quirks), the owner's GitHub login (`gh api user --jq .login`).

**Output:** a short status table in chat; each issue log's status line updated with the date checked;
drafted nudges or closing comments for approval; outcome recorded when a PR ends.

**Rules:** POLICIES.md P3 (nudges and comments are public), P4.7 (one nudge after about two weeks of
silence, never more without a reason), P6 (report the real state).

## Steps

1. **Find what's open.** Read the status lines in `contributions/*/[0-9]*.md`. Cross-check GitHub so
   nothing is missed:
   `gh api -X GET search/issues -f q='author:<login> type:pr state:open' --jq '.items[] | {html_url,title,updated_at}'`.
   A PR that's open on GitHub but has no log gets one.
2. **For each PR, collect state** (REST, works without GraphQL):
   - `gh api repos/<owner>/<repo>/pulls/<n> --jq '{state,merged,draft,mergeable_state,updated_at,head: .head.sha}'`
   - reviews and comments as in [`handle-review.md`](handle-review.md) step 1, only those newer than
     the last check recorded in the log
   - CI: `gh api repos/<owner>/<repo>/commits/<sha>/check-runs --jq '.check_runs[] | {name,status,conclusion}'`
     and, for workflows waiting on approval,
     `gh api 'repos/<owner>/<repo>/actions/runs?head_sha=<sha>' --jq '.workflow_runs[] | {name,status,conclusion}'`
     (`action_required` means a maintainer has to approve the run; that's normal for first-time
     contributors and not a reason to comment)
   - behind upstream: `gh api repos/<owner>/<repo>/compare/<default>...<login>:<branch> --jq .behind_by`
3. **Summarise** each in a line: waiting on whom (maintainer review, CI approval, the owner, a fix),
   and the next action with its date.
4. **Act by situation:**

   | Situation | Action |
   |---|---|
   | New review or comments | [`handle-review.md`](handle-review.md) |
   | CI failed | Read the log. Caused by the change: fix via handle-review. Unrelated or flaky: note it; mention it only if the maintainer will be confused by it |
   | Merge conflict or far behind | Update the branch the way the project prefers (CONTEXT.md): by default merge `upstream/<default>` into the branch, which needs no force-push. Rebase only if the project asks for it, then push with `--force-with-lease` to the owner's own fork branch (the same rule as [`handle-review.md`](handle-review.md) step 5). Re-run tests and ask before pushing either way. Don't update the branch just to bump the PR if there's no conflict |
   | Silent for about two weeks, or the project's usual wait in CONTEXT.md if longer | Draft one short nudge, and only if none was sent before. Skip it during announced freezes, releases or holidays |
   | Already nudged, still silent | Nothing, unless the owner asks. Suggest a later date to re-check or a decision to leave it |
   | Maintainer asked a question days ago and nobody answered | That's on us; answer it (approval required) |
   | Merged | Record the outcome; go to [`learn-from-contribution.md`](learn-from-contribution.md) |
   | Closed without merge | Read why. Record the real reason, then [`learn-from-contribution.md`](learn-from-contribution.md). Don't argue or reopen unless the maintainer invited it |
   | No longer worth pursuing (the owner decided, or the issue was fixed elsewhere) | Draft a short closing comment thanking the maintainer for their time and saying why; close the owner's own PR only with approval |

   Claimed issues with no PR yet: if the claim is older than about two weeks and work stalled, tell the
   owner; either finish it or release the claim with a short comment so others can take it.
5. **Draft nudges like a person would:** one or two sentences, specific to the PR, no pressure, no
   apology. For example: "Is there anything you'd like changed here? Happy to rework it if a different
   approach fits better." Show the owner the exact text and target; post only after explicit approval.
6. **Record** for each PR: the status line with the date checked and what's next, any nudge sent (with
   date, so the next check knows), and when it ends, the outcome (merged, closed, abandoned) with the
   date and the reason in the maintainer's own terms. Update the contributions table in CONTEXT.md and
   the response-time notes if this PR changed the picture.

## Quality gate

Every open contribution has a dated status line and a next action; no second nudge was sent without a
reason; every ended contribution has an outcome recorded.

## Stop conditions

None beyond the approvals: this workflow only reads and drafts until the owner approves a specific
public action.
