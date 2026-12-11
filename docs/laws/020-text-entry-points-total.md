---
id: L020
title: Every text entry point is total and covers its input
status: enacted
enacted: 2026-12-11
kind: property
proof: tests/laws-text.test.byn
check: bash scripts/check-law.sh L020
scope: src/kit/ui/text/, src/kit/ui/shape/shape.byn
---

## Statement
For every input byte sequence (valid or invalid UTF-8, any length), each text entry point (grapheme, word, bidi
and line-break segmentation, `LineFill`, `Hyphenation`, paragraph shaping and placing, caret and hit-test queries)
returns without panic, and the boundaries or ranges it returns are ascending, start at 0, end at the input length,
and leave no byte uncovered or covered twice.

## Counterexample looks like
A lone continuation byte `0x80` followed by "a": grapheme segmentation panics with "string slice splits a code
point", or returns the boundaries 0, 2, skipping the boundary at 1.

## Proof notes
- Mutation: `unitAt` gives a lone invalid byte a length of 2 when a byte follows it (src/kit/ui/text/graphemes.byn). Fails with `input 8061: isBoundary at 1 is true, the walk says false` (the walk gave 0, 2), and on seeds 2, 6, 8, 16 and on.
- `PlatformMeasurer` and `TextField` take a `string`, so they get the input's valid clusters (`TextFuzz.valid`); the field's hit-test runs on texts up to 2,000 bytes.
