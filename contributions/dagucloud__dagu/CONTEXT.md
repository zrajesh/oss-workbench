# dagucloud/dagu

## Freshness

- Last verified: 2026-12-19 against upstream `8179f3fd9` on `main`
- Last health check: 2026-12-19, verdict Healthy (outside PRs merged in 1-8h; 27 outside authors in 60 days)
- Last CI state seen on the default branch: unknown
- Unverified assumptions: none

## General

- Upstream: https://github.com/dagucloud/dagu
- Fork: zrajesh/dagu
- Clone: `repos/dagucloud/dagu` (remotes: `upstream`, `fork`)
- Default branch: main
- Languages: Go, TypeScript (ui/)
- Purpose: self-hostable workflow orchestrator; workflows are YAML DAGs, state is file-backed.
- Architecture: YAML -> `internal/spec` (decode, validate) -> `internal/ir` (canonical step) ->
  `internal/runtime` (plan, runner, node, step executor) -> executors. See the repo's AGENTS.md map.

## Development environment

```
go test ./internal/spec/...                     # VERIFIED 2026-12-19
go test -race ./internal/runtime/...            # VERIFIED 2026-12-19 (slow: ~15+ min on a loaded machine)
.local/bin/golangci-lint run <pkgs>             # VERIFIED 2026-12-19 (installed by make fmt)
go build -o <out> ./cmd                         # VERIFIED 2026-12-19 (~20 min cold, 250 MB binary)
make fmt                                        # runs golangci-lint --fix on ./..., very slow; lint the changed packages instead
```

- Quirks: huge dependency tree; the first build downloads hundreds of modules. Tests include PowerShell
  branches because CI runs Windows; copy `windowsShellTest()` patterns.

## Engineering conventions

- Multi-shape YAML fields get a type in `internal/spec/types/` with `UnmarshalYAML` and a decode hook in
  `loader.go`; each step field is built by a `stepField(...)` builder in `internal/spec/step.go`.
- Runner tests use `newStep(..., withX(...))` options in `internal/runtime/runner_helper_test.go`.
- Short test names; comments only for non-obvious invariants.

## Contribution conventions

- CONTRIBUTING / AGENTS.md: claim by issue comment (owner chose not to comment for #5181); smallest change;
  no hand-edited generated files.
- PR template: Summary, Changes, Core change (with code and file:line), Testing, Related Issues,
  Performance (never a bare "None"), optional Compatibility / Out of scope / Agent.
- Commit style: Conventional Commits, `feat(scope): ...`; squash adds `(#PR)`.
- Credit: a PR that fixes a reported issue names the reporter in its body.
- AI-use policy: no disclosure required. The PR template's `Agent` section is optional; we leave it out.
- Licence: GPL-3.0-or-later (some files MIT).

## Maintainers and review

- Who reviews: yohamta / yohamta0 (MEMBER).
- Response time: outside PRs merged 1-8h in December 2026.
- CI: light checks on every push; `full-ci` label added by maintainers after review.

## Contributions

| Issue | PR | Status |
|---|---|---|
| #5181 fail_on | #5285 | merged 2026-12-20 |
| #3274 output_schema on outputs | - | design comment posted 2026-12-26, waiting |
