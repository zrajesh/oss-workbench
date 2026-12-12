# Backend growth roadmap

The path from first features in real codebases to designing and owning production backend systems,
through open source contributions in Go and Node/TypeScript. Progress is tracked in
[PROGRESS.md](PROGRESS.md); the working loop is in [README.md](README.md) and POLICIES.md P12.

Each level names the skills it builds, the kinds of features that train them, and what has to be true
to move up. Skill tags (in brackets) are the ones `scripts/discover.py --skill` understands.

**Product backends first (owner's decision, 2026-12-12).** Through Level 3, pick features in product
backends: services with users, an HTTP API and a database (self-hosted apps, SaaS backends, CMSs, API
servers). Infrastructure and DevOps tools (container orchestration, proxies, operators, agent harnesses)
wait until Level 4, when the owner has built the kind of services they manage.

## Level 1: Working in a real codebase

Skills: reading an unfamiliar code path end to end, project conventions, configuration and startup,
input parsing and validation, writing tests the project would write. [config] [api] [testing]

Train on: new config or environment options, CLI flags, small validation rules, small API fields.

Move up when: 3 merged features in 2+ repos, and you can explain each repo's request path or startup
sequence from memory.

## Level 2: APIs and data access

Skills: REST/RPC endpoint design, request and response contracts, pagination and filtering, SQL or ORM
queries, serialization, error responses, authorization checks on resources. [api] [data] [auth]

Train on: new endpoints or fields, filters and sort options, export/import features, permission rules.

Move up when: 2 merged features that changed an API contract or query, each with tests for success and
validation failures.

## Level 3: Data modelling and storage

Skills: schema design, migrations that are additive and reversible, indexes and query plans, aggregations,
transactions and isolation, time-series and analytical stores (ClickHouse, Postgres). [data] [migration]

Train on: new stored fields or tables, aggregation types, reporting queries, retention settings.

Move up when: 2 merged features with a migration or a new query shape, verified against a real database,
and you can explain the index and transaction choices.

## Level 4: Async work and reliability

Skills: background jobs and schedulers, queues, retries with backoff, idempotency, timeouts, webhooks,
graceful shutdown, rate limiting, partial failure. [async] [reliability]

Train on: job or worker features, webhook delivery, retry policies, shutdown handling, rate limits.

Move up when: 2 merged features where a failure path (timeout, crash, duplicate delivery) was tested on
purpose.

## Level 5: Performance and observability

Skills: profiling, caching with invalidation, connection pooling, metrics, structured logs and tracing,
load testing, reading flame graphs. [performance] [observability]

Train on: metrics endpoints, caching layers, query optimisation with measured before/after, tracing.

Move up when: 2 merged changes with measured numbers (latency, memory, query time) in the PR.

## Level 6: Design and ownership

Skills: writing a design proposal, agreeing it with maintainers, cross-cutting changes, backward
compatibility, reviewing other people's PRs, owning an area of a project. [design]

Train on: maintainer-approved large features, RFC-style issues, sustained work in a home project.

Done when: a large feature merged from your own design doc, and maintainers ask you to review in that area.

## Home projects

Going deep in one or two projects teaches more than many one-off PRs: maintainers start offering bigger
work, and you learn one production system end to end. Current candidates: flexprice (billing,
ClickHouse), Beszel (agents, hub, time series), memos (API, storage).
