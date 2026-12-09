# Result (ccc): Lawh spec 002, graphemes and width

Brief: `2026-12-09-1832-ccc-graphemes-width.md`. Branch `feat/002-graphemes-width`, not merged.

## Status: done; all tests pass on Unicode 18.0.0

- `bayan test` from the package root: **25 passed, 0 failed** (1.5 s).
- **Conformance (R1): 853 / 853 lines of `GraphemeBreakTest.txt` (18.0.0) pass.**
- Width golden (R5): 40 / 40.
- `scripts/check-unicode-tables.sh`: `SHA256SUMS` verify, a fresh generator run is byte-identical to the checked-in
  tables and test data (R7), and the module imports only core/std (R8).

The owner vendored the data (`3f33261`) and generated the tables (`76542d8`) on a machine that could reach
unicode.org. The ccc session could not: `www.unicode.org` → `curl: (56) CONNECT tunnel failed, response 403`.

## Review fix (MEDIUM): boundary search was O(run) per call, O(n²) per walk

**Finding.** `previousBoundary`, `nextBoundary` and `isBoundary` walked back to a "sure" boundary. That was a pair
the pair rules alone break and no stateful rule could join, and the walk then scanned forward. `isSureBoundary`
counted every Extend→Consonant, ZWJ→pictograph and RI→RI pair as unsure. So repeated KA + U+0300, or one long
Regional Indicator run, had no sure boundary at all, and each call walked to the start of the run. Measured in
review: 2,000 reps 585 ms, 8,000 reps 8,007 ms, and 16,000 × U+1F1E6 timed out at 60 s.

**Fix** (`51a53d4`, `src/kit/ui/text/graphemes.byn`). `boundaryAt` replaces `isSureBoundary` and decides every
offset exactly, with bounded look-backs:
- GB9c: when b is a Consonant and a is InCB Extend or Linker, look back over the InCB Extend/Linker run. Join if it
  holds a Linker, otherwise break. The run is inside the cluster before, so a lone Extend→Consonant pair (KA + U+0300
  repeated) is decided after one step back.
- GB11: when a is ZWJ and b is a pictograph, look back over the Extend run for a pictograph (also within the cluster
  before).
- GB12/GB13: count Regional Indicators back, at most `regionalLimit` = 128.

Because every answer is exact, `previousBoundary` returns the first boundary at or before `offset - 1`, and
`nextBoundary` scans forward once from the first boundary at or before `offset`. Each call costs the clusters on
either side plus a constant. The forward scan (`scanEnd`) counts indicators back the same way when it starts on one,
and saturates its count at the limit, so forward and backward agree (L-b holds at every offset).

**The one trade-off: Regional Indicators.** The parity of an RI run at an arbitrary offset depends on the whole run
before it, so no bounded search can be exact. Within 128 indicators (64 flags) pairing is exact. In a longer run,
each indicator after the first 128 is a cluster of its own. That is a tailoring of UAX #29 for text that does not
occur in practice. Conformance still passes 853 / 853. It is recorded in the spec's open questions for the owner:
accept the limit, raise it, or give up R9 in RI runs for exact pairing.

**Measure.** `public i64 boundaryCost(text, at:)` returns the units `nextBoundary` plus `previousBoundary` examine
at an offset. It exists for tests and profiling and is not part of the `std.text` shape. A test cannot read a clock
without a `clock` capability, and a time bound would be flaky, so R9 is tested by operation count.

**New R9 tests** (replacing the old "long runs" test). Both walk a hostile text of at least 64 KB from 0 to the end
by `nextBoundary` and back by `previousBoundary`, adding `boundaryCost` at every boundary. Both assert the total stays
within 600 units per boundary visited (2 × 600 × clusters), and both check the cluster counts each way.
- KA + U+0300 × 16,384 (81,920 B; raised from 13,108 in the review-fix round so both shapes are at ≥ 16,000 repetitions): 13 units per boundary.
- U+1F1E6 × 16,384 (65,536 B): 389 units per boundary.

The walk stops adding once it passes the budget, so quadratic code fails in seconds rather than minutes.

**Small fixes in the same commit:**
- `graphemeEnd` clamps `from` (negative → 0, at or past the end → length) instead of panicking at the old line 43.
- U+115F HANGUL CHOSEONG FILLER has width 2. It is Default_Ignorable, but it is a leading jamo (L, East Asian Width
  W) that starts a syllable, and wcwidth gives 2. It is in the golden table (`115F`, `115F 1161`) and the spec.
