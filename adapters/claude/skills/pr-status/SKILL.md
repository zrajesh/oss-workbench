---
name: pr-status
description: Check the owner's open source PRs and claimed issues tracked in contributions/ - reviews, CI, mergeability, maintainer activity - summarise who each one is waiting on, classify review feedback, and draft fixes, replies or a single follow-up nudge for approval. Use when asked about PR status, review comments, "any updates", or "help me respond to review feedback".
---

# Check and follow up on open contributions

Follow `AGENTS.md` and `POLICIES.md`. This skill orchestrates:

- `workflows/follow-up.md` for the status check, nudges and outcomes;
- `workflows/handle-review.md` when there's new review feedback.

Open them and follow them; don't work from memory.

## Inputs

None needed. Optionally a PR URL, `owner/repo#N`, or a repository to narrow the check.

## Process

1. **Find what's open:** status lines in `contributions/*/[0-9]*.md`, cross-checked against GitHub.
   The login is `gh api user --jq .login`. Prefer the REST calls in the workflows; `gh` porcelain
   (`gh pr view`, `gh pr checks`, `gh search prs`) also works where GraphQL is allowed, such as the
   owner's laptop.
2. **Check each PR** as in `workflows/follow-up.md` step 2: state, new reviews and comments since the
   last recorded check, CI (including runs waiting for maintainer approval), behind or conflicting.
3. **Summarise** in chat, one or two lines per PR: waiting on whom, what's needed, and the next date to
   look again. Point to the issue log rather than pasting comments.
4. **New feedback:** classify each comment and recommend a response (`workflows/handle-review.md`).
   Make the code changes locally on the same branch, re-validate, and draft the replies.
5. **Silence:** after about two weeks (or the project's usual wait from CONTEXT.md), draft one short
   nudge, only if the log shows none was sent. Never a second one without the owner asking.
6. **Record:** update each issue log's status line with today's date, what changed and what's next.
7. **Ended PRs:** for any PR now merged or closed, run `workflows/learn-from-contribution.md` before
   reporting it: outcome and reason, the `## Learning` section, CONTEXT.md, and any general lesson in
   `notes/`. Check what the maintainer changed before merging (compare the merge commit with the PR's
   commits). `scripts/validate-workbench.sh` fails while an ended log has no `## Learning`.

## Approval

Reading and drafting need no approval. Every push, reply, nudge, re-request for review or closing
comment is public: show the owner the exact text, the target (repo, PR, thread) and the commands, and
wait for an explicit go-ahead for that one action (POLICIES.md P3). Never merge, never force-push over
anyone else's commits, never resolve or close someone else's threads or issues.

## Stop conditions

The maintainer rejects the approach or asks for a much larger change: tell the owner and recommend
whether to rework, split, or close politely. Don't argue to defend the implementation.
