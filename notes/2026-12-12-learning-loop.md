# 2026-12-12: closing the learning loop

Outcomes as of today: memos #6725 and beszel #2986 merged unchanged; bluesky #12614 closed after a
duplicate was merged; ntfy #2255 still open (nudge around 2026-12-21).

## Workbench changes this week

- 2026-12-05: POLICIES.md P10 (human-reviewer test), after the owner asked for it.
- 2026-12-07: P11 (UI verification) and `scripts/guard-pr-gate.sh`, after the Bluesky PR went out
  without a browser check. While building it, a syntax error in a PreToolUse hook blocked every shell
  command until it was fixed with the editor: hooks now get tests before they're wired in.
- 2026-12-12: the learning step had been skipped for three finished contributions. `validate-workbench.sh`
  now fails when a merged, closed, abandoned or stopped log has no `## Learning`, and the pr-status
  skill runs learn-from-contribution before reporting an ended PR.

## Lessons recorded

- [timeouts multiply with SDK retries](engineering-learnings/timeouts-multiply-with-sdk-retries.md)
- [read the writer's source for a file format](engineering-learnings/read-the-writer-for-file-formats.md)
- [verify React Native Web changes locally](engineering-learnings/verify-react-native-web-locally.md)
- [measure merge speed for real outsiders](patterns/measure-merge-speed-for-real-outsiders.md)
- [small fixes race duplicate PRs](patterns/small-fixes-race-duplicates.md)
