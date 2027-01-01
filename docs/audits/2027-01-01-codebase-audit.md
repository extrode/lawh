# Codebase Audit — 2027-01-01

Static audit across 4 tracks (`platform`, `ui-controls`, `render-text`, `tests-scripts`) against `dev` (`b0676651`).

## Summary

| Track | P0 | P1 | P2 |
|---|---:|---:|---:|
| Platform (`src/kit/platform/`) | 1 | 7 | 12 |
| UI Controls & View (`src/kit/ui/control/`, `src/kit/ui/view/`) | 0 | 3 | 5 |
| Render & Text (`src/kit/ui/render/`, `shape/`, `edit/`, `text/`) | 1 | 0 | 7 |
| Tests & Scripts (`tests/`, `scripts/`, `work/todo.md`) | 0 | 8 | 11 |
| **Total** | **2** | **18** | **35** |

---

## P0 Findings

1. **[Platform / Windows] Drop on Windows window can destroy source's data** (`src/kit/platform/windows/drag.byn:980-1003,1046-1071`, `host.byn:1703`)
   - **Cause:** `winDropEnter` / `winDropPerform` discard `data` and push no event, leaving `accepted == -1`. `resolveDropEffect` falls back to `pickDropEffect(sameVolume: true)` → Move, telling OLE sources to delete their original file/data.
   - **Fix:** Immediately return `dropEffectNone` while `accepted < 0` for foreign drags; wire `dragEnter`/`dragOver`/`dragLeave`/`drop` event delivery with `dataObjectReadFiles`.
   - **Status:** In progress (`fix/audit-p0-drag-and-edit`).

2. **[Render/Text] Dropping dragged selection with unchanged text indexes `undos[-1]`** (`src/kit/ui/edit/field.byn:1048-1049`, `891`)
   - **Cause:** `release` writes `undos[undos.length - 1]` unconditionally after `replace`, which adds no undo step when bytes are unchanged (panics in `Ui` fields where `undos` is drained).
   - **Fix:** Capture `let n = undos.length` before `replace` and update the entry only when `undos.length > n`.
   - **Status:** In progress (`fix/audit-p0-drag-and-edit`).

---

## P1 Findings

### Platform (`src/kit/platform/`)
1. **Controls in Windows content-under-title bar cannot be clicked** (`windows/host.byn:1364-1377`, `title-bar.byn:373-376`) — `captionByDefault: true` marks the strip `HTCAPTION`; set `false` and pass real `fullScreen`/`rtl`.
2. **Windows UIA exposes no control patterns** (`windows/ax.byn:1198-1210`) — `winAxPatternProvider` returns null. **Status:** Implemented in `feat/022-win-ax-patterns` (pending merge).
3. **UIA `SetFocus` reports success but does nothing** (`windows/host.byn:782-784`, `ax.byn:1373-1381`) — `axFocusRequests` is append-only; queue a focus event instead.
4. **IME state goes stale after focus loss** (`windows/host.byn:1242-1245`, `ime.byn:800-808`) — `WM_KILLFOCUS` overwrites synchronous composition updates with a stale `ImeSteps` copy; drop the outer `putIme`.
5. **Failed wake post blocks all later wakes** (`windows/pump.byn:594-604`) — `pending` stays nonzero if `PostMessageW` fails; reset `pending = 0` on failure. **Status:** In progress (`fix/audit-p0-drag-and-edit`).
6. **Windows calendar always treats `2000-01-01` as today** (`platform.byn:729,2584`) — `WindowsHost` lacks `today`; implement via Win32 local time.
7. **Windows ignores user's number and date formats** (`platform.byn:731,741,1203-1218`) — `WindowsHost` lacks `formats`/`userFormats`; implement from Windows user locale.

### UI Controls & View (`src/kit/ui/control/`)
8. **Label inside scroll view or sheet does not activate its control** (`ui.byn:8372-8383,6596-6602`) — `controlAt` hits `.scroll` before `labelTargetAt` runs.
9. **Tab bar takes presses/scrolls meant for an overlay drawn over it** (`tab-bar.byn:316-348,261-264`) — `uiTabRoute` tests box geometry without checking `ui.contains(tabBar.id, by: ui.hitAt(...))`.
10. **On Windows, grid Ctrl-click opens context menu and Ctrl+A does nothing** (`ui.byn:6410`, `grid-input.byn:165,370,414-432`, `grid-select.byn:262,285`) — limit ctrl-as-right-click to `.mac`; map `e.ctrl` toggle and `ctrl-a`/ctrl-nav on non-mac conventions.

