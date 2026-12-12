---
id: L030
title: After any sequence of locale changes the UI equals a fresh start in the final locale
status: enacted
enacted: 2026-12-12
kind: invariant
scope: src/kit/locale/
proof: tests/laws-locale.test.byn
check: bash scripts/check-law.sh L030
---

## Statement
After any sequence of locale changes applied to a running window, every visible text, its reading direction and the
layout in the next frame and accessibility tree equal those of a fresh start of the same window in the final locale.
Focus, selection, scroll position and typed text are kept as they were before the changes (spec 012 L-d; R7, R9).

## Counterexample looks like
Switching `en` -> `ar` -> `en` leaves one label in Arabic or the layout mirrored, while a fresh start in `en` shows
every label in English, left to right.

## Proof notes
Seeded loop: 240 sequences of 1-6 changes over en, ar, de, he (setLocale, setCatalogs, field assignment + relocalize), each compared node by node with a fresh window (names, shown text, direction, boxes, glyphs, icon paths, accessibility tree) and focus, selection, scroll and typed text kept. Mutations: `Styler.setBase` not storing the direction, and `Table.relocalize` not marking content texts stale, each failed the property test with seed and sequence.
