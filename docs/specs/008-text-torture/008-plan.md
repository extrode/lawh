# 008 — Plan

Spec: ./008-spec.md

Read with `docs/architecture/006-text-failure-taxonomy.md` (rows B001–B223; B211–B214 added by T2b, B215–B223 by T7/T8), `docs/constitution.md` as amended by
`docs/decisions/2026-12-11-003-os-shaper-and-callbacks-first.md`, and `docs/architecture/001-platform-boundary.md`.

## Approach

### Blocking facts found while grounding (read first)

1. **`feat/008-text-torture` does not hold the code this spec builds on.** On this branch there is no
   `src/kit/ui/edit/`, no `src/kit/ui/text/words.byn`, no `tools/unicode/gen-words.byn`, no
   `tests/word-break-cases.test.byn`, no `UnicodeData.txt`, no `src/kit/platform/appkit.byn` (the native CoreText
   back end), no `tools/native/`. They are on `feat/007-ui-driver` (which carries spec 006), not an ancestor of
   this branch. Step 0 below is that merge. Until it lands: R2 "word" has nothing to run, R6 has no in-process
   CoreText, R7 has no field, and `gen-linebreak` has no general-category source.
   `src/kit/ui/shape/shape.byn`, `src/kit/ui/layout/measurer.byn` and `src/kit/ui/text/graphemes.byn` are
   byte-identical on both lines, so the shape and measurer parts of this plan hold either way.
2. **Spec text against the owner's decision.** The spec's Non-goals still list "hyphenation dictionaries and
   language-specific justification, unless open question 1 adds them". Q1 added hyphenation, justification and
   ellipsis. This plan builds: Liang hyphenation for en-US only (the one vendored pattern file) plus U+00AD;
   inter-word justification only; single-line end ellipsis. Kashida (B116), CJK inter-character expansion (B134),
   hanging punctuation (B127), `line-break: strict` (B128), `word-break: keep-all` (B131), Thai/Lao/Khmer
   dictionary breaking (B103) are **not planned** and are recorded as known gaps. Owner to confirm or widen.
3. **Missing from the spec, needed before the step that uses it** (each is flagged again where it bites):
   - R3: no source is named for essay-length text per script. See "Corpus" under Data / interfaces.
   - R4: no tolerance value and no size cap for native goldens. Proposed values under Data / interfaces.
   - R8/R9: no time budget and no performance budget numbers. The plan measures first, then stores.
   - The taxonomy names CSS properties (`text-align: justify`, `hyphens`, `text-overflow`, `letter-spacing`,
     `word-spacing`, `line-height`). Whether spec 008 adds them to the style compiler (spec 005 property table,
     `tools/style/gen-properties.byn`) is not stated. This plan exposes them as measurer options only and does not
     touch `src/kit/css` or `src/kit/ui/style`; rows that need the property itself (B198, B199) stay gaps.
   - R1 says "exactly one test id" per row. Several rows are aggregate checks (B202, B204, B207 are counts) or
     duplicate another row's input (B048/B090, B122/B053). The plan gives each row its own named test even when
     two tests share an input.

### Shape of the work

Two tracks that land interleaved, each step green on its own (`$BAYAN test`, `scripts/check-unicode-tables.sh`,
`scripts/check-goldens.sh`, plus the new checks named per step):

- **Build track** (Q1): UAX #14 in `kit.ui.text`; a pure line filler in `kit.ui.text`; wrapping, hard breaks,
  hyphenation, justification and ellipsis in `kit.ui.shape` (`PlatformMeasurer`) behind the unchanged
  `IMeasurer`; a headless Ahem measurer in `kit.ui.testkit`.
- **Torture track**: a taxonomy-to-test map with a known-gap list (R1), full conformance runs with file-derived
  counts (R2), corpus and size ladder (R3–R5), CoreText comparison (R6), editing round trips (R7), fuzz and
  performance (R8, R9), one report (R10), bug-report rows per feature (R11).

Ownership follows decision 003 and architecture 001: Lawh decides break opportunities, line contents, BiDi line
order, hyphen and ellipsis positions and justification amounts; the OS only shapes runs (`shapeRun`) and draws.
No new platform call is needed for the build track. A paragraph is still shaped once per text change; lines are
filled from cached advances.

Where each piece lives, and why:

