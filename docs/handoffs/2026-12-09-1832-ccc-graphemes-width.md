# Brief (ccc): Lawh spec 002, graphemes and width

**Branch:** `feat/002-graphemes-width`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
The grapheme and width half of `docs/specs/002-text-layer/002-spec.md`: R1, R2, R5, R6, R7, R8, R9 for graphemes
and width, in module `kit.ui.text` (`src/kit/ui/text/`). A separate session builds BiDi (R3, R4) in the same module
at the same time on `feat/002-bidi`; stay out of its files (below).

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md`, `AGENTS.md`, `docs/constitution.md`, the spec and
   `docs/decisions/2026-12-09-001-hybrid-core-and-text-home.md` (imports only `core` and `std`; names follow the
   planned Bayān `std.text`: `graphemes`, ordinal and invariant).
2. **Unicode 18.0.0**, pinned. Vendor the input files under `testdata/unicode/18.0.0/` with a `SHA256SUMS` file:
   `auxiliary/GraphemeBreakProperty.txt`, `auxiliary/GraphemeBreakTest.txt`, `emoji/emoji-data.txt`,
   `EastAsianWidth.txt`, `DerivedCoreProperties.txt` (InCB), from `https://www.unicode.org/Public/18.0.0/ucd/`.
3. Generator: a Bayān program `tools/unicode/gen-graphemes.byn` reading those files and writing
   `src/kit/ui/text/grapheme-tables.byn` and `src/kit/ui/text/width-tables.byn` (compact range tables, not one entry
   per code point). Same inputs → byte-identical output; a test checks the checked-in tables match a fresh run, or the
   report says why it cannot.
4. Your files: `text.byn` (set `unicodeVersion()` to `"18.0.0"`), `graphemes.byn`, `width.byn`, the two table files,
   `tests/graphemes.test.byn`, `tests/width.test.byn`. Not yours: `bidi*.byn`, `tests/bidi*.test.byn`.
5. Decisions to take and record: ambiguous East Asian width = 1; invalid UTF-8 = one cluster per byte, width 1.
6. Write `docs/specs/002-text-layer/002-plan-graphemes.md` first (Approach, Changes, Data/interfaces, Risks,
   Coverage of your R#s), commit, then implement.
7. Acceptance: every line of `GraphemeBreakTest.txt` passes; next/previous boundary agrees with a scan from the start
   at every offset of every conformance string; width golden table under `testdata/width/`; a seeded fuzz over random
   bytes (≥ 2,000 inputs) with no panic and boundaries covering the input. Law candidates L-a, L-b as property tests.
   Run `"$bayan" test`. Break-check per R#.

## Report (last message)
Per the common file, plus conformance counts (lines passed / total).
