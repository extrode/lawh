---
id: L030
title: After any sequence of locale changes the UI equals a fresh start in the final locale
status: proposed
kind: invariant
scope: src/kit/locale/
---

## Statement
After any sequence of locale changes applied to a running window, the next frame and accessibility tree equal those
of a fresh start of the same window and state in the final locale: same texts, same reading direction, same layout
(spec 012 L-d; R10, R11).

## Counterexample looks like
Switching `en` -> `ar` -> `en` leaves one label in Arabic or the layout mirrored, while a fresh start in `en` shows
every label in English, left to right.
