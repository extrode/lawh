# Current

What's in flight right now. Keep it SMALL: one focus at a time where possible.

Exactly **one** task, the one being worked on right now. Not a list: the list is `../tasklist.md`,
and this is a window onto one entry of it. If two things are genuinely in flight, that is a fact
worth seeing here rather than hiding, but it is the exception.

- P4 delete the Swift host (`../tasklist.md`); P3 merged 2026-12-12 on the Bayān v0.5.2 pin.

Log (one line every 2 hours, newest last):

- 2026-12-10 P1 path-deps smoke test passed (window demo through `local/lawh` matches its golden); grammar-lint
  finding posted to the board for Bayān. Phase 0 tasklist archived.
- 2026-12-10 Bayān dev has neither path deps nor FFI yet (`extern c` → BYN1001 on dev 229fbe69bf); demo package
  layout probed: entry must sit under `src/app/` (BYN1012 otherwise), on the board.
- 2026-12-10 merged to dev while waiting: `test/present-import-guard` (demo-check holds `kit.ui.present` clear of
  `kit.ui.node`), `fix/window-colour-restyle` (colour-only restyle re-places text; `a` toggles accent; 3-frame golden),
  `perf/present-skip-idle` (idle frames at an unchanged size send nothing); 504 tests, demo-check 3/3.
- 2026-12-11 P3 started: native backend (`appkit.byn`), demos open a window without Swift; demo-check 3/3, 504 tests.
- 2026-12-11 P3 built on `feat/p3-ffi-platform`: 514 tests, demo-check 3/3, native-check (9 shaping cases, 2 snapshots), laws and layout clean. Left: pin move to a Bayān tag with FFI (none yet), then merge.
- 2026-12-11 P3 review fixed (pools, scale change, ⌘H, empty bitmap, blank present, whole-point `--size`, parity cap); 514 tests, native-check with 2 new controls. Blocked: any `@link(framework:)` in kit.platform breaks a linux-x64 build (the land compiler has no `comptime if`), against the constitution's headless rule.
- 2026-12-11 Bayān: FFI ships in v0.5.2 (tagged today); the `@link(framework:)` Linux fix is taken for 0.5.3 (owner picks `@link(os:)` or `comptime if`). P3 merges on the 0.5.3 pin unless the owner decides otherwise.
- 2026-12-11 Bayān owner chose `@link(framework: "...", os: .macos)` for 0.5.3 (`comptime if` later). On the 0.5.3 pin: add `os: .macos` to the five `@link` lines in `src/kit/platform/appkit.byn`, check a linux-x64 build of `demo/window`, then merge.
- 2026-12-12 v0.5.2 has `@link(os:)` but it only drops the link flag, so off-macOS callers stay undefined. Owner chose to split: native host moved to `kit.platform.macos` behind `IPlatformHost` (plan 005); `kit.platform` links on linux-x64 (`demo-check.sh --linux`), 515 tests, snapshot byte-identical. P3 merged to dev.
