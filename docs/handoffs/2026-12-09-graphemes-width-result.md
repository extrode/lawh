# Result (ccc): Lawh spec 002, graphemes and width

Brief: `2026-12-09-1832-ccc-graphemes-width.md`. Branch `feat/002-graphemes-width`, not merged.

## Status: done; all tests pass on Unicode 18.0.0

- `bayan test`: **21 passed, 0 failed** (the 20 original tests plus one for the rule fixed below).
- **Conformance (R1): 853 / 853 lines of `GraphemeBreakTest.txt` (18.0.0) pass.**
- Width golden (R5): 38 / 38.
- `scripts/check-unicode-tables.sh`: `SHA256SUMS` verify, a fresh generator run is byte-identical to the checked-in
  tables and test data (R7), and the module imports only core/std (R8).

The owner vendored the data (`3f33261`) and generated the tables (`76542d8`) on a machine that could reach
unicode.org. The ccc session could not: `www.unicode.org` → `curl: (56) CONNECT tunnel failed, response 403`.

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
| `src/kit/ui/text/graphemes.byn` | UTF-8 decoding, one cluster per invalid byte; UAX #29 18.0.0 rules; `graphemeEnd`, `graphemeCount`, `nextBoundary`, `previousBoundary`, `isBoundary`. Next/previous walk back to a pair the rules alone break, then scan forward (R2) |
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

## Break-checks (real 18.0.0 tables; restored with `git checkout -- <file>`)

| R# | Broke | Failed |
|---|---|---|
| R1 | put back the pre-18.0 GB9c (consonant required) | R1 conformance at 843 / 853 (the 10 lines above), R1 rule 9.3 |
| R1 | GB9 no longer joins Extend | R1 conformance at 444 / 853, R1 mark, R1 GB9c, R1 rule 9.3, R9, R5 golden at 32 / 38 |
| R2 | `previousBoundary` returns one cluster too far back | both R2 L-b tests, R2 inside-scalar, R1 regional indicators, R1 rule 9.3, R6 invalid bytes, R9 |
| R5 | East_Asian_Width W counted 1 | R5 golden at 32 / 38, R5 sum over clusters |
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

## Bayān gaps (0.4.4), in `work/todo.md`

- A struct cannot hold a `ReadOnlySpan<u8>` (BYN3001). So there is no allocation-free `graphemes(text)` view; the
  iteration step is `graphemeEnd(text, from:)`.
- A required parameter label must be a particle (BYN5008/BYN5006), though spec §10 allows the parameter's own name.
- A test reading `testdata/` needs `.fs` in package `capabilities` (BYN6004).

## Left open

- CI hook for `scripts/check-unicode-tables.sh` (`work/todo.md`).
- The structure audit and laws check from `AGENTS.md` were not run: `~/.claude/tools/` and `deno` are not in the ccc
  image.
- T2 is not ticked and the status window is not rolled. T2 covers the whole text spec, and BiDi (R3, R4) is still in
  flight on `feat/002-bidi`.
