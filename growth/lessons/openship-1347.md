# Lesson: openship #1347, audit rows for refused token API calls

## The problem

openship keeps an audit log of who did what. When an integration calls the REST API with a personal
access token (PAT) or OAuth token, a successful call leaves a row (added by another contributor in
#1708). A **refused or failed** call left nothing. The reporter's worker got a refusal and the audit
feed showed no trace, so they couldn't tell whether the token scope, a proxy or the route said no.

## How this part of the system works

- Every API route goes through `requirePermission` (apps/api/src/lib/route-permission.ts), a Hono
  middleware. **Before** the handler it checks the caller may do the action (`permission.assert`);
  **after** the handler it writes an audit row, but only for a 2xx/3xx answer.
- Hono catches errors per "dispatch level". An error thrown by the *handler* is turned into a
  response before control returns to the middleware, so after `await next()` the middleware sees the
  final status (e.g. 404). An error thrown by the *middleware itself* (a denied permission check)
  skips everything after it in that middleware. That's why a denial left no row: the code that
  writes rows never ran.
- `ctx` (RequestContext) is built by the auth middleware. `ctx.organizationId` is only set after
  checking the user is a member of that org. The `X-Organization-Id` header is what the *caller*
  sends.

## What changed and why

1. The middleware body became `enforce`, and the returned middleware wraps it in try/catch. On a
   throw it records the refusal, then rethrows so the normal error handler still answers. This
   catches the denial case.
2. After `enforce` returns, a status of 400+ also records a row. This catches handler failures (404,
   validation errors, 500) and the 400s `requirePermission` answers itself (`return c.json(..., 400)`
   for a missing projectId). Gotcha found in review: a middleware that *returns* a response doesn't
   set `c.res` until Hono's compose sees the return value, so the wrapper reads the returned
   response's status first. The first version put the check inside `enforce` and missed those.
3. `recordRefusedTokenCall` writes one `api.request` row: `after: { route, method, status }`, the
   route *pattern* (`/:id`, so no ids or tokens leak), only for `pat`/`oauth` principals, skipping
   MCP (it has its own `mcp.tool_called` row).
4. `errorStatus(err)` sits next to `handleApiError` and returns the status the handler would answer,
   so the audit row and the HTTP response always agree.

## The security catch (the most important part)

The existing success path picks the org from `scopedOrganizationId` or the request scope, which
falls back to the `X-Organization-Id` header. On a *refused* call nothing has been authorized yet. If
the row went to the header's org, anyone with any valid token could send `X-Organization-Id: <victim>`,
get a 403, and **write fake rows into another company's audit log**. So the row goes to the
authorized org or the token's own membership-checked org, never the header. A test sends a header
for `org-2` and asserts the row lands in `org-1`; with the unsafe version that test fails.

General rule: on a failure path, never trust anything the request says about *where* to write.

## Alternatives considered

- Log every token request (the issue's first idea) with sampling for GETs: #1708 already logs the
  successes, so only failures were missing; no sampling needed, and volume stays small.
- A separate middleware outside `requirePermission`: it couldn't see the parsed permission tag, so
  the row would lose its resource type and id.
- Recording 401s: an unknown token has no principal to attribute the row to.

## Concepts

Middleware ordering and error propagation, audit logging, authorization vs authentication,
multi-tenant isolation (cross-tenant writes), trusting server-side state over client input.

## Verification (what was actually run)

- `bun run test test/lib/route-audit-emitter.test.ts`: 21 passed. Without the fix, 4 fail (PAT
  refusal, OAuth refusal, PAT 404, self-answered 400).
- Two integration tests (`permissions-sdk-parity`, `tokens-sdk-parity`) pin every audit row of a
  flow, and each flow contains a refused token call, so they now expect one `api.request` row. Their
  point (no authority changed) still holds. With the org taken from the header, the 2 refusal tests fail.
- `NODE_OPTIONS=--max-old-space-size=8192 bun run lint` (tsc): no errors.
- Full `apps/api` suite: 890 files, 12905 tests passed.
- Not run: the dashboard, a live server with a real PAT.

## Likely reviewer questions

- *Why not record 401?* No principal: there's no token id or org to attribute it to.
- *Volume?* Only failures from token callers, one row each; successes were already recorded.
- *Why `api.request` and not the permission tag as event type?* The tag means "this action
  happened"; a refusal didn't happen. A distinct type keeps the existing feed's meaning.
- *Why skip MCP?* `mcp.tool_called` already records MCP calls with their status, so a second row
  would duplicate it.

## Explain it back

1. Why did a denied permission check leave no audit row before this change?
2. Why does the 404 case work after `await next()` but the 403 case needs try/catch?
3. What could an attacker do if the row's org came from `X-Organization-Id`?
4. Why record the route pattern and not the raw URL path?
