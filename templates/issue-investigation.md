## Investigation (<YYYY-MM-DD>)

<!-- From workflows/investigate-issue.md. Keep reported, reproduced, explained and unknown separate.
     Cite file:line against the upstream SHA below. -->

- Issue: <URL>
- Repository: {{OWNER}}/{{REPO}} at upstream `<short sha>` (<default branch>)
- Environment: <OS, runtime versions, how built>

**Problem statement:** <one or two sentences, in engineering terms>
**Expected behaviour:** <...> (source: <maintainer comment / docs / reporter>)
**Actual behaviour (reported):** <...>
**Actual behaviour (reproduced):** <what we saw, or "not reproduced">

### Reproduction

```
<exact steps, commands and relevant output>
```
<If not reproduced: what was tried, what happened, what's missing.>

### Code

- Code path: <entry point> → <...> → <where it happens>, with file:line
- Owning module: <...>
- Ownership: "This behaviour belongs in <module/layer> because <reason>."
- Relevant tests: <files, what they cover, what they miss>

### Root cause

<Explanation, citing file:line and evidence (code, history, reproduction).>

- Evidence: <...>
- Alternative explanations considered: <and why they're less likely>
- Similar past problems: <issues, commits>

### Options

| Option | Change | Risk / compatibility |
|---|---|---|
| A | | |
| B | | |

Workaround for users: <if any>

**Unknowns:** <...>
**Recommendation:** <plan the fix / ask the maintainer X first / stop, because ...>
**Investigation confidence:** <High / Medium / Low>: <why>
