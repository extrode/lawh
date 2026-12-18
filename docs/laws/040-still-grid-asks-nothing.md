---
id: L040
title: A still grid asks nothing
status: proposed
kind: property
scope: src/kit/ui/control/grid*.byn
---

## Statement
For every grid, a frame with no input and no data change calls `text` zero times and shapes no text (spec 017 R5,
R38).

## Counterexample looks like
An idle frame after a scroll asks the data source for a visible cell again, or reshapes a cell's text.
