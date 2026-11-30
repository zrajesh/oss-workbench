# Implement the change

Make the planned change, test-first, as a small focused diff that follows the project's conventions.

**Inputs:** an agreed plan from [`plan-implementation.md`](plan-implementation.md), the repository's
CONTEXT.md, a clone set up with `scripts/setup-repo.sh`.

**Before starting** (POLICIES.md P4.3), the issue log must show:
- the claim comment posted (link and date), or a note that the project doesn't use claims (CONTEXT.md);
- the maintainer's agreement on the approach when the plan says it's needed (a feature, an API or
  config change, a migration, a new dependency, or two materially different approaches; see
  [`plan-implementation.md`](plan-implementation.md), "When the owner or maintainer must agree first").

The owner approving the plan doesn't replace the maintainer's agreement. If either is missing, go back
to the claim step in [`CONTRIBUTING_WORKFLOW.md`](../CONTRIBUTING_WORKFLOW.md) instead of coding.

**Output:** local commits on a feature branch, ready for validation. The issue log updated with the
branch name and any plan changes.

**Rules:** POLICIES.md P1 (no AI branding), P2 (identity), P5 (style), P7 (git safety). Local work; no
approval needed. Pushing is a public action and belongs to PR preparation, after review.

## Steps

1. **Protect existing work.** `git status` in the clone. If there are uncommitted changes you didn't
   make, stop and ask. Never stash, reset or check out over them.
2. **Branch from current upstream:** `git fetch upstream` then
   `git switch -c <branch> upstream/<default>`. Use the project's branch naming if it has one,
   otherwise `fix-<short-topic>`.
3. **Check identity and the guard:** `git config user.name`, `git config user.email` (POLICIES.md P2);
   `scripts/install-hooks.sh status repos/<owner>/<repo>`. If the guard isn't active, check commit
   messages by hand.
4. **Baseline:** run the planned tests on the unmodified branch and record the results, so pre-existing
   failures are known before you change anything (details in
   [`validate-change.md`](validate-change.md)).
5. **Write the regression test first** in the project's style (same framework, file layout, naming,
   helpers). Test externally meaningful behaviour, not implementation details.
6. **Watch it fail** on the unmodified code, for the reason the root cause predicts. If it fails for a
   different reason, or passes, the test or the root cause is wrong; go back. Don't break unrelated
   code to force a failure.
7. **Make the smallest correct change** in the owning layer:
   - match the surrounding naming, error handling, logging and comment density;
   - reuse existing helpers; no new abstractions for hypothetical needs;
   - no new dependencies unless the plan says so and the owner agreed;
   - no unrelated refactoring, renaming or reformatting; don't run a formatter over whole files the
     project doesn't format that way;
   - don't edit generated or vendored files unless that's how the project expects the change made;
   - update docs and changelog only where the project expects it.
8. **Watch the test pass.** Then prove it guards the fix: revert only the fix, confirm the test fails
   again, restore the fix.
9. **Commit** in the project's style as recorded in CONTEXT.md. One logical change per commit unless
   the project prefers otherwise. Sign off (`-s`) only if the project requires DCO.

## Quality gate

A regression test that fails without the fix and passes with it; a diff limited to the plan; commits
in the project's style with the owner's identity.

## Stop conditions

- The change gets much more complicated than planned, or needs to touch a shared abstraction: stop,
  update the plan and ask the owner.
- You can't make the regression test fail on the original code: the root cause is in doubt; go back to
  the investigation.
