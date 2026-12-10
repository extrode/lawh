---
id: L001
title: Incremental rendering equals a full render
status: enacted
enacted: 2026-12-10
kind: property
scope: src/kit/ui/render/recorder.byn, src/kit/ui/raster/raster.byn, src/kit/ui/node/node.byn (service walk: paintIds, removed)
proof: tests/laws.test.byn
check: bash scripts/check-law.sh L001
---

## Statement
For every scene and every sequence of edits (paint, shift, reorder, clip, insert, remove), drawing each frame
the `Renderer` produces into one persistent buffer with `Software.draw`, with only that frame's damage redrawn, leaves the buffer
byte-identical to a single full render of the final scene into a fresh buffer. The node table's service walk is part
of the claim: the painted and removed ids it reports are what the recorder damages.

## Counterexample looks like
A node moves 10 px right; the incremental buffer still shows its old pixels at the previous position because the
old bounds were never damaged, while the full render shows background there.

## Proof notes
Dropped the removed node's extent from the recorder's pending damage; failed with `seed 301, edit 0 (remove): filled-rect: byte 2080 (pixel 8, 8) is 200, full render 255`.
