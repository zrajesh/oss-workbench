# 2026-11-30: getting started

The first session, run from `~/Desktop/MyDrive` before this workbench existed. This file records what
was decided so later sessions don't redo it.

## Repos compared (backend focus)

| Repo | Backend | Ease | Simple unclaimed backend issue then? |
|---|---|---|---|
| usememos/memos | Go, layered (`server/` → `store/`), SQLite by default | Easiest codebase, fast merges | No. Easy ones get a PR within 1–2 days (#6645 → PR #6646, #6659 → #6661, #6638 → #6639) |
| binwiederhier/ntfy | Go single binary, SQLite/Postgres | Easy | Yes. **Picked #1063.** Fallback: #1602 |
| umami-software/umami | Next.js API routes + Prisma (TS) | Medium | No. #4821 → PR #4822, #4820 → #4823. #4827 (domain regex needs a dot) is a product decision |
| miniflux/v2 | Go standard library, very clean | Strict maintainer, rejects many PRs | Mostly "triage needed" or feed-specific |

Takeaways:
- memos is the best codebase but the most competitive. Watch for new issues and move the same day.
- Before picking an issue, always search open PRs for the issue number. Many "open" issues are
  already taken by AI-assisted drive-by PRs, often from the reporter.

## Fallback issues (unclaimed as of 2026-11-30)
- ntfy #1602: the SMTP sender always sends `EHLO localhost`, so Gmail's relay rejects it. The reporter
  linked a draft fix. A config option defaulting to `localhost` would be the gentler approach.
- ntfy #1981: make the tag and title size limits configurable.

## Process agreed
- Small clear bug: comment to claim it, then start. Don't wait for formal assignment; many
  maintainers, including ntfy's, don't use it.
- Feature or unclear approach: get the maintainer's agreement first.
- If an issue was claimed less than 2 weeks ago, leave it. If it's older than that and stale, ask
  politely before taking over.
- Nudge once after about 2 weeks of silence, never more without a reason.
- Everything public goes under zrajesh, with no AI signatures, in the repo's own style
  (see CLAUDE.md).

## Status
- ntfy #1063: PR #2255 open, see `contributions/binwiederhier__ntfy/1063.md`. Check around
  2026-12-14 and nudge if nothing has happened.

## Later updates
- 2026-11-30: the rules this note calls "CLAUDE.md" now live in [POLICIES.md](../POLICIES.md). The
  repository comparison takeaways are also in
  [patterns/check-open-prs-before-picking.md](patterns/check-open-prs-before-picking.md).
- 2026-11-30: for ntfy the nudge waits about three weeks, not two, because backend PRs there usually
  take 2–3+ weeks (the project's own cadence wins, `workflows/follow-up.md`). PR #2255: check around
  2026-12-14, nudge around 2026-12-21 if still untouched.
