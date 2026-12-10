---
id: L007
title: An RTL layout is the LTR one mirrored
status: enacted
kind: property
scope: src/kit/ui/layout/output.byn
enacted: 2026-12-10
proof: tests/laws-layout.test.byn
check: bash scripts/check-law.sh L007
---

## Statement
For every golden layout scene of spec 004, laid out at a window width W (odd widths included), and the same scene
with every explicit direction flipped (LTR ↔ RTL), every node's border box and content box in the flipped run is
the original one mirrored: same `y`, `w`, `h`, and `x' = W − x − w`; its overflow has `left` and `right` swapped and
`top`, `bottom` equal.

## Counterexample looks like
The `thirds` scene at width 301: LTR boxes at x 0+100, 100+101, 201+100, and the RTL run giving the first child
x 200 w 101, so the snapped edges no longer mirror.

## Proof notes
Mutation: `output.byn` placed an RTL root's boxes at `wi - s2 + 1`; the proof failed at `scene block-nested, width 301, node 0`.
