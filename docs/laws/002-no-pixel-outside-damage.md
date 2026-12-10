---
id: L002
title: Software.draw never writes outside the frame's damage
status: enacted
enacted: 2026-12-10
kind: property
scope: src/kit/ui/raster/raster.byn
proof: tests/laws.test.byn
check: bash scripts/check-law.sh L002
---

## Statement
For every frame, drawn with `Software.draw` into a buffer filled with a sentinel colour that no scene uses, every pixel outside the union of the frame's
damage rectangles (cut to the window) still holds the sentinel after the draw.

## Counterexample looks like
A frame with damage (10, 10, 5, 5) and a glyph run whose chunk extends to x = 20; after the draw, pixel (18, 12)
changed even though it is outside the damage.

## Proof notes
Made `Software.draw` clear the whole window instead of the damage rect; failed with `seed 1, frame 1: pixel (0, 0) outside the damage changed`.
