---
id: L029
title: Every argument a translation uses is declared by its source with a compatible type
status: enacted
enacted: 2026-12-12
kind: property
scope: tools/l10n/
---

## Statement
For every locale catalog and every message in it, every argument the translation references (in a placeable or a
selector) is declared by the same message in the source catalog, with a type the source declares as compatible
(a number used as a plural selector is declared a number). A catalog that breaks this is rejected by the compiler,
naming the file, message and argument (spec 012 L-c; R4, R6).

## Counterexample looks like
`de.ftl` has `file-count = { $count } Dateien in { $folder }`, the source declares only `$count`, and the compiler
accepts it; at run time `{ $folder }` renders as a placeholder.
