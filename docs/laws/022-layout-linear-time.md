---
id: L022
title: Text layout time is at most linear in the text length
status: enacted
enacted: 2026-12-11
kind: property
proof: tests/laws-text.test.byn
check: bash scripts/check-law.sh L022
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
- Mutation: `Words.nextCounted` (src/kit/ui/text/words.byn) stops carrying the base before the offset and looks it up with `baseBefore` at every boundary test again. Fails on "a" + m U+0301 doubled, steps(x+x) - 2 steps(x) = 107 (m = 100), 2,507 (m = 2,500), 10,007 (m = 10,000), against an allowance of 64, and on seeds 9, 12, 18, 36, 51 and 57 (mark runs after random text). Restored: the excess is 7 at m = 10, 100, 2,500 and 10,000.
- The fix has two parts, both found by the test: `Words.next` carries the WB4 base forward (and `wordBoundaryAt` reads the base after the offset, and the one before `a`, only when WB6 to WB12 need them); `LineFill.fill` keeps a piece that did not fit instead of measuring it again on the next line (a text doubled into two over-wide pieces cost 2P more).
- `previousBoundary` (graphemes.byn) is unchanged: its look-back is bounded by the cluster before the offset, and the proof counts `boundaryCost` at every cluster boundary, which doubles exactly (excess 5 on a 17,500-byte cluster).
- Not covered: a Regional Indicator run is still counted back to its start at every indicator pair (words.byn WB15, WB16), quadratic in the run.
