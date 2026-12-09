# 002 — Plan: graphemes and width (`kit.ui.text`)

Spec: `002-spec.md`. Covers R1, R2, R5, R6, R7, R8, R9 for graphemes and width. BiDi (R3, R4) is a separate plan on
`feat/002-bidi`; this plan touches none of its files.

## Approach

- **Unicode 18.0.0, pinned and vendored.** The five input files live under `testdata/unicode/18.0.0/` with a
  `SHA256SUMS` file: `auxiliary/GraphemeBreakProperty.txt`, `auxiliary/GraphemeBreakTest.txt`,
  `emoji/emoji-data.txt`, `EastAsianWidth.txt`, `DerivedCoreProperties.txt`. Vendoring (not fetching) answers the
  spec's open question: builds and tests never touch the network, and the checksums show the files are Unicode's.
- **Generator in Bayān.** `tools/unicode/gen-graphemes.byn` (run with `bayan run`) reads those files and writes
  `src/kit/ui/text/grapheme-tables.byn` and `src/kit/ui/text/width-tables.byn`. Output is compact range tables:
  sorted `const u32[N]` range starts with a parallel `const u8[N]` value per range, adjacent ranges with the same
  value merged, gaps filled with the default value so a lookup is one binary search. The output depends only on
  the input bytes (no time, no map iteration order), so the same inputs give byte-identical tables.
- **Grapheme breaking** is the UAX #29 extended grapheme cluster rule set (GB1–GB999) written as a pair rule over
  two properties plus a small state: whether the current run is an emoji ZWJ sequence (GB11), how many Regional
  Indicators precede (GB12/13), and the Indic conjunct state (GB9c, from `InCB` in `DerivedCoreProperties.txt`).
  - Forward scan: decode one code point at a time, carry the state, stop at the first break.
  - **Previous boundary (R2)** without scanning from the start: step back code point by code point to a position
    where the pair rule alone decides the break (a break that needs no left context, e.g. any break around
    Control/CR/LF, or a pair GB999 breaks that GB9c/GB11/GB12 cannot override); from there scan forward to the
    target. The stateful rules only look back over a bounded kind of run (Extend/ZWJ/RI/InCB runs), so the walk back
    stops at the run's start; the cost is the length of the clusters around the offset, not the text.
    **As built after review:** the "sure boundary" walk above was O(run) per call, and O(n²) for a cluster-by-cluster
    walk, wherever no pair was sure: Extend→Consonant was always unsure, and so were RI→RI and ZWJ→pictograph. Now
    `boundaryAt` decides every offset exactly. GB9c looks back over the Extend/Linker run for a Linker, GB11 over
    the Extend run for a pictograph (both within the cluster before), and GB12/13 count indicators back, at most
    `regionalLimit` = 128. Past that limit each indicator is its own cluster (a tailoring; see the spec's open
    questions). `boundaryCost` exposes the work, and R9's tests bound it on 64 KB hostile walks.
  - `next(at:)` / `previous(at:)` from an offset that is not a boundary give the next boundary after it and the last
    boundary before it.
- **Invalid UTF-8 (R6):** decoding is done here over bytes, not with `string`, because a `string` is always valid.
  Each byte that does not start a valid, shortest-form, in-range scalar sequence is one cluster on its own, width
  1, and breaks on both sides (treated as `Control` for GB4/GB5). Never panics; the API takes `ReadOnlySpan<u8>`.
- **Width (R5)**, per grapheme cluster, 0, 1 or 2. Rules, applied to the cluster's first scalar unless stated:
  1. Empty cluster: 0.
  2. Controls (Cc), and a lone CR, LF or CRLF: 0. Invalid byte: 1 (R6).
  3. A cluster with U+FE0F (VS16) after an `Emoji` base: 2. With U+FE0E (VS15): 1.
  4. `Extended_Pictographic` with `Emoji_Presentation`, or a Regional Indicator pair: 2.
  5. East Asian Width `W` or `F`: 2. `A` (ambiguous): 1 (decision below). `N`, `Na`, `H`: 1.
  6. A cluster whose first scalar is zero-width (Mn, Me, Cf, `Default_Ignorable_Code_Point`, or Hangul
     medial/final jamo `V`/`T`) and that has no visible base: 0. Marks after a base add nothing: the cluster's width
     is its base's.
  Category data for rule 6 comes from the vendored files only: `Grapheme_Cluster_Break=Extend|Control` and
  `Default_Ignorable_Code_Point` (DerivedCoreProperties) stand in for Mn/Me/Cf/Cc, so no `UnicodeData.txt` is
  needed. The exact rule and each exception is written in `width.byn`'s doc comment and pinned by the golden table.
  As built the order is: empty 0; invalid byte 1; skip leading Prepend; Control/CR/LF 0; Extend, ZWJ,
  Default_Ignorable, V, T 0; Regional Indicator 2 for a pair, 1 alone; Emoji + VS16 2, + VS15 1; Emoji_Presentation 2;
  East_Asian_Width W/F 2, else 1. `width.byn` numbers these rules 1-9 and the golden table cites them.
