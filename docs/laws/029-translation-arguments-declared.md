---
id: L029
title: Every argument a translation uses is declared by its source with a compatible type
status: enacted
enacted: 2026-12-12
kind: property
scope: tools/l10n/
proof: tests/laws-locale.test.byn
check: bash scripts/check-law.sh L029
---

## Statement
For every locale catalog and every message in it, every argument the translation references (in a placeable or a
selector) is declared by the same message in the source catalog, with a type the source declares as compatible
(a number used as a plural selector is declared a number). A catalog that breaks this is rejected by the compiler,
naming the file, message and argument (spec 012 L-c; R4, R6).

## Counterexample looks like
`de.ftl` has `file-count = { $count } Dateien in { $folder }`, the source declares only `$count`, and the compiler
accepts it; at run time `{ $folder }` renders as a placeholder.

## Proof notes
Mutation in `MessageCompiler` (compile.byn): a text argument used as a number in a translation became a report instead of an error; 2 of the 3 L029 tests failed (`r.errorCount() == 1` got 0). Seeded loop: 300 cases of undeclared and text-as-number arguments in placeables, `NUMBER()` and plural selectors, plus the spec counterexample (`de.ftl`, `$folder`) and a text plural selector (`pt-BR.ftl`).
