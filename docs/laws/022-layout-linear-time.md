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
- Mutation (Regional Indicators): `Words.step` recounts the run with `riRunBefore` at every call instead of carrying `WordWalk.ri`. Fails on 300 x U+1F1E6 U+0301, steps(x+x) - 2 steps(x) = 45,008 against 64 (the long runs would take minutes). Restored: the excess is 8 at 300, 301, 2,500, 2,501, 10,000 and 10,001 indicators, each followed by U+0301 or U+200D. `Words.step` carries the WB4 base and the indicator count across calls; `Words.next` stays for single calls and pays the count once per call (the L022 test, as the fuzz walk, uses `step`).
- Bare indicator runs (GB12, GB13): graphemes.byn caps the look-back at `regionalLimit` (128), so each cluster past it costs about 258 steps and steps(x+x) - 2 steps(x) is a constant 33,095 at 300 to 10,001 indicators, independent of the run. The test allows 40,000 for a bare run and 64 elsewhere.
