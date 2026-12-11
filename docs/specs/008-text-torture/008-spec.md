# 008 — Text torture suite
Status: approved
Created: 2026-12-11

## Problem

Lawh draws and edits text for every app built on it. Text fails in many small ways at once: a mark split from its
base, a caret that jumps across a direction change, a line that breaks inside an emoji, a CR LF counted as two
breaks, a 1 px seam at a font size nobody tried. Today the text layer is checked against the Unicode grapheme, word
and bidi test files, plus a few goldens of one demo string at one size. Nothing exercises paragraphs, essays, every
kind of line break, many font sizes, mixed scripts, or the long tail of known text-engine failures. A browser engine
is tested by tens of thousands of reftests and conformance files. Lawh should be tested at that level.

## Goals

- Every row of the failure taxonomy (`docs/architecture/006-text-failure-taxonomy.md`, 223 rows after T7/T8) has a test. Each
  test passes, or is listed as a known gap with the reason and the spec that will close it.
- Every Unicode conformance file that covers a text feature Lawh implements runs in full, on every build.
- A text corpus (single words up to essays, every script in the taxonomy, every line-break character) renders at a
  ladder of font sizes. The output is compared with goldens and with the OS's own text engine on macOS.
- Fuzzing finds no panic, hang or quadratic case in shaping, breaking, bidi, caret or hit testing.
- One report says what holds, what fails and what is a known gap, per taxonomy area.

## Non-goals

- Vertical text, ruby, and math layout.
- Rich-text editing (styles inside a field).
- Spell check, hyphenation dictionaries and language-specific justification, unless open question 1 adds them.
- Native runs on Windows and Linux. Their checks are specified; they run when those backends land (as in spec 007).

## User stories

- As a Lawh maintainer, I want one command that tells me which text behaviours hold, so that a regression in any
  script or size is caught before it ships.
- As an app author on Lawh (Midad), I want paragraphs in Arabic, Hebrew, Devanagari, Thai, CJK and emoji to render
  and edit the way the OS does, so that my users do not meet broken text.
- As the person who reported a text bug, I want it to become a permanent test, so that it never returns.

## Requirements

- R1 Every taxonomy row maps to exactly one test id. Its result is pass, fail or known gap. A known gap names the
  missing feature and the spec or todo line that owns it.
- R2 The Unicode conformance files for every implemented algorithm run in full (every data line, every direction
  bit): grapheme, word and bidi (already vendored), and line break once line breaking exists. The run counts the
  cases executed, and that count must equal the count derived from the file.
- R3 A corpus covers lengths from one character to an essay (at least 10,000 characters per script), in every
  script area of the taxonomy (Latin with combining marks, Hebrew, Arabic, Indic, Myanmar, Tibetan, Thai, CJK,
  Hangul, emoji). It includes every line-break and separator character in taxonomy B.8, and mixed-direction
  paragraphs.
- R4 Each corpus text renders at a font-size ladder from 6 to 200 points, including fractional sizes and at least
  two device scales. The result is compared with a stored golden within a stated tolerance.
- R5 A test font with known metrics (each glyph a full em box) checks geometry exactly: advances, line heights,
  caret rectangles and selection rectangles, with zero tolerance.
- R6 On macOS, the same text at the same size is laid out by the OS text engine. Line break positions, caret stops
  and hit-test results are compared with Lawh's. Each difference is listed as a pass, a fail, or a documented
  deliberate deviation.
- R7 Editing round trips hold on every corpus text: move the caret through every stop, forwards and back; select
  every range end; insert and delete at every boundary. The text stays valid UTF-8 and no cluster is split.
- R8 A fuzzer feeds random and adversarial input (invalid UTF-8, long runs of combining marks, deep bidi nesting,
  thousands of ZWJ, one very long line) to every text entry point. Within a time budget it finds no panic, no hang
  and no case whose time grows faster than linearly in the input.
- R9 Performance bounds: layout of an essay and of a one-million-character line finish within budgets that are
  measured and stored. A regression past the budget fails the run.
- R10 One report (text and a static HTML page) lists results by taxonomy area, with counts and links to diffs.
- R11 Publicly reported text bugs in other engines (taxonomy section C, still to collect) are added as rows with
  their source link. A new Lawh text bug becomes a row before it is fixed.

## Acceptance criteria

- R1: a check over the taxonomy file and the test tree finds no row without a test and no test without a row.
- R2: the conformance run prints the case counts. They equal 19,346 (line break, once implemented), 91,707 (bidi
  character) and 770,241 (bidi, expanded by direction bits) for Unicode 18.0.0, each with zero failures.
- R4/R5: each golden mismatch saves an image diff. The fixed-metric font checks report the exact numbers, not a
  pixel tolerance.
- R6: on macOS, the comparison report has a row per corpus text and size, with no unexplained difference.
- R8: a fuzz run of the stated budget ends with zero findings. Each finding found during development becomes a
  regression test.
- R10: the report opens from the file system with no server.

## Law candidates

- For every input byte sequence, every text entry point returns without panic, and its boundaries cover the input
  exactly (from R7/R8).
- After any sequence of caret moves and edits, the text is valid UTF-8 and every caret stop is a grapheme boundary
  (from R7).
- For every text, layout time is at most linear in its length, within a measured constant (from R8/R9).

## Open questions

1. **Decided (2026-12-11, user): spec 008 builds the missing features.** Line breaking (UAX #14 first),
   hyphenation, justification and ellipsis are built in this spec, each with its torture tests, not only recorded
   as gaps.
2. **Decided (2026-12-11, user): downloads.** Fetched and vendored: Unicode 18.0.0 `LineBreak.txt` and
   `LineBreakTest.txt`, the Ahem font (public domain) and the TeX `hyph-en-us` patterns (permissive notice). Noto is
   not fetched; tests use the OS fonts and per-OS goldens.
3. **Decided (2026-12-11, user): reference engine.** CoreText on macOS. WebKit (already on every Mac) may be added
   later as a CSS-level reference for justification, hyphenation and ellipsis where CoreText has no CSS equivalent.
4. **Decided (2026-12-11, user): public bug reports** are collected alongside the build, per feature, as each
   feature starts.
