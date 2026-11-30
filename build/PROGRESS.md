# Build progress

Status: IN PROGRESS

The first run turns Phase 0 into `build/PLAN.md` and may split later phases into finer items here.
Keep the items small enough that each one can be finished and pushed within a single run.

## Phase 0: audit
- [x] Read every tracked file and the reference repo (brief §32). Write `build/PLAN.md` with the audit
      (§35 list), the target layout, and a file-by-file migration map
- [ ] Refine the item lists for phases 1–7 below to match the plan

## Phase 1: foundation and safety
- [ ] AGENTS.md (canonical), POLICIES.md, slim CLAUDE.md (remove the hardcoded email)
- [ ] Claude adapter layout with `.claude/` still working
- [ ] AI guard: separate branding from required disclosure, add a pattern file review, add tests
- [ ] setup-repo.sh: owner/repo or URL, safe remotes, identity checks from git config, dry run, tests
- [ ] Hook install: respect core.hooksPath, chain existing hooks, uninstall path, tests
- [ ] validate-workbench.sh (first version) and validate-environment.sh

## Phase 2: repository intelligence
- [ ] Repository context and health templates and workflows (with freshness metadata)
- [ ] Discovery and evaluation workflows with scoring rubric and competition check
- [ ] Discover skill; dry-run discovery against real public repos (read-only) and record the result

## Phase 3: engineering investigation
- [ ] Investigation, architecture and planning workflows and templates; investigate skill

## Phase 4: engineering execution
- [ ] Implement and validate workflows, validation report template
- [ ] Review workflow, review report template, review skill

## Phase 5: PR and maintainer collaboration
- [ ] prepare-pr, handle-review and follow-up workflows; pr-description template
- [ ] Update contribute and pr-status skills to orchestrate the workflows

## Phase 6: long-term learning
- [ ] Contribution log template, learn-from-contribution workflow, notes/ structure
- [ ] Migrate the existing ntfy records to the new formats without losing content

## Phase 7: polish
- [ ] README rewrite, threat model, CHANGELOG
- [ ] Full validation: all tests, validate-workbench.sh, link and reference checks, privacy scan
- [ ] FINAL_REPORT.md, then the finishing steps in RUNBOOK.md

## Run log
<!-- One line per run: UTC date, items finished, anything half-done. -->
