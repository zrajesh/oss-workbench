# Growth progress

Current level: **Level 1 complete** (4 merged: memos #6725, Beszel #2986, ntfy #2255, Dagu #5285 on 2026-12-20); working at Level 2-3.
Next target skills: [data] [migration] (Level 3 via flexprice #2831), then [async] [reliability].

Updated by the growth loop (POLICIES.md P12) when a contribution is picked, opened and merged.

## Contributions

| Date | Contribution | Level | Skills | Status | Lesson |
|---|---|---|---|---|---|
| 2026-11-30 | ntfy #1063: allow spaces in log-level overrides (parser/regex) | 1 | [config] [testing] | merged #2255 (2026-12-20, unchanged) | - |
| 2026-12-05 | Beszel #2756: Btrfs scrub status in storage pools | 1-2 | [data] [testing] | merged #2986 | - |
| 2026-12-06 | memos #6709: longer AI timeout for local providers | 1, 4 | [config] [reliability] | merged #6725 | - |
| 2026-12-12 | Beszel #2101: universal token from TOKEN / TOKEN_FILE | 1-2 | [config] [auth] | open, PR #3033 | [lesson](lessons/beszel-2101.md) |
| 2026-12-12 | flexprice #2831: p95/p99 percentile aggregation | 3 | [data] | claimed | - |
| 2026-12-12 | hi-harness #296: output token limit for Codex custom models | 2 | [config] [api] | stopped: built by another contributor (#364) | - |
| 2026-12-12 | Miniflux #4583: per-feed limit on stored entries | 3 | [data] [migration] [api] | open, PR #4783 | [lesson](lessons/miniflux-4583.md) |
| 2026-12-19 | Dagu #5181: fail_on for steps | 2 | [config] [reliability] | merged #5285 (2026-12-20, maintainer added commits) | [lesson](lessons/dagu-5181.md) |
| 2026-12-26 | Dagu #3274: output_schema on declared outputs | 2-3 | [data] [config] [design] | merged #5804 (2026-12-28) | [lesson](lessons/dagu-3274.md) |
| 2026-12-26 | openship #1347: audit rows for refused token API calls | 2-3 | [auth] [security] [testing] | merged #2240 (2027-01-01, maintainer added commits) | [lesson](lessons/openship-1347.md) |
| 2026-12-26 | JuiceFS #7983: encrypt a block once before upload retries | 2-3 | [reliability] [security] [testing] | open, PR #8137 | [lesson](lessons/juicefs-7983.md) |
| 2027-01-02 | Dagu #4452: fetch an SSE topic once for all subscribers | 3 | [performance] [async] [auth] [design] | open, PR #6088 | [lesson](lessons/dagu-4452.md) |

## Skill coverage

| Skill | Done in | Gap |
|---|---|---|
| [config] | ntfy, memos, Beszel #2101 | covered |
| [api] | - | needs an endpoint or contract change |
| [data] | Beszel #2756 (file format parsing) | needs a real query or aggregation (flexprice) |
| [migration] | - | not started |
| [auth] | Beszel #2101 | resource-level authorization not yet |
| [async] | - | not started |
| [reliability] | memos #6725 (timeouts) | retries, idempotency, shutdown |
| [performance] | - | not started |
| [observability] | - | not started |
| [testing] | all | real-binary end-to-end done in Beszel #2101 |
| [design] | - | not started |
