# {{OWNER}}/{{REPO}}#<N>: <issue title>

<!-- One log per issue, at contributions/<owner>__<repo>/<N>.md. The header and status line stay at
     the top and are updated in place. Stage reports from the other templates (evaluation,
     investigation, architecture notes, plan, validation, review, PR draft) are appended below in the
     order they happen. Outcome and Learning close the log. Write facts; label anything assumed.
     Delete comments and sections that don't apply. -->

- Issue: <URL>
- Claim comment: <URL, date / not claimed / project assigns differently>
- PR: <URL / none yet>
- Branch: `<branch>` (on fork `<login>/<repo>`)
- Language and area: <e.g. Go, CLI config parsing>
- Change type: <frontend (web) / frontend (mobile) / frontend (desktop) / backend / docs / tooling>. Any
  frontend type needs a `## UI verification` record before the PR (POLICIES.md P11)
- Started: <YYYY-MM-DD>. Submitted: <YYYY-MM-DD / ->. Ended: <YYYY-MM-DD merged / closed / abandoned / ->
- Status: **<one of: evaluated / repository assessed / investigated / planned / claimed / implementing /
  validated / reviewed / PR drafted / open, awaiting review / changes requested / merged / closed /
  abandoned / stopped: not contributing>**. The first nine name the last lifecycle stage finished, so
  work resumes at the next one (CONTRIBUTING_WORKFLOW.md). Checked <YYYY-MM-DD>: <what's
  true now>. Next: <action and date, e.g. "nudge once around 2026-12-14 if still untouched">
- Nudges sent: <none / dates>

<!-- Stage reports go here, newest last. -->

## Maintainer feedback

<!-- Filled from workflows/handle-review.md. One row per comment worth keeping. -->

| Date | Who | Comment (link) | Class | What we did |
|---|---|---|---|---|
| | | | | |

## Outcome

- Result: <merged / closed / abandoned / stopped: not contributing / still open>, <YYYY-MM-DD>. A PR the
  maintainer declined is "closed"; give their reason below
- Why, in the maintainer's terms: <...>
- Final change: <merged commit or squash SHA, files changed, anything the maintainer altered>

## Learning

<!-- From workflows/learn-from-contribution.md. Only what was actually learned here. -->

- Root cause and fix in one paragraph: <...>
- Alternatives considered and why the final approach won: <...>
- Repository conventions learned (also copied to CONTEXT.md): <...>
- Engineering insight worth reusing (also in notes/engineering-learnings/ if general): <...>
- Mistakes and what to do differently: <...>
- Process: which stage took longest, what the workflows missed: <...>

## Career notes (optional)

<!-- Drawn from the real outcome only. A PR that is still open is "submitted", not "shipped". -->

- Resume bullet: <...>
- Interview story (situation, task, action, result): <...>
