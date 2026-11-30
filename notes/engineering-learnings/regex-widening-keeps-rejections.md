# Widening a parser regex: keep every old rejection

From [ntfy#1063](../../contributions/binwiederhier__ntfy/1063.md) (2026-11-30).

**Situation:** a config value was matched with `\S+`, so values containing spaces failed to parse. The
issue suggested `.+?`.

**Pitfall:** the obvious widening also accepts inputs the old pattern rejected on purpose. With `.+?`
and trimming around it, `tag= -> debug` (a blank value) suddenly parsed. A fix that loosens a parser
can turn invalid config into silently wrong behaviour.

**What worked:** anchor both ends on a non-space and allow anything in between, `\S(?:.*?\S)?`. Spaces
inside the value pass, surrounding whitespace is still trimmed, and a blank value is still rejected.

**Reusable check:** when widening a regex or validator, list the inputs the old version rejected,
especially the empty and whitespace-only ones, and add them to an "invalid" test next to the new
positive cases. The test should fail on the naive widening, not only pass on the chosen one.
