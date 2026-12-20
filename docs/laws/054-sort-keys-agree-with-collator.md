---
id: L054
title: Names sort in Lawh order
status: enacted
enacted: 2026-12-19
proof: tests/control-grid-keys.test.byn
check: bash scripts/check-law.sh L054
kind: property
scope: src/kit/ui/control/grid-keys.byn
---

## Statement
In **Lawh order**, the default of the two name orders (owner, 2026-12-19; spec 017 R45), names sort the same way on
every OS: ICU collation for the language, numbers by value ("file2" before "file10"), ties lowercase first and shorter
digit runs first, and equal keys only for equal NFC texts, so the order never shuffles between refreshes.

Proof oracle: `ucol_strcoll` plus the tie rules, over generated names (digit runs in several scripts, leading zeros,
case, NFC and NFD accents). The **system order** (the platform's file manager's) is its own law, L057 (proposed),
split from this one at enactment (owner: enact, 2026-12-19) because its proof needs each platform's machine (T45a).

## Counterexample looks like
"file10" above "file2"; "é" sorting apart from "é" (NFD); two names swapping places on every refresh.

## Evidence (2026-12-19)
Real outputs from the three file managers and Lawh, on 33 names:
`docs/assets/research/sort-order-2026-12-19/sort-compare.png`.
- Lawh on macOS (ICU) differs from Finder on 10 of 33 rows, all of them ties. It puts "Apple" before "apple", and
  "file02" before "file2"; Finder does the opposite of both.
- Lawh on Windows and Linux falls back to byte order today, which differs from Explorer on 27 of 33 rows.
- The three file managers disagree with each other on punctuation. GTK ignores it: "_notes" lands between "File3"
  and "report". Explorer puts "#tag" first.
