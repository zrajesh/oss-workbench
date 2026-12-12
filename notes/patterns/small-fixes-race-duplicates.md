# Small, obvious fixes race duplicate PRs

From [bluesky social-app#12612](../../contributions/bluesky-social__social-app/12612.md) (2026-12-07).

**Observed:** a two-line fix with a clear root cause got a near-identical PR from someone else about
14h later. A staff member merged the other one the same day and closed ours without comment. Ours
was earlier, verified and complete; it didn't matter.

**What it means:**

- In busy repos where outsider CI needs approval, the first PR isn't necessarily the one that gets
  reviewed. Expect duplicates on any issue that is small and well described.
- Opening fast is still the main defence. A short comment on the issue linking the PR makes it
  visible to people who read the issue rather than the PR list.
- Count such an issue as a low-probability merge when choosing between candidates; prefer repos where
  maintainers reliably review outsider PRs (see
  [measure merge speed for real outsiders](measure-merge-speed-for-real-outsiders.md)).
