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
