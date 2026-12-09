# Result (ccc): Lawh spec 002, graphemes and width

Brief: `2026-12-09-1832-ccc-graphemes-width.md`. Branch `feat/002-graphemes-width`, not merged.

## Status: blocked on the Unicode data download

The code, generator, tests and scripts are done and tested against a hand-made fixture. The Unicode 18.0.0 files are
**not vendored**, so the real tables and conformance data are not generated or committed. This branch's
`bayan test` does not compile until they are.

**The exact download error.** This session's network policy refuses `www.unicode.org`. Each of the five files:

```
$ curl -fsS -o EastAsianWidth.txt https://www.unicode.org/Public/18.0.0/ucd/EastAsianWidth.txt
curl: (56) CONNECT tunnel failed, response 403
[agent-proxy] www.unicode.org:443 — connect_rejected, HTTP 403 (the egress proxy refused the connection)
```

I tried twice, an hour apart. No mirror was used, because the files' origin could not be checked against
anything.

**`bayan test` on the branch as committed** (no generated files):

```
error BYN2001: `propStarts` is not defined          (and propValues, widthStarts, widthValues, tablesVersion)
error BYN2001: `graphemeBreakCases` is not defined  (tests)
error BYN2001: `widthGolden` is not defined         (tests)
```

**To finish, on a machine that can reach unicode.org:**

```
bash scripts/fetch-unicode.sh                         # testdata/unicode/18.0.0/** + SHA256SUMS
bayan=$(bash scripts/install-bayan.sh)
"$bayan" run tools/unicode/gen-graphemes.byn          # writes the 2 tables + 2 test-data files
"$bayan" test                                         # expect 20 passed; R1 prints "n / n lines pass"
bash scripts/check-unicode-tables.sh                  # R7 fresh run identical, R8 imports
git add testdata/unicode src/kit/ui/text/*-tables.byn tests/grapheme-break-cases.test.byn tests/width-golden.test.byn
```

If R1 fails on some lines, the most likely cause is a UAX #29 rule change in 18.0 that this code does not have. The
test prints the first 10 failing lines. The golden width table uses real 18.0 property values as far as known; any
line that fails there is a golden or rule question, not a typo to paper over.

## Changes by file

| File | Change |
|---|---|
| `src/kit/ui/text/graphemes.byn` | UTF-8 decoding with one-cluster-per-invalid-byte; UAX #29 rules GB3–GB13, GB9c, GB999; `graphemeEnd`, `graphemeCount`, `nextBoundary`, `previousBoundary`, `isBoundary`. Next/previous walk back to a pair the rules alone break, then scan forward (R2) |
| `src/kit/ui/text/width.byn` | `width(cluster)` 0/1/2 by nine numbered rules in its header; `columns(text)` |
| `src/kit/ui/text/text.byn` | `unicodeVersion()` returns the generated `tablesVersion` (will be `"18.0.0"`) |
| `tools/unicode/gen-graphemes.byn` | Bayān generator: UCD files → packed range tables + test-data consts; version read from the data |
| `scripts/fetch-unicode.sh` | vendors the five files, writes `SHA256SUMS` |
| `scripts/check-unicode-tables.sh` | checksums, fresh-run `cmp` (R7), import check (R8) |
| `testdata/width/width-golden.txt` | 38 golden widths, each citing its rule |
| `tests/graphemes.test.byn`, `tests/width.test.byn` | conformance, L-a, L-b, fuzz, golden, rule cases |
| `tests/text.test.byn` | expects `"18.0.0"` (the shared smoke test; it had to change with `unicodeVersion`) |
| `docs/specs/002-text-layer/002-plan-graphemes.md` | the plan, updated with what was built |
| `docs/specs/002-text-layer/002-spec.md` | ccc proposals under *Open questions* |
| `work/todo.md`, `docs/lessons/for-ai.md` | vendoring step, Bayān gaps, lessons |

Not touched: `bidi*`, `package.byn`, `.github/`, `dev`, `main`.

## Tests

20 tests. Against the **fixture** tables (a hand-made subset of real property values for about 60 scalars, with 21
hand-checked conformance lines; kept in `tmp/`, never committed): **19 passed, 1 failed**. The one failure is
`R7: tables record Unicode 18.0.0`, which is correct, because the fixture's version is `fixture`.

- Fixture conformance: 21 / 21 lines. **Real conformance count: not run** (no data).
- L-b: next/previous/isBoundary agree with a scan at every offset −1…length+1 of every conformance line and of 2,000
  seeded random inputs.
- L-a: 2,000 seeded random inputs (random bytes mixed with rule-exercising scalars): no panic, boundaries strictly
  increasing from 0 to the length, none inside a valid scalar (checked by a decoder written apart from the module's).
- The generator's output is byte-identical between runs on the same fixture.

## Break-checks (fixture tables; source restored with `git checkout -- <file>`)

| R# | Broke | Failed |
|---|---|---|
| R1 | GB9 no longer joins Extend | R1 conformance, R1 mark, R1 GB9c, R9 long runs, R5 golden |
| R2 | `previousBoundary` returns one cluster too far back | both R2 L-b tests, R1 regional indicators, R2 inside-scalar, R6 invalid bytes, R9 |
| R5 | East_Asian_Width W counted 1 | R5 golden, R5 sum over clusters |
| R6 | an invalid lead byte swallows the next byte | R6 invalid bytes, R6 overlong/surrogate, R6 L-a fuzz, R2 L-b fuzz, R6 width |
| R7 | one value edited in `grapheme-tables.byn` | the fresh-run `cmp` in `check-unicode-tables.sh` reports it differs |
| R8 | `import kit.ui.foo` | the import check in `check-unicode-tables.sh` prints it |
| R9 | a `List` allocated in `graphemeCount` | does not compile: BYN6002 "`graphemeCount` uses `alloc` but does not declare it" |

## Decisions taken

- Ambiguous East Asian width = 1; invalid UTF-8 = one cluster per byte, width 1, `Control` for breaking (brief).
- Unicode files vendored, not fetched at build time.
- No `fs` capability added to `package.byn`: the generator writes conformance lines and golden widths as `const`
  arrays into `tests/*.test.byn`, so the library and its tests stay pure. R7's fresh-run check and R8's import check
  need file and process access, so they live in `scripts/check-unicode-tables.sh`, not `bayan test`.
- Out-of-range offsets: `nextBoundary(< 0)` = 0, `previousBoundary(> length)` = length (smallest greater / largest
  smaller boundary). Added to the spec's open questions.
- Width rule order (`width.byn` header): Default_Ignorable before East_Asian_Width (U+3164 is 0), emoji presentation
  by VS16/VS15 and Emoji_Presentation, and a ZWJ sequence takes its first emoji's width.

## Bayān gaps (0.4.4), in `work/todo.md`

- A struct cannot hold a `ReadOnlySpan<u8>` (BYN3001). So there is no allocation-free `graphemes(text)` view. The
  iteration step is `graphemeEnd(text, from:)`.
- A required parameter label must be a particle (BYN5008/BYN5006), though spec §10 allows the parameter's own name.
  Worked around with particles and small structs.
- A test reading `testdata/` needs `.fs` in package `capabilities` (BYN6004). Worked around with generated consts.

## Left open

- Vendoring and generating (above). Until then the branch does not compile, so do not merge it.
- The real R1 conformance count.
- CI hook for `scripts/check-unicode-tables.sh`.
- Task T2 is not ticked and the status window is not rolled: the task is not done.
