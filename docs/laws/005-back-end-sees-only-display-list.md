---
id: L005
title: Back ends see only the display-list contract
status: proposed
kind: invariant
scope: src/kit/ui/raster/
---

## Statement
No module under `src/kit/ui/raster/` imports `kit.ui.node`, or any layout or style module; its kit imports are
limited to `kit.ui.render`, `kit.core` and the standard library.

## Counterexample looks like
`src/kit/ui/raster/raster.byn` gaining `import kit.ui.node` to read a node's rect directly instead of the chunk's.
