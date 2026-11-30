# binwiederhier/ntfy

<!-- Migrated to templates/repository-context.md on 2026-11-30. Every fact from the earlier version is
     kept; the facts were gathered in the 2026-11-30 session that opened PR #2255. -->

## Freshness

- Last verified: 2026-11-30 (first session, on the owner's laptop). The upstream SHA wasn't recorded
  then. The 2026-11-30 discovery dry run read the code at `f2a23b1` (2026-11-27).
- Last health check: no formal check yet. Maintainer activity and response times below are from the
  2026-11-30 session.
- Last CI state seen on the default branch: unknown. On PR #2255, CI (test, build) was waiting on
  maintainer workflow approval (2026-11-30).
- Unverified assumptions: none recorded.

## General

- Upstream: https://github.com/binwiederhier/ntfy
- Fork: zrajesh/ntfy
- Clone: `repos/binwiederhier/ntfy` (remotes: `upstream`, `fork` = zrajesh/ntfy)
- Default branch: `main`
- Languages: Go (server, CLI, client), TypeScript/JavaScript (web app)
- Purpose: pub-sub notification service; Go server, CLI and client in a single binary.
- Architecture: single binary. SQLite or Postgres. React web app in `web/` (Vite, MUI).
- Entry points and important modules: backend packages `server/`, `cmd/` (CLI flags, config parsing),
  `log/`, `user/`, `message/`.

## Development environment

```
make cli-deps-static-sites                       # VERIFIED 2026-11-30. Creates server/docs + server/site placeholders; needed before go test/vet on a fresh clone
go vet ./cmd/ ./log/                             # VERIFIED 2026-11-30
TMPDIR=/tmp/claude-501/t go test ./cmd/ ./log/   # VERIFIED 2026-11-30. Short TMPDIR, see quirks
```

- Quirks (macOS only, not caused by our changes):
  - `TestCLI_Serve_ListenAdminUnix*` fails with the default macOS `$TMPDIR` because the unix socket
    path exceeds 104 chars. Use a short `TMPDIR`.
  - `TestCLI_Publish_Wait_PID_And_Cmd` fails because it expects `/bin/false` (macOS has
    `/usr/bin/false`).

## Engineering conventions

- Imports are one gofmt-sorted block (std and third-party mixed).
- Tests use `testify/require`.
- Log-level overrides match structured log fields (`log/event.go`, `globalLevelWithOverride`), not the
  message text (learned on #1063).

## Contribution conventions

- CONTRIBUTING / AGENTS.md / CLAUDE.md: no CONTRIBUTING.md. Dev docs are in `docs/develop.md` and
  `docs/internal/development.md`.
- PR template: none.
- Commit style (from maintainers' `git log`):
  - Subject: plain imperative sentence, capitalised, no `fix:`/`feat:` prefix for code. Outside docs
    PRs sometimes use `docs: ...`.
  - Body: optional, one plain paragraph explaining the why, wrapped at ~72–100 chars.
  - Issue refs: not in commit messages. `Fixes #N` goes in the PR description. PRs are squash-merged
    with ` (#PR)` appended.
  - Examples:
    - `Check web push endpoints against the parsed host`
    - `Add experimental-firebase-limit to limit Firebase messages per visitor and topic`
- PR title: same as the commit subject. Description: short plain prose with `Fixes #N`.
- Claiming: the maintainer doesn't use formal assignment; a short comment is enough for a clear bug.
- CLA / DCO sign-off: none.
- AI-use policy: none published. The maintainer uses a review bot that posts as "Phil's Robot".

## Maintainers and review

- Who reviews: Philipp Heckel (`binwiederhier`), essentially the only maintainer.
- Response time: docs and integration PRs are merged in 0–7 days. Backend code PRs often wait 2–3+
  weeks without a review. Nudge once after ~3 weeks of silence, not earlier (changed from ~2 weeks on
  2026-11-30 to match these response times and `workflows/follow-up.md`).
- What they care about: precise and technical. Watch for DB index use, edge cases, and the Postgres
  and SQLite variants both being updated.
- CI only runs on a first-time contributor's PR after the maintainer approves the workflows.

## Open questions and known setup problems

- Fallback issues and their evaluation: [notes/discovery-2026-11-30.md](../../notes/discovery-2026-11-30.md)
  (#1602 worth investigating later, #1981 avoid: PR #1982 exists).

## Contributions

| Issue | PR | Status |
|---|---|---|
| [#1063](https://github.com/binwiederhier/ntfy/issues/1063) log-level-overrides spaces | [#2255](https://github.com/binwiederhier/ntfy/pull/2255) | Open, awaiting review (opened 2026-11-30) |
