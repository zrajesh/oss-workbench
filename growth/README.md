# Growth loop

How contributions turn into backend skill (POLICIES.md P12):

1. **Find.** Ask "what's my next issue?". The agent reads [PROGRESS.md](PROGRESS.md), picks the skills
   for your level and gaps, and runs `scripts/discover.py --backend --skill <tag>` (features only, unless
   you ask otherwise). You get 2-3 candidates, each with the skills it trains and why it fits.
2. **Pick.** You choose one.
3. **Build.** The agent runs the normal contribution workflow (CONTRIBUTING_WORKFLOW.md): competition
   check, implementation, tests, real verification, maintainer-style review.
4. **Learn.** Before any PR goes out, the agent writes `lessons/<repo>-<issue>.md` from
   [lesson template](../templates/lesson.md): the problem, how that part of the system works, what
   changed and why, alternatives, concepts, verification, likely reviewer questions with answers, and
   explain-it-back questions. You read it, ask questions, and answer the explain-it-back questions.
   The PR goes out under your name, so you should be able to handle the review yourself.
5. **Track.** PROGRESS.md gets the contribution, its skills, and the lesson link; the level moves up when
   ROADMAP.md's criteria are met.
