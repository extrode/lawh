# 008 — Tasks
Plan: ./008-plan.md

- [x] T0 Merge the 006/007 line into feat/008-text-torture — files: merge a4bd818 — covers: plan step 0 — done when: suite passes on the merged branch (947 passed)
- [x] T1 Torture harness: row map, gap list, `scripts/check-torture.sh`, report skeleton, row tests for what holds today — files: `tests/torture-b*.test.byn`, `testdata/torture/gaps.txt`, `scripts/check-torture.sh` — covers: R1, R10 (skeleton), R2 (part) — done when: the check finds no row without a test or gap entry and no test without a row
- [x] T2 UAX #14: `tools/unicode/gen-linebreak.byn`, `src/kit/ui/text/line-break-tables.byn`, `src/kit/ui/text/linebreak.byn`, `tests/line-break*.test.byn`, fetch/check scripts; bug-report search for line breaking — covers: R2 (line break), R11 — done when: every LineBreakTest.txt case passes and a second generator run is byte-identical
- [x] T2b Bug-report search for line breaking (browser and OS trackers), new rows into the taxonomy — covers: R11 — done when: rows added or "none new" recorded with the searches run
- [x] T3 Conformance counts for grapheme, word, bidi derived from the files and asserted — files: `tests/conformance-counts.test.byn`, `scripts/check-torture.sh` — covers: R2 — done when: counts equal the file-derived numbers
- [x] T4 Ahem advance table and `AhemMeasurer` — files: `tools/fonts/gen-ahem.byn`, `src/kit/ui/testkit/ahem.byn` — covers: R5 (basis) — done when: B167, B208 pass with exact numbers
- [x] T5 `LineFill` in kit.ui.text; `PlatformMeasurer` and `AhemMeasurer` use it — files: `src/kit/ui/text/`, `src/kit/ui/shape/shape.byn`, `src/kit/ui/layout/measurer.byn` — covers: Q1 wrapping — done when: `tests/shape.test.byn` passes; B156–B161, B179–B188, B191 pass; `place` linear
- [x] T6 Hyphenation (Liang en-US + U+00AD), hyphen glyph at a break; bug-report search — files: `tools/hyphenation/`, `src/kit/ui/text/`, `shape.byn` — covers: Q1, R11 — done when: B195–B197 and the TeX exception list pass
- [x] T7 Justification (inter-word); bug-report search — files: `shape.byn`, testkit — covers: Q1, R11 — done when: B200 passes with Ahem exact widths
- [x] T8 Ellipsis (single line, end, cluster-safe); bug-report search — files: `shape.byn`, testkit — covers: Q1, R11 — done when: B189, B190 pass with Ahem exact widths
- [ ] T9 Corpus generator, size ladder, headless geometry goldens, Ahem exact checks — files: `tools/torture/gen-corpus.byn`, `testdata/torture/corpus/`, goldens — covers: R3, R4 (headless), R5 — done when: goldens identical on a fresh run
- [ ] T10 Editing round trips over the corpus — files: `tests/torture-edit*.test.byn` — covers: R7 — done when: law candidate 2 holds on every corpus text
- [ ] T11 Fuzz and performance budgets — files: `tests/torture-fuzz.test.byn`, `tools/torture/{fuzz,perf}.byn`, `budgets.txt`, `scripts/torture.sh --fuzz` — covers: R8, R9 — done when: zero findings in budget; budgets stored
- [ ] T12 CoreText reference comparison and native goldens (macOS) — files: `tools/native/`, deviations file — covers: R6, R4 (native) — done when: no unexplained difference
- [ ] T13 Report complete (text + HTML), remaining gaps named with owners — files: `tools/torture/report.byn`, `scripts/torture.sh` — covers: R10, R1 (final) — done when: report opens from the file system; map check clean
- [ ] T14 Draft the three law candidates as proposed (`/laws new`) — files: `docs/laws/` — covers: Law candidates — done when: files exist with status proposed (enacting is the owner's)
