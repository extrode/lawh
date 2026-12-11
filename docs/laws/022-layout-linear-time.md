---
id: L022
title: Text layout time is at most linear in the text length
status: enacted
enacted: 2026-12-11
kind: property
scope: src/kit/ui/text/, src/kit/ui/shape/shape.byn
---

## Statement
For every text, the work to segment, break and lay out a paragraph, counted in deterministic steps, is at most a
measured constant times its length in bytes: doubling any input at most doubles the step count, plus a fixed
allowance.

## Counterexample looks like
A line of 10,000 ZWJ characters takes 4x the steps of a line of 5,000 because each grapheme check rescans from the
start of the run.
