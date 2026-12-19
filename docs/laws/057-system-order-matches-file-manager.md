---
id: L057
title: System order matches the platform's file manager
status: proposed
kind: property
scope: src/kit/ui/control/grid-keys.byn
---

## Statement
In **system order**, the second name order (owner, 2026-12-19; spec 017 R45), names appear in the order the
platform's own file manager shows them for the same names and language: Finder on macOS, Explorer on Windows, Files
on Linux, including their case, accent and punctuation rules. Numbers go by value, and ties break the same way
every time. Split from L054 on 2026-12-19.

Proof oracles, each on its own platform's machine: `localizedStandardCompare:` (macOS), `StrCmpLogicalW` (Windows),
`g_utf8_collate_key_for_filename` (GTK). Spec 017 T45a.

## Counterexample looks like
Finder puts "apple" before "Apple" and Lawh's system order does not; on Windows, "file-6.txt" before "file1.txt"
where Explorer ignores the hyphen.

## Evidence (2026-12-19)
`docs/assets/research/sort-order-2026-12-19/sort-compare.png`: Lawh (ICU) differs from Finder on 10 of 33 names,
all ties; Windows and Linux fall back to byte order today (27 of 33 differ from Explorer).
