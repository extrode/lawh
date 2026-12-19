---
id: L054
title: Names sort like the system's file manager
status: proposed
kind: property
scope: src/kit/ui/control/grid-keys.byn
---

## Statement
There are two name orders, chosen by a setting (owner, 2026-12-19). **Lawh order** (default) is the same on every
OS: ICU collation, numbers by value, ties lowercase first and shorter digit runs first. **System order** puts names
in the order the platform's own file manager shows them for the same names and language: Finder on macOS, Explorer
on Windows, Files on Linux, including their case, accent and punctuation rules. In both orders numbers go by value
("file2" before "file10"), and ties break the same way every time, so the order never shuffles (spec 017 R45).

Proof oracles: Lawh order against `ucol_strcoll` plus the tie rules, on every OS; system order, on each platform's
own machine, against `localizedStandardCompare:` (macOS), `StrCmpLogicalW` (Windows),
`g_utf8_collate_key_for_filename` (GTK). Today's proof covers only `ucol_strcoll` on macOS (spec 017 T45a adds the rest).

## Counterexample looks like
"file10" above "file2"; "Apple" above "apple" where Finder puts "apple" first; two names swapping places on every
refresh; on Windows, "file-6.txt" before "file1.txt" where Explorer ignores the hyphen.

## Evidence (2026-12-19)
Real outputs from the three file managers and Lawh, on 33 names:
`docs/assets/research/sort-order-2026-12-19/sort-compare.png`.
- Lawh on macOS (ICU) differs from Finder on 10 of 33 rows, all of them ties. It puts "Apple" before "apple", and
  "file02" before "file2"; Finder does the opposite of both.
- Lawh on Windows and Linux falls back to byte order today, which differs from Explorer on 27 of 33 rows.
- The three file managers disagree with each other on punctuation. GTK ignores it: "_notes" lands between "File3"
  and "report". Explorer puts "#tag" first.
