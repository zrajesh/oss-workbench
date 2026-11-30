# Contribution workflow

How a contribution moves from an idea to a merged PR and a recorded lesson. Each stage has one workflow
file with its steps, gates and stop conditions; this page is the map. The rules every stage follows are
in [POLICIES.md](POLICIES.md), and agent behaviour is in [AGENTS.md](AGENTS.md).

## The lifecycle

| # | Stage | Workflow | Output (where it lives) | Gate to move on |
|---|---|---|---|---|
| 1 | Discover | [discover-issues.md](workflows/discover-issues.md) | Ranked shortlist (chat, or `notes/discovery-<date>.md`) | Real issues with sources |
| 2 | Evaluate | [evaluate-issue.md](workflows/evaluate-issue.md) | Scored evaluation, first section of `contributions/<owner>__<repo>/<N>.md` | Score, competition check, a recommendation above "Avoid for now" (a stretch or low-priority pick only if the owner chooses it) |
| 3 | Assess the repository | [understand-repository.md](workflows/understand-repository.md) | `contributions/<owner>__<repo>/CONTEXT.md` with freshness metadata, health verdict | Healthy enough for an outside contribution; context fresh |
| 4 | Investigate | [investigate-issue.md](workflows/investigate-issue.md) | Investigation report in the issue log | Reproduction or a documented limitation; root cause with evidence; ownership statement |
| 5 | Understand the architecture | [understand-architecture.md](workflows/understand-architecture.md) | Architecture notes in the issue log | Execution path and owning layer identified |
| 6 | Plan | [plan-implementation.md](workflows/plan-implementation.md) | Implementation plan in the issue log | Focused plan; owner or maintainer agreement where the workflow requires it |
| – | Claim | below | Claim comment on the issue | Owner approved the exact comment |
| 7 | Implement | [implement-change.md](workflows/implement-change.md) | Commits on a feature branch in `repos/<owner>/<repo>` | Minimal diff; regression test fails without the fix |
| 8 | Validate | [validate-change.md](workflows/validate-change.md) | Validation report in the issue log | Every check has a status and real output |
| 9 | Independent review | [review-change.md](workflows/review-change.md) | Review report in the issue log | Verdict READY or READY WITH NON-BLOCKING NOTES |
| 10 | Prepare the PR | [prepare-pr.md](workflows/prepare-pr.md) | PR draft in the issue log | Project-compliant title and description |
| 11 | Publish | [prepare-pr.md](workflows/prepare-pr.md) steps 9–12 | Pushed branch, open PR, links in the issue log | Owner's explicit approval of that exact action |
| 12 | Maintainer review | [handle-review.md](workflows/handle-review.md) | Feedback table, fixes, approved replies | Every comment answered or decided |
| 13 | Follow-up | [follow-up.md](workflows/follow-up.md) | Dated status line in each issue log | Next action and date known |
| 14 | Learn | [learn-from-contribution.md](workflows/learn-from-contribution.md) | Outcome and Learning sections of the issue log; CONTEXT.md; `notes/` | Contribution record complete |

Scale each stage to the change. A typo fix needs no architecture notes, and stages 4–6 can be a few
lines in the issue log for a small, obvious bug. Scaling down is fine; skipping silently isn't. If a
stage is skipped, the issue log says so and why, and the owner accepted it.

Any stage can end with "don't contribute". That's a result, not a failure: record why in the issue log
or the discovery note so the same issue isn't evaluated twice.

## Claiming an issue

Claim after the investigation and plan, when you know the fix is real and within reach, and before
writing the code (POLICIES.md P4.3).

1. Re-run the competition check from [evaluate-issue.md](workflows/evaluate-issue.md) step 2. Things
   change between evaluation and claim.
2. Follow the project's own rules: some assign through a bot command or a label, some don't want claim
   comments at all (CONTEXT.md says which).
3. Draft one or two sentences: that you'd like to work on it, and the planned approach in a line if it
   helps the maintainer agree or redirect. Mention a finding that changes the picture (for example "the
   override matches structured fields, not the message, so the second example needs a different fix").
4. Features and anything with more than one reasonable approach: ask for the maintainer's agreement on
   the approach and wait for it. A clear small bug can go ahead after the comment.
5. Show the owner the exact text and target and post only after an explicit go-ahead. Record the
   comment link and date in the issue log.

## Which workflow for which request

| The owner says something like | Start at | Notes |
|---|---|---|
| "find good Go backend issues", "find meaningful TypeScript issues in active projects", "find opportunities in repos I follow" | Discover | `discover` skill |
| "evaluate this issue" | Evaluate | Also runs a quick repository health check |
| "help me understand this repository" | Assess the repository | |
| "investigate this bug" | Investigate | Needs an evaluation; if there isn't one, do a short one first |
| "explain the architecture around this feature" | Understand the architecture | Can run on its own when no issue is involved |
| "prepare an implementation plan" | Plan | Needs an investigation with a root cause |
| "implement the approved solution" | Implement | Needs a plan and a recorded claim; where the plan needs the maintainer's agreement, the owner's approval doesn't replace it |
| "validate my changes", "run the checks" | Validate | `review` skill |
| "review my diff like a maintainer" | Independent review | `review` skill; validates first if there's no report |
| "prepare a PR" | Prepare the PR | Needs a READY review verdict |
| "check the status of my open PRs", "any updates?" | Follow-up | `pr-status` skill |
| "help me respond to review feedback" | Maintainer review | `pr-status` skill |
| "summarise what I learned from my last contribution" | Learn | Reads the newest ended issue log |
| "contribute to `<repo>` issue N" | Evaluate, then onward | `contribute` skill, stage by stage with the approvals |

## When a request skips a stage

Say which earlier stage is missing and why it matters, then offer the shortest way through it. For
example: "There's no root cause yet, so a plan would be a guess. I'll trace the code path first, which
should take a few minutes, then write the plan." Go ahead without the earlier stage only when the owner
explicitly accepts the gap, and record that in the issue log.

Going backwards is normal. Validation can show the plan was wrong, review can show the layer was wrong,
and a maintainer can redirect the approach. Go back to the stage that owns the problem instead of
patching forward.

## Where things are recorded

- `contributions/<owner>__<repo>/CONTEXT.md`: durable facts about the repository (commands that worked,
  conventions, maintainers), with the date and upstream commit they were verified against.
- `contributions/<owner>__<repo>/<N>.md`: one log per issue, from
  [templates/contribution-log.md](templates/contribution-log.md). Evaluation, investigation, plan,
  validation and review reports, the PR draft, approvals, maintainer feedback, the outcome and the
  learning, in that order.
- `notes/`: dated session write-ups, discovery results and lessons that aren't tied to one repository
  ([notes/README.md](notes/README.md)).
- `templates/`: the report formats each workflow fills in.
