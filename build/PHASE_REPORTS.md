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

## Phase 2: repository intelligence (2026-11-30)

**What changed:** `templates/repository-context.md` (now the canonical context template, with
freshness metadata and VERIFIED/UNVERIFIED commands; `contributions/_TEMPLATE_CONTEXT.md` is a symlink
to it and `setup-repo.sh` reads it directly), `templates/repository-health.md`,
`workflows/understand-repository.md` (first-time onboarding, targeted refresh against the recorded
upstream SHA, health check), `workflows/discover-issues.md`, `workflows/evaluate-issue.md` (rubric with
per-dimension bands, hard stops, confidence, recommendations, competition check),
`templates/issue-evaluation.md`, and the `discover` skill.

**Decisions:** one context template, not two copies. Discovery returns three to five evaluated
candidates rather than long lists. Hard stops override scores. Health is judged against the project's
own cadence and on whether outside PRs get merged.

**Validation:**
- PASSED read-only dry run against real public data (`notes/discovery-2026-11-30.md`): re-checked the
  two ntfy fallback issues from the first session. It found that #1981 already had a PR the maintainer
  declined (a hard stop the earlier note missed) and scored #1602 at 71, with its root cause verified
  in code.
- PASSED `scripts/validate-workbench.sh` (links and references to the new files resolve), all tests.
- PASSED the `discover` skill registered in the running Claude Code session.
- NOT RUN: per-repository `gh api repos/O/R/...` calls (refused in the sandbox for repos outside its
  scope; they need a normal `gh` login). Comments were read from the web pages instead, as secondary
  evidence. The issue timeline call in `evaluate-issue.md` is untested.

**Risks:** the rubric's bands are judgment aids. Their usefulness shows only over several real
evaluations, so recalibrate after the next few.

## Phase 3: engineering investigation (2026-11-30)

**What changed:** `workflows/investigate-issue.md` and `templates/issue-investigation.md` (reported,
reproduced, root cause and unknowns kept separate; an ownership statement; stop when already fixed or
the evidence is insufficient), `workflows/understand-architecture.md` and
`templates/architecture-notes.md` (scaled to the change; backend, frontend, database and AI
checklists), `workflows/plan-implementation.md` and `templates/implementation-plan.md` (alternatives,
files, tests, compatibility, out of scope, when the owner or maintainer must agree), and the
`investigate` skill.

**Decisions:** investigation, architecture notes and plan all go into the one issue log rather than
separate files, so a contribution's history stays in one place. The skill routes requests to workflows
and enforces their order; it holds no methodology of its own.

**Validation:** PASSED `scripts/validate-workbench.sh` (skill front matter, links, references). The
investigation steps were exercised informally in the Phase 2 dry run (ntfy#1602: code path and Go
stdlib cause verified). NOT RUN: a full investigation of a new issue end to end; that needs a real
contribution.

## Phase 4: engineering execution (2026-11-30)

