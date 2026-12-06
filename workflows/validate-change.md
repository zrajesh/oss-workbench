# Validate the change

Show, with real command output, that the change works and breaks nothing, and separate failures it
caused from failures that were already there.

**Inputs:** the branch from [`implement-change.md`](implement-change.md), the validation commands in
the plan and CONTEXT.md.

**Output:** a report from [`templates/validation-report.md`](../templates/validation-report.md) in the
issue log.

**Rules:** POLICIES.md P6. Never say tests passed if they weren't run; never claim a build succeeded
without output; never hide a failure.

## Status vocabulary

Every check gets exactly one status:

| Status | Meaning |
|---|---|
| PASSED | Ran, succeeded; output recorded |
| FAILED | Ran, failed because of this change (or not yet known to be unrelated) |
| PRE-EXISTING FAILURE | Fails the same way on unmodified upstream, recorded in the baseline |
| NOT RUN | Not attempted, with the reason |
| BLOCKED | Attempted but couldn't run (missing service, platform, credentials), with the reason |

## Steps

1. **Baseline** (before the change, on the same upstream commit): run the targeted tests and anything
   else you'll compare against. Record failures and environment limits. If you skipped the baseline,
   you can't call a later failure pre-existing without re-running it on upstream.
2. **Regression test:** show it fails without the fix and passes with it (implement-change steps 6
   and 8). Record both runs.
3. **Targeted validation:** the relevant package or module tests, plus linter, formatter check, type
   checker and build, whichever the project uses (CI config is the best guide: `.github/workflows/`).
4. **Broader validation:** the full suite or the parts CI runs, build for other targets, compatibility
   checks, when feasible in reasonable time. If not feasible, say what's left to CI and the risk.
5. **Diff review:** `git diff upstream/<default>...HEAD` and `git diff --stat`. Look for unintended
   changes, debug output, temporary files, unneeded dependencies (lockfile churn), wrong error
   handling, missing tests, formatting drift, accidental public API changes, secrets, and security
   problems.
6. **UI verification (any frontend change, POLICIES.md P11).** Run the app from the branch: in a
   browser for web, on an emulator, simulator or device for mobile and desktop apps. Exercise the
   change and its error path, and for a behaviour fix do the same steps on the default branch. Take
   clean screenshots (app only, no tool overlays). Write the `## UI verification` record from
   `templates/validation-report.md` with the commit you verified. If the app can't run locally, stop
   and tell the owner.
7. **Write the report.** For each check: the exact command, status, the relevant part of the output
   (not the whole log), and for failures the reason and whether it's related to the change.

## Quality gate

Every planned check has a status and evidence; no FAILED remains unexplained; the remaining risk is
stated. Only then move to [`review-change.md`](review-change.md).

## Stop conditions

A FAILED that's caused by the change and can't be fixed within the plan's scope: go back to the plan.
