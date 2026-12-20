---
id: L037
title: Copy then paste is identity
status: enacted
enacted: 2026-12-18
proof: tests/control-grid-tsv.test.byn
check: bash scripts/check-law.sh L037
kind: property
scope: src/kit/ui/control/grid*.byn
---

## Statement
For every rectangular matrix of strings, including cells holding tabs, LFs, CRs, quotes, empty strings and Arabic,
`GridTsv.parse(GridTsv.encode(m))` equals m, cell for cell (spec 017 R16, R17).

## Counterexample looks like
A cell holding `a\tb` or a quote comes back split into two cells or with its quotes doubled, or a trailing empty
row or cell is lost.
