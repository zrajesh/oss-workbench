# miniflux/v2

- Verified 2026-12-12 against upstream 661b5f21.
- Go + PostgreSQL feed reader. Maintainer: fguillot. "Minimalist and opinionated": features are
  intentionally limited, so agree on new features in the issue first.
- Commands: `make test`, `make lint` (vet, gofmt, golangci-lint), `make integration-test` (needs psql
  and a postgres/postgres user; uses a miniflux_test database). Dev: Postgres in Docker, `make run`,
  login admin / test123 on http://127.0.0.1:8080.
- Commits and PR titles: Conventional Commits, e.g. `feat(api): add share entry endpoint`.
- PR template: checklist (tested, no breaking changes, no regressions, Conventional Commits, read the
  guidelines). One change per PR, tests for new features.
- AI policy (CONTRIBUTING.md, "AI-Generated Pull Requests"): allowed; the author is responsible, keeps the
  PR small, writes the description themselves and keeps it short. No disclosure required.
- Outsider API features merge regularly (#4629, #4586, #4556 in Oct-Nov 2026).
