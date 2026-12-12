---
name: discover
description: Find and rank worthwhile open source issues for the owner, or evaluate one specific issue, with a competition check and a 0-100 score. Use for requests like "find good Go backend issues", "find meaningful TypeScript issues in active projects", "find opportunities in repos I follow", or "evaluate this issue". Read-only; never comments or claims.
---

# Discover and evaluate issues

Follow `AGENTS.md` and `POLICIES.md`. This skill orchestrates two workflows; read them, don't
paraphrase them from memory:

- `workflows/discover-issues.md` for "find me issues" requests.
- `workflows/evaluate-issue.md` for "evaluate this issue", and for each candidate discovery keeps.
- `workflows/understand-repository.md` section C when a repository's health is unknown or stale.

## Inputs

Whatever the owner gave: languages, areas, repositories, categories, or one issue. If nothing narrows
it, use the defaults in `workflows/discover-issues.md` and say which defaults you used.

## Process

1. For each repository involved, read `contributions/<owner>__<repo>/CONTEXT.md` if it exists, and
   check its health verdict's date.
2. Run `scripts/discover.py` first (options in `workflows/discover-issues.md`), then the workflow on its
   top picks. Use `gh api` REST calls (they work wherever `gh` is logged in). Run the
   competition check for every candidate before ranking it.
3. Present the ranked table and per-candidate blocks from `workflows/discover-issues.md`, or the
   evaluation from `templates/issue-evaluation.md`. Mark facts verified or assumed.

## Output

The shortlist or evaluation in chat. If the owner wants to keep it, save a discovery as
`notes/discovery-<YYYY-MM-DD>.md`, or an evaluation as the first section of
`contributions/<owner>__<repo>/<N>.md`.

## Stop conditions and approval

- Nothing worth recommending, or a hard stop from the evaluation: say so plainly.
- This skill never comments, claims, forks or opens anything. Claiming an issue belongs to the
  `contribute` skill and needs the owner's approval of the exact comment (POLICIES.md P3).
- To go ahead with a candidate, hand over to the `contribute` skill.
