# Workbench v2: audit and plan

Phase 0 output for `build/BRIEF.md` §35. Written 2026-11-30 from the state of `main` at `d78348d`.

## 1. Current architecture

The workbench is 13 tracked files (plus `build/`). Everything is Claude Code specific.

| File | What it does | State |
|---|---|---|
| `CLAUDE.md` | All rules: no AI signatures, repo style, etiquette, approval before public actions, layout | Works. Mixes policy, agent behaviour and layout. Hardcodes the owner's personal email address in a public file |
| `README.md` | Short front door, example prompts, new machine setup | Works. Hardcodes a local path, describes only the Claude flow |
| `.claude/settings.json` | Turns off attribution, runs `scripts/guard-ai-text.sh` as a PreToolUse hook on Bash | Works. Must stay working on every push |
| `.claude/skills/contribute/SKILL.md` | One skill for the whole lifecycle: setup, learn repo, vet issue, claim, fix, commit, PR, record | Works. Covers everything in one file, no evaluation scoring, no investigation report, no review stage, hardcodes the GitHub login |
| `.claude/skills/pr-status/SKILL.md` | Checks open PRs, reviews, CI, drafts follow-ups | Works on a normal `gh` login. Uses `gh search` / `gh pr` porcelain (GraphQL) |
| `scripts/ai-patterns.txt` | 9 extended regexes shared by both guards | Too broad: `\banthropic\b`, `claude code`, `claude\.(ai\|com)`, `ai[- ]generated` block ordinary technical text (a commit adding an Anthropic provider, a docs link). No way to allow a required disclosure |
| `scripts/guard-ai-text.sh` | PreToolUse hook. Scans `git commit/tag/notes` and `gh pr/issue/api/release/gist` commands plus any `--body-file`/`-F` file | Works. Fails open if `python3` is missing (exit 127 is not a block). No tests |
| `scripts/git-hooks/commit-msg` | Rejects AI trailers, chains `commit-msg.local` | Works. Same over-broad patterns. Depends on `readlink -f`. No tests |
| `scripts/setup-repo.sh` | Clone to `repos/<owner>/<repo>`, rename origin to upstream, add fork remote, install hook wrapper, check identity, create CONTEXT.md | Works for the happy path. Problems below |
| `contributions/_TEMPLATE_CONTEXT.md` | Per-repo context template | Useful but has no freshness metadata, health, or architecture sections |
| `contributions/binwiederhier__ntfy/CONTEXT.md`, `1063.md` | Real ntfy context and the PR #2255 log | Real history. Must be preserved |
| `notes/2026-11-30-getting-started.md` | Repo comparison, fallback issues, agreed process | Real history. Must be preserved |
| `.gitignore` | Ignores `repos/`, `.DS_Store`, `settings.local.json` | Fine |

## 2. Capabilities worth keeping

- The two-layer AI-signature guard (agent hook + git hook) sharing one pattern file.
- Per-repo `CONTEXT.md` plus one log per issue. This split is right; it needs freshness metadata.
- The etiquette rules: duplicate check, claim before coding, one issue at a time, tests that fail
  without the fix, rebase before push, never merge or force-push, approval before anything public.
- Commit style learned from `git log --no-merges -30` of the upstream default branch.
- `notes/` as dated session write-ups.
- The ntfy context, which already records verified commands, platform quirks and maintainer habits.

## 3. Critical issues

1. **Privacy:** `CLAUDE.md` contains a personal email address in a public repo (§19, §31.4).
2. **Hook install can lose data:** `setup-repo.sh` moves an existing `commit-msg` to `commit-msg.local`
   with `mv`, overwriting any `commit-msg.local` already there. It also writes into `.git/hooks` even
   when `core.hooksPath` points elsewhere, then only warns. There is no uninstall path.
3. **Remote handling:** it renames `origin` to `upstream` without checking what `origin` points at;
   fork detection uses `gh repo view` and falls back to a hardcoded login; no dry run.
4. **Identity:** the check hardcodes `zrajesh` and never checks `user.email`.
5. **Guard false positives and disclosure conflict:** the patterns block ordinary technical content and
   would block a disclosure that a project requires (§18). Nothing distinguishes branding from
   required disclosure.
