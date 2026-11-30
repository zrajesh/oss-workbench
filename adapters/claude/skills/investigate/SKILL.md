---
name: investigate
description: Investigate an open source issue before any code is written - read the full discussion, trace the code path, reproduce, find the root cause and owning layer, map the surrounding architecture, and write an implementation plan. Use for requests like "investigate this bug", "explain the architecture around this feature", "help me understand this repository", or "prepare an implementation plan". Local and read-only; no public actions.
---

# Investigate, understand, plan

Follow `AGENTS.md` and `POLICIES.md`. This skill orchestrates these workflows; open and follow them,
don't work from memory:

| Request | Workflow |
|---|---|
| "help me understand this repository" | `workflows/understand-repository.md` |
| "investigate this bug / issue" | `workflows/investigate-issue.md` |
| "explain the architecture around X" | `workflows/understand-architecture.md` |
| "prepare an implementation plan" | `workflows/plan-implementation.md` |

## Inputs

An issue (URL or `owner/repo#N`) or a repository and an area. If the repository isn't set up yet, run
`scripts/setup-repo.sh <owner/repo>` first (local only).

## Gates

The stages run in order: investigation → architecture (scaled to the change) → plan. If the owner asks
for a plan without an investigation, explain that the plan depends on the root cause and do the
investigation first, briefly if the issue is simple. If there's no evaluation yet for an issue, do a
short one with `workflows/evaluate-issue.md` first (at least the competition check and hard stops)
before investing time.

## Output

Reports from `templates/issue-investigation.md`, `templates/architecture-notes.md` and
`templates/implementation-plan.md`, appended to `contributions/<owner>__<repo>/<N>.md`. A short summary
in chat that points to the file.

## Stop conditions and approval

- Stop when a workflow's stop condition hits (already fixed, not reproducible with no evidence, scope
  much bigger than expected, disputed expected behaviour). Say so and recommend what to do.
- Everything here is local. Asking the maintainer a question, or claiming the issue, is a public action
  handled by the `contribute` skill with the owner's approval of the exact text (POLICIES.md P3).
- When the plan is ready and agreed, hand over to the `contribute` skill for implementation.
