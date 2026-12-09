# Brief (ccc): Lawh spec 002, graphemes and width review fixes

**Branch:** `fix/002-graphemes-review`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
Fix the review findings on `feat/002-graphemes-width` (not merged yet) so it can merge into `dev`. Bring that branch
in first: `git fetch origin feat/002-graphemes-width` then `git merge --no-ff FETCH_HEAD`, and work on top.

Findings (review 2026-12-09, `"$bayan" test` from the root: 21 pass before the fixes):
1. **MEDIUM** `src/kit/ui/text/graphemes.byn:199-200`: `previousBoundary`, `nextBoundary` and `isBoundary` are
   O(n²) when no boundary is "sure" (Extend after a Consonant, runs of Regional Indicators). Breaks R9. Evidence:
   8,000 × "U+0915 U+0300" took 8 s; 16,000 × U+1F1E6 timed out. Make them O(cluster) amortized: bound the backward
   context scan (RI parity, InCB chain) instead of rescanning from the start per step.
2. LOW `tests/graphemes.test.byn:354`: the R9 test cannot catch the quadratic case. Add inputs of both shapes above
   at ≥ 16,000 repetitions with a time bound loose enough not to flake (best of 3 runs) and a step-count check if
   the code can expose one.
3. LOW `graphemes.byn:208-210` and `:43`: `graphemeEnd` panics when `from` is out of range. Clamp or return the
   length, matching how the other entry points treat out-of-range offsets; test it.
4. LOW `src/kit/ui/text/width.byn:60`: U+115F (HANGUL CHOSEONG FILLER) gets width 0; it is width 2
   (East_Asian_Width=W, and it is the one Default_Ignorable exception the width rule must keep). Test it.
5. LOW `scripts/check-unicode-tables.sh`: calls a Linux-only bayan binary, so it exits 126 on a Mac. Use the binary
   `scripts/install-bayan.sh` prints for the host, as the tests do.

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, the spec `docs/specs/002-text-layer/002-spec.md`
   and the branch's `docs/specs/002-text-layer/002-plan-graphemes.md`.
2. Fix 1–5. Your files: `graphemes.byn`, `width.byn`, their tests, `scripts/check-unicode-tables.sh`. Not yours:
   `bidi*.byn` (a parallel session fixes BiDi on `fix/002-bidi-review`).
3. `GraphemeBreakTest.txt` conformance must stay at every line passing; the boundary-vs-scan check must still pass.
4. Break-check fix 1 (restore the quadratic scan; the new R9 test must fail) and fixes 3, 4.
5. Commit source and tests separately, push.

## Report (last message)
Per the common file, plus: before/after timings for both quadratic shapes at 8,000 and 16,000 repetitions, and
conformance counts.
