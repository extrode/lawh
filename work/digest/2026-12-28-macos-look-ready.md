# 2026-12-28 macOS look ready to judge; fixes on `dev`

## What changed
- `dev` has Midad's memory fixes, the scroll bar fix and Harf's L5, L12, L13, L17, L24 (`1a03c90b`).
- `feat/mac-controls-look` (macOS sizes, glass, shadows, grids, split view) holds `dev`. Not merged: waiting for you.

## Verified
- Look branch: tests, l10n, demos, goldens, look, panics, build → all pass (`tmp/full-look.log`).
- Not verified: your eyes on live apps; hover, motion and popovers against AppKit.
- Before/after shots: `tmp/look-audit-1227/index.md`.

## Open
- Popovers are cut at the window's edge; no state animation; scroll bars don't fade.
- macOS blur buffers only grow (`work/todo.md`).
- A wrapped `textView(as: .area)` can keep or drop its bar by history (`work/todo.md`).

## Next
- Finish `feat/textview-l3` (two fixes unproven), review, merge into `dev`.

## Questions

### Q1. Judging the macOS look (about 10 minutes of your screen)
- [x] Open the gallery and title-bar demos now; I merge if you like them (recommended)
- [x] Merge into `dev` now, I'll judge later

Meanwhile: the branch stays out of `dev`.
Note:

### Q2. Should sidebars get the system's translucent material by default?
- [x] No, only where the app asks (recommended): as built; saves up to about 5 MB per window
- [ ] Yes, as in Finder

Meanwhile: only where the app asks.
Note:

Still open from before: `2026-12-27-asks-on-dev.md` and `2026-12-27-windows-plan.md`.
