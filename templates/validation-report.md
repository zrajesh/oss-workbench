## Validation (<YYYY-MM-DD>)

<!-- From workflows/validate-change.md. Status: PASSED / FAILED / PRE-EXISTING FAILURE / NOT RUN /
     BLOCKED. Quote only the relevant output lines. -->

- Branch: `<branch>` at `<short sha>`, based on upstream `<short sha>`
- Environment: <OS, runtime and tool versions>

| Check | Command | Status | Evidence / reason | Related to change? |
|---|---|---|---|---|
| Baseline: targeted tests | | | | n/a |
| Regression test without fix | | FAILED (expected) | | yes |
| Regression test with fix | | | | |
| Targeted tests | | | | |
| Lint / format / type check | | | | |
| Build | | | | |
| Broader suite | | | | |

**Diff review:** <files changed, lines +/-; anything unexpected found and fixed>

**Remaining risk:** <what wasn't covered locally and why; what CI will cover>

## UI verification (<YYYY-MM-DD>)

<!-- Required for any frontend change type (POLICIES.md P11); scripts/guard-pr-gate.sh checks it before
     a PR can be opened. Every field must be filled; Result must start with PASSED; Commit must be
     the branch tip being submitted. -->

- Surface: <web / android / ios / desktop>
- How: <how the app ran: e.g. `pnpm web` in Chrome, Android emulator API 35 via `pnpm android`>
- Steps: <what was done in the UI, including the error path>
- Result: <PASSED / FAILED>, <what was seen>
- Before (default branch): <what the same steps showed without the change, for behaviour fixes>
- Evidence: <screenshot or recording paths/URLs; app only, no tool overlays>
- Commit: `<sha the verification ran on>`
