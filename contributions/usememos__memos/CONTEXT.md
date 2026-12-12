# usememos/memos

## Freshness

- Last verified: 2026-12-05 against upstream `a05e7cc` on `main`
- Last health check: 2026-12-05, verdict Healthy. In the 30 days to 2026-12-05, 59 merged PRs came from
  outside contributors, most merged within a day of opening.
- Last CI state seen on the default branch: unknown
- Unverified assumptions: none recorded

## General

- Upstream: https://github.com/usememos/memos
- Fork: none yet
- Clone: `repos/usememos/memos` (remote `upstream`; partial clone with `--filter=blob:none`, because a
  full clone failed mid-transfer on 2026-12-05)
- Default branch: `main`
- Languages: Go (backend), TypeScript/React (web)
- Purpose: self-hosted note-taking app.
- Architecture: layered and enforced by depguard: `cmd` → `server` → `core` → `store` →
  {`provider`, `markdown`, `filter`} → `internal`. Services are Connect RPC plus gRPC-Gateway, built
  from proto. The repo's own `AGENTS.md` is detailed and current, so read it first.
- AI providers: `provider/ai/` (catalog, clients, failure classification). API mapping is in
  `server/api/ai_service_*.go`.

## Development environment

```
go test ./provider/ai/ -run <Test> -v   # VERIFIED 2026-12-05 (Go 1.27.1 locally; go.mod wants 1.27.4, toolchain download)
```

The full set of commands is in the repo's `AGENTS.md`, under "Commands" and "Change Routing". For
provider changes, CI runs `go test -v -race ./provider/...`, `golangci-lint run` and `go fix -diff ./...`.

## Engineering conventions

- Wrap errors with `errors.Wrap` from `github.com/pkg/errors`, never `fmt.Errorf`. Service errors use
  `status.Errorf(codes.X, ...)`.
- Imports are grouped stdlib, third-party, then memos. Exported identifiers need doc comments ending in
  a period (godot).
- Tests use testify `require`, with `httptest` stub upstreams for provider calls (`provider/ai/text_test.go`).
- No `util`/`common`/`helpers` packages. Never hand-edit `proto/gen`.

## Contribution conventions

- CONTRIBUTING.md: none. `AGENTS.md` holds the contributor guidance.
- PR template: none. Issue templates: bug_report.yml, feature_request.yml.
- Commit style: Conventional Commits with a scope where it fits, for example
  `fix(ai): complete a provider endpoint that has no API path`. Lowercase after the prefix. Bodies are
  optional and plain. Squash-merged with ` (#PR)` appended.
- AI-use policy: none published. Some merged commits carry AI co-author trailers, but the workbench
  never adds them (POLICIES.md P1).
- CLA / DCO: none required. Some contributors add `Signed-off-by` voluntarily.

## Maintainers and review

- Main maintainer: `boojack` (MEMBER). He wrote most of the AI provider code.
- Response time: outside PRs are usually merged within 0–1 days.
- Competition: easy issues are often fixed within a day, frequently by the reporter. Check for PRs right
  before claiming.

## Review history

- #6725 (2026-12-07): merged unchanged by boojack ~16h after opening; CodeRabbit runs on every PR;
  first-time contributor CI needs a maintainer click. An unanswered design question in a claim
  comment didn't block anything: opening the PR with the smaller option worked.

## Contributions

| Issue | PR | Status |
|---|---|---|
| [#6709](https://github.com/usememos/memos/issues/6709) 504 on tag suggestions with a slow local Ollama | [#6725](https://github.com/usememos/memos/pull/6725) | Merged 2026-12-07 |
