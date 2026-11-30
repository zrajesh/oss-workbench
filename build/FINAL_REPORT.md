# Workbench v2: final report

The end-of-build summary that `build/BRIEF.md` §35 asks for. Written 2026-11-30 at the end of the
build on `main`. Per-phase detail, including the files each phase touched, is in
[PHASE_REPORTS.md](PHASE_REPORTS.md); the audit and migration map are in [PLAN.md](PLAN.md).

## Final architecture

```text
oss-workbench/
├── README.md                  front door
├── AGENTS.md                  canonical, tool-independent agent instructions
├── POLICIES.md                the rules, P0–P9 (single source of truth)
├── CONTRIBUTING_WORKFLOW.md   lifecycle map: stages, outputs, gates, claim step, request routing
├── CLAUDE.md                  Claude Code entry point: imports AGENTS.md and POLICIES.md, Claude specifics only
├── SECURITY.md                trust boundaries and threat model
├── CHANGELOG.md
├── workflows/                 13 stage workflows (inventory below)
├── templates/                 10 report and record templates
├── scripts/
│   ├── setup-repo.sh          clone, remotes, guard install, context file; --dry-run
│   ├── install-hooks.sh       commit-msg guard install / uninstall / status; --dry-run
│   ├── guard-ai-text.sh       agent PreToolUse guard (path unchanged since v1)
│   ├── ai-patterns.txt        branding patterns shared by both guards
│   ├── git-hooks/commit-msg   per-clone commit guard (path unchanged since v1)
│   ├── validate-workbench.sh  self-check
│   ├── validate-environment.sh
│   └── tests/                 run-all.sh, test-guard.sh, test-hooks.sh, test-setup-repo.sh, test-validate.sh
├── adapters/claude/           README (how .claude/ is wired) and skills/{contribute,discover,investigate,review,pr-status}
├── .claude/                   settings.json (real file) and skills -> ../adapters/claude/skills (symlink)
├── contributions/             _TEMPLATE_CONTEXT.md and _TEMPLATE_LOG.md (symlinks to templates/), binwiederhier__ntfy/
├── notes/                     README.md, dated notes, engineering-learnings/, patterns/
├── build/                     brief, runbook, plan, progress, phase reports, questions, this report
└── repos/                     git-ignored clones
```

How the pieces relate: policies live once in `POLICIES.md`; `AGENTS.md` says how any agent behaves
and where things are; each workflow owns one stage's method and gate; templates hold the report
formats; skills only route requests to workflows and mark the approval points; per-repository facts
live in that repository's `CONTEXT.md`, and one issue's history in its log. Adding a workflow means a
new file in `workflows/`, a row in `CONTRIBUTING_WORKFLOW.md`, and optionally a line in a skill.

## Feature and workflow inventory

| Stage | Workflow | Template | Skill |
|---|---|---|---|
| Discover | `discover-issues.md` | `issue-evaluation.md` (short form) | `discover` |
| Evaluate | `evaluate-issue.md` (100-point rubric, hard stops, confidence, competition check) | `issue-evaluation.md` | `discover`, `contribute` |
| Assess the repository | `understand-repository.md` (onboarding, freshness refresh, health) | `repository-context.md`, `repository-health.md` | `investigate`, `contribute` |
| Investigate | `investigate-issue.md` (reproduction, root cause, ownership statement) | `issue-investigation.md` | `investigate` |
| Architecture | `understand-architecture.md` | `architecture-notes.md` | `investigate` |
| Plan | `plan-implementation.md` | `implementation-plan.md` | `investigate` |
| Claim | section in `CONTRIBUTING_WORKFLOW.md` | (in the log) | `contribute` |
| Implement | `implement-change.md` (test first, proven both ways) | (commits) | `contribute` |
| Validate | `validate-change.md` (PASSED / FAILED / PRE-EXISTING FAILURE / NOT RUN / BLOCKED) | `validation-report.md` | `review` |
| Review | `review-change.md` (severity, verdict) | `review-report.md` | `review` |
| Prepare and publish PR | `prepare-pr.md` (approval of the exact action) | `pr-description.md` | `contribute` |
| Maintainer review | `handle-review.md` (six feedback classes) | (feedback table in the log) | `pr-status` |
| Follow-up | `follow-up.md` (one nudge, outcomes, stale claims) | (status line in the log) | `pr-status` |
| Learn | `learn-from-contribution.md` | `contribution-log.md` | `contribute`, `pr-status` |

Safety features: two AI-branding guards with a per-clone exception for disclosures a project requires;
the agent guard fails closed without python3; `setup-repo.sh` never renames or rewrites existing
remotes; `install-hooks.sh` never overwrites a hook and refuses to write when `core.hooksPath` is set;
identity read from git config and `gh api user`, never hardcoded; a privacy scan in the self-check.

## Setup

```bash
gh auth login
git clone https://github.com/zrajesh/oss-workbench.git && cd oss-workbench
scripts/validate-environment.sh
scripts/validate-workbench.sh
scripts/setup-repo.sh --dry-run <owner>/<repo>   # then without --dry-run
```

