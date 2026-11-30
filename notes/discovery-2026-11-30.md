# 2026-11-30: discovery dry run (ntfy fallbacks)

A read-only test of `workflows/discover-issues.md` and `workflows/evaluate-issue.md`, run from the
cloud build sandbox. It re-checked the two fallback issues listed in
[2026-11-30-getting-started.md](2026-11-30-getting-started.md). Nothing was posted anywhere.

**Tooling limits in that sandbox:** `search/issues` worked; per-repository API calls
(`repos/O/R/...`, issue comments, timelines) were refused, so issue and PR comments were read from
the public web pages through a summarising fetch, which is secondary evidence. Code was checked in an
anonymous shallow clone of ntfy at `f2a23b1` (2026-11-27). On the owner's laptop the workflow's normal
`gh api` calls cover all of this directly.

| # | Issue | Score | Recommendation | Confidence |
|---|---|---:|---|---|
| 1 | [ntfy#1602](https://github.com/binwiederhier/ntfy/issues/1602) SMTP sender always sends `EHLO localhost` | 71 | Worth investigating, later | Medium |
| 2 | [ntfy#1981](https://github.com/binwiederhier/ntfy/issues/1981) make tag and title size limits configurable | n/a | Avoid for now (hard stop) | High |

Repository signals (search API, 2026-11-30): 153 PRs merged since 2026-09-01; 41 of them not by the
maintainer or dependabot, mostly docs and integration listings. CONTEXT.md already notes backend PRs
often wait 2–3+ weeks. The owner's PR #2255 is still open, and POLICIES.md P4 says one issue at a
time per repo.

## 1. ntfy#1602: SMTP `EHLO localhost`

- Opened 2026-02-10 by a user; labels `🪲 bug`, `server` (the maintainer added `server` on 2026-06-08,
  no maintainer comment). Unassigned. (verified, search API and issue page)
- **Problem:** relays such as smtp-relay.gmail.com reject clients that greet with `EHLO localhost`.
  **Cause (verified in code):** `mail/sender.go:131` calls `smtp.SendMail`, and Go's `net/smtp`
  client introduces itself with `localName: "localhost"` (`net/smtp/smtp.go:71`, Go 1.24.7).
  `SendMail` can't change it; the fix means `smtp.Dial` plus `Client.Hello` and the rest of the
  sequence. **Not reproduced** against a real relay.
- **Discussion:** the reporter linked a draft branch using `os.Hostname()` and suggested a setting
  that defaults to `localhost`. On 2026-09-08 another user (thejdubb02) proposed the same design
  (`smtp-sender-hello`, default `localhost`), offered to send a PR, and asked the maintainer which
  option he prefers. No answer. Another commenter asked for configurable EHLO *responses* (a
  different feature, for the SMTP receiver).
- **Competition:** no PR mentions #1602 (the only search hit is an unrelated dependabot PR). There's
  no formal claim, but there's a standing offer from 12 weeks ago. Per POLICIES.md P4, ask in the
  thread whether they're still on it before taking it.

| Dimension | Score | Evidence |
|---|---:|---|
| Engineering value | 13/20 | Real delivery failure for Gmail-relay users; small config surface |
| Clarity and reproducibility | 11/15 | Root cause confirmed in code; not reproduced |
| Maintainer/project activity | 9/15 | Labelled by the maintainer, no comment; backend reviews slow |
| Feasibility and scope | 13/15 | One sender function plus one flag; testable with a fake SMTP server (unverified whether ntfy has one) |
| Technical fit | 14/15 | Go backend, config flags; the owner already knows `cmd/` from #1063 |
| Opportunity and competition | 5/10 | Unclaimed but a recent offer to send a PR; ask first |
| Learning and long-term value | 6/10 | SMTP client details; deepens ntfy knowledge |
| **Total** | **71** | |

**Recommendation:** worth investigating once #2255 is resolved. Next action at that point: ask in the
thread whether thejdubb02 still plans a PR and whether the maintainer is fine with an
`smtp-sender-hello`-style option defaulting to `localhost`.

## 2. ntfy#1981: configurable tag and title size limits

- **Hard stop (verified on the PR page):** PR [#1982](https://github.com/binwiederhier/ntfy/pull/1982)
  implemented exactly this (opened 2026-10-03). The maintainer closed it unmerged on 2026-10-09 with
  "I am not interested in merging this at this time."
- The getting-started note listed #1981 as unclaimed. That missed the closed PR, so the competition
  check has to include closed PRs and their closing reasons, as `workflows/evaluate-issue.md` now says.

**Recommendation:** avoid for now. Revisit only if the maintainer says otherwise on the issue.

## What the dry run showed about the workflows

- Searching for closed PRs, not just open ones, changed one recommendation. Keep that step.
- Label names vary (`🪲 bug` here), so filtering on `label:bug` would have missed #1602.
- Broad cross-repo searches return automated tracker issues (bot-generated `[scanner]` issues); the
  first filter in `discover-issues.md` needs to drop them.
