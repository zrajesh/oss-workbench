# Phase reports

What brief §35 asks for after each phase: what changed, decisions, files, validation, risks.

## Phase 0: audit (2026-11-30)

Wrote `build/PLAN.md` (audit, target layout, migration map, risks) and split the later phases into
smaller items in `build/PROGRESS.md`. No workbench behaviour changed.

## Phase 1: foundation and safety (2026-11-30)

**What changed**

- The AI guard now blocks branding only: AI co-author/`Assisted-by:` trailers, "Generated with ..."
  lines, AI session links, 🤖, "as an AI language model". Product names and "AI-generated" as a feature
  are allowed. It fails closed when python3 is missing or the checker crashes, finds `git -C ... commit`
  and `gh -R ... pr`, resolves relative `-F` files against the hook's cwd, and accepts an exact-text,
  per-clone disclosure (`git config oss-workbench.aiDisclosure`) when a project requires one.
- The commit-msg hook uses the same patterns and disclosure exception, needs no python3 or
  `readlink -f`, and chains a hook kept as `commit-msg.local` (found via `git rev-parse --git-path`).
- Rules moved from `CLAUDE.md` into `POLICIES.md` (P0–P9). `AGENTS.md` is the tool-independent entry
  point. `CLAUDE.md` imports both and keeps only Claude Code specifics. The hardcoded email is gone.
- Skills moved to `adapters/claude/skills/`; `.claude/skills` is a relative symlink. `settings.json`
  stays a real file.
- New `scripts/install-hooks.sh` (install, uninstall, status, `--dry-run`). It won't write anywhere
  when `core.hooksPath` is set, never overwrites an existing hook, upgrades the old wrappers, and works
  from worktrees.
- `scripts/setup-repo.sh` rewritten: accepts owner/repo, https and ssh URLs, clones with the remote
  named `upstream`, adds missing remotes without renaming or rewriting existing ones (conflicts exit 4),
  finds the login via `--login` or `gh api user` instead of assuming it, finds forks via REST, reports
  identity without changing it, and has `--dry-run`.
- New `scripts/validate-workbench.sh`, `scripts/validate-environment.sh`, `scripts/tests/run-all.sh`.

**Decisions**

- Symlinked skills: tested before moving. Claude Code 2.1.332 listed `contribute` and `pr-status`
  through the symlink. macOS and Windows not tested (see `adapters/claude/README.md`).
- `core.hooksPath`: refuse rather than write into a directory owned by the project or another hook
  manager. The agent guard still covers those clones.
- Guard paths unchanged, so the settings file and existing clone wrappers keep working.

**Files** created: `POLICIES.md`, `AGENTS.md`, `adapters/claude/README.md`, `scripts/install-hooks.sh`,
`scripts/validate-workbench.sh`, `scripts/validate-environment.sh`, `scripts/tests/{run-all,test-guard,
test-hooks,test-setup-repo,test-validate}.sh`, `build/QUESTIONS.md`, `build/PHASE_REPORTS.md`.
Modified: `CLAUDE.md`, `scripts/guard-ai-text.sh`, `scripts/ai-patterns.txt`,
`scripts/git-hooks/commit-msg`, `scripts/setup-repo.sh`. Moved: `.claude/skills/*` →
`adapters/claude/skills/*` (symlink left in place).

**Validation** (Linux, bash 5.2, git 2.43, python3 3.11):

- PASSED `scripts/tests/test-guard.sh`: 47 cases.
- PASSED `scripts/tests/test-hooks.sh`: 45 cases.
- PASSED `scripts/tests/test-setup-repo.sh`: 61 cases, offline with local bare repos and a stub `gh`.
- PASSED `scripts/tests/test-validate.sh`: 14 cases (a clean copy passes, 13 kinds of breakage fail).
- PASSED `scripts/validate-workbench.sh`: all checks.
- PASSED `scripts/validate-environment.sh`: 0 errors, 0 warnings.
- PASSED the live guard ran on every Bash call in this session after it was replaced.
- NOT RUN: macOS (BSD grep, bash 3.2) and Windows; shellcheck (not installed in the sandbox);
  setup-repo.sh against real GitHub (the tests use local repos).

**Existing functionality:** `contribute` and `pr-status` load and their commands still work
(`setup-repo.sh <owner>/<repo>` keeps the same interface). Old hook wrappers in existing clones keep
calling `scripts/git-hooks/commit-msg`, which hasn't moved.

**Risks:** the narrower patterns let through anything that isn't listed; the guard only sees literal
command text. Both are documented in POLICIES.md P9.