- **Names (R8)** follow the shape planned for Bayān `std.text`: lowercase functions, ordinal and invariant, no
  locale. `graphemes(bytes)` is the iterator; boundary queries are free functions.

## Changes

| File | Change |
|---|---|
| `src/kit/ui/text/text.byn` | `unicodeVersion()` returns `"18.0.0"` |
| `src/kit/ui/text/graphemes.byn` | UTF-8 decoding with invalid-byte fallback, property lookup, break rules, `graphemes`, `nextBoundary`, `previousBoundary` |
| `src/kit/ui/text/width.byn` | `width` of a cluster and of a text |
| `src/kit/ui/text/grapheme-tables.byn` | generated: GCB, ExtPict, InCB ranges |
| `src/kit/ui/text/width-tables.byn` | generated: EAW, Emoji_Presentation, Emoji, Default_Ignorable ranges |
| `tools/unicode/gen-graphemes.byn` | the generator |
| `scripts/fetch-unicode.sh` | downloads the five files from unicode.org and writes `SHA256SUMS` (vendoring, once) |
| `scripts/check-unicode-tables.sh` | R7 fresh-run check and R8 import check |
| `tests/grapheme-break-cases.test.byn`, `tests/width-golden.test.byn` | generated test data (below) |
| `testdata/unicode/18.0.0/**`, `SHA256SUMS` | vendored inputs |
| `testdata/width/width-golden.txt` | golden width per test code point, with the rule that decides it |
| `tests/graphemes.test.byn` | conformance, R2 agreement, R6 fuzz, L-a, L-b, R8 import check |
| `tests/width.test.byn` | golden table, rule cases |
| `tests/text.test.byn` | expected version `"18.0.0"` (the shared smoke test) |
| `work/todo.md` | one line per Bayān gap met |

Not touched: `bidi*.byn`, `tests/bidi*.test.byn`, `package.byn`, `.github/`.

## Data and interfaces

```
public i64 nextBoundary(ReadOnlySpan<u8> text, at i64 offset)      // smallest boundary > offset; 0 below 0, length at the end
public i64 previousBoundary(ReadOnlySpan<u8> text, at i64 offset)  // largest boundary < offset; 0 at the start, length past it
public bool isBoundary(ReadOnlySpan<u8> text, at i64 offset)
public i64 graphemeEnd(ReadOnlySpan<u8> text, from i64 start)     // the iteration step: end of the cluster at boundary `start`; clamps out-of-range
public i64 boundaryCost(ReadOnlySpan<u8> text, at i64 offset)    // units next+previous examine; for R9 tests, not std.text
public i64 graphemeCount(ReadOnlySpan<u8> text)
public i32 width(ReadOnlySpan<u8> cluster)                         // 0, 1 or 2
public i64 columns(ReadOnlySpan<u8> text)                          // sum of width over clusters
```

Offsets are `i64` byte offsets like every Bayān offset. `string` callers pass `s.bytes`.

**As built (0.4.4).** The planned allocation-free `graphemes(text)` iterator cannot be written: a struct cannot hold a
borrowed `ReadOnlySpan<u8>` (BYN3001, "storing borrows in structs arrives in a later version"), so a `for`-able view
over the text is impossible without copying it. The iteration primitive is `graphemeEnd(text, from: i)`, called from
0 and then from each end it returns; `graphemes` waits for the Bayān version that stores borrows (`work/todo.md`).
The width of a whole text is `columns`, not a second `width`, to keep one meaning per name.