- `scripts/check-unicode-tables.sh` uses `$BAYAN`, or the `bayan` on `PATH`, when `install-bayan.sh` has no build
  for the host (anything but Linux x64). It checks the version against the pin, and falls back to `shasum -a 256`
  where `sha256sum` is missing.

New tests besides R9: the RI limit (`R1: Regional Indicators pair up to 64 flags in a run, then stand alone`),
`R2: graphemeEnd clamps an offset outside the text`, and a 20,000-mark cluster found from either end.

## The 10 lines that failed with real data (843 / 853), and why

```
÷ 094D × 0915 ÷                 VIRAMA (Linker) × KA                    no consonant before the linker
÷ 094D × 0308 × 0915 ÷          VIRAMA, DIAERESIS (Extend) × KA          same, with an Extend between
÷ 1CF5 × 0915 ÷                 VEDIC JIHVAMULIYA (Linker, a letter) × KA
÷ 1CF5 × 0308 × 0915 ÷          same, with an Extend between
÷ 0061 × 094D × 0924 ÷          a, VIRAMA × TA                           base is not a consonant
÷ 003F × 094D × 0924 ÷          ?, VIRAMA × TA                           same
÷ 1B05 × 1B44 × 1B33 × 1B03 ÷   BALINESE AKARA (a vowel), ADEG ADEG (Linker) × HA
÷ 1CF5 × 0995 ÷                 VEDIC JIHVAMULIYA × BENGALI KA
÷ 1CF6 × 09AA ÷                 VEDIC UPADHMANIYA × BENGALI PA
÷ 11A3A × 11A0B ÷               ZANABAZAR CLUSTER-INITIAL RA (Linker, a letter) × ZANABAZAR KA
```

**Cause.** In every one of these lines the test file names rule `[9.3]` for the `×` before the consonant. In Unicode
18.0.0 that rule is `InCB=Linker [InCB=Extend | InCB=Linker]* × InCB=Consonant`. The segmenter still used the
15.1–17.0 form of GB9c, `Consonant [Extend Linker]* Linker [Extend Linker]* × Consonant`, so it broke before the
consonant whenever no consonant came before the linker. 18.0.0 also gives InCB=Linker to three letters that have
Grapheme_Cluster_Break Other: U+1CF5, U+1CF6 and U+11A3A. A cluster can therefore *start* with a linker, which
accounts for four of the lines.

**Fix** (`src/kit/ui/text/graphemes.byn`, `advanced`). The conjunct state becomes 2 on any Linker. It stays 2
through Extend, and through Linker, which sets it again. Anything else resets it. `breaks` is unchanged: a
Consonant joins when the state is 2. The restart-at-any-boundary argument behind R2 still holds. A boundary can
come right before a linker only when that linker is a letter (GCB Other), and a scan that starts there sets the
state from the linker itself. `isSureBoundary` already counted a Linker/Extend → Consonant pair as unsure.
New test: `R1: a linker joins the next consonant with no consonant before it (UAX #29 18.0 rule 9.3)`.

## Changes by file (whole branch)

| File | Change |
|---|---|
| `src/kit/ui/text/graphemes.byn` | UTF-8 decoding, one cluster per invalid byte; UAX #29 18.0.0 rules; `graphemeEnd`, `graphemeCount`, `nextBoundary`, `previousBoundary`, `isBoundary`, `boundaryCost`. Exact bounded `boundaryAt`; next/previous cost the clusters around the offset (R2, R9) |
| `src/kit/ui/text/width.byn` | `width(cluster)` 0/1/2 by nine numbered rules in its header; `columns(text)` |
| `src/kit/ui/text/text.byn` | `unicodeVersion()` returns the generated `tablesVersion`, `"18.0.0"` |
| `src/kit/ui/text/{grapheme,width}-tables.byn` | generated (owner commit `76542d8`); match a fresh run |
| `tools/unicode/gen-graphemes.byn` | the generator: UCD files → packed range tables + test-data consts |
| `scripts/fetch-unicode.sh`, `scripts/check-unicode-tables.sh` | vendoring; R7 fresh-run and R8 import check |
| `testdata/unicode/18.0.0/**`, `SHA256SUMS` | vendored (owner commit `3f33261`) |
| `testdata/width/width-golden.txt` | 38 golden widths, each citing its rule |
| `tests/graphemes.test.byn`, `tests/width.test.byn` | conformance, L-a, L-b, fuzz, golden, rule cases |
| `tests/grapheme-break-cases.test.byn`, `tests/width-golden.test.byn` | generated test data |
| `tests/text.test.byn` | expects `"18.0.0"` (the shared smoke test; it had to change with `unicodeVersion`) |
| `docs/specs/002-text-layer/002-plan-graphemes.md`, `002-spec.md` | the plan as built; ccc proposals under *Open questions* |
| `work/todo.md`, `docs/lessons/for-ai.md` | Bayān gaps, CI hook; lessons (incl. the 18.0 GB9c change) |

