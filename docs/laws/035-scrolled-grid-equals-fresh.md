---
id: L035
title: A scrolled grid equals a fresh grid
status: proposed
kind: property
scope: src/kit/ui/control/grid*.byn
---

## Statement
For every script of scrolls, selections, column changes and data changes, the grid's drawn frame equals the frame of
a grid built fresh at the same scroll offset, selection, columns and data (spec 017 R5, R6; L001 for the grid's
caches).

## Counterexample looks like
After a fling and a column resize, a cell shows text left over from a row that scrolled away, or a selection fill
that a fresh grid at the same state does not draw.
