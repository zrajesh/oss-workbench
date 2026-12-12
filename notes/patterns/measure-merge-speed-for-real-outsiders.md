# Measure merge speed for real outsiders, not staff

From discovery on 2026-12-06 (Bluesky, Twenty, Infisical, kana-dojo, Checkmate, memos).

`author_association` of CONTRIBUTOR or NONE doesn't mean an outsider: company staff are often not
public org members. Bluesky's fast "outside" merges were mostly one person (ds-boyce, 29 PRs);
Infisical's were one person with 36 PRs and an account named after the company. kana-dojo merged 64
different people quickly, but on auto-generated content issues.

**How to measure:** group merged PRs by author over 30–90 days. Count distinct authors with one or
two PRs each, look at what kind of change they were, and take the median open-to-merge time for those
only. Treat one dominant author as staff. Memos (many authors, ~1 day) and Beszel (several, 1–9 days)
held up when tested; both merged our PRs unchanged.

**Also read the current CONTRIBUTING.md before trusting the numbers (2026-12-12).** listmonk looked
like the best repo by these measures (35 outside authors, ~15h median), but in November 2026 it
stopped accepting code contributions; the merges were docs, translations and older PRs. Filter the
merged PRs to code changes made after any policy change, and read the policy first.
