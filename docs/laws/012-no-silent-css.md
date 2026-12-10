---
id: L012
title: No silent CSS
status: enacted
kind: property
scope: src/kit/css/emit.byn
enacted: 2026-12-10
---

## Statement
For every stylesheet set given to `Compiler.compile`, every declaration in every input file either becomes a delta
in the compiled sheet (directly, through a shorthand's longhands, or through the width/height rewrite) or produces
at least one diagnostic whose line and column are that declaration's.

## Counterexample looks like
A file holding `.a { colr: red; }` compiling with no error and a sheet whose rule for `.a` has no deltas.
