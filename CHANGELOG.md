# Changelog

Notable changes to the workbench itself. Contribution history lives in `contributions/`, not here.

## v2 (2026-11-30)

The rebuild described in `build/BRIEF.md`. Details per phase in `build/PHASE_REPORTS.md`.

- **Provider-independent core.** `AGENTS.md` holds the agent instructions and `POLICIES.md` the rules;
  `CLAUDE.md` is a short entry point that imports both. Claude skills moved to `adapters/claude/skills/`,
  with `.claude/skills` as a symlink so existing Claude Code use keeps working.
- **Lifecycle.** `CONTRIBUTING_WORKFLOW.md` and thirteen workflows in `workflows/`, from discovery to
  learning, each with inputs, steps, a quality gate and stop conditions. Templates for every report in
  `templates/`.
- **Skills.** `discover`, `investigate` and `review` added; `contribute` and `pr-status` rewritten to
  follow the workflows instead of carrying their own instructions. None hardcode the GitHub login.
- **Guards.** `scripts/ai-patterns.txt` narrowed to branding (AI co-author trailers, "Generated with"
  lines, session links, robot emoji), so ordinary technical text mentioning AI products passes. A
  disclosure a project requires can be allowed per clone with `oss-workbench.aiDisclosure`. The agent
  guard blocks publishing commands when python3 is missing or broken and also scans `gh api -F key=@file`
  bodies.
- **Scripts.** `setup-repo.sh` rewritten: accepts `owner/repo` or a URL, never renames or overwrites
  existing remotes, detects an existing fork over REST, reads identity from git config, has `--dry-run`. New
  `install-hooks.sh` (install, uninstall, status; respects `core.hooksPath`; keeps an existing hook as
  `commit-msg.local`). New `validate-workbench.sh` and `validate-environment.sh`. Tests for all of them
  in `scripts/tests/`.
- **Records.** The ntfy context and the #1063 log moved to the new formats with their content kept.
  `notes/` gained a README, `engineering-learnings/` and `patterns/`.
- **Privacy.** The personal email address that was in `CLAUDE.md` is gone from tracked files; identity
  comes from git config.

## v1 (2026-11-30)

First version: `CLAUDE.md` rules, the `contribute` and `pr-status` skills, the AI-signature guards and
`setup-repo.sh`.
