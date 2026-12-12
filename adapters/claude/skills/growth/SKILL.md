---
name: growth
description: Plan the owner's backend growth through contributions - suggest the next feature to work on for their roadmap level and skill gaps, write the lesson for a finished change, and update progress. Use for "what's my next issue", "what should I work on to improve", "where am I on the roadmap", "explain what you changed", or after any contribution is opened or merged.
---

# Backend growth loop

Follow `POLICIES.md` P12 and `growth/README.md`.

## Next issue

1. Read `growth/PROGRESS.md` (current level, skill gaps) and `growth/ROADMAP.md` (what the level trains).
2. Run `scripts/discover.py --backend --skill <tag> [--skill <tag>]` for the gap skills (features only
   unless the owner asks for bugs). Reuse the cache; add `--require-approval` when the list is long.
3. Vet the top hits like `workflows/evaluate-issue.md` (body and form claims, size, linked PRs).
4. Present 2-3 candidates: what it is, the skills it trains, size, repo merge speed, maintainer signal,
   and why it fits now. The owner picks; then hand over to the `contribute` skill.

## Lesson

Before the PR is opened (and the PR gate runs), write `growth/lessons/<repo>-<issue>.md` from
`templates/lesson.md`, link it in the issue log and PROGRESS.md, and show it to the owner with the PR text.
Mark anything not tested as untested.

## Progress

Update `growth/PROGRESS.md` at pick, PR and merge: the contributions table, skill coverage, and the
current level against ROADMAP.md's criteria. Push the workbench after each update.
