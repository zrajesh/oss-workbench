# Easy issues in popular repositories are often already taken

From the repository comparison in [2026-11-30-getting-started.md](../2026-11-30-getting-started.md).

**Observed (2026-11-30):** in memos and umami, simple backend issues got a PR within one or two days of
being opened (memos #6645 → PR #6646, #6659 → #6661, #6638 → #6639; umami #4821 → PR #4822, #4820 →
#4823). Many issues that still showed as open were already being handled by quick drive-by PRs, often
AI-assisted and often from the reporter.

**What it means:**

- "Open and unassigned" says nothing about availability. Search open PRs for the issue number and key
  terms before evaluating further (the competition check in
  [evaluate-issue.md](../../workflows/evaluate-issue.md), step 2).
- In fast-moving repositories, easy issues only make sense if you can act the same day. Otherwise look
  for issues with a real investigation cost (unclear root cause, platform-specific behaviour), where
  drive-by PRs are rare and a careful fix stands out.
- A slower, single-maintainer project (ntfy) had unclaimed backend issues but reviews backend PRs
  slowly; plan for a two-to-three-week wait rather than nudging early.

**Also read the issue body (2026-12-12).** Two picks were dropped after scanning only comments: k9s
#4463 said "I'd like to send the PR myself" in the description, and Beszel #2941 had ticked "Would you
like to implement this? Yes" plus a form rule against PRs while `needs-review` is set. Scan the body
and the issue form answers, not just the comments.