6. **Guard fails open** when `python3` is missing, silently.
7. **No tests and no self-validation** for any script.
8. **One monolithic skill** with no evaluation, investigation, review or learning stage and no quality
   gates (§5, §22).
9. **Provider lock-in:** methodology lives only in `CLAUDE.md` and Claude skills (§4).

## 4. Target architecture

Adapted from §4. Files are only created when they have content.

```text
oss-workbench/
├── README.md                  front door
├── AGENTS.md                  canonical, tool-independent agent instructions (entry for any agent)
├── CLAUDE.md                  short Claude entry point: imports AGENTS.md, Claude specifics only
├── POLICIES.md                single source of truth for rules (authorship, AI, public actions, git, privacy)
├── CONTRIBUTING_WORKFLOW.md   the lifecycle: stages, gates, which workflow file to open
├── CHANGELOG.md
├── SECURITY.md                threat model and trust boundaries (§27)
├── workflows/                 one .md per lifecycle stage (13 from §4)
├── templates/                 report and record templates (10 from §4)
├── scripts/
│   ├── setup-repo.sh          rewritten, with --dry-run
│   ├── install-hooks.sh       hook install/uninstall/status, split out of setup-repo.sh
│   ├── guard-ai-text.sh       PreToolUse hook (same path, so .claude/settings.json keeps working)
│   ├── ai-patterns.txt        branding patterns only
│   ├── git-hooks/commit-msg
│   ├── validate-workbench.sh
│   ├── validate-environment.sh
│   └── tests/                 plain bash tests: test-guard.sh, test-setup-repo.sh, test-hooks.sh, run-all.sh
├── adapters/
│   ├── claude/                README (how .claude/ maps here), skills/{contribute,discover,investigate,review,pr-status}
│   └── codex/instructions.md  only if it adds something beyond AGENTS.md (likely just a pointer)
├── contributions/             _TEMPLATE_CONTEXT.md, per-repo dirs (existing content kept)
├── notes/                     README.md, dated session notes, engineering-learnings/, patterns/
└── repos/                     git-ignored clones
```

Key decisions:

- **`.claude/` compatibility.** Claude Code loads skills and settings from `.claude/`. Skills move to
  `adapters/claude/skills/` and `.claude/skills` becomes a relative symlink to them, *only if* the
  installed Claude Code CLI is shown to load skills through the symlink in this sandbox. If that can't
  be verified, the real files stay in `.claude/skills/` and `adapters/claude/README.md` documents that
  `.claude/` is the Claude adapter. `.claude/settings.json` stays a real file either way (it is tiny,
  and a broken symlink there would disable the guard). `validate-workbench.sh` checks whichever layout
  is in place.
- **Guard paths stay fixed.** `scripts/guard-ai-text.sh` and `scripts/git-hooks/commit-msg` keep their
  paths, because the settings file and every existing clone's hook wrapper call them.
- **Branding vs disclosure.** `ai-patterns.txt` keeps branding patterns (co-author trailers for AI
  tools, "Generated with", robot emoji, AI vendor noreply addresses). Bare product names
  (`anthropic`, `claude code`, `claude.ai`) and `ai-generated` are dropped as blocking patterns because
  they are ordinary technical words. A required disclosure is allowed per clone through an explicit,
  recorded exception (`git config oss-workbench.aiDisclosure <text>` plus a line in that repo's
  CONTEXT.md), never by a global switch. `POLICIES.md` says the target repo's policy wins and that the
  owner approves the exact disclosure wording.
- **Guard fails closed** for publishing commands when `python3` is missing (exit 2 with a clear reason),
  and stays silent for every other command.
- **Identity** is read from git config (`user.name`, `user.email`) and `gh api user`; nothing personal
  is hardcoded in tracked files. The owner's login may appear as a fact in contribution records.
- **Skills are thin.** Each skill names its trigger, inputs, which workflow files to follow, outputs,
  stop conditions and approval points. Methodology lives in `workflows/`, not in skills.
- **`gh` porcelain vs REST.** Workflows prefer `gh api` REST calls, which work everywhere; porcelain is
  allowed where it is clearer and the owner's laptop supports it.

## 5. Migration map