On a machine that already has the workbench, `git pull` is enough. Existing clones keep working:
their hook wrappers call `scripts/git-hooks/commit-msg`, which hasn't moved. Run
`scripts/install-hooks.sh status repos/<owner>/<repo>` to see each clone's guard state.

## Usage examples

Start `claude` in the workbench and ask in plain words:

- "Find good Go backend issues for me" → `discover`: three to five evaluated candidates with scores and
  competition evidence.
- "Evaluate binwiederhier/ntfy#1602" → a scored recommendation (the dry run gave 71, "worth
  investigating").
- "Investigate this bug" / "prepare an implementation plan" → `investigate`: reports appended to the
  issue log.
- "Contribute to owner/repo#123" → `contribute`: stage by stage, stopping for approval before the
  claim comment and before the push and PR.
- "Review my diff like a maintainer" → `review`: validation report with real output, then a verdict.
- "Any updates on my PRs?" → `pr-status`: one line per PR, drafted replies or one nudge for approval.

## Validation report

First run on 2026-11-30 in the Linux cloud sandbox (bash 5.2.21, git 2.43.0, python3 3.11.18, gh
2.89.0, Claude Code 2.1.332), then again after the v2.1 hardening (CHANGELOG.md), which followed two
independent reviews (one of the scripts, one of the workflows; 14 and 18 findings, all fixed) and the
first macOS runs.

| Check | Status | Evidence |
|---|---|---|
| `scripts/tests/run-all.sh` (Linux sandbox) | PASSED | test-guard 86, test-hooks 49, test-setup-repo 67, test-validate 15; 0 failed |
| CI on Linux (GitHub Actions `ubuntu-latest`) | PASSED | `.github/workflows/validate.yml`: all script tests and `validate-workbench.sh` |
| CI on macOS with stock `/bin/bash` 3.2.57 and BSD tools | PASSED | Same suite with `/bin:/usr/bin` first on PATH. The first macOS run failed (bash 3.2 couldn't parse `validate-workbench.sh`); fixed and re-run |
| shellcheck 0.11 at warning level | PASSED | All scripts clean; tests clean apart from SC2034 on variables used inside `eval` strings. Also runs in CI |
| `scripts/validate-workbench.sh` | PASSED | All checks, exit 0 |
| `scripts/validate-environment.sh` | PASSED | 0 errors, 0 warnings |
| Skills load through the symlink | PASSED | `claude -p` listed contribute, discover, investigate, pr-status, review |
| Live agent guard | PASSED | Blocked real Bash commands in this session containing branded text, before and after the v2.1 guard went live |
| commit-msg hook in a real clone | PASSED | In `repos/binwiederhier/ntfy`, a commit under the sandbox's AI-tool noreply identity was refused; no commit was created |
| `setup-repo.sh` against real GitHub | PASSED | Cloned ntfy, installed the hook, found the default branch, reused the existing CONTEXT.md, exit 0. The fork check was refused by this sandbox and reported as a warning rather than "no fork" |
| Every read-only `gh api` call in the workflows | PASSED | `scripts/check-github-api.sh` in GitHub Actions against ntfy PR #2255 (`.github/workflows/github-api.yml`, also weekly). Locally the per-repository calls are refused by this sandbox's scope |
| Discovery and evaluation on real data | PASSED | `notes/discovery-2026-11-30.md` |
| Claude Code loading skills on macOS | NOT RUN | Needs Claude Code with a login on a Mac; git checks the symlink out correctly there (CI) |
| Windows | NOT SUPPORTED | Skills rely on a symlink; see adapters/claude/README.md |
| Publishing steps (claim, fork, push, PR, replies) with the v2 workflows | NOT RUN | Public actions need the owner's approval of each one; they'll first run on the next real contribution |

Existing functionality: `contribute` and `pr-status` keep their names and triggers; `setup-repo.sh
<owner>/<repo>` keeps its interface; `.claude/settings.json` and the guard paths are unchanged; the ntfy
records were migrated with every fact kept (checked with `git diff` for removed lines).

## Known limitations

These are design limits, not open defects:

- The guards see the command text and the files a command names, so text built at run time (variables,
  command substitution, an editor) can slip past the agent guard; the commit-msg hook still checks
  commits. They catch accidents, not deliberate workarounds.
- The evaluation rubric's weights are a judgment aid; recalibrate them after a few real outcomes.
- The workflows are documents an agent follows; the gates are enforced by the agent and the approval
  points, not by code.
- The publishing steps have been checked command by command (REST calls in CI, guard tests on PR body
  files) but not yet end to end on a real PR under v2.

## Recommended next improvements

1. On the laptop: run `scripts/validate-environment.sh` once (it checks python3 actually runs, which
   matters for the macOS stub) and ask Claude Code to list its skills.
2. Run `pr-status` on ntfy PR #2255 to exercise the REST calls for real; it's due a check around
   2026-12-14 anyway.
3. Take one new issue through the whole lifecycle (ntfy#1602 is the evaluated candidate) and adjust the
   workflows where they were too heavy or missed something.
4. After three or four evaluations with known outcomes, recalibrate the rubric weights.
5. Keep CI green: it runs on every push to main.
6. Review the decisions in [QUESTIONS.md](QUESTIONS.md).
