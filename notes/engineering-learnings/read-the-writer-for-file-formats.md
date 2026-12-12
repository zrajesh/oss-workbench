# Read the writer's source before parsing a file format

From [beszel#2756](../../contributions/henrygd__beszel/2756.md) (2026-12-05).

**Situation:** parsing btrfs-progs' scrub status file to show scrub results.

**What worked:** fetching `cmds/scrub.c` from btrfs-progs and reading the writer (`scrub_write_file`)
and the reader's aggregation (`add_to_fs_stat`) instead of relying on memory or one sample file. It
gave the exact line format, the version header to check, and how the tool itself combines devices
(canceled if any, finished only if all; which counters make up "errors"). Matching the tool's own
rules means the UI agrees with `btrfs scrub status`.

**Reusable check:** before parsing a file another program writes, find where it's written and where
that program reads it back. Check the version marker and bail out on versions you don't know.
