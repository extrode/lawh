# Previous Task: M1 closed; files opened from Finder; kept file metadata

**Status:** COMPLETED 2026-12-22 on `feat/os-open-files`

- M1: the native golden `menu-key-equivalents.png` from an off-screen run; `perf-check.sh --native` passes.
- `EventKind.openFiles` (Midad); `scripts/open-files-check-macos.sh` proves it on a real app bundle.
- `Files.keepMetadata`, `Files.hidesContents` (Midad).
- Grid accessibility leak: 1,592 → 201 bytes per event (ceiling 250).
- Neon review: three findings, all fixed (setuid copied, Intel `stat`, newlines in file names).
