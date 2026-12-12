# Lesson: henrygd/beszel#2101 Allow pre-seeding the universal token

- PR: https://github.com/henrygd/beszel/pull/3033. Roadmap level: 1-2. Skills: [config] [auth]

## The problem

Beszel agents register with the hub using a **universal token**: any agent that presents it is accepted
and gets a new system created for the token's owner. Until now that token could only be generated in
the web UI. People who deploy everything from code (NixOS, SOPS, Ansible, docker compose) had to open
the UI after every fresh install, copy the token, and paste it into each agent's config. That breaks
fully automated, repeatable deployments.

## How this part of the system works

1. The hub starts in `internal/hub/hub.go`. `NewHub` registers `initialize`, which runs once the
   database is ready and migrations have run (`onAfterBootstrapAndMigrations`).
2. On a fresh install, the migration `internal/migrations/initial-settings.go` creates an admin user
   from `USER_EMAIL` / `USER_PASSWORD` if both are set.
3. Universal tokens come in two kinds (`internal/hub/api.go`, `handleUniversalToken`):
   - ephemeral: kept in memory (`universalTokenMap`) for an hour;
   - permanent: a row in the `universal_tokens` collection, one per user (`user`, `token`).
4. When an agent connects (`internal/hub/agent_connect.go`), the hub checks the token against the
   in-memory map, then falls back to `universal_tokens`. If it matches and the agent's fingerprint is
   new, it creates a system for that user.

## What changed and why

- New `seedUniversalToken` in `internal/hub/universal_token.go`, called from `initialize`, so it runs
  on every start after migrations, when the `USER_EMAIL` user already exists.
- It reads `TOKEN`, then `TOKEN_FILE`, the same names and file format the **agent** uses
  (`agent/client.go`, `getToken` / `parseTokenFile`), so one secret file can be mounted into both.
- It upserts the user's row in `universal_tokens`: update if the user has one, insert otherwise. That
  makes it a permanent token, which the existing connect code already accepts. No change to the
  connection path was needed.
- Misconfiguration is loud: an unreadable `TOKEN_FILE` or one with two tokens returns an error and the
  hub doesn't start. Missing `USER_EMAIL` only logs a warning, because a hub without that variable is a
  normal setup.

## Alternatives considered

- **A new variable name such as `UNIVERSAL_TOKEN`.** Clearer on the hub alone, but the agent already
  uses `TOKEN`/`TOKEN_FILE`, and both people asking for this used those names.
- **Owner = first admin user.** Ambiguous when there are several admins; `USER_EMAIL` is the account the
  hub already creates from the environment, so it pairs naturally.
- **Seed only once (in a migration).** Then rotating the secret would need manual UI work again.
  Applying it on every start makes the environment the source of truth.
- **Import the agent's parser.** Would make the hub depend on the agent package; the copy is 15 lines.

## Concepts to know

- **Idempotent startup work:** code that runs on every boot must give the same result when run twice.
  An upsert (update-or-insert keyed by user) does that; a plain insert would create duplicates.
- **Secrets via files (`*_FILE`):** container platforms and secret managers mount secrets as files so
  they don't appear in environment listings or process dumps. Supporting `TOKEN_FILE` follows that.
- **Fail fast on bad config:** refusing to start with a broken secret file is better than running in a
  half-configured state that only shows up when an agent can't connect.
- **Token rotation and binding:** after the first connection, Beszel binds a system to its agent's
  fingerprint. Rotating the universal token stopped a *new* machine registering with the old token (tested).
  Already registered machines should keep working through their fingerprint record; that case was not
  tested.

## How it was verified

- Unit tests (`TestSeedUniversalToken`, 8 cases): nothing set, no `USER_EMAIL`, unknown user, insert,
  replacing a UI token without creating duplicates, `TOKEN_FILE` comments, `TOKEN` over `TOKEN_FILE`,
  invalid files.
- All 19 internal packages, vet, gofmt, lint on changed files.
- Real binaries: a fresh hub with only `USER_EMAIL`, `USER_PASSWORD`, `TOKEN_FILE`; an agent with the same
  file connected and was registered automatically, reached "up" and sent stats. After restarting the hub
  with a new `TOKEN`, an agent using the old token was turned away and one using the new token was
  registered.

## Questions a reviewer might ask

- *Why not create the token for every admin?* Tokens are per user (unique index on `user`); one
  deployment-level secret maps to the account the deployment itself creates.
- *What happens if someone changes the token in the UI?* The environment value wins on the next restart.
  The PR says so; if henrygd prefers "seed only when empty", it's a one-line change.
- *Does unsetting `TOKEN` delete the stored token?* No. Removing a variable shouldn't silently disable
  agent registration; disabling stays a UI action.
- *Why does a bad `TOKEN_FILE` stop the hub?* Same as the agent: a configured-but-broken secret is an
  operator error that should be visible immediately.

## Explain it back

1. Why does `seedUniversalToken` run in `initialize` and not in the `initial-settings` migration?
2. What would go wrong if the code always inserted a new `universal_tokens` row instead of upserting?
3. After rotating the token, what does the hub check when an already registered agent reconnects, and
   how would you test that it still connects?
