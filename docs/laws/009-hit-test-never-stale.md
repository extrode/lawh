---
id: L009
title: Hit-testing never sees a stale rectangle
status: proposed
kind: invariant
scope: src/kit/ui/layout/hit.byn
---

## Statement
After any sequence of style, tree and window-size edits, each followed by `Layout.run`, `hitTest` at every point
returns the node a fresh `Layout` laid out on the same tree and window would return for that point.

## Counterexample looks like
A node moved from x 0 to x 100 by a sibling's growth; after `run`, `hitTest` at (10, 5) still returns the moved
node, while a fresh layout returns the sibling now covering that point.
