# Evaluate an issue

Decide whether one issue is worth the owner's time, with evidence, before any investigation or claim.

**Purpose:** a scored, honest recommendation, including "avoid".

**Inputs:** an issue URL or `owner/repo#N`. The repository's CONTEXT.md if it exists.

**Output:** a filled-in [`templates/issue-evaluation.md`](../templates/issue-evaluation.md), kept in
`contributions/<owner>__<repo>/<N>.md` (as the first section of the issue log) when the owner wants to
pursue it, or reported in chat otherwise.

**Rules:** POLICIES.md P0, P4 (competition and claims), P6 (verified vs assumed). Read-only; no
approval needed. Never comment or claim at this stage.

## Steps

1. **Read the whole issue** and every comment, oldest first. Follow links to related issues, PRs,
   discussions and docs. Note who the maintainers are (`author_association` `OWNER`/`MEMBER`/
   `COLLABORATOR`) and what they said.
2. **Competition check.** Never call an issue unclaimed without this evidence:
   - PRs mentioning it: `gh api -X GET search/issues -f q='repo:O/R is:pr <N>'` and
     `-f q='repo:O/R is:pr "#<N>" in:body'`; open and recently closed.
   - Linked PRs and branches: the issue's timeline,
     `gh api "repos/O/R/issues/<N>/timeline?per_page=100" --jq '.[] | select(.event=="cross-referenced" or .event=="connected") | .source.issue.html_url // .event'`.
   - Claims in comments ("I'll take this", "working on it") and their dates; assignees.
   - Claims in the issue text itself: reporters often write "I'd like to send the PR myself" or tick
     "Would you like to implement this? Yes" in the form. That's a claim dated at the issue's creation.
   - Project rules in the issue form, e.g. "nobody should open a pull request while the `needs-review`
     label is applied" (Beszel). Check the labels against them.
   - Read any competing PR's diff and review comments. Why did it stall? Was the approach rejected?
   - Respect the project's assignment rules. Unassigned doesn't mean available.
3. **Is it still real?** Check whether a merged PR or a later commit already fixed it
   (search closed PRs and recent commits on GitHub; if a clone already exists,
   `git log --oneline -S '<symbol>' upstream/<default>`), and whether maintainers
   rejected the direction. A feature request with no maintainer buy-in is not ready.
4. **Repository health:** use CONTEXT.md's verdict if it's recent; otherwise do the quick check in
   [`understand-repository.md`](understand-repository.md) section B step 5 (section C when it's a new
   repository you might invest in).
5. **Score** with the rubric below. Write one line of evidence per dimension.
6. **Hard stops** (override the score): already fixed; open PR in active review; claimed within about
   two weeks; maintainer rejected the approach; project AI policy forbids AI-assisted work; repository
   archived or "Not a realistic path now"; the owner already has an open contribution in this
   repository that isn't merged or closed (POLICIES.md P4.4: defer it until that one ends, unless the
   owner decides otherwise).
7. **Recommend** and state confidence. Don't hide negative findings.

## Rubric (0–100, a decision aid, not precision)

| Dimension | Max | High | Middle | Low |
|---|---:|---|---|---|
| Engineering value | 20 | 16–20: correctness, security, data-integrity or reliability bug, or a feature maintainers asked for, affecting real users | 8–15: real bug off the main path, meaningful perf/DX, tests for a critical untested path, docs that fix real confusion | 0–7: cosmetic, typo, trivial bump, churn |
| Clarity and reproducibility | 15 | 12–15: reproduced, or exact steps and agreed expected behaviour | 6–11: clear report, reproduction plausible but not done | 0–5: vague, several readings, expected behaviour disputed |
| Maintainer/project activity | 15 | 12–15: maintainer engaged on this issue or area; outside PRs merged recently for this project's cadence | 6–11: active project, no maintainer word on this issue; reviews take weeks | 0–5: outside PRs sit for months; no maintainer activity |
| Feasibility and scope | 15 | 12–15: owning code findable, fits one reviewable PR, can build and test locally | 6–11: some unknowns, moderate size, partial local testing | 0–5: cross-cutting, needs a redesign or infrastructure you can't run |
| Technical fit | 15 | 12–15: a language and layer the owner works in (Go, TypeScript/Node, SQL, APIs, backend services) | 6–11: familiar stack, new domain, or new language in a readable codebase | 0–5: deep specialist area with no foothold |
| Opportunity and competition | 10 | 9–10: no claims, no PRs, no linked branches | 4–8: stale claim with no PR (ask first), or interest without a claim | 0–3: recent claim, assigned to someone, or a competing PR exists |
| Learning and long-term value | 10 | 8–10: builds real understanding of a project worth contributing to repeatedly | 4–7: some transferable learning | 0–3: one-off, little to learn |

Don't score high just because an issue is easy. A clearly reproduced bug with active maintainers is
strong even if it's hard; a trivial issue with silent maintainers is weak.

## Recommendation

Apply the first row that matches, top to bottom:

| # | Recommendation | When |
|---|---|---|
| 1 | Avoid for now | Any hard stop, or a score under 50 |
| 2 | Possible stretch contribution | Engineering value and technical fit both in their top band, feasibility 0–5; the owner chooses |
| 3 | Worth investigating | 80+ with Low confidence (verify first), or 65–79 with Medium or High confidence |
| 4 | Strongly recommended | 80+ with Medium or High confidence |
| 5 | Low priority | 65–79 with Low confidence, or 50–64. Say if there's a specific reason to pick it anyway (a repository the owner wants to learn, a maintainer who asked); the owner decides |

**Confidence:** High (issue, competition and health all verified), Medium (one of them partly
inferred), Low (key facts unverified). Say what the uncertainty is.

## Quality gate

The evaluation shows the competition evidence (queries run and what they found), the score with one
evidence line per dimension, confidence, recommendation, and which facts were verified.

## Stop conditions

Any hard stop, or not enough evidence to recommend: say "I recommend not proceeding because the
evidence is insufficient" and list what's missing.
