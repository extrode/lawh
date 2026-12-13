# Current

What's in flight right now. Keep it SMALL: one focus at a time where possible.

Exactly **one** task, the one being worked on right now. Not a list: the list is `../tasklist.md`,
and this is a window onto one entry of it. If two things are genuinely in flight, that is a fact
worth seeing here rather than hiding, but it is the exception.

- Spec 013 responsive UI (`docs/specs/013-responsive-ui/013-tasks.md`), branch `feat/013-responsive-ui`: every task
  but T14 built and reviewed (loops 1–3). T14 (budgets) waits on the owner's handler-budget (R2) decision.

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
- 2026-12-11 Spec 006 (text-editing defaults) done on `feat/006-text-editing-defaults`: 174 binding rows, 878 tests, 15 native scripts, laws L015–L017 proven; merges into `feat/caret-editing`. Next: spec 007 (UI driver, drafted) and spec 008 (text-rendering conformance, research in).
- 2026-12-11 Building spec 011 (standard controls) on `feat/011-standard-controls`: docs/specs/011-standard-controls/011-tasks.md, M2 first (T1 budget run, T2 style/node prerequisites).
- 2026-12-14 013: T15 native latency on mb1 (click 172 µs, key 2151 µs, focus 4136 µs median), full review F1–F16 + G1–G6 fixed, 1844 tests; T14 blocked on R2.
