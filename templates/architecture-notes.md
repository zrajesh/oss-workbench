## Architecture notes (<YYYY-MM-DD>)

<!-- From workflows/understand-architecture.md. Only the modules this change touches. -->

**Execution path:** <trigger> → <file:function> → ... → <effect>; on error: <...>

**Owning layer:** <module/layer>, because <reason>. Existing helpers or patterns to reuse: <...>

**Neighbours and contracts:**
- Callers: <...>
- Calls into: <...>
- Public contracts touched: <API / config keys / CLI flags / schema / events, or "none">

**Area checklist** (only what applies): <backend / frontend / database / AI notes>

**What could break:** <other callers, platforms, databases, config combinations, upgrades>
