# A client timeout is per attempt: SDK retries multiply it

From [memos#6709](../../contributions/usememos__memos/6709.md) (2026-12-05).

**Situation:** a 45s `http.Client.Timeout` on calls through the OpenAI Go SDK, which retries twice by
default. A slow local model never answered within 45s.

**Pitfall:** the user didn't wait 45s for the error, they waited ~2m16s, because each retry started
the same slow request from scratch and hit the same limit. Retries help with flaky failures, not with
an upstream that is consistently slower than the timeout.

**What worked:** reproduce with an `httptest` server that sleeps longer than the timeout and count
the calls and the elapsed time. The numbers (3 calls, 2m16s, then 1 call, 50s) made the fix and the
PR description obvious. Size the timeout to the slowest legitimate case for that kind of upstream.

**Reusable check:** when a timeout is involved, ask how many attempts sit on top of it and what the
worst-case total wait is. State that number in the PR if the change raises it.
