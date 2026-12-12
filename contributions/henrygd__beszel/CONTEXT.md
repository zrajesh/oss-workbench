# henrygd/beszel

## Freshness

- Last verified: 2026-12-05 against upstream `4c8b62b4` on `main`
- Last health check: 2026-12-05, Healthy. Outside feature PRs merged within 1-9 days (#2808, #2859,
  #2779). Maintainer: `henrygd`; collaborator `svenvg93` triages issues.

## General

- Upstream: https://github.com/henrygd/beszel
- Fork: zrajesh/beszel
- Clone: `repos/henrygd/beszel` (remotes `upstream`, `fork`; partial clone)
- Languages: Go (agent, hub on PocketBase), TypeScript/React (site)

## Development environment

```
docker run --rm -v "$PWD":/src -v beszel-gomod:/go/pkg/mod -w /src golang:1.27 go test -tags='testing no_ui' ./agent/btrfs/ ./agent/   # VERIFIED 2026-12-05
```

- Agent tests for Linux code are `//go:build testing && linux`, so on macOS run them in Docker.
- Pre-existing: `TestDirectoryIsWritable/non-writable_directory` fails when run as root (Docker);
  `GOOS=windows go build ./agent/...` needs the LHM .NET artefact.
- `make lint` runs golangci-lint with defaults (no config file); the tree has ~60 existing findings.

## Conventions

- Conventional Commits with a scope: `feat(agent): ...`, `fix(site): ...`. Squash-merged with ` (#PR)`.
- PR template: Description / Documentation / Changelog (Added, Changed, Fixed, Removed) / Screenshots;
  remove unused sections. Docs live in henrygd/beszel-docs.
- Code is heavily commented (why, not what); tests use testify with temp-dir fixtures and
  package-level var overrides (`sysfsPath`, `btrfsFilesystems`), sequential assertions, few tables.
- AI-use policy: none (checked CONTRIBUTING, PR template, AGENTS.md on 2026-12-05).

## Review history

- #2986 (2026-12-09): merged unchanged by henrygd 4 days after opening; questions left in the claim
  comment went unanswered and the safe defaults stood.

## Notes for next time

- Hub tests need `internal/site/dist/index.html` (the Makefile creates it) and tags `testing no_ui`.
- Real end-to-end: build `./internal/cmd/hub` (`-tags no_ui`) and `./internal/cmd/agent`; give each test agent
  its own data dir with a `fingerprint` file to act as a separate machine. macOS has no `timeout`.
- Feature requests with `needs-review` must not get PRs (issue form rule).

## Contributions

| Issue | PR | Status |
|---|---|---|
| [#2756](https://github.com/henrygd/beszel/issues/2756) Btrfs scrub status in Storage Pools | [#2986](https://github.com/henrygd/beszel/pull/2986) | Merged 2026-12-09 |
| [#2101](https://github.com/henrygd/beszel/issues/2101) Pre-seed universal token from env | [#3033](https://github.com/henrygd/beszel/pull/3033) | Open, awaiting review (2026-12-12) |
