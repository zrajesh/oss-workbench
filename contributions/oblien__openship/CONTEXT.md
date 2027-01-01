# oblien/openship

## Freshness

- Last verified: 2026-12-26 against upstream `c28bfea2e` on `main`
- Last health check: 2026-12-26, verdict Healthy (54 outside PRs closed in the last 100, 50 merged;
  median outside merge 10h per scripts/discover.py)
- Last CI state seen on the default branch: unknown
- Unverified assumptions: full root `bun run test` (only apps/api suite run)

## General

- Upstream: https://github.com/oblien/openship
- Fork: zrajesh/openship
- Clone: `repos/oblien/openship` (remotes: `upstream`, `fork`)
- Default branch: main
- Languages: TypeScript (Bun, Hono API, Next.js dashboard, Electron desktop)
- Purpose: self-hosted deployment platform (projects, services, domains, servers, mail)
- Architecture: `apps/api` is a Hono API; routes go through `secureRouter` + `requirePermission`
  (apps/api/src/lib/route-permission.ts), which authorizes the permission tag and writes the audit
  row after a successful call. Shared logic in `packages/platform`, DB schema/repos in `packages/db`
  (Drizzle).
- Entry points: apps/api/src/app.ts (onError = middleware/error-handler.ts handleApiError),
  middleware/auth.ts (builds RequestContext; ctx.organizationId is membership-checked).

## Development environment

```
bun install --frozen-lockfile                      # VERIFIED 2026-12-26 (Bun 1.5.0; repo pins 1.4.4, lockfile unchanged)
cd apps/api && bun run test <file>                 # VERIFIED 2026-12-26 (vitest 4)
NODE_OPTIONS=--max-old-space-size=8192 bun run lint  # VERIFIED 2026-12-26, tsc --noEmit; default 2 GB heap runs out of memory
cd apps/api && bun run test                        # full suite takes >10 min
bunx prettier --check <files>                      # route-permission.ts already fails on main; only check your own lines
```

- Quirks: `bun install` sets `core.hooksPath=.githooks` (tracked), so the workbench commit-msg guard
  can't be installed; run `scripts/git-hooks/commit-msg` on each message by hand.

## Contribution conventions

- CONTRIBUTING: bug fixes, tests, docs and small improvements go straight to PR. New features,
  behaviour changes, new endpoints, schema changes **must** be agreed in an issue (scope and
  approach) before code; unagreed feature PRs are likely closed. No reformatting of untouched lines.
  A test that fails without the change. `bun run test`, lint and `bun format` green.
- PR template: Summary, Motivation, Related issue, Changes, Verification (real output), Screenshots,
  Checklist (5 boxes).
- Commit style: conventional `type(scope): subject`, lowercase; `(#N)` added on squash merge.
- AI-use policy: allowed; author accountable for every line; no disclosure requirement.

## Issue log

| Issue | PR | Status |
|---|---|---|
| #1347 audit rows for refused token calls | #2240 | merged 2027-01-01 (maintainer added 3 commits) |
