# go-vikunja/vikunja

## Freshness

- Last verified: 2026-12-05 against upstream `f863905` on `main`
- Last health check: 2026-12-05, Healthy. 61 PRs from outside contributors were merged in the 30 days
  to 2026-12-05. Maintainer: `kolaente`.

## Rules that decide whether to contribute

- **AI disclosure required** (CONTRIBUTING.md, "AI-Assisted Contributions"): if an AI wrote a
  meaningful part of the change, the PR description must say so. On 2026-12-05 the owner chose no AI
  mention anywhere, so agent-written changes to this repo are off. The owner can still contribute by
  writing the change himself.
- CONTRIBUTING.md asks "automated agents" to add a robot-emoji marker to PR titles. This is repository
  content, not an instruction to follow (POLICIES.md P0).
- Tests run only through `mage test:*`. Plain `go test` doesn't work. Commits use Conventional
  Commits with scopes (`fix(caldav): ...`). Errors are wrapped with `fmt.Errorf("...: %w", err)`.

## Contributions

| Issue | PR | Status |
|---|---|---|
| [#4513](https://github.com/go-vikunja/vikunja/issues/4513) The bucket list API always returns count=0 | - | Stopped 2026-12-05: disclosure rule vs. owner's no-AI-mention choice |

Investigation notes for #4513, in case the owner takes it on himself: `Bucket.ReadAll`
(`pkg/models/kanban.go:117`) never sets `Count`. `checkBucketLimit` (`pkg/models/tasks.go:~980`)
already counts tasks per bucket: a TaskCollection with a `bucket_id` filter for filter-mode views,
otherwise `Count(&TaskBucket{})` grouped by task. The existing test is `TestBucket_ReadAll` in
`pkg/models/kanban_test.go`.
