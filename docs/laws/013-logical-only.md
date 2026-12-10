---
id: L013
title: No physical property reaches the compiled sheet
status: enacted
kind: guard
scope: src/kit/css/emit.byn
enacted: 2026-12-10
---

## Statement
For every physical property or physical keyword value in CSS (`margin-left`, `left`, `border-top-width`,
`text-align: left`, …), a stylesheet using it either fails to compile with an error naming the logical replacement,
or, for `width`, `height` and their min/max forms only, compiles with a warning and a delta on the logical property
(`inline-size`, `block-size`). No compiled sheet holds a delta that came from a physical property under its own name.

## Counterexample looks like
`.a { margin-left: 4px; }` compiling to a sheet whose `.a` rule has a delta, with no error reported.
