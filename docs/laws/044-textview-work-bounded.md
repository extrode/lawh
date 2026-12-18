---
id: L044
title: Text view work is bounded by the viewport
status: proposed
kind: property
scope: src/kit/ui/control/textview*.byn
---

## Statement
For every source length n and every scroll or edit script, the view's node count, the bytes it reads, the lines it
lays out, the glyphs it shapes and the AX elements it publishes per frame are at most the visible rows times the
row width plus a constant that does not depend on n, and they are equal for n = 100 KB and n = 200 MB under the
same viewport and script (spec 018 R1, R2, R14; extends L025, L034).

## Counterexample looks like
Scrolling a 200 MB source by one page reads, lays out or shapes more than the same scroll over 100 KB, or the view
creates a node or keeps an object per line outside the window.
