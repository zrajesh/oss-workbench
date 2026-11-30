# Health: {{OWNER}}/{{REPO}} (<YYYY-MM-DD>)

<!-- Produced by workflows/understand-repository.md (health step). Every row needs its source and
     when it was checked. Write "not visible" or "not checked" rather than guessing. Save as
     contributions/<owner>__<repo>/health-<date>.md only if it's worth keeping; otherwise put the
     verdict and the key evidence in CONTEXT.md's Freshness section. -->

Project type and cadence: <e.g. single-maintainer product, monthly releases / large org, weekly releases>

## Evidence

| Signal | Value | Source | Checked |
|---|---|---|---|
| Archived | | `gh api repos/O/R --jq .archived` | |
| Last push | | `gh api repos/O/R --jq .pushed_at` | |
| Commits to default branch, last 90 days | | `git log --since=90.days --oneline upstream/<branch> \| wc -l` | |
| Latest releases | | `gh api "repos/O/R/releases?per_page=5"` | |
| PRs merged, last 90 days | | `search/issues` `is:pr is:merged merged:>=<date>` | |
| Outside contributors' PRs merged recently | | recent closed PRs, `author_association` | |
| Open PRs / oldest unreviewed | | `search/issues` `is:pr is:open review:none` | |
| Maintainer response to new issues | | sample of recent issues and first maintainer comment | |
| Issue triage (labels, closing stale) | | recent issues | |
| CI on default branch | | `gh api "repos/O/R/actions/runs?branch=<b>&per_page=10"` | |
| CI on fork PRs (needs approval?) | | recent outside PRs' checks | |
| Test infrastructure | | repo files | |
| CONTRIBUTING / CoC / licence / security policy / templates | | `gh api repos/O/R/community/profile` + files | |
| Release policy | | docs, release notes | |
| Branch protection / required checks | | `gh api repos/O/R/branches/<b> --jq .protected` (details often not visible) | |
| AI-use policy | | CONTRIBUTING, AGENTS.md, PR template | |

## Answers

- Actively maintained?
- Are PRs from outside contributors merged?
- Do maintainers respond, and how fast?
- Are issues triaged?
- Does CI work?
- Are contribution instructions clear?
- Is there a realistic path for an outside contributor right now?

## Verdict

<Healthy / Healthy but slow / Uncertain / Not a realistic path now>, confidence <High / Medium / Low>.
<Two or three sentences: why, judged against this project's own cadence. A quiet but stable project
isn't automatically unhealthy.>