| Piece | Module | Reason |
|---|---|---|
| Line-break classes, rules LB1–LB31, opportunities | `kit.ui.text` | Constitution: UAX #14 is text core; imports only core/std |
| Line filler (opportunities + advances + width → lines) | `kit.ui.text` | Pure arithmetic over spans; the **hook** `kit.ui.edit`'s redesign calls with its own advances |
| Liang hyphenation (pattern lookup → offsets in a word) | `kit.ui.text` | Pure, table-driven; no platform |
| Shaping, hyphen and ellipsis glyphs, placing, justifying | `kit.ui.shape` | Needs `kit.platform` and the display-list contract |
| Ahem measurer, corpus helpers, fuzz generators | `kit.ui.testkit` | Test support, runs on every OS |

Bayān constraints applied throughout: no semicolons; fallible calls in `try`/`catch`; every entry point a test
calls is a `public static` method on a struct (`LineBreaks`, `LineFill`, `Hyphenation`), never a free function
(todo.md, "public free function … is BYN2001 from tests/"); tests take no `fs` capability
(`package.byn` has `capabilities: []`), so every data set a test reads is a generated `tests/*-cases.test.byn`
constant, as `bidi-conformance-cases.test.byn` is; new identifiers may need words added to `grammar` in
`package.byn` (as earlier specs did).

### Steps (order of landing)

