---
id: L038
title: The selection stays in range
status: proposed
kind: invariant
scope: src/kit/ui/control/grid*.byn
---

## Statement
After every sequence of input events and data changes (`rowsChanged`, `gridReset`, column changes), the active
cell and every selected range lie inside the row and column counts; the ranges are normalized (sorted, none
overlapping or adjacent); removed rows are not selected; and the ranges plus the row bitset select exactly the rows
of a reference set driven by the same sequence (spec 017 R12, R14).

## Counterexample looks like
After removing the last 10 rows the active cell points at a row past `rowCount`, or two adjacent ranges stay
separate, or the bitset selects a row the reference set does not.
