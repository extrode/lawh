---
id: L004
title: Drawing a frame twice equals drawing it once
status: retired
kind: property
scope: src/kit/ui/raster/raster.byn
---

## Statement
For every frame and every starting buffer, drawing the frame into the buffer twice leaves the same bytes as
drawing it once.

## Counterexample looks like
A translucent rectangle whose damage rect is not cleared before drawing, so the second draw blends over the first
and the overlap pixel goes from alpha 128 to alpha 192.

## Retired
2026-12-10 by the owner after Neon's review, before enactment: duplicates L001 and spec 003 R23, and would rule out scroll-blit.
