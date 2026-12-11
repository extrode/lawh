---
id: L022
title: Text layout time is at most linear in the text length
status: enacted
enacted: 2026-12-11
kind: property
scope: src/kit/ui/text/, src/kit/ui/shape/shape.byn
---

## Statement
For every text, the work to segment, break and lay out a paragraph, counted in deterministic steps, is at most a
measured constant times its length in bytes: doubling any input at most doubles the step count, plus a fixed
allowance.

## Counterexample looks like
A line of 10,000 ZWJ characters takes 4x the steps of a line of 5,000 because each grapheme check rescans from the
start of the run.

## Proof notes
- Unproven: the code breaks the doubling bound. `Words.next` walking from 0 over "a" + m U+0301 takes 2.5m steps (`Words.nextCost`), and over that text twice 2 x 2.5m + m + 3: the boundary test at the second "a" looks back over the whole mark run (WB4). m = 2500: 12,500 steps, doubled 30,003; m = 10,000: 50,000, doubled 120,003. The excess grows with the input, so no fixed allowance holds, though the work stays under 3 steps a byte. `previousBoundary` (graphemes.byn) has the same shape: it looks back over the cluster before the offset.
