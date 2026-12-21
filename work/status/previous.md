# Previous Task: Add icon image support

**Status:** COMPLETED 2026-12-21 on `feat/grid-group-headers-icon-view`

## What was done
- Added `ICells.iconImage`: an app-owned `Ui.addImage` id or `0xFFFFFFFF` for no picture, requested only when an icon enters the window.
- Cached picture ids per visible slot and painted `ImagePrim` values inside the existing icon rects; no-picture cells retain bordered placeholders.
- Added old/new image damage for id, rect and alpha changes, clipped to each band; preserved selection, hover, RTL, scale, clipping and viewport-bounded requests.
- Wired gallery `FileIcons`: deterministic stand-ins for fake/golden hosts and real file-type icons for the native demo, with backing-scale reloads and grid invalidation.
- Added image/no-image, RTL, scale, damage and virtualization tests plus a live presenter test; refreshed `gallery-grids` and its embedded golden.

## Verification
- `B=$(bash scripts/install-bayan.sh) && "$B" test`: **2,801 passed**.
- `bash scripts/l10n-check.sh`: generated files and catalogs pass.
- Full `laws-check.js --run`: **All laws hold (36 enacted, 19 proposed)**.
- Final Neon review: **no high/medium findings**. Structure audit: 0 errors, 108 existing/external warnings; `git diff --check` passes.

## Open follow-ups
- V3 sticky/group-aware layout is current. Neon rejected capped scans and estimated geometry; exact layout needs explicit group boundaries.
- Headless `UiFrame.raster` still ignores image calls; recorded in `work/todo.md`. Presenter delivery and painter output are tested directly.
