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
- Mutation (WB4): in `Words.step` (src/kit/ui/text/words.byn:245) `Words.counted(text, at: o, for: base, as: ri, by: ref cost)` becomes `for: -1`, so every boundary test looks the base up with `baseBefore` again. The L022 test fails on `a + 100 x U+0301: 201 bytes, steps 3726, doubled 7559, excess 107` (after `a + 10 x U+0301: ... excess 17`), against an allowance of 64. Restored: the excess is 6 on those rows. `baseBefore` counts one step for the unit it reads, so a recount over a bare indicator run shows in the count.
- The fix has two parts, both found by the test: `Words.step` carries the WB4 base forward (`Words.next` is one call of it), and `wordBoundaryAt` reads the base after the offset, and the one before `a`, only when WB6 to WB12 need them; `LineFill.fill` keeps a piece that did not fit instead of measuring it again on the next line (a text doubled into two over-wide pieces cost 2P more).
- `previousBoundary` (graphemes.byn) is unchanged: its look-back is bounded by the cluster before the offset, and the proof counts `boundaryCost` at every cluster boundary, which doubles exactly (excess 5 on a 17,500-byte cluster).
- Mutation (Regional Indicators): `Words.step` recounts the run with `riRunBefore` at every call instead of carrying `WordWalk.ri` (the line `ri = riRunBefore(text, at: o, by: ref cost)` inserted after `var ri = walk.ri`). Fails on the first bare row, `300 x U+1F1E6 : 1200 bytes, steps 119007, doubled 316107, excess 78093` against 40,000 (the long runs would take minutes). Restored: the excess is 6 on every row with a mark or ZWJ after each indicator (300 to 10,001 of them) and a constant 33,093 on the bare rows. `Words.step` carries the WB4 base and the indicator count across calls; `Words.next` stays for single calls and pays the count once per call (the L022 test and the fuzz walk use `step`).
- Bare indicator runs (GB12, GB13): graphemes.byn caps the look-back at `regionalLimit` (128). Every indicator past the cap costs a constant 432 steps in the whole measure, so steps(x) = 432 m - 33,093 and steps(x+x) - 2 steps(x) = 33,093 at each of 300, 301, 2,500, 2,501, 10,000 and 10,001 indicators (steps 96,507, 96,939, 1,046,907, 1,047,339, 4,286,907, 4,287,339), independent of the run. The 33,093 is what the first 128 indicators of x save by looking back over fewer than 128: about 4 steps per missing look-back unit, 4 x (1 + 2 + ... + 128) = 33,024, and 69 fixed steps (the 4 and the 69 are fitted to the measurements). The test allows 40,000 for a bare run and 64 elsewhere.
- Emergency breaks (linefill.byn, after merging feat/008): a piece wider than the line breaks at grapheme cluster boundaries. `LineFill` keeps both caches: `held` (a piece that did not fit, not measured again) and `pieceEnd` (the end of a piece an emergency break left unfinished, not scanned again). The piece advance is summed only until it passes the width, so a held over-wide piece carries that partial sum; it is only compared with the width or recomputed by the emergency break. Rows of 100, 2,500 and 10,000 of "a", U+00E9, "a" U+0301, a ZWJ emoji and a Devanagari conjunct (one piece, several lines at width 37): the excess is 13 (5 for the emoji), the same at every size.
