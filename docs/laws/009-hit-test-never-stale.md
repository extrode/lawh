---
id: L009
title: Hit-testing never sees a stale rectangle
status: enacted
kind: invariant
scope: src/kit/ui/layout/hit.byn
enacted: 2026-12-10
proof: tests/laws-layout.test.byn
check: bash scripts/check-law.sh L009
---

## Statement
After any sequence of style, tree and window-size edits, each followed by `Layout.run`, `hitTest` at every point
returns the node a fresh `Layout` laid out on the same tree and window would return for that point.

## Counterexample looks like
A node moved from x 0 to x 100 by a sibling's growth; after `run`, `hitTest` at (10, 5) still returns the moved
node, while a fresh layout returns the sibling now covering that point.

## Proof notes
Mutation: `compute` skipped a node with its last key even when dirty (`!dirty[s]` dropped); the proof failed at `seed 1, edit 1, point (7, 50)`. Removing `orderStale = true` after an absolute-list rebuild did not fail it: `hitTest` walks paint order itself and never reads the cached order.
