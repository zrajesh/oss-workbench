# Claude Code adapter

Claude Code only reads project settings and skills from `.claude/`. This adapter keeps the
Claude-specific pieces in one place and wires them into `.claude/`:

| In `.claude/` | What it is |
|---|---|
| `skills` | Relative symlink to `adapters/claude/skills/`. The skills live here. |
| `settings.json` | A real file, not a symlink, so the guard hook can't be lost to a broken link. It turns off attribution and runs `scripts/guard-ai-text.sh` before every Bash command. |
| `settings.local.json` | Personal, git-ignored. Not part of the workbench. |

Skills orchestrate the tool-independent rules in `AGENTS.md` and `POLICIES.md`. They don't restate
them.

## Verified

- 2026-11-30, Claude Code 2.1.332 on Linux: all five skills (`contribute`, `discover`, `investigate`,
  `pr-status`, `review`) load through the symlinked `.claude/skills` (checked with `claude -p`, which
  listed them).
- 2026-11-30, macOS (GitHub Actions `macos-latest`): git checks `.claude/skills` out as a working
  symlink, checked by `validate-workbench.sh` in CI. Claude Code itself loading skills on macOS is
  NOT RUN; it reads the same directory, so it's expected to work. On Windows without
  symlink support git writes a plain text file instead, and the skills won't load.

## If the symlink ever breaks

`scripts/validate-workbench.sh` checks that `.claude/skills` resolves to `adapters/claude/skills`. To
repair it by hand:

```bash
rm .claude/skills && ln -s ../adapters/claude/skills .claude/skills
```
