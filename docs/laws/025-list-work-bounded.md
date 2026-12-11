---
id: L025
title: List work is bounded by the visible rows
status: proposed
kind: property
scope: src/kit/ui/control/list.byn
---

## Statement
For every list size n and every scroll script, the list's node count, its bind calls per frame and the chunks
recorded per frame are at most the visible rows plus a constant that does not depend on n, and they are equal for
n = 1,000 and n = 1,000,000 under the same viewport and script (spec 011 LC3; R8).

## Counterexample looks like
Scrolling a 1,000,000-row list by one page binds or records more rows than the same scroll on a 1,000-row list, or
the list creates a node per scrolled row.
