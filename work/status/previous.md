# Previous Task: Midad's menu keys landed; Dalil's name drag zone and focus-out

**Status:** COMPLETED 2026-12-22 on `feat/midad-024-dalil-drag-zone`

- Merged `fix/native-menu-key-equivalents` (Midad 024, implementation `c9003ed7`) as `26ce6807`. M1 stays open for its native golden.
- `c84c60fd`: `GridDragZone.name(column)`; the window losing focus ends an armed grid press or a sweep (`uiGridPressCancel`). Two tests; both fail when the change is undone. Neon: no findings.
- Checks: full suite 2,836 passed, 1 failed under load (`gridKeyCells` 100 ms: 306 ms at load 14; 52–54 ms rerun alone, 3 of 3); l10n and build-check pass.
