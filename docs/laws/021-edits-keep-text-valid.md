---
id: L021
title: Caret moves and edits keep the text valid and the caret on a grapheme boundary
status: enacted
enacted: 2026-12-11
kind: invariant
proof: tests/laws-text.test.byn
check: bash scripts/check-law.sh L021
scope: src/kit/ui/edit/
---

## Statement
For every corpus text, after any sequence of caret moves (by character, word, line, both directions, with and
without selection), inserts and deletes at any reachable caret stop, the text is valid UTF-8 and every caret stop
and selection end is a grapheme-cluster boundary of the current text.

## Counterexample looks like
In "e" + U+0301 + "x", a delete-backward from the end followed by a move left leaves the caret at byte 1, between
the "e" and its combining accent.

## Proof notes
- Mutation: `moveBackwardAndModifySelection` steps back one byte, not one cluster (src/kit/ui/edit/field.byn). Fails with `mac, corpus tibetan/paragraph, sequence type:e0a495 left type:cc81 type:e2808d type:e2808d ctrl-alt-backspace alt-return alt-shift-down type:d790 ctrl-shift-b: from caret 3 anchor 3 of "0ad790", the caret is at 2, not a grapheme boundary of 3 bytes`.
- Essays are cut to their first 400 bytes (at a grapheme boundary): the field relays out after every edit and Bayan 0.5.1 never frees.
