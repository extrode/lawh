---
id: L036
title: An RTL grid mirrors the LTR grid
status: enacted
enacted: 2026-12-18
proof: tests/control-grid-geometry.test.byn
check: bash scripts/check-law.sh L036
kind: property
scope: src/kit/ui/control/grid*.byn
---

## Statement
For every grid with the same data and state, the grid with `dir=rtl` places every cell rect, column divider and
selection rect at the LTR grid's rect mirrored about the grid's inline center (spec 017 R30).

## Counterexample looks like
In an RTL window the first column is drawn at the left edge, or a divider sits at a column's right edge, where the
mirrored LTR grid has them on the right and the left.
