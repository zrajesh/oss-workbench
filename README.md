# oss-workbench

My workspace for open source contributions with Claude Code.

## Use

```bash
cd ~/Desktop/MyDrive/oss-workbench
claude
```

Then tell it what to work on, for example:

- `Contribute to https://github.com/owner/repo, issue #123`
- `Find me an easy backend issue in https://github.com/owner/repo`
- `Check my open PRs` (runs the pr-status skill)

## How it works

- `CLAUDE.md`: the rules. No AI signatures, the repo's own commit and PR style, etiquette, and
  confirming before anything public.
- `.claude/settings.json`: turns off Claude Code's co-author attribution and runs
  `scripts/guard-ai-text.sh` before every git/gh command, which blocks text with AI signatures.
- `scripts/git-hooks/commit-msg`: blocks AI trailers in commits at the git level. Installed into
  each clone by `scripts/setup-repo.sh`.
- `scripts/ai-patterns.txt`: the blocked patterns, shared by both guards.
- `contributions/<owner>__<repo>/`: separate context per repo (`CONTEXT.md`) and one log per
  issue/PR.
- `repos/`: local clones. Git-ignored, never pushed here.

## New machine

```bash
gh auth login
git clone https://github.com/zrajesh/oss-workbench.git && cd oss-workbench
scripts/setup-repo.sh binwiederhier/ntfy   # re-create clones as needed
```
