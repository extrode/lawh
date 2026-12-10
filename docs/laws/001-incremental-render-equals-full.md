---
id: L001
title: Incremental rendering equals a full render
status: proposed
kind: property
scope: src/kit/ui/render/recorder.byn
---

## Statement
For every scene and every sequence of edits (paint, shift, reorder, clip, insert, remove), drawing each frame
the `Renderer` produces into one persistent buffer, with only that frame's damage redrawn, leaves the buffer
byte-identical to a single full render of the final scene into a fresh buffer.

## Counterexample looks like
A node moves 10 px right; the incremental buffer still shows its old pixels at the previous position because the
old bounds were never damaged, while the full render shows background there.
