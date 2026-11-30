---
name: review
description: Validate a local change with real command output and review the diff like a maintainer who didn't write it, ending in a READY / READY WITH NON-BLOCKING NOTES / NEEDS CHANGES verdict. Use for requests like "validate my changes", "run the checks", "review my diff like a maintainer", or before preparing any PR. Local only; never pushes or posts.
---

# Validate and review a change

Follow `AGENTS.md` and `POLICIES.md`. This skill orchestrates:

- `workflows/validate-change.md`, which produces `templates/validation-report.md`
- `workflows/review-change.md`, which produces `templates/review-report.md`

## Inputs

A clone under `repos/<owner>/<repo>` on a feature branch, or a diff the owner points at. The issue log
and plan in `contributions/<owner>__<repo>/<N>.md` if they exist.

## Process

1. Validate first: baseline, regression test both ways, targeted then broader checks, diff review.
   Use the exact status vocabulary in the workflow and quote real output.
2. Then review the diff against the dimensions in the workflow. For an independent second opinion,
   start a subagent and give it only the issue, the diff and the test files, not your conclusions;
   record that it read them.
3. Fix blocking and important findings, re-validate, review again.

## Output

The validation report and review report appended to the issue log; a short summary in chat with the
verdict and anything NOT RUN or BLOCKED.

## Stop conditions and approval

- NEEDS CHANGES that can't be fixed within the plan, or validation that can't be completed: say what's
  left and the risk. Never round a result up.
- Nothing here is public. Once the verdict is READY (or READY WITH NON-BLOCKING NOTES), hand over to
  the `contribute` skill for PR preparation, which needs the owner's approval before any push.
