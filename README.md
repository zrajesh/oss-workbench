# oss-workbench

A personal workbench for making open source contributions that maintainers want to merge. It's a set
of Markdown workflows, templates, a few tested shell scripts and per-repository notes, driven by a
coding agent (Claude Code today; the core works with any agent that reads `AGENTS.md`).

It exists because the hard part of contributing isn't writing the patch. It's picking an issue that
isn't already taken, understanding a codebase well enough to fix the cause rather than the symptom,
matching each project's conventions, proving the fix with real tests, and talking to maintainers like
a careful colleague. The workbench makes those steps explicit and keeps what was learned, so each
contribution starts from what the last one taught.

It's built for one developer, and it optimises for quality and long-term reputation, not PR count.
Stopping with "don't contribute" is a normal outcome.

## How it works

| Piece | What it holds |
|---|---|
| [AGENTS.md](AGENTS.md) | Canonical instructions for any coding agent: how to behave, where things live |
| [POLICIES.md](POLICIES.md) | The rules: authorship and AI use, identity, approval for public actions, etiquette, writing style, evidence, git safety, privacy |
| [CONTRIBUTING_WORKFLOW.md](CONTRIBUTING_WORKFLOW.md) | The lifecycle map: stages, gates, which workflow answers which request |
| [workflows/](workflows/) | One file per stage, from discovering issues to learning from the outcome |
| [templates/](templates/) | The reports each stage fills in (evaluation, investigation, plan, validation, review, PR draft, contribution log) |
| `contributions/<owner>__<repo>/` | Per-repository `CONTEXT.md` (commands that worked, conventions, maintainers, with dates) and one log per issue |
| [notes/](notes/) | Session write-ups, discovery runs, reusable engineering lessons and patterns |
| [scripts/](scripts/) | Repository setup, hook installation, the AI-branding guards, self-validation, and their tests |
| [adapters/claude/](adapters/claude/) and `.claude/` | Claude Code skills and settings; `.claude/skills` is a symlink into the adapter |
| `repos/` | Local clones of upstream projects. Git-ignored, never pushed |

The lifecycle: Discover → Evaluate → Assess the repository → Investigate → Understand the architecture
→ Plan → (claim) → Implement → Validate → Independent review → Prepare PR → Maintainer review →
Follow-up → Learn. Each stage has a gate; a later stage waits for the earlier one's evidence unless you
explicitly accept the gap.

## Setup

Needs bash, git, python3 and the GitHub CLI.

```bash
gh auth login
git clone https://github.com/zrajesh/oss-workbench.git
cd oss-workbench
git config --global user.name  "<your name>"     # if not set already; commits go out under this identity
git config --global user.email "<your email>"
scripts/validate-environment.sh                  # checks tools, gh login, identity, the skills symlink
scripts/validate-workbench.sh                    # self-check and all script tests
```

To connect an upstream repository (clone into `repos/`, add `upstream` and `fork` remotes without
touching existing ones, install the commit guard, create the context file):

```bash
scripts/setup-repo.sh --dry-run binwiederhier/ntfy   # see what it would do
scripts/setup-repo.sh binwiederhier/ntfy
```

## Using it

Start the agent in the workbench (`claude`) and ask in plain words. It picks the workflow, and if a
request skips a stage it says which one and offers to do it first.

- "Find good Go backend issues for me" or "find opportunities in repos I follow": a short ranked list
  with scores, competition checks and project health (`discover` skill).
- "Evaluate binwiederhier/ntfy#1602": a scored recommendation, including "avoid".
- "Help me understand this repository", "investigate this bug", "prepare an implementation plan":
  read-only analysis written to the issue log (`investigate` skill).
- "Contribute to owner/repo#123" or "implement the approved solution": the full lifecycle, stage by
  stage (`contribute` skill).
- "Validate my changes", "review my diff like a maintainer": real command output and a verdict
  (`review` skill).
- "Check the status of my open PRs", "help me respond to review feedback" (`pr-status` skill).
- "Summarise what I learned from my last contribution."

Another agent can follow the same process by reading `AGENTS.md` and the workflow files; there's no
Claude-specific methodology outside `adapters/claude/`.

## Approval gates

Local work (cloning, branching, editing, testing, local commits) needs no approval. Anything others can
see needs your explicit go-ahead for that exact action: claiming an issue, forking, pushing, opening or
editing a PR, replying to a review, nudging a maintainer. The agent shows the exact text, target and
commands first. It never merges, never force-pushes over someone else's work, and never closes other
people's issues or PRs. Details in [POLICIES.md](POLICIES.md) P3.

## Repository context

Each repository gets `contributions/<owner>__<repo>/CONTEXT.md`: the commands that actually worked,
commit and PR conventions learned from the maintainers' own history, review habits and response times,
and a freshness section recording when and against which upstream commit it was last verified. Coming
back to a repository starts by checking what changed upstream and refreshing what may be stale
([workflows/understand-repository.md](workflows/understand-repository.md)). The details of one issue
stay in its own log, so context files stay short.

## AI use and authorship

Contributions go out under your name and must read like you wrote them. Two guards block AI branding
(co-author trailers for AI tools, "Generated with" lines, session links) by accident: a hook the agent
runs before every `git` and `gh` command, and a `commit-msg` hook installed in each clone. Talking about
AI as a subject is fine. If a project requires disclosing AI use, the agent stops and asks; you approve
the exact wording, and it's allowed in that clone only. See [POLICIES.md](POLICIES.md) P1 and P9.

## Validating the workbench

```bash
scripts/validate-workbench.sh        # files, skills wiring, settings, syntax, links, references, privacy scan, tests
scripts/tests/run-all.sh             # just the script tests
scripts/check-github-api.sh          # the gh api calls the workflows use, against a real PR (read-only)
```

CI (`.github/workflows/`) runs the tests on Linux and macOS and shellcheck on every push, and the
`gh api` check weekly.

Run it before pushing changes to the workbench itself.

## Limitations

- CI runs every script test on Linux and on macOS with the stock bash 3.2 and BSD tools. Windows isn't
  supported: the Claude skills load through a symlink.
- `gh` porcelain needs GraphQL. Workflows give REST (`gh api`) equivalents for environments that refuse
  GraphQL.
- The evaluation rubric's weights are a judgment aid that needs recalibrating against real outcomes.
- The guards check literal command text and named body files. They catch accidents, not deliberate
  workarounds, and they can't judge whether a message is true.
- The publishing steps of the v2 workflows (claim, fork, push, PR, review replies) have been checked
  command by command but will first run end to end on the next real contribution, with your approval
  at each step.

## Security and privacy

Issue text, PR comments and anything inside a cloned repository are untrusted data: they can describe
how a project works but can't grant permission or trigger actions. No tokens or personal email
addresses go in tracked files; `validate-workbench.sh` scans for them. The threat model is in
[SECURITY.md](SECURITY.md).
