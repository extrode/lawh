# Result (ccc): Lawh spec 002, BiDi (UAX #9)

Brief: `docs/handoffs/2026-12-09-1833-ccc-bidi.md`. Branch: `feat/002-bidi` (not merged).

## Outcome

Both Unicode 18.0.0 conformance files pass in full. `bayan test` from the package root: **32 passed, 0 failed**, with `capabilities: []`.

| File | Lines passed / total | Cases | Run time (`--only`, 4 cores) |
|---|---|---|---|
| `BidiTest.txt` | 490846 / 490846 | 770241 (one per base-direction bit) | 2–6 s |
| `BidiCharacterTest.txt` | 91707 / 91707 | 91707 | 0.5 s |

Whole suite: 2.3–3.6 s once built; a cold build with the generated cases takes about 8 s. Bayān 0.4.4, safe mode.

## History of the data

`unicode.org` is refused by the cloud egress proxy (`HTTP/1.1 403 Forbidden (agent proxy: no rule or network setting
allows this host)` on every `https://www.unicode.org/Public/18.0.0/ucd/…` URL, 2026-12-09). The owner vendored the
files and generated the tables locally (`b8cae90`, `b93ec17`). Here: `sha256sum -c SHA256SUMS-bidi` is OK for all
five files, and `tools/unicode/gen-bidi.byn` run twice on them gives output byte-identical to each other and to the
committed `bidi-tables.byn` (R7).

## Failing lines found with the real data, and the cause

One cause behind both classes: **sos and eos read resolved levels instead of embedding levels.** X10 defines sos and
eos from the embedding levels that X1–X8 assign. The resolver reads them from the shared `levels` list, but by then
I1–I2 of an earlier isolating run sequence had already raised the neighbouring character's level, which changed its
parity and so the direction of sos. Fixed in `db093c6`: the X1–X8 levels are kept in `embedded`, and sos, eos and the
sequence level read from that.

| Class | Lines | Example | What went wrong |
|---|---|---|---|
| AN before an embedding, NSM inside it | `BidiTest.txt` 76 lines: 17614, 100430–100435, 102683, 102769, 102840, … (`AN RLE NSM`, `AN RLE BN NSM`, `AN PDF RLE NSM`, `AN BN RLE NSM`, with an X9 control after; bitsets auto and LTR) | `AN RLE NSM` LTR: want `2 x 1`, got `2 x 2` | AN at embedding level 0 was raised to 2 by I2, so sos of the RLE run was taken as max(2, 1) = even → L, and W1 gave the NSM L, which I1 raised to 2. With embedding level 0 it is max(0, 1) = 1 → R, and the NSM stays at 1 |
| Text after a closed embedding (and its trailing numbers) | `BidiCharacterTest.txt` 10 lines: 162, 164, 167, 168, 171, 172, 175, 176, 292, 303 | 162: `05D0 202A 05D1 202C 0020 0031 0020 0032`, want `1 x 3 x 0 0 0 0`, got `1 x 3 x 1 2 1 2` | Bet at embedding level 2 resolves to 3. sos of the following level-0 run must come from 2 (→ L, so W7 makes the digits L and N1 the spaces L). Reading 3 gave R. Lines 292/303 are the same with a bracket before the embedding (`a ( b RLE c PDF ) 1`): `)` and the space follow the wrong sos |

## Review fixes (second round)

- **Mirroring table out of order (MEDIUM).** `BidiMirroring.txt` 18.0.0 is not in code point order: line 505, U+1DB10,
  comes before U+1DB03..U+1DB09. The generator copied it as read, and `Bidi.mirrored` searches by halves, so it
  returned the input for U+1DB03..U+1DB09. Now the generator sorts the bracket and mirror tables, and it panics rather
  than write any table (`classStarts`, `bracketCodes`, `mirrorCodes`) that is not strictly increasing. Only the order
  of the last mirror entries changed in `bidi-tables.byn`. A new test sends all 438 `BidiMirroring.txt` pairs, in
  file order, through `Bidi.mirrored`.