| # | Step | Lands | Green when |
|---|---|---|---|
| 0 | Merge the 006/007 line into `feat/008-text-torture` (owner/parent action, not a worker's) | words, edit, appkit, tools/native, UnicodeData.txt | existing suite passes on the merged branch |
| 1 | Torture harness: row map, gap list, checks, report skeleton; row tests for what holds today (B.2 bidi, B201–B207 harness rows that have data, grapheme/UTF-8 rows) | R1, R10 skeleton, part of R2 | `scripts/check-torture.sh` finds no row without a test or gap entry and no test without a row |
| 2 | UAX #14: generator, tables, `LineBreaks`, conformance file, B001–B053 rows, bug-report search for line breaking (R11) | R2 line break | 19,346 of 19,346; fresh generator run byte-identical |
| 3 | Conformance counts for grapheme, word, bidi derived from the files and asserted | R2 complete | counts equal 19,346 / 91,707 / 770,241 and the file-derived grapheme and word counts |
| 4 | Ahem advance table (generated from `Ahem.ttf`) and `AhemMeasurer` in testkit | basis of R5 | B167, B208 pass with exact numbers |
| 5 | `LineFill` in `kit.ui.text`; `PlatformMeasurer` and `AhemMeasurer` use it: UAX #14 opportunities, mandatory breaks, trailing-space hang, width 0/negative/NaN, linear `place` | wrapping | `tests/shape.test.byn` still passes; B156–B161, B179–B188, B191 pass |
| 6 | Hyphenation: generator, tables, `Hyphenation`, soft hyphen, hyphen glyph at a break; bug-report search (R11) | B195–B197 | TeX exception list and pattern self-check pass |
| 7 | Justification (inter-word, not the last line, not a line ending in a mandatory break); bug-report search | B200 | Ahem exact widths |
| 8 | Ellipsis (single line, end, cluster-safe); bug-report search | B189, B190 | Ahem exact widths |
| 9 | Corpus and generator; size ladder; headless geometry goldens; Ahem exact checks | R3, R4 (headless), R5 | goldens identical on a fresh run |
| 10 | Editing round trips over the corpus | R7 | law candidate 2 holds on every corpus text |
| 11 | Fuzz and performance budgets | R8, R9 | zero findings in the budget; budgets stored |
| 12 | CoreText reference comparison and native goldens (macOS) | R6, R4 (native) | no unexplained difference |
| 13 | Report complete (text + HTML), laws proposed, remaining gaps named with owners | R10, R1 final | report opens from the file system; map check clean |

Steps 6, 7, 8 are independent of each other after step 5. Steps 9–12 are independent of each other after step 5
(9 before 10 and 12, which read the corpus).

## Tech / dependencies

- Bayān at the pinned release (`scripts/install-bayan.sh`, `ver=`); no upgrade in this spec.
- No new runtime dependency. No HarfBuzz (decision 003).
- Vendored inputs, already in the tree with checksums:
  `testdata/unicode/18.0.0/LineBreak.txt`, `testdata/unicode/18.0.0/auxiliary/LineBreakTest.txt`
  (`SHA256SUMS-linebreak`); `testdata/fonts/ahem/Ahem.ttf` (`SHA256SUMS`);
  `testdata/hyphenation/hyph-en-us.tex` (`SHA256SUMS`, patterns on lines 61–5000, between `\patterns{` at line 60 and
  `}` at line 5001, exceptions in `\hyphenation{` lines 5003–5018, hyphenmins left 2 right 3 per its README).
- UAX #14 needs more than `LineBreak.txt`: East Asian Width for LB19a and LB30
  (`testdata/unicode/18.0.0/EastAsianWidth.txt`, vendored); Extended_Pictographic for LB30b
  (`emoji/emoji-data.txt`, vendored); General_Category for LB1 (SA → CM when Mn/Mc), LB15a/LB15b (Pi/Pf) and LB30b
  (Cn). General_Category comes from `UnicodeData.txt`, vendored on the 006/007 line
  (`SHA256SUMS-decomposition`), hence step 0. The trailing `# Cc` comments in `LineBreak.txt` are not parsed as
  data. If step 0 is refused, the alternative is to vendor `extracted/DerivedGeneralCategory.txt` (a download;
  needs the owner's yes).
- Reference engine: CoreText through the externs in `src/kit/platform/appkit.byn` (after step 0). Step 12 needs
  CoreText calls that file does not declare today; the candidates are `CTTypesetterSuggestLineBreak`,
  `CTLineGetOffsetForStringIndex` and `CTLineGetStringIndexForPosition`, and `CTFontManagerRegisterFontsForURL`
  to load Ahem. Their exact signatures must be read from the SDK headers when step 12 starts, not from this plan.
- Clock: whether Bayān `std` at the pinned release has a monotonic clock usable from tests is **not verified**.
  R8's "no faster than linear" is therefore checked by step counters (the pattern `boundaryCost` in
  `graphemes.byn` already uses), and R9's wall-clock budgets are measured by the shell script around a tool run.

## Changes by area

### `tools/unicode/`, `tools/fonts/`, `tools/hyphenation/` (generators; tables are never hand-written)

| File | What |
|---|---|
| `tools/unicode/gen-linebreak.byn` (new) | `#!` script in the shape of `gen-graphemes.byn`/`gen-words.byn` (`--ucd`, `--out`, `--tests`). Reads `LineBreak.txt` (with its `@missing: 0000..10FFFF; XX` default and the per-range defaults its header lists), `EastAsianWidth.txt`, `emoji/emoji-data.txt`, `UnicodeData.txt`. Writes `src/kit/ui/text/line-break-tables.byn` (sorted range starts + one class byte, plus the flag bits the rules need: East Asian F/W/H, Pi, Pf, Mn/Mc, unassigned Extended_Pictographic) and `tests/line-break-cases.test.byn` (every data line of `LineBreakTest.txt`, comment stripped at `#`, plus a constant with the data-line count). Output depends only on input bytes |
| `tools/fonts/gen-ahem.byn` (new) | Reads `testdata/fonts/ahem/Ahem.ttf` (`head` unitsPerEm, `hhea` ascent/descent, `cmap`, `hmtx`) and writes `src/kit/ui/testkit/ahem-tables.byn`: code point ranges → advance in font units, plus the three metrics. Asserts the values taxonomy A9 states (1000 / 800 / 200) and stops if they differ |
| `tools/hyphenation/gen-hyphenation.byn` (new) | Reads `hyph-en-us.tex`, writes `src/kit/ui/text/hyphenation-tables.byn` (patterns as a packed trie or sorted list with their digit vectors, the exception words, left/right minimums) and `tests/hyphenation-cases.test.byn` (the exception list with its break points). Keeps the file's copyright notice in the generated header, as its licence requires |
| `tools/torture/gen-corpus.byn` (new) | `testdata/torture/corpus/**` → `tests/torture-corpus-cases.test.byn` (named byte strings as hex constants, so invalid UTF-8 and bare CR survive) |
| `tools/torture/report.byn` (new) | Taxonomy file + gap list + a test log → `out/torture/report.txt` and `out/torture/report.html` |
| `tools/torture/fuzz.byn`, `tools/torture/perf.byn` (new) | Long-budget fuzz run and timed layouts, outside `bayan test` (staged beside a link to `src/kit` as `scripts/gen-goldens.sh` does, because a script finds modules only next to its entry file) |
| `tools/native/reference.byn` (new, step 12) | Lays a corpus text out with CoreText and prints line ranges, caret offsets and hit-test results in a line format the comparison reads |

### `src/kit/ui/text/` (imports only core and std; checked by `scripts/check-unicode-tables.sh`)

| File | What |
|---|---|
| `line-break-tables.byn` (generated) | As above; first line names the Unicode version and the generator |
| `linebreak.byn` (new) | `LineBreaks`: rules LB1–LB31 for Unicode 18.0.0 (revision 57, taxonomy A1) over UTF-8 bytes; an invalid byte is one character of class AL after LB1's XX rule (same unit rule as `bidi.byn`: one scalar or one stray byte). Linear, one forward pass with the bounded state LB8, LB9/LB10, LB15a/b, LB25, LB28a, LB30a need. No tailoring: SA resolves by LB1, no dictionary |
| `linefill.byn` (new) | `LineFill`: greedy first-fit over break opportunities and per-cluster advances; mandatory breaks; trailing spaces hang (excluded from width, kept in the byte range's tail); a piece wider than a line of its own breaks at grapheme cluster boundaries, at least one cluster per line, like macOS and browsers (owner, 2026-12-11); width 0 keeps one piece per line; width ≤ 0 or NaN treated as 0; optional hyphenation points with a hyphen advance; reports per line whether it ended in a mandatory break or a hyphen |
| `hyphenation-tables.byn` (generated), `hyphenation.byn` (new) | `Hyphenation`: Liang pattern matching on a lower-cased ASCII-letter word, exceptions first, left 2 / right 3 minimums, offsets on grapheme boundaries only. Words with non-ASCII letters return no points (en-US patterns) |
| `text.byn` | Module comment gains line breaking and hyphenation; `unicodeVersion` unchanged |

Not touched: `graphemes.byn`, `bidi.byn`, `words.byn`, `caret.byn`, `geometry.byn` unless a torture row finds a bug,
in which case R11 applies (row first, fix second).

### `src/kit/ui/shape/shape.byn`

- `ShapedParagraph`: `segStart`/`wordWidth`/`spaceWidth` (split at U+0020 only) are replaced by per-cluster
  advances plus the `LineBreaks` opportunities; `segment` goes. The file's header comment ("Lines break greedily
  after spaces; a paragraph holds no line break") is rewritten.
- Hard breaks: `shapeRun` panics on a run holding LF or CR (`platform.byn`), so `shape` splits BiDi runs at
  mandatory-break characters (BK, CR, LF, NL) and never sends them to the platform; they get zero advance. U+2029
  also splits the BiDi paragraph (B183); whether one handle may hold several BiDi paragraphs is decided in step 5
  (simplest: resolve each paragraph separately inside one handle).
- `lines`, `measure`, `place` call `LineFill`. `minContent` becomes the widest unbreakable piece under UAX #14;
  `maxContent` breaks only at mandatory breaks (the `ProbeMode` doc already says "as few lines as its hard breaks
  allow").
- `place` today scans every glyph for every run of every line; with real paragraphs that is quadratic (B160, B161).
  Step 5 indexes glyphs by run once at shaping.
- An opportunity inside a shaper cluster (a ligature across a break point) is dropped: lines break only where the
  shaper reported a cluster start.
- New options on `paragraph`/`reshape` (one small struct, see interfaces): alignment `start | justify`, hyphenation
  on/off, ellipsis on/off. Defaults reproduce today's output, so `tests/shape.test.byn` and
  `tests/render-layout.test.byn` do not change in step 5 beyond what UAX #14 itself changes.
- Hyphen and ellipsis glyphs: U+2010 (falling back to U+002D when the font has no glyph for it) and U+2026 are
  shaped once per paragraph, only when the option is on, so the A7 shaping count (`shapes`) stays as tested when
  the options are off.
- The 80% baseline and missing ascent (todo.md, "First window") are not fixed here; B148–B152 are gaps owned by
  that todo line.

### `src/kit/ui/layout/measurer.byn`

`IMeasurer`, `Probe`, `ProbeMode`, `Size` keep their shape: layout still never looks inside text. Doc comments are
updated where they say "widest unbreakable piece" and "hard breaks" so they name UAX #14. No signature change is
planned; if step 5 finds one is needed it is raised before coding, because `flex.byn` and `layout.byn` call it.

### `src/kit/ui/testkit/`

| File | What |
|---|---|
| `ahem-tables.byn` (generated), `ahem.byn` (new) | `AhemMeasurer : IMeasurer` and a per-cluster advance function: exact advances at any size and scale, lines through `LineFill`, caret and selection rectangles through `CaretLayout.stops` and `LineMeasure.measure`. Headless, every OS |
| `torture.byn` (new) | Corpus accessors, the size ladder, seeded adversarial generators (reusing `EditRng` from `edits.byn`), the result-line printer the report reads |
| `measurer.byn` (`FakeMeasurer`) | **Unchanged.** The layout goldens (`testdata/layout/`, `tests/layout-goldens-cases.test.byn`) are built on its space-splitting; changing it would rewrite goldens for no gain |

### `src/kit/ui/edit/` (after step 0; hook only)

The field is being redesigned separately (rope or piece table, wrapping; todo.md, Neon arch review line on
`field.byn`). This spec adds no wrapping to `FieldLayout` (`layout.byn` keeps splitting at "\n" only). The hook is
`LineFill` in `kit.ui.text`: it takes bytes, opportunities, per-cluster advances and a width, and returns line
ranges, which is what a wrapped `FieldLayout` needs and all it needs. One sentence in `layout.byn`'s header comment
points at it. R7's round trips run at the `kit.ui.text` level (caret stops, grapheme boundaries, byte inserts and
deletes) and additionally through `TextField` as it stands, in a separate test file that the redesign can replace.

### `tests/`

| File | What |
|---|---|
| `line-break-cases.test.byn` (generated), `line-break.test.byn` | Every `LineBreakTest.txt` line; prints passed/total and the first failures in full (pattern of `bidi-conformance.test.byn`); asserts executed count == generated count constant |
| `hyphenation-cases.test.byn` (generated), `hyphenation.test.byn` | Exception list, minimums, B197, non-ASCII word → no points |
| `line-fill.test.byn` | `LineFill` alone with hand-set advances: every branch (mandatory, hang, overflow piece, zero/NaN width, hyphen) |
| `torture-b1-linebreak.test.byn` … `torture-b10-harness.test.byn` | One file per taxonomy section B.1–B.10; one test per row, named `"B0NN <area>: <failure>"` |
| `torture-corpus-cases.test.byn` (generated), `torture-corpus.test.byn`, `torture-ladder.test.byn`, `torture-goldens-cases.test.byn` (generated) | R3, R4 headless, R5 |
| `torture-edit.test.byn`, `torture-edit-field.test.byn` | R7 |
| `torture-fuzz.test.byn` | R8 short seeded run inside `bayan test`; regression cases found by the long run are added here by seed and input |
| `shape.test.byn`, `render-layout.test.byn` | Updated only where UAX #14 changes an expected break; each change justified in the commit |
| `tests/conformance-counts.test.byn` | R2: executed counts for grapheme, word, bidi character, bidi (direction-expanded) against generated constants |

Shared helpers (`bytesOf`, `appendScalar` in `graphemes.test.byn`) are reused, not copied.

### `scripts/`

| File | What |
|---|---|
| `check-unicode-tables.sh` | Adds `SHA256SUMS-linebreak` to the checksum loop, the `testdata/fonts/ahem` and `testdata/hyphenation` checksum files, fresh runs of `gen-linebreak`, `gen-ahem`, `gen-hyphenation`, and their outputs to the two `cmp` lists. Its header comment is updated |
| `check-torture.sh` (new) | R1: every `| B0NN |` row of the taxonomy has exactly one test name starting `B0NN ` under `tests/torture-b*.test.byn` or exactly one line in `testdata/torture/gaps.txt`, never both, never neither; every `B0NN` in tests exists in the taxonomy; every gap line has a feature and an owner (`spec NNN` or a quoted `work/todo.md` line that exists). R2: data-line counts taken from the vendored files with `grep` equal the constants in the generated cases files and the spec's numbers. Corpus cases file equals a fresh `gen-corpus` run. Writes only under `tmp/` |
| `torture.sh` (new) | The one command (user story 1): `$BAYAN test` log → `tools/torture/report.byn`; `--fuzz <seconds>`, `--perf`, `--reference` (macOS) add the long runs. Exit 1 on any fail row |
| `fetch-unicode.sh` | `files=` gains the two line-break files so a re-fetch reproduces the tree (they were fetched by hand for commit 5252b6c); no fetch is run by this spec |

### `testdata/`

`testdata/torture/gaps.txt`, `testdata/torture/corpus/<script>/…`, `testdata/torture/golden/*.txt` (headless
geometry), `testdata/torture/budgets.txt` (R9), `testdata/torture/coretext-deviations.txt` (R6),
`testdata/native/torture/*.png` (macOS goldens, step 12).

### `docs/`

- `docs/architecture/006-text-failure-taxonomy.md`: gains section C (public bug reports, R11) as each feature
  starts, and new B-rows for Lawh bugs found; its intro line "section C … not collected" is updated. Row ids are
  never renumbered. Note: B.2 is headed B054–B088 but also holds B089; the count check in `check-torture.sh` reads
  the rows, not the headings.
- `docs/laws/`: three files with `status: proposed` (an agent may create these; enacting is the owner's), numbered
  after the last law present once step 0 lands (019 on the 007 line): every text entry point returns and covers its
  input; caret stops stay on grapheme boundaries and text stays UTF-8 under edits; layout cost is linear.
- `docs/constitution.md` Testing: "UAX #9 and UAX #29 pass Unicode's own conformance files in full" should gain
  UAX #14. That is a governance edit; proposed to the owner, not made by a worker.
- `docs/specs/008-text-torture/008-tasks.md`: written from this plan's step table.
- `work/todo.md`: the gap owners that are todo lines, and the three lines this plan leaves open (CSS properties,
  kashida/CJK justification, dictionary breaking).

## Data / interfaces

Draft spellings in the house shape (static methods on a struct, particle labels, byte spans in, `uses alloc` where a
list is returned). Final names are whatever compiles at the pinned Bayān and are recorded in the tasks file.

```
// kit.ui.text
public enum BreakKind { none  allowed  mandatory }

public struct LineBreaks {
    /// One entry per byte offset 0..=text.length: the break kind *before* that byte (LB2: [0] is none; LB3: [length]
    /// is mandatory). Offsets inside a character are none.
    public static List<BreakKind> find(ReadOnlySpan<u8> text) uses alloc
    public static string unicodeVersion()
}

public struct LineSpan {
    public i64 from          // first byte
    public i64 until         // end of visible content (trailing spaces and the break character excluded)
    public i64 next          // first byte of the following line
    public f64 width         // advances in [from, until), plus the hyphen's when hyphenated
    public bool hard         // ended by a mandatory break or the end of text
    public bool hyphenated
}

public struct FillOptions { public f64 width; public bool hyphenate = false; public f64 hyphenAdvance = 0.0 }

public struct LineFill {
    /// `advances[i]` is the advance of the cluster starting at byte i, 0 elsewhere.
    public static List<LineSpan> lines(ReadOnlySpan<u8> text, by List<BreakKind> breaks, from List<f64> advances,
                                       for FillOptions options) uses alloc
}

public struct Hyphenation {
    /// Byte offsets inside `word` where a hyphen may go, ascending.
    public static List<i64> points(ReadOnlySpan<u8> word) uses alloc
}

// kit.ui.shape
public enum TextAlign { start  justify }
public struct TextOptions { public TextAlign align = .start; public bool hyphenate = false; public bool ellipsis = false }
// PlatformMeasurer.paragraph / reshape gain a defaulted `TextOptions`; `TextLine` gains what `LineSpan` carries.
```

Line-break conformance case: the string `"× 0061 ÷ 0062 ÷"` exactly as the file gives it up to `#` (B201), same
notation as `grapheme-break-cases.test.byn`.

Test result line (what `report.byn` reads from the test log): `torture <id> <pass|fail> <detail>`; gaps come from
`testdata/torture/gaps.txt`, one per line: `B0NN | <missing feature> | <spec NNN or todo line>`.

Initial gap list (owner named at step 1; each later step removes the rows it closes): shaping-dependent rows whose
expectation is the OS shaper's output and that have no source (`ver=no`, src `none`: B092–B095, B097, B102, B104,
B111, B114, B118, B136–B138, B141, B142, B147, B165) are tested in step 12 as CoreText comparisons on macOS and are
gaps elsewhere, as native runs on Windows and Linux are a non-goal; CSS-property rows (B127, B128, B131, B134,
B151–B155, B166, B198, B199); B103 (dictionary); B116 (kashida); B148–B150 (line box and ascent); B177 (tab
stops); B209, B210 (WPT and HarfBuzz harness rows: Lawh runs neither harness; proposed as permanent gaps
"not applicable", owner to confirm since R1 has no such result).

Corpus (`testdata/torture/corpus/`): one directory per script area of R3 (latin-marks, hebrew, arabic, indic,
myanmar, tibetan, thai, cjk, hangul, emoji, mixed), files by length class (char, word, line, paragraph, essay),
plus `separators/` with one file per B.8 character (CR, LF, CRLF, VT, FF, NEL, U+2028, U+2029, tab, NUL, BOM) and
`invalid/` as hex. **Source undecided**: the spec names none and nothing is vendored. Two options for the owner:
(a) synthetic essays, built by `gen-corpus.byn` from short hand-written seed sentences per script, repeated and
permuted with a fixed seed to pass 10,000 characters (no licence question, but the seeds need a reader of each
script to be meaningful, and repetition exercises fewer break contexts); (b) vendored real prose under a licence
the owner accepts (a download, so it needs a yes). The plan assumes (a) for steps 9–12 and takes (b) as an
addition without rework, since both end in the same cases file.

Size ladder (R4), proposed: 6, 7.5, 9, 10, 11, 12, 13.3, 14, 16, 18, 24, 36, 48, 72, 96, 144, 200 points at device
scales 1 and 2; scale 1.5 added if the ladder run stays inside the R9 budget. B153–B155 (0, 0.01, 2000) run as
edge rows outside the ladder.

Goldens and tolerance (R4), proposed:
- Headless (every OS, Ahem measurer): per text × size × scale, the line ranges, line widths and caret x positions as
  text in `testdata/torture/golden/`. Tolerance 0. Essays store a line count and a hash of the line table rather
  than the table, to keep the tree small; a mismatch writes both full tables under `out/torture/`.
- Native (macOS, OS fonts, step 12): PNG snapshots for texts up to one paragraph on a reduced ladder (proposed 9,
  13.3, 24, 72 at both scales), compared with the tolerance `tools/native/pixel-parity.byn` already states in its
  header; a mismatch writes an image diff under `out/torture/diff/`. Essays are compared by line table only.
  Proposed cap for `testdata/native/torture/`: 8 MB, checked by `check-torture.sh`. Both numbers need the owner's
  yes; the alternative (every text at every size as PNG) is thousands of images in git.

CoreText comparison (R6): per corpus text × ladder size, three lists from each engine (line start offsets; caret
offsets per line in visual order; hit-test byte for a fixed grid of x per line). A difference is a pass (equal), a
fail, or matches a line of `testdata/torture/coretext-deviations.txt` (`<row or corpus id> | <what differs> |
<why Lawh keeps its behaviour>`). Expected deliberate deviations, to be confirmed by the run, not assumed: Thai,
Lao and Khmer (CoreText breaks by dictionary, Lawh's default UAX #14 does not); any place CoreText tailors UAX #14.

Budgets (R9): `testdata/torture/budgets.txt`, `<case> | <measured ms> | <budget ms>` with the machine and commit in
the header; budget = measured × a stated factor (proposed 3) so a loaded machine does not fail the run.

Report (R10): `out/torture/report.txt` and `out/torture/report.html`, one self-contained HTML file (inline CSS, no
script fetches, relative links to `out/torture/diff/`), a table per taxonomy section with pass/fail/gap counts and
a row per id. `out/` is build output, not committed.

## Risks & mitigations

| Risk | Mitigation |
|---|---|
| Step 0 not done, or merged with conflicts in files this plan edits (`check-unicode-tables.sh`, `todo.md`) | Steps 1, 2, 4, 5 (shape side), 6–8 need nothing from the 006/007 line except `UnicodeData.txt` for step 2; if the merge slips, start with 1, 4 and ask for the general-category file decision |
| `LineBreakTest.txt` assumes tailorings or rule readings the UAX text leaves open (it states its assumptions in its header) | Read the file's header before coding; the comment on each failing line names the deciding rule (`[9.0]`, `[28.0]`), and the test prints it |
| UAX #14 changes breaks that `shape.test.byn`, `render-layout.test.byn`, the render goldens or `demo/window` rely on | Step 5 lists each changed expectation; `FakeMeasurer` is untouched so layout goldens do not move; `scripts/check-goldens.sh` and `scripts/demo-check.sh` run in the step |
| Shaped once per paragraph, broken later: a hyphenation break inside a joined or kerned sequence shows the unbroken shaping | Hyphenation is en-US ASCII words only (no cursive joining); UAX #14 opportunities in Arabic fall at spaces; opportunities inside a shaper cluster are dropped. Reshaping per line is left out and named in todo.md |
| Table size against the 2–3 MB app budget: line-break ranges plus about 4,900 hyphenation patterns | Range tables as `bidi-tables.byn` does; measure the binary delta in steps 2 and 6 and record it; hyphenation tables are only linked when `Hyphenation` is referenced (to be confirmed by measuring, not assumed) |
| Generated test files grow the tree and the test build (corpus ≥ 10,000 characters × 11 areas as hex; bidi cases already large) | Hex per text, one constant each; essays stored once and sliced by the ladder test; the compile time before and after is recorded in step 9 |
| The ladder is corpus × 17 sizes × 2 scales × essay length inside `bayan test` | With Ahem, advances scale linearly with size: essays run the full ladder through `LineFill` only (cheap), and the full shape-and-place path on the reduced ladder |
| Wall-clock assertions flake on a loaded machine (other sessions run here) | Linearity by step counters, deterministic; wall-clock only in `--perf` with the factor above; never inside `bayan test` |
| CoreText differences are many and mostly font-driven | Compare structure only (offsets), not pixels, in R6; load Ahem into CoreText for the geometry rows so advances are known on both sides |
| R6 needs CoreText calls not declared in `appkit.byn`, and Bayān FFI features they might need | Signatures read from the SDK at step 12; if FFI cannot express one, the Swift stand-in (`demo/bidi-caret/macos/main.swift`) gains a print mode as `--shape` did, and that is said in the report |
| `kit.ui.edit` redesign lands mid-spec and changes `TextField` | Only `tests/torture-edit-field.test.byn` touches it; the text-level round trips do not |
| A worker hand-edits a generated file | `check-unicode-tables.sh` compares each with a fresh run; generated files say "Do not edit" on line 1 |
| Section C (bug reports) is research with unverifiable claims | Same rule as the taxonomy: a row is `ver=yes` only when the linked report was fetched and read; unread rows are not conformance evidence |
| Hyphen glyph choice (U+2010 or U+002D) differs per font | Decided per paragraph from the shaper's reply (a missing glyph), tested with Ahem and noted as a CoreText comparison row |

## Coverage check

| Req | Covered by | Notes |
|---|---|---|
| R1 | Approach step 1 and 13; Changes: `scripts/check-torture.sh`, `tests/torture-b*.test.byn`, `testdata/torture/gaps.txt`; Data: gap line format, initial gap list | Open: B209/B210 "not applicable" has no result kind in R1 |
| R2 | Steps 2, 3; Changes: `gen-linebreak.byn`, `line-break.test.byn`, `conformance-counts.test.byn`, `check-torture.sh` count check | Word conformance exists only after step 0. Grapheme and word counts are derived from the files (the spec gives numbers only for line break and bidi) |
| R3 | Step 9; Data: Corpus; Changes: `gen-corpus.byn`, `testdata/torture/corpus/` | **Flagged**: text source undecided (synthetic assumed) |
| R4 | Steps 9, 12; Data: ladder, goldens and tolerance | **Flagged**: tolerance and native golden cap are proposals; headless half has tolerance 0 |
| R5 | Steps 4, 9; Changes: `gen-ahem.byn`, `ahem.byn`; rows B167, B208 | Exact numbers, no pixel tolerance. Selection rectangles use `CaretLayout`/`LineMeasure` (text level) |
| R6 | Step 12; Tech (CoreText calls); Data: CoreText comparison, deviations file | Needs step 0. CoreText signatures unverified in this plan |
| R7 | Step 10; Changes: `torture-edit.test.byn`, `torture-edit-field.test.byn`; `kit.ui.edit` hook | Field half needs step 0 and is replaceable by the redesign |
| R8 | Step 11; Changes: `torture-fuzz.test.byn`, `tools/torture/fuzz.byn`, `torture.sh --fuzz`; Tech (clock) | **Flagged**: time budget not in the spec; linearity by step counters |
| R9 | Step 11; Data: budgets; Changes: `tools/torture/perf.byn`, `budgets.txt` | **Flagged**: budget numbers measured, factor proposed |
| R10 | Steps 1, 13; Changes: `tools/torture/report.byn`, `scripts/torture.sh`; Data: report | — |
| R11 | Steps 2, 6, 7, 8 (search per feature); Changes: `docs/` taxonomy section C | New rows enter `check-torture.sh` automatically |
| Q1 build: line breaking | Steps 2, 5 | Default UAX #14 only |
| Q1 build: hyphenation | Step 6 | en-US and U+00AD only |
| Q1 build: justification | Step 7 | Inter-word only; B116, B134 uncovered (gaps) |
| Q1 build: ellipsis | Step 8 | Single line, end; behaviour in mixed-direction lines to be fixed in step 8 against CoreText, not specified |
| Law candidates (3) | Step 13; Changes: `docs/laws/` proposed files | Enacting is the owner's |

Uncovered or partly covered, stated plainly: the CSS-property surface for the new features; kashida, CJK and
hanging-punctuation justification; dictionary line breaking; native checks on Windows and Linux (a spec
non-goal); WebKit as a second reference (Q3, "maybe later").

## Owner decisions (2026-12-11)

- Soft hyphen with automatic hyphenation off: the line may still break at U+00AD and shows a hyphen there (browser
  default). A later "never break" mode for code editors would be a third setting, not a change of this default.
