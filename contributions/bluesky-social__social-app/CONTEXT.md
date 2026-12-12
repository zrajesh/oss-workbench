# bluesky-social/social-app

## Freshness

- Last verified: 2026-12-06 against upstream `2d7958871` on `main`
- Health: very active. Most fast merges are staff (ds-boyce, foysalit); about 8 genuine outsiders were
  merged Sep–Dec 2026, small web fixes in about 2 days (#12548 took 45h).

## Rules and conventions

- README: contributions accepted but "we may not respond"; open an issue and allow discussion first.
- No written AI rule. AGENTS.md is a guide for agents: React Compiler (no useMemo/useCallback), Lingui
  `l` macro, single-line `//` or `/* */` for multi-line comments, no Unicode in comments, never run
  `intl:extract`.
- Commits: plain capitalised sentences, no prefix. No PR template; outsiders write short paragraphs.
- Commands: `pnpm typecheck:web`, `pnpm lint`, `pnpm prettier`. With `--ignore-scripts` and Node 26
  there are hundreds of existing type and lint errors, so compare against upstream. pnpm 12 rewrites
  pnpm-lock.yaml on every run; restore it before committing.

## Review history

- #12614 (2026-12-07): closed without comment after a near-identical later PR (#12615) was merged the
  same day. Outsider CI waits for approval; staff pick whichever PR they see first.

## Contributions

| Issue | PR | Status |
|---|---|---|
| [#12612](https://github.com/bluesky-social/social-app/issues/12612) "Image saved" toast on web | [#12614](https://github.com/bluesky-social/social-app/pull/12614) | Closed 2026-12-07 (duplicate #12615 merged instead) |
