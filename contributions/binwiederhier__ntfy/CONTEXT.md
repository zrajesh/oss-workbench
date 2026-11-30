# binwiederhier/ntfy

Upstream: https://github.com/binwiederhier/ntfy
Clone: `repos/binwiederhier/ntfy` (remotes: `upstream`, `fork` = zrajesh/ntfy)
Default branch: `main`

## Stack
- Go server, CLI and client (single binary). SQLite or Postgres. React web app in `web/` (Vite, MUI).
- Backend packages: `server/`, `cmd/` (CLI flags, config parsing), `log/`, `user/`, `message/`.

## Build / test / lint (commands that actually worked)
```
make cli-deps-static-sites                       # creates server/docs + server/site placeholders; needed before go test/vet on a fresh clone
go vet ./cmd/ ./log/
TMPDIR=/tmp/claude-501/t go test ./cmd/ ./log/   # short TMPDIR, see quirks
```
Quirks (macOS only, not caused by our changes):
- `TestCLI_Serve_ListenAdminUnix*` fails with the default macOS `$TMPDIR` because the unix socket path exceeds 104 chars. Use a short `TMPDIR`.
- `TestCLI_Publish_Wait_PID_And_Cmd` fails because it expects `/bin/false` (macOS has `/usr/bin/false`).
- Imports are one gofmt-sorted block (std and third-party mixed). Tests use `testify/require`.

## Commit style (from maintainers' `git log`)
- Subject: plain imperative sentence, capitalised, no `fix:`/`feat:` prefix for code. Outside docs PRs sometimes use `docs: ...`.
- Body: optional, one plain paragraph explaining the why, wrapped at ~72–100 chars.
- Issue refs: not in commit messages. `Fixes #N` goes in the PR description. PRs are squash-merged with ` (#PR)` appended.
- Examples:
  - `Check web push endpoints against the parsed host`
  - `Add experimental-firebase-limit to limit Firebase messages per visitor and topic`

## PR conventions
- Template: none.
- Title: same as the commit subject.
- Description: short plain prose with `Fixes #N`.

## Rules and policies
- CONTRIBUTING: no CONTRIBUTING.md. Dev docs are in `docs/develop.md` and `docs/internal/development.md`.
- AI-use policy: none published. The maintainer uses a review bot that posts as "Phil's Robot".
- CLA / DCO sign-off: none.

## Maintainers
- Who reviews: Philipp Heckel (`binwiederhier`), essentially the only maintainer.
- Response time: docs and integration PRs are merged in 0–7 days. Backend code PRs often wait 2–3+ weeks without a review. Nudge once after ~2 weeks.
- What they care about: precise and technical. Watch for DB index use, edge cases, and the Postgres and SQLite variants both being updated.
- CI only runs on a first-time contributor's PR after the maintainer approves the workflows.

## Contributions
| Issue | PR | Status |
|---|---|---|
| [#1063](https://github.com/binwiederhier/ntfy/issues/1063) log-level-overrides spaces | [#2255](https://github.com/binwiederhier/ntfy/pull/2255) | Open, awaiting review (opened 2026-11-30) |