Not touched: `bidi*`, `package.byn`, `.github/`, `dev`, `main`.

## Break-checks (this round, real 18.0.0 tables; restored with `git checkout -- <file>`)

| R# | Broke | Failed |
|---|---|---|
| R9 | **the old search**: Extend→Consonant, ZWJ→pictograph and RI→RI unsure again, plus the old scan-forward loops in `nextBoundary`, `previousBoundary` and `isBoundary` | exactly the two new R9 walks, on cost: KA 15,741,057 > budget 15,729,600; RI 19,620,802 > 19,584,000. Conformance and L-b still pass, so the old search was correct but quadratic |
| R1 | pre-18.0 GB9c in the forward scan | R1 conformance at 843 / 853, R1 rule 9.3, both R2 L-b tests |
| R2 | GB9c look-back answers the wrong way | both R2 L-b tests, R1 rule 9.3 |
| R2 | RI parity look-back inverted | both R2 L-b tests, R1 regional indicators, R1 RI limit, R9 RI walk |
| R2 | `graphemeEnd` no longer clamps past the end | R2 clamping |
| R5 | U+115F exception removed | R5 golden at 38 / 40 |
| R5 | East_Asian_Width W counted 1 | R5 golden at 32 / 40, R5 sum over clusters |
| R6 | an invalid lead byte swallows the next byte | R6 invalid bytes, R6 overlong/surrogate, R6 L-a fuzz, R2 L-b fuzz, R6 width |
| R7 | one value edited in `grapheme-tables.byn` | `check-unicode-tables.sh`: "differs from a fresh run", exit 1 |
| R8 | a file with `import kit.ui.foo` in the module | `check-unicode-tables.sh`: "imports more than core and std", exit 1 |
| R9 | a `List` allocated in `graphemeCount` | does not compile: BYN6002 "`graphemeCount` uses `alloc` but does not declare it" |

## Decisions taken

- Ambiguous East Asian width = 1; invalid UTF-8 = one cluster per byte, width 1, `Control` for breaking (brief).
- Unicode files vendored, not fetched at build time.
- No `fs` capability in `package.byn`: the generator writes conformance lines and golden widths as `const` arrays
  into `tests/*.test.byn`. R7's fresh-run check and R8's import check live in `scripts/check-unicode-tables.sh`.
- Out-of-range offsets: `nextBoundary(< 0)` = 0, `previousBoundary(> length)` = length.
- Width rule order (`width.byn` header): Default_Ignorable before East_Asian_Width (U+3164 is 0), emoji presentation
  by VS16/VS15 and Emoji_Presentation, and a ZWJ sequence takes its first emoji's width.
- U+115F is width 2 despite Default_Ignorable (above; in the spec).
- Regional Indicator look-back capped at 128 (above; in the spec, for the owner).
- R9 measured by operation count through `boundaryCost`, not by time.

## Bayān gaps (0.4.4), in `work/todo.md`

- A struct cannot hold a `ReadOnlySpan<u8>` (BYN3001). So there is no allocation-free `graphemes(text)` view; the
  iteration step is `graphemeEnd(text, from:)`.
- A required parameter label must be a particle (BYN5008/BYN5006), though spec §10 allows the parameter's own name.
- A test reading `testdata/` needs `.fs` in package `capabilities` (BYN6004).

## Left open

- Owner decision: the Regional Indicator look-back limit (128) and its tailoring, in the spec's open questions.
- CI hook for `scripts/check-unicode-tables.sh` (`work/todo.md`).
- The structure audit and laws check from `AGENTS.md` were not run: `~/.claude/tools/` and `deno` are not in the ccc
  image.
- T2 is not ticked and the status window is not rolled. T2 covers the whole text spec, and BiDi (R3, R4) is still in
  flight on `feat/002-bidi`.
