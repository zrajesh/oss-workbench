## PR draft (<YYYY-MM-DD>)

<!-- From workflows/prepare-pr.md. Use the project's own template instead when it has one; this is for
     projects without one. Delete these comments and any part that doesn't apply. The body below is
     what gets posted, so write it the way the owner would type it: plain paragraphs, no headers, no
     bold labels, no em-dashes, no emoji. Two sentences is fine for a small fix. -->

**Target:** <owner/repo>, base `<default>`, head `<login>:<branch>`, <ready / draft>
**Title:** <in the project's style, usually the commit subject>

**Body:**

```text
<What was wrong, in one or two sentences, from the user's point of view. Why it happened, if the
cause isn't obvious from the diff.>

<What changed and, if there was a real alternative, why this approach. Mention anything a reviewer
would otherwise ask about: a behaviour that intentionally didn't change, a compatibility choice.>

<How it was tested: the regression test and what it covers, plus the commands that were actually run.
Only claims backed by PASSED lines in the validation report. Say what wasn't tested if it matters.>

<Fixes #N, or the project's own linking form.>
```

**Checks before approval:**
- [ ] Project PR template, CONTRIBUTING, changelog, DCO/CLA and disclosure rules re-read on <date>
- [ ] Rebased on `upstream/<default>` at `<sha>`; tests re-run after rebase if anything moved
- [ ] Every testing claim matches the validation report
- [ ] No AI branding, no claims the owner didn't do (POLICIES.md P1)

**Approval:** <date, and exactly what the owner approved: title, body, push, PR creation, draft or not>
**Published:** <PR URL, head SHA, date>