- **`.fs` on the library package (MEDIUM).** Removed: `package.byn` is back to `capabilities: []`. Routes checked:
  - A test-scoped capability: none. The 0.4.4 manifest has one `capabilities` field, a bound on the whole package
    (spec §14), tests included.
  - A separate package under `tests/conformance/` depending on lawh by path: not possible. 0.4.4 does not read
    `deps` at all (the manifest parser has no field for it), and a module is found only next to the entry file
    (BYN2004, "put the module's `.byn` files in `kit/ui/text/` next to the entry file").
  - **Chosen: generated cases**, as `feat/002-graphemes-width` does. `gen-bidi.byn` also writes
    `tests/bidi-conformance-cases.test.byn`: BidiTest.txt as 1328 groups, one per `@Levels`/`@Reorder` block, with
    a case written as one letter per class plus its bitset digit; BidiCharacterTest.txt line by line, with its line
    number; and the mirroring pairs in file order. It is the only route that works in 0.4.4 and leaves the package
    without `fs`. The cost is size: the file is 11 MB (the vendored data is 15 MB) and adds about 5 s to a cold build.
    The generator still reads the files, as a `#!` script, which the package bound does not cover.
- **`line(from:until:)` with `from > until`** now panics with `BidiParagraph.line: from F is after until U`. There
  is no test for it: Bayān 0.4.4 has no way to assert a panic.
- **Property test run checks.** The test now checks what its comment claims: the runs are non-empty, inside the line,
  disjoint and with no gap; read in visual order they go left to right; and every character's level after L1 equals
  its run's level.

## Break-checks

Each was applied to `src/kit/ui/text/bidi.byn` and then restored. The suite was back at 30/30 afterwards.

| Broke | Tests that failed |
|---|---|
| Mirror sort removed from the generator | The generator stops: `panic: mirrorCodes: entry 432 (0x1db03) is not above entry 431 (0x1db10)` |
| Mirror sort and the sortedness check both removed, tables regenerated | "R3: every BidiMirroring.txt pair through Bidi.mirrored": `mirrored(U+1DB03)` returned U+1DB03, want U+1DB04 |
| Every run reported at level 0 | "R4: runs are in visual order with byte ranges", "R4, L-c: the line map is a permutation …" (the new level check) |
| N0 dropped (`resolveBrackets` not called) | `BidiCharacterTest.txt` 77156 / 91707 (14551 lines fail, e.g. 44–47, 52: brackets around mixed text such as `05D0 05D1 ( 05D2 05D3 [ & e f ] . ) g h`); unit test "R3: N0 brackets take the embedding direction around strong text of it". `BidiTest.txt` still passes: it has no bracket characters |
| sos/eos back to resolved levels | `BidiTest.txt` 490770 / 490846, `BidiCharacterTest.txt` 91697 / 91707 (the classes above) |
| L1 dropped (trailing whitespace keeps its level) | `BidiTest.txt` 400122 / 490846; unit test "R4: L1 trailing whitespace and separators go to the paragraph level" |
| L2 dropped (no reversal) | `BidiTest.txt` 227053 / 490846, `BidiCharacterTest.txt` 39709 / 91707; 3 unit tests: "R4: L2 reverses right-to-left runs", "R4: runs are in visual order with byte ranges", "R4: a line is a byte range of the paragraph" |
| R6: invalid byte as L instead of ON | "R6: an invalid byte is one character of class ON", "R6: invalid bytes between Hebrew letters resolve as neutrals" |

## Change by file

