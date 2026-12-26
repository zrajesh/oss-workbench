# juicedata/juicefs

<!-- Repository context. Created by scripts/setup-repo.sh, maintained with
     workflows/understand-repository.md. Keep it short and scannable; detailed history belongs in the
     per-issue logs. Mark every command VERIFIED <date> or UNVERIFIED. Delete hints once filled in. -->

## Freshness

- Last verified: 2026-12-26 against upstream `676c81eb` on `main`
- Health: 67 of 79 outside PRs merged (2026-12 check)

## General

- Upstream: https://github.com/juicedata/juicefs ; fork zrajesh/juicefs
- Go distributed file system. pkg/chunk (block upload/cache), pkg/object (storage wrappers, `As`),
  pkg/meta (Redis/SQL/KV engines). Read AGENTS.md: correctness first, no single-use helpers, no
  speculative robustness without the maintainer's buy-in.

## Development environment

```
go test -count=1 ./pkg/chunk/ ./pkg/object/ ./pkg/fs/    # VERIFIED 2026-12-26 (go 1.27.1)
go test ./pkg/vfs/ -skip '^(TestReaddir|TestReaddirCache|TestVFSReadDirSort|TestReadDirBatch)$'  # VERIFIED; those need Redis 127.0.0.1:6379 without auth
golangci-lint run --new-from-rev=upstream/main ./pkg/...  # VERIFIED (v2.16; CI uses 2.6)
make test.pkg                                             # UNVERIFIED: needs -tags gluster libraries
```

- `go test -race ./pkg/chunk/` fails on main (test helper races); CI doesn't run -race.

## Contribution conventions

- CONTRIBUTING: discuss features/public interfaces in an issue first; small fixes go straight to PR.
  CLA required (cla-assistant; owner signs).
- PR template: Problem, Change, Validation, Risks and open questions.
- Commit style: `area: lowercase description`, body explains why, `(#N)` added on squash.
- AI-use policy: "If AI generated substantial code, analysis or report text, briefly describe how it
  was used." Approved disclosure wording (owner, 2026-12-26): "I used an AI coding assistant to help
  write the change and tests; I reviewed every line and ran the checks listed above."

## Issue log

| Issue | PR | Status |
|---|---|---|
| #7983 encrypt block once before upload retries | #8137 | open, CLA pending |
