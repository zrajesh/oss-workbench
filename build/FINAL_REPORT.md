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

Run on 2026-11-30 in the Linux cloud sandbox (bash 5.2.21, git 2.43.0, python3 3.11.18, gh 2.89.0,
Claude Code 2.1.332).

| Check | Status | Evidence |
|---|---|---|
| `scripts/tests/run-all.sh` | PASSED | test-guard 50 passed, test-hooks 45 passed, test-setup-repo 61 passed, test-validate 14 passed, 0 failed |
| `scripts/validate-workbench.sh` | PASSED | required files (21), skills symlink, 5 skills well-formed, settings.json guard wired, `bash -n` on 11 scripts, exec bits, .gitignore, no tracked clones, CLAUDE.md imports, Markdown links, path references, privacy scan, tests; "all checks passed", exit 0 |
| `scripts/validate-environment.sh` | PASSED | 0 errors, 0 warnings |
| Skills load through the symlink | PASSED | `claude -p` listed contribute, discover, investigate, pr-status, review |
| Live agent guard | PASSED | A Bash command containing an AI co-author trailer was blocked by the PreToolUse hook before running |
| Discovery and evaluation on real data | PASSED | `notes/discovery-2026-11-30.md`: found a hard stop on ntfy#1981 that the first session missed; root cause of #1602 verified in code |
| Follow-up REST calls | PASSED in part | `search/issues` found ntfy PR #2255 |
| Per-repository `gh api` calls (pulls, reviews, check-runs, timelines) | BLOCKED | HTTP 403: this session's GitHub access is scoped to the workbench repository; cross-fork compare refused by the proxy |
| `setup-repo.sh` against real GitHub | NOT RUN | Tests use local bare repositories and a stub `gh` |
| macOS, Windows | NOT RUN | Only Linux available |
| shellcheck | NOT RUN | Not installed in the sandbox |
| A full contribution with the v2 workflows | NOT RUN | Needs a real issue and the owner's approvals |

Existing functionality: `contribute` and `pr-status` keep their names and triggers; `setup-repo.sh
<owner>/<repo>` keeps its interface; `.claude/settings.json` and the guard paths are unchanged; the ntfy
records were migrated with every fact kept (checked with `git diff` for removed lines).

## Known limitations

- Untested on macOS, which is the owner's main machine. The scripts avoid GNU-only flags, but bash 3.2
  and BSD tools haven't been exercised. Windows without symlink support won't load the skills.
- The guards see literal command text and named body files only, so they catch accidents, not
  deliberate workarounds, and the narrower patterns let through anything not listed.
- The evaluation rubric's weights haven't been calibrated against real outcomes yet.
- The workflows are documents an agent follows; nothing enforces the stage gates mechanically.
- Per-repository REST calls in the workflows were written from the GitHub API documentation and the
  sandbox couldn't run them; the first real `pr-status` run on the laptop is their real test.

Given the untested macOS path and the lack of a full contribution cycle, I wouldn't call this
production-ready yet. It's ready for daily use with those checks done first.

## Recommended next improvements

1. On the laptop: run `scripts/validate-environment.sh`, `scripts/validate-workbench.sh` and
   `scripts/tests/run-all.sh` under macOS bash and fix anything BSD-specific.
2. Run `pr-status` on ntfy PR #2255 to exercise the REST calls for real; it's due a check around
   2026-12-14 anyway.
3. Take one new issue through the whole lifecycle (ntfy#1602 is the evaluated candidate) and adjust the
   workflows where they were too heavy or missed something.
4. After three or four evaluations with known outcomes, recalibrate the rubric weights.
5. Add shellcheck to the validation when it's available, and consider a CI workflow on this repository
   that runs `validate-workbench.sh` on push.
6. Review the decisions in [QUESTIONS.md](QUESTIONS.md).
