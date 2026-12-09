# Brief (ccc): Lawh spec 002, BiDi review fixes

**Branch:** `fix/002-bidi-review`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
Fix the review findings on `feat/002-bidi` (not merged yet) so it can merge into `dev`. Bring that branch in first:
`git fetch origin feat/002-bidi` then `git merge --no-ff FETCH_HEAD`, and work on top.

Findings (review 2026-12-09, `"$bayan" test` from the root: 30 pass before the fixes):
1. **MEDIUM** `tools/unicode/gen-bidi.byn:180-186`: `mirrorCodes` is written unsorted (U+1DB10 comes before
   U+1DB03..U+1DB09), so the binary search misses 6 code points. Sort in the generator, regenerate the table, and
   add a test that every entry of `BidiMirroring.txt` is found and the table is strictly ascending.
2. **MEDIUM** `package.byn:6`: `capabilities: [.fs]` at package level exists only so tests can read `testdata/`;
   this weakens R8 (the text layer itself does no I/O). Move the capability to the test scope if Bayān 0.4.4 allows
   it (check `tmp/bayan-src` docs for test-only capabilities); otherwise embed the conformance data the tests need
   another way the language allows, or leave it and say exactly why in the report. Do not guess syntax.
3. LOW `src/kit/ui/text/bidi.byn:143-146`: `line(from > until)` silently returns an empty line. Make it the same
   contract the other range entry points use (panic with a message, or clamp); test it.
4. LOW `tests/bidi.test.byn:301-308`: the runs-cover check checks neither levels nor disjointness. Assert runs are
   disjoint, ordered, cover the line, and each run's level equals the resolved level of every byte in it.

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, the spec `docs/specs/002-text-layer/002-spec.md`
   and the branch's BiDi plan under `docs/specs/002-text-layer/`.
2. Fix 1–4. Your files: `bidi*.byn`, `tools/unicode/gen-bidi.byn`, `package.byn`, `tests/bidi*.test.byn`. Not yours:
   `graphemes.byn`, `width.byn` (a parallel session fixes them on `fix/002-graphemes-review`).
3. `BidiTest.txt` and `BidiCharacterTest.txt` conformance must stay at every line passing.
4. Break-check fixes 1, 3, 4 (unsort the table; the new test must fail; and so on).
5. Commit source and tests separately, push.

## Report (last message)
Per the common file, plus conformance counts and what was done for finding 2.
