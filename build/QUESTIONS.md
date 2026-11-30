# Questions for the owner

Decisions the build runs made on their own because they were reversible. Each one says what was chosen
and how to undo it. Nothing here blocks the build.

1. **Guard patterns narrowed (2026-11-30).** `scripts/ai-patterns.txt` no longer blocks bare
   `anthropic`, `claude code`, `claude.ai` or `ai-generated`, because commits and PRs can legitimately
   name AI products and features. It still blocks AI co-author and `Assisted-by:` trailers, "Generated
   with ..." lines, AI session links (`claude.ai/code`, `Claude-Session:`), 🤖 and "as an AI language
   model". To go back to the stricter list, add the old lines back; `scripts/tests/test-guard.sh` will
   show which allow-cases that breaks.
2. **Required disclosures (2026-11-30).** A disclosure a project requires is allowed only as exact text
   recorded per clone with `git config --local --add oss-workbench.aiDisclosure "<text>"`, after you
   approve the wording (POLICIES.md P1). There's no global switch. Say if you'd rather handle these
   another way.
3. **Hardcoded email removed (2026-11-30).** The old `CLAUDE.md` named your commit email. It's gone from
   tracked files; agents now read identity from `git config` and must check both name and email before
   the first commit in each repo. Your laptop's git config is unchanged.
