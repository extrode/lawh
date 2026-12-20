# 016 — Native parity
Status: draft, macOS slice built (2026-12-18); pass rules not yet set
Created: 2026-12-18

Owner's goal: "parity with AppKit doing everything the native way: Swift, SwiftUI, swiftc, all of it, and for every OS
its native method, with a parity test. We'll then compare our app to the OS native in every way, including perf
tests, to ensure we're doing everything the way they should, without sacrificing quality and speed."

## Problem
Lawh's gates check Lawh against itself: goldens, budgets from its own past runs (testdata/perf/budgets.txt), a 16 ms
frame ceiling. None says whether a Lawh window looks, behaves, reads to VoiceOver or performs like the window the OS's
own toolkit would make. A budget can be met while Lawh is twice as slow as AppKit.

## What parity means
For each OS a **native twin** reproduces the gallery's first page (demo/gallery, src/demos/gallery) in that OS's own
toolkit: the same controls, sizes, texts, English and Arabic. Lawh and the twin are run on the same flags and scripts
and compared on four dimensions.

| Dimension | Compared | How |
|---|---|---|
| Look | Pixels of a window capture, English and Arabic | Mean channel difference and share of pixels off by >32, Lawh against twin (`parity-probe diff`); a human reads the pairs |
| Behavior | Keys (Tab order, arrows, Home/End, word moves), mouse (click, double/triple click, drag select), text editing, IME (dead keys, marked text, emoji picker), focus ring, menus (Edit, context), live resize | The same `--ui-script` run on both; the end state (field text, caret, focus, status) compared; live resize by a real held drag |
| Accessibility | The AX tree, node by node | `role\|label` per node, in tree order, diffed as multisets; then per node: actions, value, focused, frame |
| Perf | Launch to first frame; memory (peak footprint at launch and over a long run); frame time while resizing (scripted and live) and scrolling; typing latency; CPU at idle | The same scripts on both, medians of repeated runs; table of Lawh, twin, ratio |

Text and structure are not copied by hand: the twins read the gallery's own catalogs (`src/demos/gallery/locales/*.ftl`).

## Twins per OS
| OS | Twin | Build | State |
|---|---|---|---|
| macOS | AppKit in Swift (`native-twins/macos/appkit-gallery`) | `swiftc`, no Xcode project | built |
| macOS | SwiftUI (`native-twins/macos/swiftui-gallery`), hosted in an NSWindow for the shared flags | `swiftc` | built |
| Linux | GTK 4 (C) and Qt 6 Widgets (C++); each metric is judged against the better of the two. AT-SPI for the tree | `cc`, `c++` | later (phase 3) |
| Windows | Win32 in C++ drawing with Direct2D and DirectWrite, presented through DirectComposition: the stack Windows Terminal and Chromium are built on. Not WinUI 3, whose XAML layers cost speed and which Microsoft itself does not lead with. UI Automation for the tree | MSVC `cl` | later (phase 4) |

### Rival rules
- **The best, not the average.** Each metric is judged against the fastest, leanest twin on that OS, never a mean of
  twins. SwiftUI stays as a second reference; AppKit is the bar on macOS.
- **Fair twins.** A twin is written the way that platform's experts would write it: release build (`-O`, `/O2`),
  the platform's recommended fast paths (layer-backed views, cell reuse, `DirectWrite` caching), no debug or logging
  on hot paths, the same warm or cold state as Lawh. Each twin's README lists the settings. A twin found slower than
  it should be is fixed before its numbers are used; a comparison that flatters Lawh is a bug.

## Requirements
- R1 Each twin reproduces the gallery's first page: header (heading, four locale buttons), Text, Buttons and choices,
  Pictures, Lists and panes, Progress, Menus and dialogs, status bar. Sizes: a 900x640 window, 12 pt margins, the
  canvas 64x32, the icon and image 16x16, the list 20 rows of 20 pt.
- R2 Twin texts come from the gallery's catalogs; a key missing in a locale falls back to English. Arabic lays out
  right to left.
- R3 Twins take the flags Lawh's scripts use: `--size WxH`, `--snapshot <png>`, `--ui-script` (a subset of Lawh's
  words: `tab shift-tab left right up down text:<hex> click:XxY scroll:DXxDY@XxY resize:WxH wait:<ms> close`),
  `--quit-after-frames N`, `--log-events` (`live <w>x<h> <µs>` per live-resize frame, as Lawh prints), `--locale`.
- R4 One harness per OS (`scripts/parity-check-<os>.sh`) runs Lawh and every twin on the same metrics and prints one
  table: Lawh, each twin, and Lawh ÷ twin. Captures, AX dumps and logs stay in `tmp/parity/`.
- R5 The AX comparison lists what only Lawh has and what only the twin has.
- R6 Keeping in step: a gallery change that adds, removes or renames a control changes the AX diff; the parity run
  then shows it, and the twin is changed in the same branch. Texts follow by themselves (R2).
- R7 Pass rule, set after two weeks of recorded numbers on one machine (phase 2), per metric:
  - perf: Lawh ≤ 1.10 × the better twin (time, memory, CPU), or better;
  - live resize and typing: also under the absolute 16 ms / 8 ms;
  - AX: no twin-only control role (Lawh missing a control the OS exposes); a label mismatch is a failure;
  - look: a reviewed pair per locale; the number gates only drift (a change of >1 point from the last reviewed run);
  - behavior: the end states equal, per script.
- R8 release-check gets a `parity` gate (macOS) once R7's rules hold on two consecutive release candidates. Until
  then the harness reports only.

## Non-goals
- Pixel equality with AppKit's controls. Lawh draws its own look; the look number tracks drift, a human judges it.
- Twins of every gallery page or of overlays' contents (menu items, dialog) in this spec's first phases.

## Measurement notes
- Every native run needs an awake, unlocked screen (`CGDisplayIsAsleep` and `CGSSessionScreenIsLocked` both 0) under
  `caffeinate -dimsu`, and no other real-mouse script at the same time.
- Lawh's driven window posts each step and waits for its sentinel; a twin runs one step per run-loop turn and draws
  (`displayIfNeeded`, `CATransaction.flush`). Per-event costs are (run − launch) ÷ events.
- A SwiftUI `ScrollView` ignores a scroll event sent straight to the window, so the SwiftUI scroll number measures
  nothing yet (task T9).
