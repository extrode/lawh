---
id: L001
title: Incremental rendering equals a full render
status: enacted
enacted: 2026-12-10
kind: property
scope: src/kit/ui/render/recorder.byn, src/kit/ui/raster/raster.byn, src/kit/ui/node/node.byn (service walk: paintIds, removed)
---

## Statement
For every scene and every sequence of edits (paint, shift, reorder, clip, insert, remove), drawing each frame
the `Renderer` produces into one persistent buffer with `Software.draw`, with only that frame's damage redrawn, leaves the buffer
byte-identical to a single full render of the final scene into a fresh buffer. The node table's service walk is part
of the claim: the painted and removed ids it reports are what the recorder damages.

## Counterexample looks like
A node moves 10 px right; the incremental buffer still shows its old pixels at the previous position because the
old bounds were never damaged, while the full render shows background there.