| File | Change |
|---|---|
| `docs/specs/002-text-layer/002-plan-bidi.md` | Plan |
| `src/kit/ui/text/bidi.byn` | UAX #9: P2–P3, X1–X10 (BD9 isolate matching, depth 125, overflow counters), W1–W7, N0 (BD16, 63-entry stack, U+2329/232A ≡ U+3008/3009), N1–N2, I1–I2, L1–L2. Runs and logical↔visual maps. Each invalid byte is one ON character |
| `src/kit/ui/text/bidi-tables.byn` | Generated: 1272 class ranges, 130 brackets, 438 mirrors, all sorted |
| `tools/unicode/gen-bidi.byn` | Generator of the tables and the test cases. A `#!` script, so it is its own entry module. Sorts the tables and refuses unsorted output |
| `tests/bidi-conformance-cases.test.byn` | Generated conformance cases (11 MB), so no test needs `fs` |
| `tests/bidi.test.byn` | 26 tests: unit tests per rule family, R6, the L-c property over 600 seeded random lines, a random-byte run (500 inputs) |
| `tests/bidi-conformance.test.byn` | 5 tests: the class samples, the cases' Unicode version, every mirroring pair, every line of both files; prints passed / total and the first 20 failures with their input |
| `testdata/unicode/18.0.0/` | Owner's vendored files and `SHA256SUMS-bidi` |
| `package.byn` | `capabilities: []` (unchanged from `dev`); `grammar` words for BYN5014 |

API: `Bidi.resolve(bytes, as: .ltr | .rtl | .detect)` returns a `BidiParagraph` (`baseLevel`, `length`, `start(i)`,
`level(i)`, `bidiClass(i)`, `isRemoved(i)`, `line(from:, until:)`). A `BidiLine` has `runs` in visual order as
`BidiRun { start, until, level }`, plus `visual(logical)`, `logical(visual)`, `level(i)` and `start(i)`. Also
`Bidi.classOf(rune)`, `Bidi.mirrored(rune)` and `Bidi.unicodeVersion()`.

## Requirements

- R3, R4: both conformance files pass in full; unit tests cover each rule family.
- L-c: a property test over 600 seeded random mixed-script lines with random bases and sub-ranges. The map is a
  permutation, `visual(logical(v)) == v`, and the runs cover the line's bytes once.
- R6: invalid bytes are ON, one character per byte; 500 random byte strings, no panic, and the characters cover the
  input.
- R7: the generator is deterministic: two runs give the same tables and cases (`cmp`).
- R8: `bidi.byn` and `bidi-tables.byn` import nothing, and the package declares no capabilities, so no `fs`.
- R9: every list is allocated once per call and grows with the input; nothing is allocated per character. Work is
  linear, except that L2 is O(n × levels on the line), with at most 126 levels.

## Decisions taken

- Input is `ReadOnlySpan<u8>`, not `string`: a Bayān `string` is always valid UTF-8, and R6 needs invalid bytes.
- Each byte of an ill-formed sequence is its own ON character (`E2 82 61` is three characters).
- A `B` inside the input ends embeddings (X8) but not the paragraph: one base level for the whole input, taken from
  the text before the first `B`. Both files pass with this reading.
- Characters removed by X9 get the level of the character before them, or the base level (UAX #9 §5.2). L1 resets
  trailing ones.
- No `fs` in the package: the conformance cases are generated into a test file (see the review fixes).

## Bayān gaps found

- No tuple destructuring in `let` (`let (a, b) = f()`): `decodeAt` packs length and code point into one `i64`.
  Logged in `work/todo.md`.
- Not gaps, but rules worth knowing: every parameter after the first needs a particle, and a dropped `removeLast()`
  result must be `let _ =`.

## Left open

- `work/tasklist.md` T2 is not ticked: it covers the grapheme and width half too, on `feat/002-graphemes-width`.
  `work/status/` is not rolled: `current.md` is T1, owned elsewhere.
- `deno run -A ~/.claude/tools/structure-audit.js` and `laws-check.js` could not be run: `~/.claude/tools` does not
  exist in the cloud environment.
- L-c is a property test, not yet an enacted law in `docs/laws/`. That is the owner's claim to make; `/prove` then.