### Tests & Scripts (`tests/`, `scripts/`)
11. **Frontmost-app check in `driver-check-macos.sh` can't fail** (`scripts/driver-check-macos.sh:89,299-310`) — resolves PIDs with `ps` after processes exited; capture executable paths during sampling. **Status:** In progress (`fix/audit-p1-scripts-and-tests`).
12. **Dead-key/marked-text check can skip while gate passes** (`scripts/ui-check-macos.sh:169,186-188,247`, `driver-check-macos.sh:187-190,319`) — fail on skip or switch to ABC layout.
13. **Release gates can test different compilers** (`scripts/release-check.sh:18,44`) — export pinned `BAYAN` via `install-bayan.sh` once at top. **Status:** In progress (`fix/audit-p1-scripts-and-tests`).
14. **Windows real-window checks not in release gate** (`scripts/release-check.sh:54`) — add `windows-ui` gate or record exclusion.
15. **Windows UI suite lacks interactive cases** (`scripts/windows-ui-check.sh:258-269`) — port macOS menu, edit, grid-edit, `close-request` cases (Spec 022 T15–T19).
16. **Windows UIA has no automated end-to-end run** (`scripts/windows/uia-tree.ps1`) — invoke from `windows-ui-check.sh` against gallery (Spec 022 T20–T22).
17. **Split view RTL input untested** (`tests/control-split.test.byn`) — add RTL drag and arrow-key cases. **Status:** In progress (`fix/audit-p1-scripts-and-tests`).
18. **Guide samples compiled by no gate** (`scripts/build-check.sh:36`) — wire `scripts/guide-check.sh` into `release-check.sh`.

---

## P2 Findings (Tracked in `work/todo.md`)

- **Platform (Windows leaks & error paths):**
  - Drop target creation ref leak + ignored registration failure (`windows/host.byn:1703-1706,1746-1749`).
  - `Win32Window.destroy` before `RevokeDragDrop` (`windows/host.byn:1419-1420`).
  - Frame teardown missing Direct2D/WIC release & balanced `CoUninitialize` (`windows/host.byn:1736-1756`, `frame.byn:566-576`).
  - Submenu creation/insert failure handling (`windows/menu.byn:231,247`).
  - Unchecked `calloc` in `windows/ax.byn:982,1056-1104` and partial SAFEARRAY leak in `windows/ax-text.byn:1225-1230`.
- **Platform (macOS → Windows parity):**
  - `clipboardHasImage`/`pastedImage`/`copyImage`/`wantImageDrops`/`droppedImage`, `blurRect`/`shadeRect`, `drawTurned`, `readDouble`/`writeDouble`, `announcePriority`, `setEdited`.
- **UI Controls & View:**
  - Press/scroll on text view bypasses open menus/popovers (`textview-input.byn:24-44,49-75,94-101,182-224`).
  - `cancelPointer` leaves `sliderHold`, `repeating`, `popup.held`, `menuPress` active (`ui.byn:8432-8470`).
  - Right-click/Ctrl-click on document tab doesn't post `contextMenu` (`tab-bar.byn:335`).
  - Disabled tabs still respond to pointer (`tab-bar.byn:330-347,170-174,234-244`).
  - `Tab` moves focus behind an open ordinary menu (`ui.byn:5321-5376,6416-6424`).
- **Render & Text:**
  - Stale main-window pixels when lower popover becomes detached (`render/recorder.byn:336-355,446-462`).
  - Rejected IME commit leaves composition active (`control/field.byn:119-121`, `edit/field.byn:385-389`) — **In progress (`fix/audit-p0-drag-and-edit`)**.
  - Glyph masks allocated for bounds only (`render/recorder.byn:707-718`) — **Fixed in `fix/gallery-perf-ceiling`**.
  - Synthetic glyph bounds miss tall marks/descenders (`render/recorder.byn:704-716`).
  - Shadow removes clip from contained node (`render/recorder.byn:598-602`).
  - Hyphen placed on wrong side of LTR word in RTL paragraph (`shape/shape.byn:450-453`).
  - Paragraph deletes split CRLF (`edit/field.byn:769-778`) — **In progress (`fix/audit-p0-drag-and-edit`)**.
- **Tests & Scripts:**
  - Grid row drag/sweep untested in RTL (`tests/control-grid-drag.test.byn:270-321`).
  - Wall-clock assertions in `tests/platform-ax-rules.test.byn:413-421` and `tests/control-textview-chunks.test.byn:375-391`.
  - Compose runs lack timeout & `diff | head` exits early in `scripts/ui-check-macos.sh` — **In progress (`fix/audit-p1-scripts-and-tests`)**.
  - Windows case failure skips per-case report (`scripts/windows-ui-check.sh:159-163,335`) — **In progress**.
  - Dirty tree accepted for recorded screen pass (`scripts/release-check.sh:73`) — **In progress**.
  - `with-screen.sh` lock races (`scripts/with-screen.sh:35-40`) and `screen-stop.sh` broad process kill (`scripts/screen-stop.sh:10,13`) — **In progress**.
  - `parity-check-macos.sh` exits 0 on failures (`scripts/parity-check-macos.sh:155-158,168,178`) — **In progress**.
  - Manual-only checks (`check-hang-fail.sh`, `check-unicode-tables.sh`, `check-torture.sh`).
