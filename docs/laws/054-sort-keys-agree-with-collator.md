---
id: L054
title: Names sort like the system's file manager
status: proposed
kind: property
scope: src/kit/ui/control/grid-keys.byn
---

## Statement
Sorting a text column puts names in the order the platform's own file manager shows them for the same names and
language: Finder on macOS, Explorer on Windows, Files on Linux. Numbers go by value ("file2" before "file10"), and
case, accents and punctuation follow the platform. When the platform calls two names equal, Lawh breaks the tie the
same way every time, so the order never shuffles between sorts (spec 017 R45).

Proof oracle, on each platform's own machine: `localizedStandardCompare:` (macOS), `StrCmpLogicalW` (Windows),
`g_utf8_collate_key_for_filename` (GTK). Today's proof compares against ICU's `ucol_strcoll`, which matches Finder
except on ties; it moves to these oracles when the law is enacted.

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