**What changed:** `workflows/implement-change.md` (protect existing work, branch from current
upstream, baseline, regression test first and proven both ways, smallest change in the owning layer,
commits in the project's style), `workflows/validate-change.md` and `templates/validation-report.md`
(PASSED / FAILED / PRE-EXISTING FAILURE / NOT RUN / BLOCKED with exact commands and output, diff
review checklist), `workflows/review-change.md` and `templates/review-report.md` (correctness,
architecture, compatibility, testing, security, maintainability, project fit; severity; verdict), and
the `review` skill.

**Decisions:** validation and review share one skill because they run back to back and review needs
the validation evidence. An agent reviewer counts as independent only when given the diff and the
issue, not the author's conclusions.

**Validation:** PASSED `scripts/validate-workbench.sh`. The workbench's own scripts were built the way
these workflows describe (tests written and watched failing before fixes, e.g. the `install-hooks.sh`
spaced-path STALE bug found by `test-hooks.sh`). NOT RUN: the workflows on a real upstream
contribution.

## Phase 5: PR and maintainer collaboration (2026-11-30)

**What changed:** `workflows/prepare-pr.md` and `templates/pr-description.md` (re-read the project's PR
rules, compare with recently merged PRs, rebase, check commits, write title and body in the project's
style, self-check against POLICIES.md P5, show the exact target, text and commands, publish only as
approved), `workflows/handle-review.md` (collect reviews over REST, classify each comment as required
correction, clarification, optional suggestion, alternative design, possible misunderstanding or bot
output, fix and re-validate, approved replies), `workflows/follow-up.md` (status per PR, CI waiting on
maintainer approval, one nudge after about two weeks, outcomes for merged, closed and abandoned PRs,
stale claims), `CONTRIBUTING_WORKFLOW.md` (the lifecycle table with outputs and gates, the claim step,
request-to-workflow routing, what to do when a request skips a stage), and rewritten `contribute` and
`pr-status` skills that route to these workflows instead of carrying their own instructions.

**Decisions:** claiming an issue has no workflow file of its own; it's a short section in
`CONTRIBUTING_WORKFLOW.md` because it's five steps and sits between planning and implementation.
The skills keep their names and triggers, so the owner's daily use doesn't change. They no longer
hardcode the GitHub login (`gh api user --jq .login`). Workflows give REST calls, which work where
GraphQL is refused, and the skills note that porcelain still works on the laptop. The link from
`follow-up.md` to the learning workflow is added in Phase 6, when that file exists.

**Validation:** PASSED `scripts/validate-workbench.sh` (all checks, all four test suites). PASSED
`claude -p` with Claude Code 2.1.332 listed all five skills, including the rewritten `contribute` and
`pr-status`, through the `.claude/skills` symlink. PASSED `gh api -X GET search/issues -f
q='author:zrajesh type:pr state:open'` returned ntfy#2255. BLOCKED: the per-PR REST calls in
`follow-up.md` (pulls, reviews, comments, check-runs, actions/runs) returned HTTP 403 because this
cloud session's GitHub access is scoped to the workbench repo, and cross-fork `compare` is refused by
the session proxy; they need a run on the owner's laptop. NOT RUN: an actual PR preparation or review
reply end to end; that needs a real contribution and the owner's approval.

## Phase 6: long-term learning (2026-11-30)

**What changed:** `templates/contribution-log.md` (header with dates and a status line kept current,
stage reports appended below, maintainer feedback table, outcome, learning, optional career notes),
`contributions/_TEMPLATE_LOG.md` (symlink to it, like `_TEMPLATE_CONTEXT.md`),
`workflows/learn-from-contribution.md` (record the real outcome, compare plan and result, update
CONTEXT.md, extract only reusable lessons, improve the workbench), and `notes/README.md` describing
session notes, discovery notes, `notes/engineering-learnings/` and `notes/patterns/`. The `follow-up`
workflow, `CONTRIBUTING_WORKFLOW.md` and both orchestrating skills now point to the learning step.

**Migration:** `contributions/binwiederhier__ntfy/CONTEXT.md` moved to the repository-context layout
(freshness section added: the upstream SHA wasn't recorded in the first session, so it says so; every
command, quirk, convention and maintainer note kept, checked with `git diff` for removed lines).
`1063.md` moved to the contribution-log layout with its status, problem, fix, tests and scope note
intact, plus an empty feedback table, outcome "still open" and a partial learning section. The
getting-started note is unchanged apart from a dated "Later updates" line pointing to POLICIES.md and
the extracted pattern. Two lessons were extracted from real history:
`notes/engineering-learnings/regex-widening-keeps-rejections.md` (from #1063) and
`notes/patterns/check-open-prs-before-picking.md` (from the repository comparison).

**Validation:** PASSED `scripts/validate-workbench.sh` (required files now include the log template
and its symlink; links in the migrated files resolve; all four test suites). NOT RUN: the learning
workflow at the end of a real contribution; PR #2255 is still open.

## Phase 7: polish (2026-11-30)

**What changed:** `README.md` rewritten as the front door (what it is, why, layout, setup, usage
examples, approval gates, repository context, AI use, validation, limitations, security);
`SECURITY.md` with trust boundaries and a threat table (prompt injection, hostile code, credentials,
publishing without consent, misattributed authorship, suppressed disclosures, local data loss, private
information, stale context); `CHANGELOG.md`. `validate-workbench.sh` now also requires
`CONTRIBUTING_WORKFLOW.md`, `SECURITY.md` and the contribution-log template. The README no longer
hardcodes a local path.

**Decisions:** no `adapters/codex/`. Codex and most other agents read `AGENTS.md` at the repository
root directly, so an adapter file would only repeat a pointer.

**Validation (2026-11-30, Linux, this cloud sandbox):**
- PASSED `scripts/tests/run-all.sh`: test-guard 50 passed, test-hooks 45 passed, test-setup-repo 61
  passed, test-validate 14 passed, 0 failed.
- PASSED `scripts/validate-workbench.sh`: required files (21), `.claude/skills` symlink, five skills
  well-formed, settings.json (attribution off, guard wired), `bash -n` on 11 scripts, exec bits,
  `.gitignore`, no tracked clones, CLAUDE.md imports, local Markdown links, path references, privacy
  scan, tests. Exit 0.
- PASSED `scripts/validate-environment.sh`: bash 5.2.21, git 2.43.0, python3 3.11.18, gh 2.89.0
  authenticated, identity set, no global `core.hooksPath`, skills symlink working. Exit 0.
- PASSED live guard: a Bash command containing an AI co-author trailer was blocked by the PreToolUse
  hook in this session before it ran.
- PASSED `claude -p` (Claude Code 2.1.332) listed all five skills through the symlink (Phase 5).
- PASSED consistency greps: no "CLAUDE.md Rule N" references left outside `build/`; the GitHub login
  appears only as a fact (CLAUDE.md, POLICIES.md, README clone URL, contribution records); no
  em-dashes in the workbench docs.
- NOT RUN: macOS and Windows; `shellcheck` (not installed); per-repository `gh api` calls against
  other repositories (refused by this session's GitHub scope); a full contribution cycle with the new
  workflows.
