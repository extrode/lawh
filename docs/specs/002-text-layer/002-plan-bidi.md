# 002 — Plan, BiDi half (UAX #9)

Spec: `002-spec.md`, requirements R3, R4, and R6–R9 as they apply to BiDi. Branch `feat/002-bidi`. The grapheme and
width half is planned and built on `feat/002-graphemes-width`; this plan touches none of its files.

## Approach

UAX #9 for Unicode 18.0.0, implemented straight from the rule list (P2–P3, X1–X10, W1–W7, N0–N2, I1–I2, L1–L2), in
the "remove X9 characters" form the standard describes: characters removed by X9 take no part in W/N/I and get a
level only for display (the level of the character before them, or the paragraph level).

- **Unit.** The algorithm works on *characters*: one UTF-8 scalar, or one byte that does not start a valid sequence
  (R6: such a byte is class ON, a neutral). Every index in the API is either a byte offset into the paragraph or a
  character index; the two are linked by the paragraph's `starts` list.
- **Paragraph.** `resolve(text, base)` decodes once, looks up each class, finds the paragraph level (P2–P3, or the
  given one), runs X1–X10 and the W/N/I rules per isolating run sequence, and keeps the original classes and the
  resolved levels. Work is linear: one pass for classes, one for X1–X8, one to build level runs, sequences linked
  through the matching-PDI table, and N0 with the standard's 63-entry bracket stack.
- **Line.** `paragraph.line(from:, until:)` takes a byte range on character boundaries, applies L1 to a copy of the
  line's levels, and L2 by reversing from the highest level down to the lowest odd level, giving the visual→logical
  map; its inverse is the logical→visual map. Runs are maximal visual stretches of one level.
- **Tables.** A Bayān script generates compact range tables from the vendored Unicode files: sorted range starts and
  one class byte per range (binary search, no allocation), the bracket pairs with their type, and the mirroring
  pairs. Defaults from the `@missing` lines of `DerivedBidiClass.txt` are applied before the explicit entries, so
  unassigned code points get the class the file gives them. The canonical equivalents U+2329/U+232A ↔ U+3008/U+3009
  that N0 must treat as the same bracket are folded by a small fixed map in `bidi.byn`, because the decompositions
  live in `UnicodeData.txt`, which this half does not vendor.

## Changes

| File | What |
|---|---|
| `testdata/unicode/18.0.0/{extracted/DerivedBidiClass,BidiBrackets,BidiMirroring,BidiTest,BidiCharacterTest}.txt` | Vendored Unicode 18.0.0 files |
| `testdata/unicode/18.0.0/SHA256SUMS-bidi` | Their checksums (`sha256sum -c` format) |
| `tools/unicode/gen-bidi.byn` | Generator, a `#!` script so it is its own entry module and shares nothing with other generators in the directory |
| `src/kit/ui/text/bidi-tables.byn` | Generated tables; first line names the Unicode version and the generator |
| `src/kit/ui/text/bidi.byn` | The algorithm and the public API |
| `tests/bidi.test.byn` | Unit tests per rule family, R6 invalid bytes, L-c property test |
| `tests/bidi-conformance.test.byn` | Every line of `BidiTest.txt` and `BidiCharacterTest.txt` |
| `package.byn` | `capabilities: [.fs]`, needed for tests to read `testdata/` (BYN6004 otherwise) |

## Data and interfaces

```
public union BidiBase { ltr  rtl  detect }               // P2–P3 when detect
public union BidiClass { l r al en es et an cs nsm bn b s ws on lre lro rle rlo pdf lri rli fsi pdi }

public struct BidiParagraph {
    public u8 baseLevel                                   // 0 or 1
    public i64 length                                     // characters
    public i64 start(i64 char)                            // byte offset of a character
    public u8 level(i64 char)                             // resolved level (X9-removed: see Approach)
    public BidiLine line(from i64, until i64) uses alloc  // byte range on character boundaries
}
public static BidiParagraph resolveBidi(ReadOnlySpan<u8> text, BidiBase base) uses alloc

public struct BidiRun  { public i64 start, until; public u8 level }   // bytes, logical order inside the run
public struct BidiLine {
    public List<BidiRun> runs                             // visual order, left to right
    public i64 visual(i64 logical)                        // line-relative character indices
    public i64 logical(i64 visual)
}
public BidiClass bidiClass(rune r)                        // table lookup
public rune bidiMirror(rune r)                            // BidiMirroring.txt, r itself when none
```

Names are a draft in the `std.text` shape (ordinal, invariant, nouns for values); final spellings follow what
compiles in Bayān 0.4.4 and are recorded in the report. Input is bytes, not `string`, because a Bayān `string` is
always valid UTF-8 and R6 needs invalid bytes.

## Risks

- **Bayān 0.4.4 gaps** (no generic methods, no lambdas outside functions, partial `const` arrays): write the concrete
  version and log the gap in `work/todo.md`.
- **Table size** as `const` arrays: about 1,500 ranges; check compile time.
- **Conformance run time**: `BidiTest.txt` expands to roughly half a million cases; parse it once per test, reuse the
  buffers, report the time.
- **Shared files**: `package.byn` also gains `.fs` on the other branch most likely; the merge is a one-line conflict.
- **UAX #9 changes in 18.0.0** not known from earlier versions: the conformance files are the judge.

## Coverage

| Requirement | Tests |
|---|---|
| R3 | `BidiTest.txt` levels (all bitsets: auto, LTR, RTL); `BidiCharacterTest.txt` levels; unit tests for X1–X10, W, N0, N1–N2, I |
| R4 | Both files' reorder columns; unit tests of runs and maps; L-c property (≥ 500 seeded random lines) |
| R6 | Invalid bytes are ON, one character each; random-byte run with no panic |
| R7 | Generator run twice gives byte-identical output (`cmp`), version recorded in the tables file |
| R8 | `bidi*.byn` import nothing |
| R9 | One allocation per list per call, sized from the input; no per-character allocation (review) |
