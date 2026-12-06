# Prepare the pull request

Turn a reviewed branch into a PR the maintainers can read in a minute and merge without cleanup, and
publish it only with the owner's explicit approval.

**Inputs:** a branch whose review verdict is READY or READY WITH NON-BLOCKING NOTES
([`review-change.md`](review-change.md)), the validation report, the issue log, the repository's
CONTEXT.md.

**Output:** a PR draft from [`templates/pr-description.md`](../templates/pr-description.md) in the issue
log; after approval, the pushed branch and the opened PR, with links recorded.

**Rules:** POLICIES.md P1 (authorship, required disclosures), P3 (public actions), P5 (style), P7 (git
safety). Pushing, forking and opening the PR are public actions. Everything up to the approval step is
local.

## Steps

1. **Check the gate.** For a frontend change, `scripts/check-ui-verification.sh <issue-log> <branch sha>`
   must pass (POLICIES.md P11). The PR gate hook runs it again when the PR is opened and blocks it if
   it fails. Then: The review verdict exists and isn't NEEDS CHANGES. Every validation check has a
   status. If not, go back; don't prepare a PR for an unreviewed branch.
2. **Re-read the project's PR rules,** even if CONTEXT.md has them, because they change:
   `.github/PULL_REQUEST_TEMPLATE.md` (or `.github/pull_request_template.md`,
   `.github/PULL_REQUEST_TEMPLATE/`, `docs/`), CONTRIBUTING.md, AGENTS.md or CLAUDE.md in the target
   repo. Look for: changelog entries, a DCO sign-off, a CLA, linked-issue rules, required checklists,
   draft-first rules, and any AI-use or disclosure requirement. A disclosure requirement stops here
   until the owner decides (POLICIES.md P1).
3. **Look at three or four recently merged PRs** by people other than the maintainer:
   `gh api 'repos/<owner>/<repo>/pulls?state=closed&per_page=20'` and pick merged ones. Note title
   style, description length, how issues are linked, and whether screenshots or benchmarks are
   expected. Update CONTEXT.md if it disagrees.
4. **Sync with upstream:** `git fetch upstream`, then `git rebase upstream/<default>` on the feature
   branch (POLICIES.md P4.6). Check `git status` first. If the rebase changed anything, re-run the
   targeted tests and update the validation report.
5. **Check the commits:** `git log --format='%an <%ae>%n%s%n%b' upstream/<default>..HEAD`. Author is the
   owner (P2), subjects follow the recorded style, no AI trailers, no fixup or WIP commits left unless
   the project squashes on merge and doesn't mind. Clean up local, unpushed history only.
6. **Write the title** in the repository's style, usually the commit subject. Specific, no generic
   words ("Fix bug", "Update code"), no prefix the project doesn't use.
7. **Write the description** with the project's template if there is one, filled in honestly (tick
   only boxes that are true). Without a template, use
   [`templates/pr-description.md`](../templates/pr-description.md): what was wrong and why, what
   changed and why this approach, how it was tested, limitations, and the issue link in the project's
   form. Scale it to the change; a one-line fix gets two sentences.
8. **Self-check the text** against POLICIES.md P5: no "This PR introduces", no headers the template
   doesn't ask for, no bold labels or bullet walls, no em-dashes, no emoji, no superlatives. Every
   testing claim matches a PASSED line in the validation report. Nothing says the owner ran something
   they didn't.
9. **Re-check competition** right before asking: re-run [`evaluate-issue.md`](evaluate-issue.md) step 2
   (PR search and the issue timeline) and re-read the issue's newest comments. A new PR, claim or
   maintainer comment since the claim stops here (see stop conditions).
10. **Ask for approval.** Show the owner, in one message:
   - the target repo, base branch, head (`<login>:<branch>`), and whether the PR is draft;
   - the exact title and body;
   - the commands that will run (fork if needed, push, create);
   - anything unusual: a disclosure line, a non-blocking review note left open, NOT RUN checks.
   Wait for an explicit go-ahead for this PR. Approval of the claim comment doesn't cover this.
11. **Publish, exactly as approved:**
    - Login: `gh api user --jq .login`.
    - Fork if `fork` remote is missing: `gh api -X POST repos/<owner>/<repo>/forks --jq .full_name`.
      Forking is asynchronous: wait until `gh api repos/<fork full_name> --jq .full_name` answers
      (retry every few seconds for up to a minute). Then run `scripts/setup-repo.sh <owner>/<repo>` to
      add the `fork` remote without touching others. If the fork's name isn't `<login>/<repo>` (an
      existing repo had that name), setup-repo won't find it: tell the owner and add it with
      `git remote add fork https://github.com/<fork full_name>.git`.
    - Push: `git push -u fork <branch>` (never `--force` to someone else's branch; never `--no-verify`).
    - Create: `gh pr create -R <owner>/<repo> --head <login>:<branch> --title '<title>' --body-file <file>`
      or the REST equivalent `gh api repos/<owner>/<repo>/pulls -f title=... -f head=<login>:<branch>
      -f base=<default> -F body=@<file>`. Add `--draft` / `-F draft=true` only if approved.
    The guard scans `--body-file` and `-F body=@file`; if it blocks, fix the text, don't route around it.
12. **Record it:** PR URL, branch, head SHA, date opened and the status line in the issue log; the row
    in CONTEXT.md's contributions table. Check CI once: first-time contributors often need a maintainer
    to approve workflow runs, which is expected and not something to ask about the same day.

## Quality gate

A title and description that follow the project's conventions, every claim backed by the validation
report, and an explicit approval recorded in the issue log (date and what was approved).

## Stop conditions

- The project requires an AI disclosure, a CLA the owner hasn't signed, or anything else only the owner
  can decide.
- The rebase conflicts in a way that changes the fix: back to implementation and review.
- A competing PR appeared since evaluation: tell the owner before publishing (POLICIES.md P4.2).
