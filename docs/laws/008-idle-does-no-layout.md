---
id: L008
title: An idle frame does no layout
status: enacted
kind: property
scope: src/kit/ui/layout/layout.byn
enacted: 2026-12-10
proof: tests/laws-layout.test.byn
check: bash scripts/check-law.sh L008
---

## Statement
For every node tree laid out once with `Layout.run`, a second `run` at the same window size, with no style, text,
tree or mark change in between, measures zero nodes, arranges zero nodes, and returns an empty changed list.

## Counterexample looks like
Two `run` calls on an unchanged 10,000-node tree at 800 by 600, the second returning `measured == 1` (the root
re-measured) or listing the root in `changed`.

## Proof notes
Mutation: removed `run`'s idle return and made `compute` never skip a clean node with its last key; the proof failed at `seed 1, edit 0: measured 14, arranged 12, changed 0`. Either alone keeps the law, by design: the cache backs the short cut.
