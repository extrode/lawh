# 002 — Text layer (`kit.ui.text`)
Status: approved 2026-12-10
Created: 2026-12-09

## Problem

Midad must edit Arabic and Hebrew mixed with code correctly, and every Lawh control that shows text needs the same
answers: where one user-perceived character ends, which way each run of text goes and in what order runs appear on a
line, and how many columns a character takes in a monospace grid. Bayān has none of this today (`std.text` is
planned, not built). Getting it wrong shows up as a caret that splits a letter from its mark, Arabic drawn left to
right, or columns that drift. The owner decided (decision 001) that this layer lives in Lawh as `kit.ui.text`, built
so it can move into Bayān `std.text` later without a rewrite.

## Goals

- Grapheme cluster boundaries per Unicode UAX #29, passing the Unicode conformance file in full.
- Bidirectional resolution and reordering per Unicode UAX #9, passing both Unicode conformance files in full.
- Character width for a monospace grid (East Asian Width plus zero-width and emoji rules), with a published table.
- Usable by Midad's buffer and cursor work and by Lawh's renderer from day one.
- Movable into Bayān `std.text` as a file move.

## Non-goals

- Shaping (glyph selection, ligatures, Arabic joining forms): HarfBuzz in Lawh phase 1.
- Line breaking (UAX #14) and word boundaries: a later spec; the API leaves room for them.
- Normalization, case mapping and folding: Bayān `std.text` scope, not needed by phase 0.
- Fonts, glyph advances and proportional measurement.
- Locale-tailored rules; the layer is ordinal and invariant, as `std.text` is planned to be.

## User stories

- As Midad's cursor model, I want the next and previous grapheme boundary from any byte offset, so that arrow keys
  and delete never split a character.
- As Midad's display map, I want the visual order of runs on a line and each run's direction, so that mixed
  Arabic/English lines display and hit-test correctly.
- As Lawh's text control, I want an explicit base direction or one detected from the first strong character, so that
  a field's direction follows its content.
- As a terminal-grid view, I want the column width of each grapheme, so that columns line up.
- As a Bayān maintainer, I want to lift this module into `std.text` later without changing callers beyond the import.

## Requirements

- R1 Given UTF-8 text, the layer yields grapheme cluster boundaries as byte offsets, per UAX #29 extended grapheme
  clusters, at the Unicode version the tables are generated from.
- R2 From any byte offset, the layer finds the next and the previous grapheme boundary without scanning from the start
  of the text.
- R3 Given a paragraph and a base direction (left-to-right, right-to-left, or detect), the layer resolves embedding
  levels per UAX #9, including explicit embeddings, overrides and isolates, and the bracket-pair rule.
- R4 For a line within a resolved paragraph, the layer returns the visual order of its runs with each run's level,
  and the logical↔visual index map, per UAX #9 rules L1–L2.
- R5 The layer reports the column width of a grapheme cluster as 0, 1 or 2, with the rules written down (East Asian
  Width, zero-width and combining characters, emoji presentation).
- R6 Invalid UTF-8 never panics: each invalid byte is treated as one cluster with neutral direction and width 1, and
  the behaviour is documented.
- R7 Unicode tables are generated from the Unicode data files by a checked-in generator, and the Unicode version is
  recorded; regenerating from the same files gives identical tables.
- R8 The module imports only Bayān `core` and `std`, never another Lawh module, and its names follow the shape
  planned for `std.text` (`graphemes`, ordinal and invariant).
- R9 No call allocates per character; work is linear in the input for boundaries and resolution.

## Acceptance criteria

- R1: every line of `GraphemeBreakTest.txt` for the recorded Unicode version passes.
- R3/R4: every line of `BidiTest.txt` and `BidiCharacterTest.txt` passes (levels and reorder).
- R2: for every offset in the conformance strings, next/previous boundary equals the boundary found by a scan from
  the start.
- R5: a golden table of width per test code point matches the documented rules.
- R6: a fuzz run over random bytes finds no panic and returns boundaries that cover the input exactly.
- R8: an import check over the module lists only `core` and `std`.

## Law candidates

- L-a (property): for every byte string, the grapheme boundaries are strictly increasing, start at 0, end at the
  length, and every boundary lies on a UTF-8 code point start or an invalid byte.
- L-b (property): for every offset, next/previous boundary from that offset agree with a scan from the start.
- L-c (property): for every paragraph and line, the logical→visual map is a permutation and its inverse is the
  visual→logical map.
- L-d (invariant): `kit.ui.text` imports only `core` and `std`.

## Decisions (were open questions)

Approved 2026-12-10 by the owner (relayed to Lawh by the Bayān session). Every ccc proposal below is the decision:
Unicode 18.0.0 vendored with `SHA256SUMS`; ambiguous East Asian width 1, no switch; R2 boundaries outside the text
as proposed; `graphemeEnd(text, from:)` as the interim name; U+115F width 2; Regional Indicator look-back capped at
128, R9 kept.

- Unicode version to pin (latest at generation time, recorded in the module). (plan)
- Where the conformance files live: vendored in the repo or fetched by the generator with a pinned checksum. (plan)
- Width of ambiguous East Asian characters: 1 by default, with a switch? (plan; owner only if it changes Midad's
  defaults)
- Unicode version: 18.0.0, vendored under `testdata/unicode/18.0.0/` with `SHA256SUMS` (ccc proposal; graphemes plan).
- Ambiguous East Asian width: 1, no switch yet (ccc proposal: add a parameter only when Midad needs one).
- R2 for offsets outside the text: `nextBoundary` below 0 is 0, `previousBoundary` past the length is the length, i.e.
  smallest boundary greater / largest boundary less than the offset (ccc proposal).
- `graphemes` as a borrowing view needs Bayān to store borrows in structs; until then the step is
  `graphemeEnd(text, from:)` (ccc proposal; does the API shape for `std.text` accept this interim name?).
- R5 exception: U+115F HANGUL CHOSEONG FILLER is width 2, although it is Default_Ignorable_Code_Point (the
  zero-width rule). It is a leading jamo (Grapheme_Cluster_Break L) that starts a syllable block, its East Asian Width
  is W, and wcwidth gives 2. In the golden table as `115F` and `115F 1161`.
- R1 vs R9, Regional Indicators: exact GB12/GB13 pairing depends on the whole run of indicators before an offset, so
  no bounded search can give it from an arbitrary offset. `kit.ui.text` looks back at most 128 indicators: pairs
  hold for the first 128 of a run (64 flags), and each indicator after that is a cluster of its own. This is a
  tailoring of UAX #29 for runs that real text does not have; the conformance file passes in full (853 / 853).
  (ccc proposal; owner: accept the limit, raise it, or trade R9 for exactness in RI runs?)
