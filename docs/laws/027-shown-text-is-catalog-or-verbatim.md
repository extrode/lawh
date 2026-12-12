---
id: L027
title: Every shown or announced text is a catalog message or marked verbatim
status: enacted
enacted: 2026-12-12
kind: invariant
scope: src/kit/locale/
---

## Statement
For every frame drawn and every accessibility tree published while the UI test suite runs under the pseudo-locale,
every text shown or announced either came from a catalog lookup (so it carries the pseudo-locale's transform) or
is a `Text` marked verbatim. No untransformed, unmarked string appears in any frame or accessibility node (spec 012
L-a; R1, R10).

## Counterexample looks like
A button label built from a string literal `"Cancel"` draws as `Cancel` under the pseudo-locale, where every catalog
message draws transformed (for example `[Ćåñçéļ]`), and the string is not marked verbatim.
