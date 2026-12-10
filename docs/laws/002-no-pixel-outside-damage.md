---
id: L002
title: A back end never writes outside the frame's damage
status: proposed
kind: property
scope: src/kit/ui/raster/raster.byn
---

## Statement
For every frame and every starting buffer, after `Software.draw`, every pixel outside the union of the frame's
damage rectangles (cut to the window) has the same bytes it had before the draw.

## Counterexample looks like
A frame with damage (10, 10, 5, 5) and a glyph run whose chunk extends to x = 20; after the draw, pixel (18, 12)
changed even though it is outside the damage.
