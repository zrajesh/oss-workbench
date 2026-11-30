# Plan the implementation

A short plan before touching source code, so scope is explicit and reviewable.

**Inputs:** the investigation report and architecture notes. The repository's CONTEXT.md (test
commands, conventions).

**Output:** a plan from [`templates/implementation-plan.md`](../templates/implementation-plan.md) in
the issue log. Show it to the owner when the approach is a real choice; otherwise go ahead.

**Rules:** POLICIES.md P4 (maintainer agreement for features or unclear approaches), P6. Local work
only.

## Steps

1. **Restate the root cause** in one or two sentences, citing file:line.
2. **Weigh the options** from the investigation. Pick the simplest one that fits the existing
   architecture and conventions. Prefer: fewer files, existing helpers, the existing call structure, a
   change a maintainer can verify quickly. Write one line on why the others lost.
3. **List the files expected to change and why,** and the tests to add or change. The regression test
   should fail on the current code for the reason in the root cause.
4. **State the behaviour after the change,** including edge cases and error paths.
5. **Compatibility:** existing users, config and API contracts, data and migrations, platforms. Say
   explicitly if there's none.
6. **Possible regressions** and how the tests will cover them.
7. **Out of scope:** related problems noticed but not fixed here (mention them in the PR or a separate
   issue only if the owner agrees).
8. **Validation plan:** the exact commands (from CONTEXT.md) for the baseline, targeted and broader
   checks (the validation workflow, which also records the baseline).

## When the owner or maintainer must agree first

- Two materially different approaches (e.g. a new config option vs changing a default): owner decides,
  and for anything user-visible the maintainer should agree on the issue first.
- A feature, an API or config change, a migration, a new dependency, or anything larger than the
  evaluation assumed.

## Quality gate

The plan names the root cause, the chosen approach and why, the files and tests, compatibility,
what's out of scope, and how it'll be validated. No speculative refactoring.

## During implementation

If the plan changes, update it in the issue log with the reason. Never silently expand scope.
