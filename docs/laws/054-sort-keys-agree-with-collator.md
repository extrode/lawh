---
id: L054
title: Sort keys agree with the collator
status: proposed
kind: property
scope: src/kit/ui/control/grid-keys.byn
proof: tests/control-grid-keys.test.byn
check: bash scripts/check-law.sh L054
---

## Statement
For every pair of strings `a` and `b`, comparing their text sort keys gives the same order as the collator
(`ucol_strcoll`) under the same locale, numeric and secondary-strength settings; when the collator ties, the keys
order by their NFC UTF-8 bytes, so equal keys mean equal NFC strings (spec 017 R45).

## Counterexample looks like
`"file10"` sorts before `"file2"`, or two different NFC strings produce the same sort key.
