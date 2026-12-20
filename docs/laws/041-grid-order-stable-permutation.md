---
id: L041
title: GridOrder is a stable permutation
status: enacted
enacted: 2026-12-19
proof: tests/control-grid-order.test.byn
check: bash scripts/check-law.sh L041
kind: property
scope: src/kit/ui/control/grid*.byn
---

## Statement
For every key column and base order, `GridOrder.sort` returns each index of the base exactly once, ordered by the
key, with equal keys in their base order; `GridOrder.filter` returns exactly the base indices whose rows match the
predicate, each once, in base order (spec 017 R19).

## Counterexample looks like
A sort that drops or repeats an index, swaps two rows with equal keys, or a filter that keeps a row that does not
match.
