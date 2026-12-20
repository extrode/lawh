---
id: L034
title: Grid work is bounded by the visible cells
status: proposed
kind: property
scope: src/kit/ui/control/grid*.byn
---

## Statement
For every row count n and every scroll script, the grid's node count, its `text` calls, the glyph runs recorded and
the AX elements it publishes per frame are at most the visible cells plus a constant that does not depend on n, and
they are equal for n = 1,000 and n = 1,000,000 under the same viewport and script (spec 017 R1, R2, R5; extends
L025).

## Counterexample looks like
Scrolling a 1,000,000-row grid by one page calls `text` or records more cells than the same scroll on a
1,000-row grid, or the grid creates a node or an AX element per scrolled row.
