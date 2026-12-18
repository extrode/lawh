---
id: L006
title: Every render golden decodes and is within the size bound
status: retired
kind: invariant
scope: testdata/golden/render/
---

## Statement
Every `.png` file under `testdata/golden/render/` decodes with `Png.decode` (RGBA8, stored deflate, valid CRC and
Adler-32), is non-empty and at most 256 by 256 pixels, and the goldens together stay within 4 MB.

## Counterexample looks like
A golden saved by an image editor with real deflate compression, which `Png.decode` refuses with "image data is
not a zlib stream of stored blocks".

## Retired
2026-12-10 by the owner after Neon's review, before enactment: duplicates spec 003 R20.