| Current | Target | How |
|---|---|---|
| `CLAUDE.md` Rule 1 | `POLICIES.md` §authorship and AI | Move, rewrite branding vs disclosure, drop email |
| `CLAUDE.md` Rule 2 | `POLICIES.md` §style + `workflows/prepare-pr.md` | Move |
| `CLAUDE.md` Rule 3 | `POLICIES.md` §etiquette + `CONTRIBUTING_WORKFLOW.md` | Move |
| `CLAUDE.md` Rule 4 | `POLICIES.md` §public actions | Move |
| `CLAUDE.md` layout | `AGENTS.md` / README | Move |
| `CLAUDE.md` | Short Claude entry: `@AGENTS.md` import, Claude notes | Rewrite (same file) |
| `.claude/skills/*` | `adapters/claude/skills/*` (+ symlink) or kept in place | See decision above |
| `.claude/settings.json` | stays | Unchanged unless guard args change |
| `scripts/setup-repo.sh` | same path, rewritten; hook part moves to `install-hooks.sh` | Rewrite with tests |
| `scripts/guard-ai-text.sh`, `ai-patterns.txt`, `git-hooks/commit-msg` | same paths | Revise with tests |
| `contributions/_TEMPLATE_CONTEXT.md` | same path, richer (freshness, health pointer, architecture) | Extend; `templates/repository-context.md` is the canonical copy |
| new | `contributions/_TEMPLATE_LOG.md` | Points to `templates/contribution-log.md` |
| `contributions/binwiederhier__ntfy/*` | same paths, new section layout | Reformat in Phase 6, keep every fact |
| `notes/2026-11-30-getting-started.md` | same path, plus `notes/README.md` | Keep; learnings extracted into `notes/engineering-learnings/` |
| `README.md` | rewrite | Phase 7 |

## 6. Implementation phases

As in `build/PROGRESS.md`, which has the item breakdown. Order matters: Phase 1 lands the safety
pieces (policies, guard, hooks, setup, validation) before anything relies on them; Phases 2–5 add
workflows, templates and skills stage by stage; Phase 6 migrates records; Phase 7 documents and
validates. Every push must leave `.claude/` and the guard working, checked by running the guard test
suite and `validate-workbench.sh` (once it exists) before each commit.

## 7. Risks and compatibility

- **Broken guard blocks every Bash call** on the owner's laptop and in later runs. Mitigation: guard
  tests run before every commit that touches it; keep the hook script path and its exit-code contract.
- **Symlinked `.claude/skills`** might not load on the owner's Claude Code version or OS. Mitigation:
  only switch after a sandbox test; otherwise keep real files. Recorded in `build/QUESTIONS.md`.
- **Existing clones** on the laptop have hook wrappers that `exec` `scripts/git-hooks/commit-msg` by
  absolute path. That path must not move.
- **The owner pushes notes between runs.** Every run rebases; nothing under `contributions/` or `notes/`
  is deleted, only reformatted.
- **`gh` differences:** the sandbox has no logged-in `gh` and refuses GraphQL; the laptop has both.
  Discovery dry runs here use REST; anything needing a real login is recorded as NOT RUN.
- **macOS vs Linux:** scripts are tested on Linux bash only here. Avoid GNU-only flags (`readlink -f`,
  `sed -i` without suffix) and note macOS behaviour as untested.
- **No shellcheck** in the sandbox; `bash -n` is the syntax check. Noted as a validation gap.

## 8. Reference repo notes (§32)

Read `mohitdebian/Senior-Open-Source-Engineer-Skill` at `2cd5fdb` (main `SKILL.md`, `CHECKLIST.md`,
`rules/issue-selection.md`, `rules/git.md`, `rules/review.md`). Principles adopted, in this workbench's
own words and structure: write an ownership statement ("this behaviour belongs in X because Y") before
patching; stop when a merged PR already fixes the issue; read unmerged competing PRs and their reviews
before starting; prefer evidence from adjacent code, then same-subsystem tests, then recent merged PRs,
then repo-wide docs; reject fixes that patch outputs instead of causes. Not adopted: its "FAANG test"
framing and fixed 7/90-day cut-offs (this workbench scores activity relative to the project's own
cadence, §8), and its single-file skill layout.
