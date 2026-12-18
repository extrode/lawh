---
id: L017
title: A multi-click selection covers the clicked position
status: enacted
enacted: 2026-12-11
proof: tests/laws-edit.test.byn
check: bash scripts/check-law.sh L017
kind: property
scope: src/kit/ui/edit/
---

## Statement
For every text, every click position inside the field's text, and click counts 2 and 3, the resulting selection
contains the byte offset the click resolves to (start <= offset <= end). When that offset lies inside a word (a
word-like segment from `Words`), a double-click selects a non-empty range.

## Counterexample looks like
Double-click on the middle of `"مرحبا"` in `"Hello مرحبا"` selects 6..6 (empty) because the hit offset was mapped
through the visual order twice.

## Proof notes
- Mutation: `rangeAt` (src/kit/ui/edit/field.byn) starts the double-click range one word segment early. Fails with seed 292, windows, clicks 2, cluster 13..15 under the point, selection 0..8.
- The clicked position is the cluster whose visual box holds the point, not `FieldLayout.hit` (nearest caret slot, which at a bidi run boundary maps to a far byte).
