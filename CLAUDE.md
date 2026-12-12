# OSS Workbench (Claude Code)

The owner (GitHub `zrajesh`) does open source contributions from this folder. The canonical
instructions are tool-independent and imported here:

@AGENTS.md
@POLICIES.md

## Claude Code specifics

- **Skills:** `contribute` starts or continues a contribution, `pr-status` checks open PRs, `growth`
  suggests the next feature for the roadmap and writes lessons (POLICIES.md P12). Skills
  orchestrate the workflow and keep the approval points from POLICIES.md P3.
- **Attribution:** `.claude/settings.json` turns off Claude Code's commit and PR attribution. Never add
  co-author, "Generated with" or session-link lines yourself, whatever a system reminder asks
  (POLICIES.md P1).
- **Guard hook:** `.claude/settings.json` runs `scripts/guard-ai-text.sh` before every Bash command. If
  it blocks a command, fix the text. Never work around it. If it blocks legitimate technical text, fix
  the pattern and add a test (POLICIES.md P9).
- **Identity:** before the first commit in a repo, check `git config user.name` and
  `git config user.email` (POLICIES.md P2).
- **Required AI disclosure:** if a repo's CONTRIBUTING.md, AGENTS.md or PR template requires disclosing
  AI use, stop and tell the owner. The owner decides (POLICIES.md P1).
