---
name: contribute
description: Carry an open source contribution through the whole lifecycle - evaluate the issue, set up and learn the repo, investigate, plan, claim, implement, validate, review, prepare the PR and publish it under the owner's name, with explicit approval before every public action. Use when the owner gives a repo and/or issue to work on ("contribute to owner/repo#N", "work on this issue", "implement the approved solution", "prepare a PR"), or asks to pick up where a contribution left off.
---

# Contribute to an open source repository

Follow `AGENTS.md` and `POLICIES.md`. The lifecycle, gates and routing are in
`CONTRIBUTING_WORKFLOW.md`. This skill walks through the workflows in order; open each workflow file
and follow it, don't work from memory.

## Inputs

A repository (`owner/repo` or URL) and an issue (number or URL). With only a repository, run
`workflows/discover-issues.md` scoped to it and let the owner pick. With "continue" or no issue, read
the newest open issue logs in `contributions/` and resume at the stage their status line names.

## First: where are we?

1. Read `contributions/<owner>__<repo>/CONTEXT.md` and `<N>.md` if they exist, and the newest
   `notes/`. Refresh stale context (`workflows/understand-repository.md`, section B).
2. Find the furthest stage with its evidence recorded in the issue log, and continue from the next one.
   Don't redo finished stages unless something upstream changed.
3. If the owner's request starts later than the evidence allows (for example "prepare a PR" with no
   review verdict), say which stage is missing and offer to do it now (`CONTRIBUTING_WORKFLOW.md`,
   "When a request skips a stage").

## The stages

| Stage | Workflow | Approval needed |
|---|---|---|
| Evaluate | `workflows/evaluate-issue.md` | No |
| Set up and assess the repo | `scripts/setup-repo.sh <owner/repo>` (try `--dry-run` first on a machine with existing clones), then `workflows/understand-repository.md` | No |
| Investigate, architecture, plan | `workflows/investigate-issue.md`, `workflows/understand-architecture.md`, `workflows/plan-implementation.md` (or the `investigate` skill) | Owner picks between materially different approaches; maintainer agreement where `plan-implementation.md` ("When the owner or maintainer must agree first") requires it |
| Claim | `CONTRIBUTING_WORKFLOW.md`, "Claiming an issue" | **Yes**: exact comment and issue |
| Implement | `workflows/implement-change.md` | No (local commits) |
| Validate and review | `workflows/validate-change.md`, `workflows/review-change.md` (or the `review` skill). Frontend changes also need the `## UI verification` record from a run in a browser, emulator or simulator (POLICIES.md P11) | No |
| Prepare and publish the PR | `workflows/prepare-pr.md` | **Yes**: fork, push and PR creation, with the exact title and body |
| Afterwards | `workflows/follow-up.md`, `workflows/handle-review.md` (or the `pr-status` skill) | **Yes** for every push, reply or nudge |

Start the issue log `contributions/<owner>__<repo>/<N>.md` from `templates/contribution-log.md`, write
each stage's report into it as you go using the template the workflow names, and keep the status line
at the top current. When the contribution ends, follow `workflows/learn-from-contribution.md`. Commit the workbench (never `repos/`) with
a plain message like `ntfy: open PR for #1063` when a stage ends.

## Claude Code notes

- **Identity:** before the first commit in a clone, check `git config user.name` and
  `git config user.email` and stop if either isn't the owner's (POLICIES.md P2). The GitHub login is
  `gh api user --jq .login`; don't assume it.
- **Guards:** the PreToolUse hook scans `git` and `gh` commands and their body files; the commit-msg
  hook scans commits in each clone (`scripts/install-hooks.sh status <clone>`). If one blocks, fix the
  text. Never use `--no-verify` or route the text around the guard.
- **Required AI disclosure** in the target repo: stop and tell the owner the exact requirement and
  where it's written (POLICIES.md P1).
- **`gh` porcelain** (`gh pr`, `gh issue`, `gh search`) needs GraphQL. Where it's refused, use the
  `gh api` REST calls given in the workflows, for example
  `gh api repos/<owner>/<repo>/issues/<n>/comments -F body=@<file>` to comment and
  `gh api -X POST repos/<owner>/<repo>/forks` to fork.
- **Second opinions:** for an independent review, start a subagent with only the issue, the diff and
  the tests, not your conclusions.

## Stop conditions

Any workflow's stop condition, plus: the issue was claimed or fixed by someone else since evaluation;
a required disclosure, CLA or approach decision only the owner can make; scope much larger than the
evaluation assumed. Stop, record why in the issue log, and tell the owner. "Don't contribute" is a valid
result.
