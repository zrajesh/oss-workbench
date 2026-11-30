# Understand the architecture around a change

Know where the behaviour belongs and what a change there could break. Only for the modules the change
touches, and scaled to it: a typo fix needs none of this; a one-function bug fix needs a paragraph.

**Inputs:** the investigation report (code path, owning module), the repository's CONTEXT.md.

**Output:** architecture notes from
[`templates/architecture-notes.md`](../templates/architecture-notes.md) in the issue log. Anything
reusable for later contributions (how requests flow, where validation lives) goes into CONTEXT.md's
architecture line, briefly.

**Rules:** POLICIES.md P6. Local work only.

## Steps

1. **Trace the execution path** end to end, from the trigger to the effect, including what happens on
   error. Name each layer: entry point, orchestration, domain logic, persistence or network edge,
   presentation.
2. **Confirm the owning layer.** The fix goes where the contract is defined: validation where the
   project validates, normalisation where input is first standardised, domain rules in the domain
   module, formatting at the presentation edge. Look for an existing helper or pattern that already
   handles similar cases; reuse beats new code.
3. **Map the neighbours:** who calls this code, what it calls, shared state, configuration, and the
   public contracts involved (API responses, config keys, CLI flags, database schema, events).
4. **Use the checklist for the kind of code involved**, only the items that apply:
   - **Backend:** routing, middleware, authn/authz, validation, business logic, database access and
     transactions, caching, background jobs, events, error propagation, logging, configuration,
     external calls.
   - **Frontend:** component hierarchy, state management, data fetching, routing, form validation,
     error states, accessibility, rendering and performance, the design system.
   - **Database:** schema, migrations, indexes, constraints, transactions, backward compatibility,
     data integrity, rollback. Check every supported database (e.g. both SQLite and Postgres).
   - **AI features:** model calls, prompt construction, tool execution, retrieval, evaluation, safety,
     cost, latency, failure handling.
5. **List what could break:** other callers, other platforms or databases, configuration combinations,
   concurrency, upgrade paths for existing users.

## Quality gate

The notes name the execution path and the owning layer with file references, and explain why that
layer owns the behaviour and what could break. Someone else should be able to check them against the
code.

## Stop conditions

The behaviour has no clear owner, or the clean fix needs a design change in a shared abstraction:
describe the dependency ("this can't be fixed cleanly without changing X because Y depends on Z") and
ask the owner whether to raise it with the maintainer first.
