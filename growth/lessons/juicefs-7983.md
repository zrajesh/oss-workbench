# Lesson: JuiceFS #7983, encrypt a block once before upload retries

## The problem

JuiceFS splits files into blocks and uploads each one to object storage (S3 and similar). In
`cachedStore.upload()` a block is compressed once, then PUT with up to N retries. With encryption on,
the storage is wrapped in an `encrypted` layer whose `Put` encrypts the data, and each encryption uses
a **fresh random data key and nonce**. So every retry sent a *different* object for the same key.

Why that hurts: after a timeout, the first PUT may still be running on the server. Now two different
bodies, with two different `x-amz-meta-crc32c` checksums, race to the same key. On S3-compatible
stores that don't swap data and metadata atomically, you can end up with one PUT's body and the other's
checksum, and later reads fail with `verify checksum failed`. Re-encrypting is also wasted CPU plus an
extra copy of the block.

## How this part of the system works

- **Wrapper stack.** Storage is built as layers: the real backend, then `withPrefix`, then
  `encrypted`. On mount it's held in a `storageHolder` that can swap the whole stack on reload (new
  credentials). Each layer implements the same `ObjectStorage` interface.
- **`object.As[T]`** (added in #7969 by the same maintainer) walks this chain and returns the first
  layer implementing interface `T`, passing through wrappers that expose `Unwrap()`.
- **Pages** are refcounted buffers (`Acquire`/`Release`); off-heap ones must be released exactly once.

## What changed and why

1. `pkg/object/encrypt.go`: new interface `SupportPreEncrypt { Encrypt; RawStorage }`, implemented by
   `encrypted`. It lets a caller do the encryption itself and write the result *below* the encryption
   layer. Named like the package's other capability interfaces (`SupportTier`, ...).
2. `upload()`: after compressing, if `As` finds that layer, encrypt once into `payload` and pass
   `encrypted=true` to `put()`.
3. `put()`: when `encrypted`, look up `RawStorage()` **on every attempt**, not once. Reason: a reload
   can replace the storage mid-retry, and the old code went through the holder each time. Keeping that
   preserves existing behaviour. Encryption itself is fixed at format time, so it can't disappear.
4. If `As` doesn't find the layer (a path with a wrapper that hides it), nothing changes.

## Alternatives considered

- Cache the ciphertext inside `encrypted.Put` keyed by the block: hidden state, needs eviction.
- Resolve the raw storage once per upload: simpler, but changes reload behaviour during retries.
- Also add backoff on the writeback re-entry path (issue's side note): separate concern, left as an
  open question in the PR, per their AGENTS.md "no speculative scope".

## Concepts

Idempotent retries (same request bytes on retry), envelope encryption (random data key per object),
wrapper/decorator pattern, interface capability lookup, refcounted buffers, read-after-write
consistency on object stores.

## Verification (what was actually run)

- New test fails on main (two different ciphertexts), passes with the fix, and the stored object
  decrypts to the original block.
- `go test ./pkg/chunk ./pkg/object ./pkg/fs`: ok. `./pkg/vfs`: ok with 4 Redis tests skipped (local
  Redis needs auth; same failure on main).
- golangci-lint on new code: 0 issues.
- Not run: full `make test.pkg` (gluster libs), `make test.cmd`, a real S3 timeout.
- `-race` on chunk fails on main too (test helper race); the new test hits the same helper race.

## Likely reviewer questions

- *Is reusing the ciphertext safe?* Yes: it's the same as retransmitting identical bytes. Nonce reuse
  would only be a problem if *different* plaintexts were encrypted with the same key and nonce.
- *Why look up `RawStorage` every attempt?* Reload can swap storage (credentials) during retries.
- *Metrics changed?* The byte metric and bandwidth limiter now count ciphertext (what's actually sent).
- *What about the writeback re-entry?* Left out on purpose; offered as a follow-up.

## Review round 1 (Copilot)

Two real regressions it caught, both "the old code had a property I silently dropped":
the old `encrypted.Put` ran inside the retry loop, so a failed encryption was retried, and it copied
the input before encrypting. Lesson: when you move work out of a loop or a wrapper, list what that
place gave you for free (retries, copies, ordering) and keep each one or say why not.
It also suggested a design (marker reader) that would have been worse: a wrapper that swaps the
reader would cause silent double encryption. A reviewer's fix is a claim to check too.

## Explain it back

1. Why did retries produce different objects before this change?
2. How can two different PUTs to one key cause `verify checksum failed`?
3. Why is the raw storage resolved per attempt and not once?
4. When does `As` fail to find the encryption layer, and what happens then?
5. Why does encryption now run inside the retry loop?
