# Build progress

Status: DONE

The first run turns Phase 0 into `build/PLAN.md` and may split later phases into finer items here.
Keep the items small enough that each one can be finished and pushed within a single run.

## Phase 0: audit
- [x] Read every tracked file and the reference repo (brief §32). Write `build/PLAN.md` with the audit
      (§35 list), the target layout, and a file-by-file migration map
- [x] Refine the item lists for phases 1–7 below to match the plan

## Phase 1: foundation and safety
- [x] AI guard: branding-only patterns, fail closed without python3, per-clone disclosure exception
      (`oss-workbench.aiDisclosure`), `scripts/tests/test-guard.sh` covering both guards
- [x] POLICIES.md (rules moved from CLAUDE.md), AGENTS.md (canonical), slim CLAUDE.md that imports
      AGENTS.md (remove the hardcoded email); `build/QUESTIONS.md` started
- [x] Claude adapter: test whether the CLI loads skills through a symlinked `.claude/skills`; move
      skills to `adapters/claude/skills/` only if it does, otherwise document `.claude/` as the adapter
- [x] `scripts/install-hooks.sh` (install/uninstall/status, core.hooksPath, chain without overwriting,
      paths with spaces) and `scripts/tests/test-hooks.sh`
- [x] setup-repo.sh rewrite: owner/repo or URL, existing clone and remote detection, never rename or
      overwrite remotes silently, fork via REST, identity from git config, `--dry-run`, uses
      install-hooks.sh; `scripts/tests/test-setup-repo.sh` (offline, local bare repos)
- [x] validate-workbench.sh (files, refs, links, syntax, exec bits, .gitignore, privacy scan, guard
      tests), validate-environment.sh (git, gh, python3, auth), `scripts/tests/run-all.sh`

## Phase 2: repository intelligence
- [x] templates/repository-context.md (freshness metadata) and repository-health.md; richer
      contributions/_TEMPLATE_CONTEXT.md; workflows/understand-repository.md (onboarding, health,
      targeted refresh)
- [x] workflows/discover-issues.md and evaluate-issue.md with the §7 rubric, confidence,
      recommendations and competition check; templates/issue-evaluation.md
- [x] Discover skill; read-only dry run of discovery and evaluation against a real public repo, result
      recorded under notes/ with what was and wasn't verified

## Phase 3: engineering investigation
- [x] workflows/investigate-issue.md, templates/issue-investigation.md
- [x] workflows/understand-architecture.md, templates/architecture-notes.md,
      workflows/plan-implementation.md, templates/implementation-plan.md
- [x] Investigate skill

## Phase 4: engineering execution
- [x] workflows/implement-change.md and validate-change.md, templates/validation-report.md
- [x] workflows/review-change.md, templates/review-report.md, review skill

## Phase 5: PR and maintainer collaboration
- [x] workflows/prepare-pr.md, handle-review.md, follow-up.md; templates/pr-description.md
- [x] CONTRIBUTING_WORKFLOW.md (lifecycle, gates, request-to-workflow routing)
- [x] Rewrite contribute and pr-status skills to orchestrate the workflows (REST fallbacks for gh)

## Phase 6: long-term learning
- [x] templates/contribution-log.md, contributions/_TEMPLATE_LOG.md, workflows/learn-from-contribution.md,
      notes/README.md with engineering-learnings/ and patterns/
- [x] Migrate the ntfy CONTEXT.md, 1063.md and the getting-started note to the new formats without
      losing content; extract learnings

## Phase 7: polish
- [x] README rewrite, SECURITY.md threat model, CHANGELOG.md, adapters/codex only if useful
- [x] Full validation: all tests, validate-workbench.sh, link and reference checks, privacy scan
- [x] FINAL_REPORT.md, then the finishing steps in RUNBOOK.md

## Run log
<!-- One line per run: UTC date, items finished, anything half-done. -->
- 2026-11-30 19:28–20:00 UTC: finished Phase 5 (prepare-pr, handle-review, follow-up, CONTRIBUTING_WORKFLOW.md, contribute and pr-status rewrites), Phase 6 (contribution log, learning workflow, notes structure, ntfy migration) and Phase 7 (README, SECURITY.md, CHANGELOG.md, full validation, FINAL_REPORT.md). Status set to DONE.
- 2026-11-30 20:00 UTC: opened https://github.com/zrajesh/oss-workbench/issues/1 (Workbench v2 build finished).
- 2026-11-30 (owner-requested hardening): independent script and workflow reviews (14 and 18 findings) all fixed with tests; CI added on Linux and stock macOS bash 3.2 plus shellcheck; gh api calls verified in Actions; setup-repo.sh run against real GitHub; commit-msg hook now blocks AI tool identities. See CHANGELOG.md v2.1 and FINAL_REPORT.md.
