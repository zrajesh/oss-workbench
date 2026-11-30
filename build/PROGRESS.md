# Build progress

Status: IN PROGRESS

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
- [ ] validate-workbench.sh (files, refs, links, syntax, exec bits, .gitignore, privacy scan, guard
      tests), validate-environment.sh (git, gh, python3, auth), `scripts/tests/run-all.sh`

## Phase 2: repository intelligence
- [ ] templates/repository-context.md (freshness metadata) and repository-health.md; richer
      contributions/_TEMPLATE_CONTEXT.md; workflows/understand-repository.md (onboarding, health,
      targeted refresh)
- [ ] workflows/discover-issues.md and evaluate-issue.md with the §7 rubric, confidence,
      recommendations and competition check; templates/issue-evaluation.md
- [ ] Discover skill; read-only dry run of discovery and evaluation against a real public repo, result
      recorded under notes/ with what was and wasn't verified

## Phase 3: engineering investigation
- [ ] workflows/investigate-issue.md, templates/issue-investigation.md
- [ ] workflows/understand-architecture.md, templates/architecture-notes.md,
      workflows/plan-implementation.md, templates/implementation-plan.md
- [ ] Investigate skill

## Phase 4: engineering execution
- [ ] workflows/implement-change.md and validate-change.md, templates/validation-report.md
- [ ] workflows/review-change.md, templates/review-report.md, review skill

## Phase 5: PR and maintainer collaboration
- [ ] workflows/prepare-pr.md, handle-review.md, follow-up.md; templates/pr-description.md
- [ ] CONTRIBUTING_WORKFLOW.md (lifecycle, gates, request-to-workflow routing)
- [ ] Rewrite contribute and pr-status skills to orchestrate the workflows (REST fallbacks for gh)

## Phase 6: long-term learning
- [ ] templates/contribution-log.md, contributions/_TEMPLATE_LOG.md, workflows/learn-from-contribution.md,
      notes/README.md with engineering-learnings/ and patterns/
- [ ] Migrate the ntfy CONTEXT.md, 1063.md and the getting-started note to the new formats without
      losing content; extract learnings

## Phase 7: polish
- [ ] README rewrite, SECURITY.md threat model, CHANGELOG.md, adapters/codex only if useful
- [ ] Full validation: all tests, validate-workbench.sh, link and reference checks, privacy scan
- [ ] FINAL_REPORT.md, then the finishing steps in RUNBOOK.md

## Run log
<!-- One line per run: UTC date, items finished, anything half-done. -->
