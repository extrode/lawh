---
id: L030
title: After any sequence of locale changes the UI equals a fresh start in the final locale
status: enacted
enacted: 2026-12-12
kind: invariant
scope: src/kit/locale/
---

## Statement
After any sequence of locale changes applied to a running window, every visible text, its reading direction and the
layout in the next frame and accessibility tree equal those of a fresh start of the same window in the final locale.
Focus, selection, scroll position and typed text are kept as they were before the changes (spec 012 L-d; R7, R9).

## Counterexample looks like
Switching `en` -> `ar` -> `en` leaves one label in Arabic or the layout mirrored, while a fresh start in `en` shows
every label in English, left to right.
