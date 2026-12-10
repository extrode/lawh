---
id: L012
title: No silent CSS
status: enacted
kind: property
scope: src/kit/css/emit.byn
enacted: 2026-12-10
proof: tests/laws-css.test.byn
check: bash scripts/check-law.sh L012
---

## Statement
For every stylesheet set given to `Compiler.compile`, every declaration in every input file either becomes a delta
in the compiled sheet (directly, through a shorthand's longhands, or through the width/height rewrite) or produces
at least one diagnostic whose line and column are that declaration's.

## Counterexample looks like
A file holding `.a { colr: red; }` compiling with no error and a sheet whose rule for `.a` has no deltas.

## Proof notes
Mutation: deleted the unknown-property error (`emit.byn` 591 and 593, the two `is not a property Lawh knows` calls, in turn); the proof failed with the `colr`/`widht` cases reported silent. Reading: "that declaration's line and column" is taken as a diagnostic on the declaration's line with its column inside the declaration (value errors point at the value). Custom-property definitions in a top-level `:root` take effect through `var()` and give no delta; the proof does not generate them.
