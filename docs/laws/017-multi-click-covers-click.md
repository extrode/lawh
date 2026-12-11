---
id: L017
title: A multi-click selection covers the clicked position
status: enacted
enacted: 2026-12-11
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
