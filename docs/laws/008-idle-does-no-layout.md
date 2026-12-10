---
id: L008
title: An idle frame does no layout
status: proposed
kind: property
scope: src/kit/ui/layout/layout.byn
---

## Statement
For every node tree laid out once with `Layout.run`, a second `run` at the same window size, with no style, text,
tree or mark change in between, measures zero nodes, arranges zero nodes, and returns an empty changed list.

## Counterexample looks like
Two `run` calls on an unchanged 10,000-node tree at 800 by 600, the second returning `measured == 1` (the root
re-measured) or listing the root in `changed`.
