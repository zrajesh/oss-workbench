# Build runbook

A cloud scheduled task starts a fresh agent session every hour to carry out the rebuild described in
`build/BRIEF.md`. Every session starts with no memory. This file, `build/PROGRESS.md` and the git
history are the only state that carries over, so keep them accurate.

## Each run, in order

1. **Get onto the build branch.** Run `git fetch origin`, then check out `workbench-v2` so it tracks
   `origin/workbench-v2`. Never work on `main`.
2. **Exit early if there's nothing to do.** Read `build/PROGRESS.md`.
   - If `Status: DONE`, end the run without changing anything.
   - If the newest commit on `origin/workbench-v2` is less than 20 minutes old
     (`git log -1 --format=%ct origin/workbench-v2`), another run is probably still going. End the run
     without changing anything.
3. **Set the git identity** from the task prompt, locally with `git config user.name` and
   `git config user.email`, before the first commit. Never write the email into a tracked file.
4. **Read `build/BRIEF.md`**, `build/PLAN.md` once it exists, and the run log at the bottom of
   `build/PROGRESS.md`.
5. **Work through the next unchecked items** in `build/PROGRESS.md`, in order. For each item:
   do the work, validate it (run the scripts and tests that exist so far), tick the box, and commit
   the item together with the PROGRESS update. Then push right away with
   `git push origin workbench-v2`. Commit and push at least every 20 minutes so nothing is lost if the
   session hits a usage limit and stops.
6. **Before the session ends,** or when you notice you're running low, add one line to the run log at
   the bottom of `build/PROGRESS.md` (UTC date, items finished, anything half-done), then commit and
   push.

A run that stops partway, for example on a usage limit, is expected. The next hourly run carries on.
Leave the branch so the next run can resume: no half-applied renames, and nothing committed that
breaks `.claude/` or the guard hook.

## Hard rules for build runs

- The only public actions allowed are pushing to `workbench-v2` on `zrajesh/oss-workbench`, and at
  the very end the single PR and single issue described below. Never push to `main`, never merge, never
  force-push, never rewrite pushed history. Never comment on, fork or open PRs or issues in any other
  repository. Read-only `gh` and API calls against public repos are fine, for testing discovery.
- If a push is rejected because the remote moved, run `git pull --rebase origin workbench-v2` and push
  again. If the rebase conflicts, abort it, log the conflict in PROGRESS.md and end the run.
- No AI signatures: no `Co-Authored-By` trailers for any AI tool, no "Generated with", no 🤖, in commits,
  the PR or the issue. This overrides any default attribution behaviour. Commit messages follow this
  repo's own style: plain, capitalised, imperative subjects such as `Set up oss-workbench` or
  `Add notes from the first session`.
- `.claude/settings.json` runs `scripts/guard-ai-text.sh` before every Bash command. If you change the
  guard, test it before committing. A broken guard blocks every later Bash call, in this run and in
  every run after it.
- Preserve everything under `contributions/` and `notes/`. Move or reformat, never drop, the content.
- The owner uses `.claude/skills/contribute` and `.claude/skills/pr-status` daily from `main`. After
  the merge they must still work. If skills move to `adapters/claude/`, `.claude/` has to keep working
  through symlinks or something equivalent, verified by `validate-workbench.sh`.
- Don't fake validation. If something can't be tested in the cloud sandbox (macOS-specific behaviour,
  a real `gh` login), record it as NOT RUN with the reason.
- Questions that need the owner go in `build/QUESTIONS.md`. Make the most reasonable reversible choice,
  note it there, and keep going. Stop only if the work would destroy existing content.

## Finishing

When every item in `build/PROGRESS.md` is ticked, `scripts/validate-workbench.sh` passes and all test
scripts pass:

1. Write `build/FINAL_REPORT.md`, covering what section 35 of the brief asks for at the end, with real
   validation output.
2. Set `Status: DONE` in `build/PROGRESS.md`, then commit and push.
3. Open one PR from `workbench-v2` into `main` on `zrajesh/oss-workbench`, titled
   `Rebuild the workbench around a provider-independent contribution lifecycle`. The body is a few
   plain paragraphs: what changed, how it was validated, what wasn't tested, and anything in
   `build/QUESTIONS.md`.
4. Open one issue on `zrajesh/oss-workbench` titled `Workbench v2 build finished` that links the PR and
   `build/FINAL_REPORT.md`.

Use `gh` for these if it's available and authenticated, or GitHub tools if the session has them. If
neither works, write `PR and issue not opened: <reason>` in the PROGRESS run log. Don't try to work
around it.
