# Verifying a React Native Web change locally

From [bluesky social-app#12612](../../contributions/bluesky-social__social-app/12612.md) (2026-12-07).

- `pnpm install --ignore-scripts` skips codegen. Bluesky's `postinstall` generates `src/lexicons` and
  compiled translations; without `pnpm lexicons:generate` and `pnpm intl:compile-if-needed` the web
  bundle fails ("Unable to resolve ../../../lexicons") and type checking shows hundreds of false errors.
- A newer local pnpm can rewrite `pnpm-lock.yaml` on every command. Restore it before committing.
- To test a download without saving files, override `HTMLAnchorElement.prototype.click` in the page to
  record the call; make it throw to exercise the error path.
- For a behaviour fix, run the same steps on the default branch's version of the file to capture the
  "before" state, then restore the branch.
- Screenshots: page viewport only, no automation overlay, metadata checked. Host them where the PR can
  reference them (a separate branch on the fork works; the GitHub API can't attach images to a PR body).
