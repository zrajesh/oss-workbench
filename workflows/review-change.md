# Review the change like a maintainer

Before preparing a PR, review the final diff as the maintainer who didn't write it and will have to
maintain it.

**Inputs:** the branch, the validation report, the issue and plan, the repository's CONTEXT.md
(what these maintainers care about).

**Output:** a report from [`templates/review-report.md`](../templates/review-report.md) in the issue
log, with a verdict.

**Rules:** POLICIES.md P6. Don't invent findings to look thorough. Label uncertain findings as
uncertain. Another agent's opinion counts as independent review only if it read the actual diff and
tests; give a reviewer agent the diff and the issue, not your conclusions.

## Steps

1. **Read the diff cold:** `git diff upstream/<default>...HEAD`, then each changed file in full around
   the change. Read the tests as a skeptic: would they catch the bug coming back?
2. **Go through the dimensions:**
   - **Correctness:** solves the issue as the maintainer framed it; edge cases (empty, huge, unicode,
     concurrency, time zones, partial failure); error paths; consistent with similar behaviour
     elsewhere.
   - **Architecture:** right layer; fits the design; no needless complexity, duplication or new
     abstraction.
   - **Compatibility:** existing users, API contracts, config formats, defaults, migrations, platforms
     and databases.
   - **Testing:** meaningful, covers the regression, not tied to implementation details; which edge
     cases are missing.
   - **Security and reliability:** input validation, permissions, information leaks, resource use,
     safe failure.
   - **Maintainability:** readable, consistent naming, comments only where the project would have
     them, docs updated if needed, focused diff.
   - **Project fit:** the maintainers' recorded preferences (CONTEXT.md), the PR template's checklist,
     changelog or docs requirements.
3. **Ask the blunt questions:** Would I approve this? Is every changed line necessary? Can anything be
   removed? Will the maintainer ask why a file changed? Is anything in the diff the maintainer would
   have to clean up?
4. **For a frontend change,** check the `## UI verification` record exists, is PASSED and names the
   commit under review (POLICIES.md P11). A missing or stale record is a blocking finding.
5. **Run the human-reviewer test** (POLICIES.md P10) on the diff, the commit messages and any drafted PR
   text or comments. Anything that reads as generated rather than understood is an important finding.
6. **Record findings** with severity (blocking, important, minor, suggestion), file and line, evidence,
   explanation and a suggested fix.
7. **Fix and re-validate** blocking and important findings, then review the new diff again.

## Verdict

- **READY:** no open findings, or only suggestions.
- **READY WITH NON-BLOCKING NOTES:** minor findings consciously left open, each with the reason.
- **NEEDS CHANGES:** any blocking or important finding open.

Only READY or READY WITH NON-BLOCKING NOTES moves on to PR preparation.

## Stop conditions

The review shows the approach is wrong (wrong layer, breaks a contract, much bigger than planned): go
back to the plan and tell the owner.
