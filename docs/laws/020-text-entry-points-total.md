---
id: L020
title: Every text entry point is total and covers its input
status: enacted
enacted: 2026-12-11
kind: property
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
