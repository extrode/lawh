# 022 — Tasks

Plan: `022-plan.md`. Proof places: **M** the Mac, **S** Windows over ssh, **U** Windows logged on, unattended. A task is
done when its proof ran, with the commit named. Each task but the spikes ships tests for its plain functions, and a
`UiTest` or UI script case when a user would see it (constitution).

The first five merges (`022-plan.md`, Start now): 1 = T1, T2; 2 = T3, T5; 3 = T6, T7; 4 = T8, T9, T11; 5 = T10, T17.
T4 follows them, before T16.

## Spikes

- [ ] T1 S1, the pump: written (`tools/windows-spike/pump/main.byn`). Done when: every line says `ok` in S; in U with
  `--show`, the count goes on while an edge and the title bar are dragged, and the system menu is open. Settles R1.
- [x] T2 S2, COM: `tools/windows-spike/com/main.byn`. Verified in U on `wlt1` (`tmp/windows-ui-check-022-083803/T2/run.log`): `Office` mapped 6 of 6 units (6 glyphs), `سلام` mapped 4 of 4 units to one font (font scale 1, script 3 in 1 parts, 4 glyphs), `ok` (exit 0). Settles R18, R21's order.
- [x] T3 S3, paint: `tools/windows-spike/paint/` (`881d587c`). Verified in S on `wlt1`: whole 2.57 ms avg (200 rects, 5,000 glyphs), damaged 200×40 0.16 ms avg, private memory 22.93 MB, `SetDIBitsToDevice` 1080 scanlines in 2.72 ms (`ok`). Settles R12, R14.
- [x] T4 S4, shell: `tools/windows-spike/shell/`. Verified in U on `wlt1` (`scripts/windows-ui-check.sh --case
  spike-shell`): 6 turns inside a file dialog, 6 inside a task dialog, 7 inside a drag onto itself (payload seen, copy).
  The drag must start after `WM_LBUTTONDOWN` is taken from the queue, or OLE drops at once. Settles R6, R40.

## A picture

- [x] T5 The module: `win32.byn`, `com.byn`, `host.byn`, `src/kit/platform/native/native.byn`; `extern c` blocks in
  `appkit.byn` (`d498a4ca`). Covers: R7's block, R56. Verified in M: gallery links for `windows-x64` (11.77 MB),
  struct sizes checked against mingw x64 headers, `build-check.sh` 66/66 ok, 141 macOS + 8 Windows tests pass.
- [x] T6 `frame.byn`: shapes, clip, images, snapshot, damage check (`e6172a5f`). Covers: R12, R13, R17. Verified in M
  (25 Windows tests pass) and S on `wlt1`: `tools/windows/shapes-snapshot.byn --damage` with `LAWH_DAMAGE_CHECK=1` exits
  0 and produces byte-identical 307,528 B PNGs across runs (`cf3f7d23...73f3f5`).
- [x] T7 `shape-cuts.byn`, `fonts.byn`, `text.byn` (`3fe5b7f0`). Covers: R18–R22. Verified in M (25 Windows + 141 macOS
  tests pass) and S on `wlt1`: `demo/gallery` `--snapshot` renders deterministic byte-identical PNGs across two runs in
  English (`d9188e03...75735`, 2,304,883 B) and Arabic (`0a623e16...69008`).

## A window

- [ ] T8 `pump.byn`. Covers: R1–R6. Done when: M, W-a's test over random message orders; S, 10 s idle with no wake, a
  wake from another thread ends the wait.
- [ ] T9 `window.byn`, showing. Covers: R8–R11, R14–R16. Done when: M, W-b; S, a sent `WM_DPICHANGED` gives one `resize
  rescale`; U, the four scales, and the recording of R15.
- [ ] T10 `keys.byn`. Covers: R23–R27. Done when: M, tables for five layouts, dead keys, AltGr, surrogates, Alt+numpad;
  U, the same through `SendInput`.
- [x] T11 `pointer.byn`, `driven.byn`, `scripts/windows-ui-check.sh` (`bae41ece`, merge `77f9b90e`). Covers: R29–R33, R54. Verified in M (5/5 Windows unit test suites pass, 309 passed per suite on Bayān `0.5.8`) and U on `wlt1`: `scripts/windows-ui-check.sh --offscreen --write` passes 32/32 checks (8 cases × 4 scales) with 32 goldens in `testdata/golden/windows/`.
- [ ] T12 `settings.byn`, `Conventions.running()`. Covers: R28, R51 but its contrast colors. Done when: M, raw values to
  settings; U, a changed theme gives one `settings`.
- [ ] T13 Contrast colors: a short design in the kit, then `PlatformSettings.forced`. Covers: R51. Done when: a golden
  of the gallery in two contrast themes has no color outside the eight.
- [ ] T14 `title-bar.byn`. Covers: R43, R44. Done when: M, the hit test at every scale, maximized, right to left; U, a
  capture with Mica, and the snap flyout after a hover.

## Services

- [ ] T15 `clipboard.byn`. Covers: R39. Done when: U, text with an emoji and 10 MB of it, files, there and back with a
  second process; a held clipboard answers false in 100 ms.
- [ ] T16 `menu.byn`. Covers: R41, R42. Done when: M, titles, order, chords; U, a bar and a popup picked by keys, light
  and dark, both directions.
- [ ] T17 `ime.byn`, and the recordings (Japanese, Pinyin, Korean, a press while composing, touchpad, arrows). Covers:
  R34–R38, S11. Done when: M, replays give each commit once (L047) and the late Korean result; by hand, the candidate
  window at the caret at 150% on a second display.
- [ ] T18 `dialogs.byn`, `session.byn`. Covers: R52, R53. Done when: M, the packed bytes; U, each dialog answered by a
  script; a sent `WM_QUERYENDSESSION` answered yes, no and not at all.
- [ ] T19 `drag.byn`, `PlatformDrag.pick`. Covers: R40. Done when: M, the effect table; U, a drag between two grids and
  to a second process; by hand, Explorer both ways.

## Accessibility

- [ ] T20 `ax.byn`, `PlatformAxNode.kind`. Covers: R45–R47, R50. Done when: M, navigation and hit test over trees; U,
  `uia-tree.ps1` lists every control of the gallery with its type, name, box, and focus follows Tab.
- [ ] T21 Actions: `ax press`, `ax value`, on macOS too. Covers: R49. Done when: U, a client presses, toggles, expands,
  sets a value.
- [ ] T22 `ax-text.byn`. Covers: R48. Done when: M, unit moves over the corpus against `kit.ui.text`; L052 in U; by
  hand, Narrator reads a Midad document by line, word and character.

## Shipping

- [ ] T23 `shell.byn`, `files.byn`. Covers: the method table's rows. Done when: U, a note, a badge, an app opened with a
  file.
- [ ] T24 `image.byn` through WIC, icons, `icu.dll` for `grid-keys.byn`. Done when: S, image goldens; the collator tests
  macOS runs.
- [ ] T25 Apps. Covers: R55. Needs B1, B3. Done when: Dalil and Midad open from Start, open a file by a double click
  into the running copy, and show no console.
- [ ] T26 The twin and parity (spec 016 phase 4), the hands-on list, doc 001's Windows section, doc 005's arrow row,
  decision record for D1–D6. Written: the hands-on list (spec, "Hands-on"), doc 001's section, decision 024 (D4–D6
  await the owner). Left: the twin and the parity run, the hands-on session, the arrow style (005 has the row; Hands-on 3).
