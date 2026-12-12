# Lesson: miniflux/v2#4583 Per-feed limit on stored entries

- PR: https://github.com/miniflux/v2/pull/4783. Roadmap level: 3. Skills: [data] [migration] [api]

## The problem

Miniflux deletes old entries with one global rule: read entries after N days, unread entries after M
days. A news site posting 200 times a day and a blog posting monthly get the same treatment, so either the
database fills up with news or the blog loses its archive. Users want "keep at most N entries for this
feed".

## How this part of the system works

1. **Feeds and entries** are two PostgreSQL tables. Every entry has a `feed_id`, a `status` (read or
   unread), `starred`, `share_code` (non-empty when shared publicly) and `published_at`.
2. **Changing a feed** has two entry points that end in the same place:
   - REST API `PUT /v1/feeds/{id}` decodes JSON into `model.FeedModificationRequest`, where every field is a
     pointer so "not sent" (nil) differs from "set to zero". `Patch` copies only the fields that were sent.
   - The web form (`internal/ui/form/feed.go`) parses the posted form into `FeedForm`; `feed_update.go`
     builds a `FeedModificationRequest` from it just to reuse the validator, then saves with `Merge`.
   - Both run `validator.ValidateFeedModification`, then `storage.UpdateFeed` writes every column.
3. **Reading feeds** goes through `feed_query_builder.go`: one big SELECT plus a `Scan` in the same
   column order. Add a column in one place and forget the other, and every feed read breaks.
4. **Cleanup** runs as a scheduled job (`internal/cli/cleanup_tasks.go`, or `miniflux -run-cleanup-tasks`).
   `ArchiveEntries` deletes old entries in batches and writes **tombstones** (`feed_id`, `hash`), so the
   next refresh of the feed does not download the deleted entries again.
5. **Migrations** are an ordered list of functions in `internal/database/migrations.go`. The schema version
   is the list's length; on start-up Miniflux runs the ones it hasn't run yet.

## What changed and why

- **Migration:** `ALTER TABLE feeds ADD COLUMN max_entries int not null default 0`. Additive and safe: old
  rows get 0, which means "no limit", so existing behaviour doesn't change.
- **Model and API:** `Feed.MaxEntries` (returned in feed JSON) and `FeedModificationRequest.MaxEntries *int`
  (settable on update). The Go client package gets the same fields.
- **Validation:** negative values are rejected with a translated error. The web form passes its value as a
  pointer (`&feedForm.MaxEntries`) rather than `model.OptionalNumber`, because `OptionalNumber` turns
  values <= 0 into nil, which would skip the check.
- **Storage:** `UpdateFeed` writes the column; the query builder reads it.
- **Cleanup query** `ArchiveEntriesAboveFeedLimit`, one SQL statement built from CTEs:
  1. `ranked`: number each feed's entries newest first with
     `row_number() OVER (PARTITION BY feed_id ORDER BY published_at DESC, id DESC)`, only for feeds with a
     limit and only entries that aren't starred or shared.
  2. `to_delete`: entries whose position is beyond the feed's limit, oldest first, locked with
     `FOR UPDATE OF entries SKIP LOCKED`, at most one batch.
  3. `deleted`: delete them, returning feed and hash.
  4. Insert tombstones for those with a hash.
- **UI:** a number input (`min="0"`) on the feed edit page, plus the label and error in all 24 languages.

## Alternatives considered

- **Nullable column** (what the issue comment proposed). `not null default 0` means the same and avoids
  `sql.NullInt64` handling in the scan.
- **Count by age per feed** (days per feed instead of a count). The issue asked for a count, and a count is
  predictable for high-volume feeds.
- **Count starred and shared entries towards the limit.** Then starring old entries would push new ones
  out. Excluding them matches `ArchiveEntries`, which never deletes them either.
- **Delete during feed refresh instead of in the cleanup job.** Faster effect, but it puts deletes in the
  hot refresh path and duplicates the batching and tombstone logic. The cleanup job already owns deletion.
- **Also accept it on feed creation.** Kept out to keep the PR small; easy follow-up.

## Concepts to know

- **Window functions:** `row_number() OVER (PARTITION BY x ORDER BY y)` numbers rows within each group
  without collapsing them like `GROUP BY` would. The classic tool for "top N per group".
- **CTEs with data-modifying statements:** `WITH ... DELETE ... RETURNING` then `INSERT` does the delete
  and the tombstones in one statement, so they succeed or fail together (one implicit transaction).
- **Row locks with `SKIP LOCKED`:** `FOR UPDATE` locks the chosen rows; `SKIP LOCKED` makes a second
  cleanup run skip rows the first is already deleting instead of waiting. It can't be used on a query with
  window functions, which is why ranking and locking are separate CTEs.
- **Re-checking conditions after locking:** the `starred` and `share_code` filters are repeated in
  `to_delete`. In PostgreSQL's default isolation (READ COMMITTED), conditions on the locked table are
  re-evaluated against the latest row version, so an entry starred a moment before the lock is skipped.
- **Tombstones:** a record that something was deleted, so a sync process doesn't recreate it.
- **Pointer fields for PATCH semantics:** `*int` distinguishes "not sent" from "set to 0".
- **Additive migrations:** adding a column with a default is safe to deploy; old code ignores it.

## How it was verified

- Storage integration tests on real PostgreSQL: the right entries are deleted (oldest beyond the limit,
  starred and shared kept, unlimited feed untouched), tombstones written, a second run deletes nothing, the
  batch size is honoured and zero does nothing.
- API integration test: setting 50 is returned and stored; -1 gives 400.
- Whole unit suite with the race detector, all four integration packages, vet, gofmt, golangci-lint.
- End to end with the real binary: 10-entry feed, limit 3 set in the browser, cleanup deleted 6, the three
  newest and the starred entry stayed, and a forced refresh did not bring the deleted ones back. The -1
  error message was seen in the browser.
- Not tested: performance on a large database (millions of entries).

## Questions a reviewer might ask

- *Why not reuse the read/unread retention settings?* They're global and time-based; this is per feed and
  count-based. Both run; whichever removes an entry first wins.
- *Is the ranking query expensive?* It only touches entries of feeds with a limit (`f.max_entries > 0`),
  uses the existing join on `feed_id`, and deletes in batches like `ArchiveEntries`. Not measured on a
  huge database.
- *Why `published_at` and not `created_at`?* "Newest" for a reader means publication date; `id DESC` breaks
  ties so the order is stable.
- *Why can't it be set when creating a feed?* Kept small; happy to add it to `FeedCreationRequest`.
- *What about the nan_Latn_pehoeji strings?* English, rather than a guessed translation.

## Explain it back

1. Why is the starred/shared filter written twice in the query, once in `ranked` and once in `to_delete`?
2. What would break if you added `f.max_entries` to the SELECT in `feed_query_builder.go` but forgot the
   `Scan` line?
3. Why does the web form pass `&feedForm.MaxEntries` instead of `model.OptionalNumber(feedForm.MaxEntries)`?
