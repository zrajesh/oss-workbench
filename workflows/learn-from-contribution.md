# Learn from a contribution

Close the loop on a contribution so the next one starts smarter: record the real outcome, what was
learned about the code and the maintainers, and what to do differently.

**When:** a PR is merged, closed or abandoned; a contribution stopped at any stage with "don't
contribute"; or the owner asks "what did I learn from my last contribution?".

**Inputs:** the issue log `contributions/<owner>__<repo>/<N>.md` with its stage reports and maintainer
feedback, the merged or final diff, the repository's CONTEXT.md.

**Output:** the Outcome and Learning sections of the issue log
([`templates/contribution-log.md`](../templates/contribution-log.md)) filled in; CONTEXT.md updated;
general lessons in `notes/engineering-learnings/` or `notes/patterns/` (see
[`notes/README.md`](../notes/README.md)).

**Rules:** POLICIES.md P6. Record what actually happened. A closed PR is recorded as closed with the
maintainer's reason, not softened. Career notes never overstate impact. Local only.

## Steps

1. **Record the outcome** with the date and the maintainer's reason in their own terms. For a merge,
   note the final commit and anything the maintainer changed before merging: that's the most direct
   feedback on what they wanted.
2. **Compare plan and result.** Was the root cause right? Did the regression test catch what the
   maintainer cared about? Did the scope grow? Which stage took longest, and was the time well spent?
3. **Update CONTEXT.md** (keep it short; detail stays in the issue log):
   - commands that worked or broke, with the date and upstream SHA;
   - conventions the review taught (test style, naming, changelog, commit or PR format);
   - maintainer preferences and real response times;
   - the contributions table row with the final status.
4. **Extract general lessons** only when they'd help in another repository: a debugging technique, a
   language or library pitfall, a testing approach, a review lesson. Put one-off facts about this
   repository in CONTEXT.md instead. One short file per lesson, linking back to the issue log.
5. **Improve the workbench** when a workflow missed something that mattered: note it in the session
   write-up in `notes/` and fix the workflow or template if the fix is clear.
6. **Career notes,** only if the owner wants them: a resume bullet and a short interview story drawn
   from the actual problem, the actual change and the actual outcome.
7. **Commit the workbench** (never `repos/`) with a plain message like `ntfy: record outcome of #1063`.

## Quality gate

Enforced: `scripts/validate-workbench.sh` fails when a log whose status is merged, closed, abandoned or
stopped has no `## Learning` section with real content.

The issue log has an outcome with a date and a reason; CONTEXT.md reflects what was learned; no lesson
is claimed that the record doesn't support.

## Stop conditions

None. If the outcome isn't known yet, record the current status and come back when it is.