**Tables** (generated, module-private):

```
const propStarts: i32[N]   const propValues: u8[N]    // bits 0-3 GCB (Other, CR, LF, Control, Extend, ZWJ, RI,
                                                      // Prepend, SpacingMark, L, V, T, LV, LVT), bit 4 ExtPict,
                                                      // bits 5-6 InCB (None, Linker, Consonant, Extend)
const widthStarts: i32[K]  const widthValues: u8[K]   // bits 0-1 EAW (N/Na/H, W/F, A), bit 2 Emoji,
                                                      // bit 3 Emoji_Presentation, bit 4 Default_Ignorable
const tablesVersion: string                           // read from the first line of GraphemeBreakProperty.txt
```

As built, one packed table per concern instead of four: one binary search per scalar for breaking, one for width.

**Conformance data in tests.** `bayan test` needs the `fs` capability to read `testdata/` at test time, and
`package.byn` declares none (`capabilities: []`). The library is pure and should stay so: rather than widen the
package's capabilities for tests, the generator also writes `tests/grapheme-break-cases.test.byn` (a `const string[N]` of
the conformance lines, in the test module) and the golden width table into `tests/width-golden.test.byn`. The same
determinism rule applies. If the owner prefers `.fs` in `capabilities`, the tests can read `testdata/` directly and
these two files go.

**Fresh-run check (R7).** A `bayan test` test cannot run the generator without `fs` and `process`. The check is
`scripts/check-unicode-tables.sh`: verify `SHA256SUMS`, run the generator into `tmp/`, `cmp` against the checked-in
files; exit 1 on any difference. CI can call it; the report says so.

## Risks

- **Unicode 18.0.0 rule changes.** UAX #29 changes between versions (GB9c in 15.1, InCB values since). The rules are
  coded from the 18.0.0 UAX #29 text, and the conformance file is the judge; any rule this plan lists that the file
  contradicts follows the file.
  As found: 18.0.0 relaxed GB9c (the test file calls it rule 9.3) to `Linker [Extend|Linker]* × Consonant`, with no
  consonant needed before the linker, and made some letters Linkers (U+1CF5..1CF6, U+11A3A). The 15.1 form failed 10
  conformance lines until the code followed the file.
- **Large const arrays in 0.4.4.** Range tables keep N in the low thousands; if the compiler limits array literal
  size, the tables split into several consts. Bayān gap logged.
- **Previous-boundary back-walk.** The safe-break-point argument is the subtle part; L-b over every offset of every
  conformance string plus the fuzz corpus is the check.
- **Width is a policy, not a standard.** Terminals disagree (emoji with VS16, ambiguous width). The rules are written
  down and golden-tested; Midad can change ambiguous width later without a table change.
- **Network.** Vendoring needs one download from `unicode.org`; after that nothing is fetched.

## Decisions taken

- Ambiguous East Asian width (`A`) = 1, no switch for now (brief). A switch can be a parameter later.
- Invalid UTF-8: one cluster per invalid byte, width 1, breaks on both sides (brief; spec R6).
- Vendored data, not fetched (spec open question 2).
- Tests embed conformance data as generated source rather than adding `fs` to the package.

## Coverage of requirements

| R# | Covered by | Break-check |
|---|---|---|
| R1 | every line of `GraphemeBreakTest.txt` (count reported) | drop the GB9 Extend rule; conformance fails |
| R2 | next/previous agree with a forward scan at every offset of every conformance string (L-b) | make `previousBoundary` skip one cluster too far |
| R5 | golden width table; rule cases per rule 1–6 | map `W` to 1 |
| R6 | seeded fuzz, ≥ 2,000 random byte strings: no panic, boundaries cover the input (L-a) | let an invalid lead byte swallow the next byte |
| R7 | `scripts/check-unicode-tables.sh`; `unicodeVersion() == "18.0.0"` test | edit one table value; script fails |
| R8 | `scripts/check-unicode-tables.sh` also lists every `import` in `src/kit/ui/text/*.byn` and fails on one that is not `std.*` (a test cannot read sources without `fs`) | add `import kit.ui.something` |
| R9 | no `uses alloc` on any public function (compile-time proof, spec §14/§20); a linear-time test over a long cluster run | — (enforced by the compiler) |
