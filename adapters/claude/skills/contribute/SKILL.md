---
name: contribute
description: Take a GitHub repo link and an issue (number or URL) and carry the contribution from reading the repo to an open PR under Rajesh's name, following CLAUDE.md rules. Use when the user gives a repo and/or issue to work on, or asks to find an issue to fix.
---

# Contribute to an open source repo

Input: a repo (URL or `owner/repo`) and an issue (number or URL). If only a repo is given, find a few
small, unclaimed issues that match what I'm after (default: backend) and let me pick.

Follow CLAUDE.md throughout, especially Rule 1 (no AI signatures) and Rule 4 (confirm before public
actions).

## 1. Set up the repo context

```bash
scripts/setup-repo.sh <owner>/<repo>
```

This clones into `repos/<owner>/<repo>`, adds `upstream` and (once forked) `fork` remotes, installs
the commit-msg guard, and creates `contributions/<owner>__<repo>/CONTEXT.md` from the template if it
doesn't exist.

If CONTEXT.md already exists, read it before anything else. It has what earlier sessions learned
about this repo.

## 2. Learn the repo (first time only, then keep CONTEXT.md current)

Fill in CONTEXT.md:
- language and stack, and where the backend lives
- build, test and lint commands that actually worked, plus any setup quirks
- commit style (from `git log --no-merges -30 upstream/<default>`), with 2–3 real examples
- PR conventions (template, title style, where `Fixes #` goes)
- CONTRIBUTING rules, AI policy if any, CLA or DCO sign-off requirements
- maintainer notes: who reviews, how fast, what they care about

## 3. Vet the issue

- Read the issue and all its comments.
- Search open and closed PRs for the issue number and key terms.
- Check that it's still reproducible on the current default branch by reading the code.
- If it's already claimed, already fixed, or bigger than it looks, stop and tell me.

Create `contributions/<owner>__<repo>/<issue>.md` with the issue link, your understanding of the
problem, and the planned fix.

## 4. Claim it (public, so confirm first)

Draft a short, human comment, then show it to me. Post it only after I say go:
`gh issue comment <n> -R <owner>/<repo> --body-file <file>`

## 5. Fix it

- Branch from the latest upstream default branch, using the repo's branch naming if it has one,
  otherwise `fix-<short-topic>`.
- Make the smallest change that fixes the problem, in the surrounding code's style.
- Add tests that fail without the fix. Prove it by reverting only the fix and running them.
- Run the relevant test suites and lint. Record any failures that also happen on unmodified main.

## 6. Commit

- Use `git config user.name` and `user.email`, which must be zrajesh.
- Write the message in this repo's style, as recorded in CONTEXT.md. No AI trailers; the hook
  enforces this.

## 7. Push and open the PR (public, so confirm first)

- Show me the PR title and description, written per CLAUDE.md Rule 2 and the repo's template.
- Once I approve: `gh repo fork <owner>/<repo> --clone=false` if there's no fork yet, then
  `git push -u fork <branch>`, then
  `gh pr create -R <owner>/<repo> --head zrajesh:<branch> --title ... --body-file ...`

## 8. Record it

Update `<issue>.md` with the PR link, the branch and a status line. Update CONTEXT.md with anything
new you learned. Commit and push the workbench itself, without the clones in `repos/`, using a plain
message like `ntfy: open PR for #1063`.
