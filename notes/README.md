# Notes

Knowledge that isn't about one repository. Facts about a single repository go in its
`contributions/<owner>__<repo>/CONTEXT.md`, and the history of one issue goes in its issue log.

| Where | What goes there |
|---|---|
| `notes/<YYYY-MM-DD>-<topic>.md` | Session write-ups: decisions made, repositories compared, process agreed, open follow-ups. Newest first is how agents read them at the start of a session |
| `notes/discovery-<YYYY-MM-DD>.md` | Discovery runs worth keeping: candidates, scores, what was verified, what was rejected and why |
| `notes/engineering-learnings/` | One short file per reusable technical lesson (a debugging technique, a language or library pitfall, a testing approach), with a link to the contribution it came from |
| `notes/patterns/` | Recurring patterns across projects: how maintainers tend to respond, what makes PRs land or stall, process lessons |

Files are added by [`workflows/learn-from-contribution.md`](../workflows/learn-from-contribution.md)
and by session write-ups. Keep each file short and specific. A lesson that only applies to one
repository belongs in that repository's CONTEXT.md, not here.

Old notes are history: correct a mistake with a dated line rather than rewriting what was decided at
the time.
