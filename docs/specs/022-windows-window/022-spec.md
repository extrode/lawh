# 022 — A native window on Windows

Status: approved for slices 1–5 (2026-12-28, W1–W3 & W5 answered in `work/digest/2026-12-27-windows-plan.md`). Release: Lawh 0.7 (plan 012), first slices sooner (`022-plan.md`, Start now). Plan: `022-plan.md`. Tasks: `022-tasks.md`. Sources are listed at the end as [S1]…; "unverified" marks what no source or run backs yet, with the task that settles it.

> **Owner + Neon note (2026-12-28):**
> - **D1:** Keep the Windows 10 22H2 floor (Mica on 11 22H2+); mark Win10 untested until a Win10 VM is provisioned.
> - **D2:** Also call `FlushMenuThemes` (ordinal 136) when toggling dark/light at runtime (`setAppearance` / `WM_SETTINGCHANGE`).
> - **D3:** Keep grayscale text for 0.7; revisit ClearType mismatch once real OS controls mix with drawn controls (Decision 023).
> - **Decision 023 / WinUI 3:** Start slices 1–5 with Win32 + Direct2D/DirectWrite + drawn Fluent 2 theme (pure C/COM, no Windows App SDK runtime). After slice 5 proves the window, run a spike comparing **Win32 common controls** vs. **WinUI 3 Islands** (plus airspace/Z-order under Mica/DirectComposition) before committing Decision 023's OS-control mode on Windows.
> - **Stale text to refresh during implementation:** R49 `ax` acts (`press`, `value`, etc.) already exist in `platform.byn`/`ax.byn`; the method table omits clipboard/image, `today`/`formats`, and `blurRect`/`shadeRect`. Guard alpha under Mica (`BitBlt`/`AlphaBlend` vs. `SetDIBitsToDevice`), never `ConvertFiberToThread` on `ERROR_ALREADY_FIBER`, and use `u32` subtraction for `GetMessageTime` wraparound.

## Problem

The kit's suite runs on Windows (decision 018), but nothing there implements `IPlatformHost`
(`src/kit/platform/platform.byn:516`): `NativePlatform` lives in `kit.platform.macos`, so an app on Windows has the fake
platform and nothing else. Dalil and Midad cannot open a window there.

## Goals

- `kit.platform.windows` implements `IPlatformHost` with Win32, DirectWrite, Direct2D, IMM32, OLE and UI Automation.
  Apps, the kit and its themes do not change, except where a requirement below names the file.
- A Lawh window behaves as a good Windows app does: per-monitor DPI, snap layouts, IME, AltGr, dark mode, contrast
  themes, Narrator, files dragged to and from Explorer.
- An idle window does no work, and one being dragged, resized or showing a dialog still draws.
- Everything that can be tested with no desktop is, in the suite `scripts/windows-check.sh` already runs.

## Out of scope for 0.7

- A GPU back end (0.8, plan 012). 0.7 draws on the CPU; R14 says what would change.
- Text Services Framework, so no reconversion of text already typed (R38 says why).
- Phases of a precision touchpad (Direct Manipulation), so no page swipe from two fingers (R33).
- Touch and pen beyond the mouse messages Windows makes from them.
- Finder tags, macOS Services, the share sheet. The method table names each.
- `--driver` on Windows (R54). WinRT toasts. Several windows per app (as on macOS today).
- 32-bit Windows. `windows-arm64` is a Bayān target (`src/driver/cc.byn` there) and nothing here blocks it, but nothing
  is proven on it either.

## Can Bayān do this today?

Yes for all of it, on the pinned 0.5.8, with work-arounds. What was run, 2026-12-24:

| Claim | Evidence |
|---|---|
| A window procedure fits `WNDCLASSEXW` | `@cLayout` function fields shipped in 0.5.8. `tools/windows-spike/pump/main.byn` checks and links for `windows-x64` |
| Bayān calls COM | A table of functions is a `@cLayout` struct, a method call is `object.value.table.value.method(…)`. `tools/windows-spike/com/main.byn` shapes with DirectWrite that way; it checks and links |
| COM calls Bayān | The same spike hands DirectWrite two objects written in Bayān. A mock object, called through its table both ways, **ran** on macOS and gave the right answers (`0 42 2`) |
| Import libraries | Zig 0.17.0 carries them for every DLL named here (`lib/libc/mingw/lib-common/*.def`) and mingw-w64's headers, the source for table order and ids (`lib/libc/include/any-windows-any/`) |
| Type checks from the Mac | Every branch of `comptime if` is checked for every target (Bayān spec 12.4) |

**Neither spike has run on Windows yet.** Both need no desktop (T1, T2).

What Bayān lacks, for the board (work-arounds are used until each ships):

| # | Ask | Work-around | Blocks |
|---|---|---|---|
| B1 | A second worker thread on Windows (its spec 027 phase 2); starting one panics today (`byn_worker_ensure`, `runtime/bayan-rt.c:10332` at v0.5.8) | none: no work off the UI thread | **Dalil and Midad**, not the window |
| B2 | A windowed program: `bayan build` always makes a console one (PE subsystem 3, read from both spikes) | patch the header's subsystem field after the build (R55) | release |
| B3 | Resources: manifest, icon, version | `--link-object` (0.5.9) with an object made by `zig rc` and `zig cc`; the pin moves first | release |
| B4 | `.value` on `T**` (BYN2003 on `c_void**`) | `i64*` for every "address of a pointer" | nothing |
| B5 | `readonly T*` inside a function field's type (BYN1004) | plain `T*` | nothing |
| B6 | `@cLayout` with packing 1 (`TASKDIALOGCONFIG`, commctrl.h) | the struct is written into a byte buffer | nothing |
| B7 | The current fiber's address: `GetCurrentFiber` is a macro, not an export | `NtQueryInformationThread` gives the TEB, whose `FiberData` is at 0x20 (winnt.h) | nothing |
| B8 | Its FFI struct tests are `// os: unix`; run them on Windows too | our spikes | trust |
| B9 | Say in its spec 18 that function fields work (it still says BYN2890 refuses them) | none needed | nothing |

`Io.Hosted`, which panics on Windows (Bayān Q1403), is not needed: Lawh runs its fibers from `UiLoop.next` with
`pollAfter`.

Limits that shape the design, all from Bayān's spec 18.1: a callback captures nothing; a registry key called from
another thread panics; a handler method that takes `ref this` panics when re-entered; a panic inside a callback aborts.
A function cannot read a module `var` (doc 001).

## Laws touched

- **L019, L039, L052** (accessibility tree, tables, text): the UIA provider answers from the published tree and the text
  mirror only, so they hold on Windows when they hold in the kit.
- **L031** (handler budget): the budget on Windows is decision 018's; time the program waits in the pump is not charged.
- **L033** (UI thread): the pump fiber is on the UI thread, and every COM object is single-threaded (R4, R45).
- **L047** (an IME commit reaches the source once): R36's rules.
- **L001, L002** (damage): `repaint` keeps the frame, and `LAWH_DAMAGE_CHECK` works on Windows (R13).
- **L040, L050** (still views ask nothing): R3.
- Constitution: "the platform layer owns the window; no host app runs a second window procedure"; "zero work when idle".

New, proposed (numbers assigned when written to `docs/laws/`):
- **W-a** Whatever message arrives while the program runs, the program is not entered a second time: it is entered only
  from the pump fiber (R2). Counterexample: `setWindowFrame` sends `WM_SIZE`, and `next` returns inside the program's
  own call.
- **W-b** For every client size in pixels and every scale Windows offers, the frame drawn has that size in pixels (R9).
- **W-c** For every string and every pair of scales, `shape` gives the same advances (R19).

## Requirements

### Loop

- R1 **Two fibers, one thread.** `next` runs on the program's fiber. A second Win32 fiber, the pump, waits, dispatches
  and runs whatever blocks: size and move loops, menus, dialogs, `DoDragDrop`. The window procedure appends events to a
  queue. Inside a modal loop it then switches to the program, which draws and asks for the next event, which switches
  back into the procedure.
  - Calls: `ConvertThreadToFiberEx`, `CreateFiberEx` (2 MB reserved: file dialogs load other programs' code into this
    stack), `SwitchToFiber`, `DeleteFiber` before Bayān may turn the thread back.
  - Why: `DefWindowProcW` runs a loop of its own from the press on a border until release, and `DoDragDrop`,
    `TaskDialogIndirect` and `IFileDialog::Show` block. A program that asks for events, as Lawh's does, would freeze.
    macOS's host tracks its own resize for this reason (`NativeHost.grab`), which on Windows would lose snapping.
  - SFML does this today [S1], and vkfw [S2]. Unlike SFML, the thread may already be a fiber: Bayān's scheduler converts
    it (`runtime/bayan-rt.c:8792` at v0.5.8), so the program's fiber is read again at each `next` (B7).
  - If T1 fails on Windows: the host tracks edge resizes itself with `SetCapture`, as on macOS, and the program stands
    still while the title bar is dragged, a menu is open or a dialog is up.
- R2 **Who may switch.** The procedure switches only when the pump fiber is running and either a modal loop is open or
  the message needs its answer before it returns: `WM_SIZE`, `WM_QUERYENDSESSION`, `WM_ENDSESSION`, `IDropTarget` calls.
  When the program itself caused the message (its call to `SetWindowPos` sends `WM_SIZE`), the event is only queued. The
  pump ends its nesting in order, since a kernel callback must return before the one that enclosed it.
- R3 **Idle is a wait with no deadline.** `MsgWaitForMultipleObjectsEx(0, null, ms, QS_ALLINPUT, MWMO_INPUTAVAILABLE)`,
  `ms` INFINITE unless `wakeIn`, `pollAfter` or `wantTicks` asked; then a `PeekMessageW(PM_REMOVE)` loop. Without
  `MWMO_INPUTAVAILABLE` input already seen by an earlier `PeekMessage` does not end the wait. A due `wakeIn` gives
  `tick`; a due `pollAfter` gives `wake` with `key` "poll" (`src/kit/ui/run/loop.byn:101`); `wantTicks` gives a `tick`
  each 100 ms. Inside a modal loop the pump does not choose the wait, so a deadline is a `SetTimer` on the window,
  killed when met. No timer exists otherwise.
- R4 **Threads.** The UI thread calls `OleInitialize` (a single-threaded apartment) before the window opens. `wake` from
  another thread is `PostMessageW(window, WM_APP + 1)`, sent only when none is pending (an atomic flag): a thread's
  queue holds 10,000 messages. No other call into the host comes from another thread.
- R5 **Entering and leaving modal loops.** Entered at `WM_NCLBUTTONDOWN` before `DefWindowProcW`, not at
  `WM_ENTERSIZEMOVE`: a press held still on the title bar spins for a while first [S1, S3]. Left when that call returns.
  Also around every dialog, `TrackPopupMenuEx` and `SHDoDragDrop`, and between `WM_ENTERMENULOOP` and `WM_EXITMENULOOP`.
  Each raises the shared modal counter (`shareModal`), so the hang watchdog pauses.
- R6 **Blocking calls are jobs.** `alert`, `chooseFile`, `popUpMenu`, `beginDrag` and `moveWindow` only store what to
  do. The pump does the oldest at its own level, never inside another modal loop, and queues the answer as an event.
- R7 **State the procedure can reach.** One zeroed `@cLayout` block per window, made with `calloc`, its address in
  `GWLP_USERDATA`: the two fibers, which one runs, modal depth, scale, the last hit test's inputs (title bar rects,
  resize edge), and a key of Bayān's callback registry. The queue is a handler behind that key whose methods call no
  Win32, so none re-enters. Messages before the block is set (`WM_GETMINMAXINFO`, `WM_NCCREATE`) go to `DefWindowProcW`.

### Window, size and scale

- R8 **Opening.** `RegisterClassExW` (`Lawh.<app id>`, no background brush, no `CS_HREDRAW`/`CS_VREDRAW`),
  `CreateWindowExW` with `WS_OVERLAPPEDWINDOW`, hidden. Then `GetDpiForWindow`, a size from `AdjustWindowRectExForDpi`,
  `SetWindowPos`. The window shows at the end of the first `present`, so it never flashes empty. A window that never
  presents shows after 250 ms. First event: `resize`, as on macOS.
- R9 **Points and pixels.** `scale` is `GetDpiForWindow / 96` (1, 1.25, 1.5, 1.75, 2, … and custom values). The client
  size in pixels is the truth: `resize` gives `pixels / scale` in points, unrounded (1,001 px at 125% is 800.8). The kit
  multiplies by the scale and rounds half up (`src/kit/ui/style/pipeline.byn:235`), which gives the pixels back. Layout
  snaps to whole pixels after scaling (`src/kit/ui/layout/layout.byn:166`), so 1/64 point units never reach the host.
  Pointer positions are divided the same way. A test walks every size from 1 to 8,192 px at the seven scales Windows
  lists and at 1.1 and 3.5 (W-b).
- R10 **Per-monitor DPI, version 2.** Declared in the manifest, and by
  `SetProcessDpiAwarenessContext(…PER_MONITOR_AWARE_V2)` as the first call of `NativePlatform.open`, since builds in
  development have no manifest. It fails when the manifest said it already; that is fine. Later than any window it does
  nothing useful [S4].
  - `WM_DPICHANGED`: the scale from `HIWORD(wParam)`, then `SetWindowPos` to the rect in `lParam`, exactly: another rect
    can make the window bounce between monitors. One `resize` with `rescale` follows.
  - `WM_GETDPISCALEDSIZE`: answer the window size that keeps the client size in points, so crossing back and forth does
    not drift.
  - Never `GetSystemMetrics` for frame sizes: `GetSystemMetricsForDpi`, `SystemParametersInfoForDpi`.
- R11 **Window frame.** `screenFrame` is the client area. Mixed scales have no common point space, so: `x`, `y` are
  virtual-screen pixels from the main display's top-left divided by the **main display's** scale; `w`, `h` are client
  pixels divided by the **window's** scale. `setScreenFrame` inverts it: position,
  `MonitorFromPoint(MONITOR_DEFAULTTONEAREST)`, `GetDpiForMonitor`, size, then kept inside `rcWork`. Minimized or
  maximized: `GetWindowPlacement`'s normal rect. A frame saved and set again gives the same pixels (test, with monitors
  as data).

### Drawing and showing

- R12 **Drawing is Direct2D in software, into a bitmap the host owns.** `ID2D1Factory::CreateWicBitmapRenderTarget` over
  an `IWICBitmap` of `GUID_WICPixelFormat32bppPBGRA` in the client's size in pixels. It plays CGContext's part:

  | Method | Calls |
  |---|---|
  | `startFrame` | `BeginDraw`; the transform is `scale`, target DPI 96, so points go in as they are |
  | `fill` | `FillRectangle`, aliased (`D2D1_ANTIALIAS_MODE_ALIASED`): kit rects are whole pixels |
  | `clip` | `PopAxisAlignedClip`, then `PushAxisAlignedClip`, aliased. Every push is popped before `EndDraw`, else it fails |
  | `fillRounded` | the ring as an `ID2D1GeometryGroup` of two rounded rects, alternate fill; then the inside |
  | `fillPath` | `ID2D1PathGeometry` through its sink; `FILL_MODE_ALTERNATE` for `evenOdd`, else winding |
  | `drawImage` | `CreateBitmap` (`R8G8B8A8_UNORM`, premultiplied), `DrawBitmap` with opacity, linear |
  | `clearRect` | clip, `Clear` with alpha 0, pop |
  | `draw` | R21 |

  - Why Direct2D: it is in every Windows, its software renderer is meant for services too [S5], so frames are tested
    with no desktop, and it draws glyphs with the system's settings. Lawh's own `kit.ui.raster` draws display lists, not
    host calls, and has no real glyphs (`GlyphSource` is synthetic).
  - Trap: a COM method that returns a struct (`GetSize`, `GetPixelFormat`) takes a hidden result pointer after `this` in
    C++'s ABI. Declare it so or don't call it.
  - `EndDraw` returning `D2DERR_RECREATE_TARGET` drops the target and its brushes and gives a `resize` with `rescale`.
- R13 **Keeping the frame.** `repaint` is true while the bitmap holds the last frame shown at this size; the presenter
  then draws the damage only (`src/kit/ui/present/present.byn:86`). `resize` makes a new bitmap. `checkDamage` and
  `endCheck` draw the frame again into a second bitmap and compare rows through `IWICBitmap::Lock`, as on macOS.
- R14 **Showing is a GDI copy.** `show` ends the draw, locks the bitmap and copies the union of the frame's clips with
  `SetDIBitsToDevice` to `GetDC(window)`; a whole frame when `repaint` was not taken. `WM_PAINT` copies `rcPaint` from
  the last frame and never asks the program. `WM_ERASEBKGND` returns 1.
  - Qt's raster windows and Chromium's software output copy with `BitBlt` as well [S6, S7], and so does softbuffer [S8].
  - Not a swap chain: `ResizeBuffers` and the frame's new size reach the compositor apart, so a pixel strip shows while
    an edge is dragged; it needs a Direct3D device, whose memory counts against the constitution's 20 MB idle budget;
    and it cannot be made without a desktop. **The swap chain comes with the GPU back end**: flip model, `Present1` with
    dirty rects.
- R15 **Resizing without flicker or stale pixels.** `WM_SIZE` queues `resize` and gives the program its turn before
  returning (R2), so the new frame is copied before the resize goes on. `WM_WINDOWPOSCHANGING` adds `SWP_NOCOPYBITS`:
  else Windows copies old pixels, wrongly placed when the left or top edge moves. `WM_SIZE` with `SIZE_MINIMIZED` gives
  nothing. Accepted when, in a recording of a held drag of each edge, no frame shows an undrawn area (unverified that
  GDI and the frame always land in one composition: T9 records it).
- R16 **Pace.** No vertical sync in 0.7. A program that animates asks with `wakeIn`; the timer inside modal loops is no
  finer than 10 ms (`USER_TIMER_MINIMUM`).
- R17 **Snapshots.** `--snapshot` with no window draws into the same bitmap at scale 1 and writes it with the kit's own
  PNG writer. Goldens are per OS (decision 003): `testdata/golden/…-windows.png`.

### Text

- R18 **`shape` fulfils the contract CoreText does** (`platform.byn:14`): one directional run in, glyphs in screen order
  left to right, each with a font handle, id, advance, `dx`, `dy` up, and the byte offset of the first character it
  shows. Steps:
  1. UTF-8 to UTF-16 with `Utf16Map.byteOffsets`. Runs over 4,096 bytes are cut as macOS cuts them (`appkit.byn:1438`);
     the cutting moves to a shared function.
  2. `IDWriteFontFallback::MapCharacters` until the text is used up: each step gives a font, a length and a **scale** to
     multiply the size by. No font: the base font draws its missing glyph.
  3. `IDWriteTextAnalyzer::AnalyzeScript` over the whole run; its sink gives script parts. Steps 2 and 3 cut the run.
  4. Per part `GetGlyphs` (room for 3n/2 + 16, doubled on `ERROR_INSUFFICIENT_BUFFER` [S9]) and `GetGlyphPlacements`,
     with `isRightToLeft` from `rtl`. Bidi stays Lawh's: `AnalyzeBidi` is never called.
  5. DirectWrite gives a right-to-left run in **reading** order and its `advanceOffset` points left. So parts and glyphs
     are reversed and `dx` is minus `advanceOffset`. Clusters: glyph `g` belongs to the first unit whose cluster map
     entry is the last one not above `g`; a ligature's units share it.
  Our `IDWriteTextAnalysisSource` answers `GetNumberSubstitution` with null: digits show as typed, as in the kit's bidi.
- R19 **Advances do not depend on the scale.** Only `GetGlyphPlacements`, never the GDI-compatible one, which rounds to
  pixels at each DPI. So a line breaks at the same word at 100% and 150% (W-c). Advances differ from macOS's: other
  fonts.
- R20 **Fonts.** The family list and its leading weight are parsed by `Native.fontNames` and `Native.fontWeight`,
  already shared (`keys.byn:512`). `system-ui`, `sans-serif` and `-apple-system`: `lfMessageFont` of
  `SPI_GETNONCLIENTMETRICS` (Segoe UI in most languages; Windows picks another in Japanese). `ui-monospace`,
  `monospace`: Cascadia Mono, else Consolas. `serif`: Times New Roman. Others by `FindFamilyName`, then
  `GetFirstMatchingFont`. A handle is an index of (face, em size); two faces are one when index, simulations and file
  reference key agree, since `CreateFontFace` may give a new object each time. Fallback's locale is the user's first
  language, so Han text gets the right forms.
- R21 **Glyphs land where the kit says.** `DrawGlyphRun` with the origin at 0, 0, bidi level 0, every advance 0 and each
  offset (`x`, `-y`): positions are exact and direction plays no part. `IDWriteFactory2::TranslateColorGlyphRun` first;
  it answers `DWRITE_E_NOCOLOR` for plain text, else each color layer is drawn in turn. Text is anti-aliased in gray,
  not ClearType: ClearType needs opaque pixels under it, and damage and materials break that (owner decision D3).
- R22 **Checked by:** Arabic joining, marks over letters, Devanagari reordering, a ZWJ family, a line mixing three
  fallback fonts, 10,000 units; spec 008's corpus through the torture tests; and every glyph's cluster is a character
  boundary.

### Keyboard

- R23 **One event per press, decided at `WM_KEYDOWN`/`WM_SYSKEYDOWN`.** The pump calls `TranslateMessage`, which posts
  the characters; the procedure then takes every `WM_CHAR`, `WM_SYSCHAR` and dead-key message waiting for this window
  with `PeekMessageW(PM_REMOVE)`. In order:
  1. `VK_PROCESSKEY`: the input method has it. Nothing.
  2. A named key (arrows, Home, F1…) is a chord, `[ctrl-][alt-][shift-]<name>`. Return with no Ctrl or Alt is the text
     "\n". Tab is a chord. Keypad keys as `Native.keyEvent` names them (`keys.byn:311`), told by the extended bit.
  3. A dead key gives nothing: Windows shows nothing for one, and joins it to the next letter.
  4. Printable characters, and neither Ctrl nor Alt held, **or both**: `text`. Both is AltGr (`{` on a German layout,
     which Windows reports as left Ctrl with right Alt) or Ctrl+Alt used as AltGr.
  5. Else Ctrl or Alt: a chord named by the key's own character with no modifier (R24). A control character is dropped.
  A `WM_CHAR` with no key down (Alt+numpad, the emoji panel, other programs' `KEYEVENTF_UNICODE`) is `text`. Two
  surrogates arrive as two messages and are joined.
- R24 **Chords on any layout.** The name is `ToUnicodeEx(vk, scan, empty state, flags 4)` in lower case; flag 4 leaves
  the layout's dead-key state alone [S10]. When that is not ASCII (Arabic, Russian): `VK_A`–`VK_Z` and `VK_0`–`VK_9`
  name themselves, since such layouts keep US codes for letters; `VK_OEM_*` use the US names from a table. So Ctrl+س is
  `ctrl-s`, as Chrome does. `LoadKeyboardLayoutW` is not used to find a Latin layout: since Windows 8 it changes the
  layout of the whole system [S10].
- R25 `cmd-` is the Windows key's prefix and is never given: Windows owns those chords. `alt-f4` and `alt-space` go to
  `DefWindowProcW` and not to the program. Alt alone and F10 reach the menu bar when there is one (R41). `WM_SYSCHAR`
  answers 0, or Windows beeps. Modifiers come from `GetKeyState`, which matches the message, not `GetAsyncKeyState`.
- R26 `code` is the scan code with 0x100 for extended keys: a place on the keyboard on every layout, as macOS's
  `keyCode`. (The virtual key moves with the layout.) `PlatformEvent.code`'s comment says so.
- R27 `inputNs`: `GetMessageTime` is in milliseconds since start, so it is `now - (GetTickCount - time)`, good to about
  16 ms.
- R28 `Conventions.running()` (`src/kit/ui/edit/convention.byn:15`) is `.windows` there. That alone turns on the kit's
  Ctrl chords (`command.byn:164`) and Windows editing. Its arrow style in mixed text is recorded from an Edit control
  first (decision 012, T17).

### Pointer

- R29 `WM_MOUSEMOVE`, `WM_LBUTTONDOWN`… give moves and presses in client points, `button` 0, 1, 2. A click count is the
  host's: a press within `GetDoubleClickTime` and half of `SM_CXDOUBLECLK`/`SM_CYDOUBLECLK` of the last, on the same
  button, adds one, without limit. The class has no `CS_DBLCLKS`, whose message stops at two.
- R30 **Capture.** `SetCapture` at the first button down, `ReleaseCapture` at the last up, so drags go on outside the
  window. `WM_CAPTURECHANGED` with a button still held gives its `mouseUp` where the pointer was: else a drag sticks
  after Alt+Tab.
- R31 `TrackMouseEvent(TME_LEAVE)` after each move that has none pending; `WM_MOUSELEAVE` gives one move to -1, -1, as
  macOS does. A `WM_MOUSEMOVE` at the last position is dropped: Windows sends those when windows change under a still
  pointer.
- R32 **Shape.** `WM_SETCURSOR` over the client area sets the last shape and returns 1. `IDC_ARROW`, `IDC_IBEAM`,
  `IDC_HAND`, `IDC_SIZEWE`, `IDC_SIZENS`; `hidden` is `SetCursor(null)` until the pointer moves, only when
  `SPI_GETMOUSEVANISH` is on.
- R33 **Wheel and touchpad.** `WM_MOUSEWHEEL` and `WM_MOUSEHWHEEL`, positions in **screen** pixels, signed
  (`GET_X_LPARAM`: a left monitor is negative). `dy` is delta / 120 × `SPI_GETWHEELSCROLLLINES` × 10 points
  (`pointsPerLine`, `keys.byn:13`), a page of the window's height for `WHEEL_PAGESCROLL`. Its sign is the kit's; the
  horizontal one is reversed. Precision touchpads send deltas below 120 [S11]: such an event is `precise`, and so is
  each until 200 ms pass. `phase` stays `none`, so `Ui` never pages by two fingers. The fourth and fifth buttons,
  released, give `swipe` left (Back) and right (Forward).

### Input methods

- R34 **Lawh's rules stay** (spec 018 R15–R17): the composition is the view's and never the source's; a commit reaches
  the source once; the candidate window is at the caret.
- R35 The window handles `WM_IME_SETCONTEXT` (clears `ISC_SHOWUICOMPOSITIONWINDOW`, then `DefWindowProcW`, so candidates
  still show) and `WM_IME_STARTCOMPOSITION` (returns 0: Windows must not draw the composition).
- R36 `WM_IME_COMPOSITION`, returning 0, in this order, since one message can hold both:
  1. `GCS_RESULTSTR`: `text`, the whole string.
  2. `GCS_COMPSTR`: `marked`, the string; its selection is the span of `ATTR_TARGET_CONVERTED` and
     `ATTR_TARGET_NOTCONVERTED` in `GCS_COMPATTR`, else an empty one at `GCS_CURSORPOS`. Both are in UTF-16 units, as
     the event is.
  3. Neither flag: `marked ""`.
  `WM_IME_ENDCOMPOSITION`: when text is still marked, read `GCS_RESULTSTR` once more and give it as `text`, else `marked
  ""`. Korean input sends its result **after** the end message [S12]: a result that arrives with no composition open is
  given, unless the end message already gave one. So no order commits twice or loses one (L047; a headless test replays
  the sequences). Never handle `WM_IME_CHAR` too: it repeats the result.
- R37 **Ending.** `endComposing` is `ImmNotifyIME(NI_COMPOSITIONSTR, CPS_CANCEL)`. It sends the messages above before it
  returns, so a flag drops them. A press on the window, or losing focus, first gives `CPS_COMPLETE`: the text arrives as
  `text`, then the press or `focus out`. The view's rule "a press cancels" then finds nothing to cancel, and a Korean
  syllable under way is kept, as an Edit control keeps it (unverified, T17; owner decision D4).
- R38 `setTextCaret` calls `ImmSetCandidateWindow` with `CFS_EXCLUDE`, the caret as the area to keep clear, and
  `ImmSetCompositionWindow` at the same point, in client pixels, again at each start of a composition. With no text
  caret (`null`) the window has no input context (`ImmAssociateContextEx(window, null, 0)`), so keys on a button never
  compose; `IACE_DEFAULT` brings it back.
  - **IMM32, not TSF.** Chromium has moved to TSF [S13]; Qt and winit use IMM32 [S12, S14], and Windows runs modern
    input methods under it. TSF asks the app for its document in the middle of a call (`ITextStoreACP::GetText`, locks).
    The text mirror (`publishText`) could answer; that is a spec of its own, and it buys reconversion and better
    dictation.

### Clipboard and dragging

- R39 **Clipboard.** `OpenClipboard(window)` fails while another program holds it: ten tries over 100 ms, then
  `endClipboardText` answers false and reads give nothing. `CF_UNICODETEXT` in `GlobalAlloc(GMEM_MOVEABLE)` memory, the
  system's once `SetClipboardData` succeeds. Lines go out as CR LF, which the format asks for [S15]; the kit already
  takes CR LF in (`field.byn:716`, `textview-transfer.byn`). The text ends at the first zero. Text in pieces is gathered
  as UTF-8 and converted at the end; a read converts once at `openClipboardText` and holds a copy, not the clipboard.
  `clipboardChanges` is `GetClipboardSequenceNumber`; `clipboardHasFiles` is `IsClipboardFormatAvailable(CF_HDROP)`.
  `copyFiles` puts `CF_HDROP`, `Preferred DropEffect` = copy, and the paths as text. `--pasteboard <name>` is memory in
  the host: Windows has one clipboard.
- R40 **Drag and drop.** Out: `SHParseDisplayName` per path, `SHCreateShellItemArrayFromIDLists`,
  `BindToHandler(BHID_DataObject)`; the in-app payload is added with `SetData` under the registered format
  `Lawh.Payload`; then `SHDoDragDrop` with no source of ours: the shell supplies the source and the image [S16]. It
  returns the effect: `dragEnd`. In: one `IDropTarget` object, `RegisterDragDrop`, `RevokeDragDrop` before the window
  goes.
  - `DragEnter` and `DragOver` queue their event, give the program its turn (R2) and answer the operation it accepted,
    so the pointer never shows a stale one. Positions are screen pixels. `CF_HDROP` is read at enter only.
  - Our own drag comes back through the same object; its payload is ours by the format.
  - Modifiers mean other things here: Ctrl copies, Shift moves, both or Alt link. The drag events carry `ctrl` and
    `shift` (new parts of the line), and `PlatformDrag.pick` (`platform.byn:166`) has a Windows rule beside Finder's.
  - A drag from a program run as administrator into one that is not is refused by Windows. Not a bug.

### Menus

- R41 **The menu bar.** With a system title bar: `CreateMenu`, `AppendMenuW`, `SetMenu`. With `contentUnderTitle` there
  is no bar: Alt or F10 opens its menus as one popup at the window's top start corner, and the app shows its own button
  if it wants. In both, chords work: before a chord becomes `key`, the host asks `PlatformMenuItem.owner` and gives
  `menu`, also for a disabled item (then `text` alone, as on macOS). `quit`'s chord asks as Quit does.
  - Titles: `&` doubled; the chord after a tab (`Ctrl+Shift+S`). `rtl`: `MFT_RIGHTORDER` and `MFT_RIGHTJUSTIFY` on each
    item.
  - Standard items: `minimize`, `zoom` (`SC_MINIMIZE`, `SC_MAXIMIZE`/`SC_RESTORE`), `full-screen` (R44; F11 instead of
    the Mac chord), `about` (a task dialog with the name and version), `quit`. `hide`, `hide-others`, `show-all`,
    `front` and a `services` menu mean nothing here and are left out, with a separator that would be left alone.
- R42 **Context menus are native.** `showsMenus` is true; `popUpMenu` builds an `HMENU` and calls `TrackPopupMenuEx`
  with `TPM_RETURNCMD`, `TPM_LAYOUTRTL` for `rtl`, and `rcExclude` for `rect`. Pictures are `HBITMAP`s of premultiplied
  BGRA in `MENUITEMINFO.hbmpItem`. The pick comes as `menu`. Off-screen and driven windows open none.
  - Dark: menus follow the app only through `SetPreferredAppMode`, ordinal 135 of uxtheme.dll, which Microsoft does not
    document; Notepad++ uses it [S17]. The host looks it up at run time. Not there: `showsMenus` is false while the look
    is dark, and the kit draws the menu (owner decision D2).

### Title bar, materials, modes

- R43 **Content under the title bar.** `WM_NCCALCSIZE` lets `DefWindowProcW` compute the frame, then puts the top back
  where it was; maximized, plus the resize border's height, as the window then hangs over the screen's edge; and two
  pixels less on the side of an auto-hidden taskbar (Windows Terminal does all three [S18]).
  `DwmExtendFrameIntoClientArea` with a top margin of 1 keeps the shadow and rounded corners.
  - **The host draws the three buttons**, as Windows Terminal and Chromium do, since Windows no longer does: Segoe
    Fluent Icons (Segoe MDL2 Assets on Windows 10), hover, pressed, inactive, dark and contrast. They are drawn over a
    copy of the strip while showing, never into the kept frame.
  - `WM_NCHITTEST`: the buttons are `HTMINBUTTON`, `HTMAXBUTTON`, `HTCLOSE`; the top `SM_CYSIZEFRAME +
    SM_CXPADDEDBORDER` pixels are `HTTOP` when not maximized; the sides come from `DefWindowProcW`; the rest is
    `HTCLIENT`. **`HTMAXBUTTON` is what makes snap layouts appear** [S19]. The press is handled here: `DefWindowProcW`
    paints old buttons.
  - `titleBar.height` is `SM_CYCAPTION + SM_CYSIZEFRAME + SM_CXPADDEDBORDER` over the scale, what a system title bar
    takes. Each button is 46 points wide, as Windows Terminal's [S18], and as high as the bar. They are at the left when
    Windows' display language runs right to left (`LOCALE_IREADINGLAYOUT`).
  - `moveWindow` is a job: `ReleaseCapture`, then `WM_NCLBUTTONDOWN` with `HTCAPTION`, which starts Windows' own move,
    snapping included. No `mouseUp` follows; the held button is forgotten. `zoomWindow` maximizes or restores.
  - Dark title bars: `DWMWA_USE_IMMERSIVE_DARK_MODE`.
- R44 **Materials and modes.** `showsMaterials`: Windows 11 build 22621 or later, and no contrast theme. `setMaterials`
  with an area sets `DWMWA_SYSTEMBACKDROP_TYPE` to `DWMSBT_MAINWINDOW` (Mica) and extends the frame over the whole
  window; the areas show where `clearRect` left alpha 0 (that the GDI copy keeps alpha is unverified: T14; if not, it
  copies from a DIB section with `BitBlt`). Mica is one sheet under the window, not one per area. Turned-off
  transparency is Windows' to honor.
  - Full screen: the style loses `WS_OVERLAPPEDWINDOW`, the rect is the monitor's,
    `ITaskbarList2::MarkFullscreenWindow`; leaving restores the placement.
  - Floating: `HWND_TOPMOST`; `allSpaces` does nothing (virtual desktops have no public call for it). Opacity:
    `WS_EX_LAYERED` and `SetLayeredWindowAttributes`.

### Accessibility

- R45 **Every window has a UI Automation provider.** `WM_GETOBJECT` with `lParam` `UiaRootObjectId` answers
  `UiaReturnRawElementProvider`. `ProviderOptions` is `ServerSideProvider | UseComThreading`: UIA then calls on the UI
  thread [S20]; without the second flag calls come on others and Bayān panics. They arrive while the pump waits, so an
  app that hangs is one Narrator cannot read.
- R46 **Elements.** `WindowsAxSink : IAxSink` (`src/kit/platform/ax.byn:210`) keeps a copy of the published tree behind
  a registry key; methods read it and call no COM, so none re-enters. An element is a counted block with one small part
  per interface, each its table and the block's address, so any interface pointer finds its element with no arithmetic.
  The block holds the count, the element's key and the address of the window's block (R7), which is never freed: a
  client may keep an element longer than the window lives. A key no longer published answers
  `UIA_E_ELEMENTNOTAVAILABLE`; dropping calls `UiaDisconnectProvider`. Boxes are screen pixels, from the node's frame,
  scale and `ClientToScreen` at the time of the call. The runtime id is `UiaAppendRuntimeId`, then the key's halves.
  `Navigate`, `ElementProviderFromPoint` and `GetFocus` read the tree; hit testing walks front to back.
- R47 **Roles.** The kit publishes macOS role strings, and several kit roles share one (`AXGroup` is `listItem`,
  `tabPanel`, `statusBar`…; `src/kit/ui/node/ax.byn:188`). `PlatformAxNode` gets `kind`, the kit role's own name; the
  sink reads that.

  | Kit role | UIA control type | Patterns, when the node has the capability |
  |---|---|---|
  | window | Window (from the host provider) | none |
  | button | Button | Invoke; ExpandCollapse if `expanded` |
  | checkbox, toggle | CheckBox, Button | Toggle |
  | radio, tab | RadioButton, TabItem | SelectionItem |
  | tabList, tabPanel | Tab, Pane | Selection; none |
  | textInput | Edit (Document when it has lines) | Value (one line only), Text |
  | text, image, canvas, tooltip | Text, Image, Image, ToolTip | none |
  | link | Hyperlink | Invoke |
  | list, listItem | List, ListItem | Selection; SelectionItem, ScrollItem |
  | tree, treeItem | Tree, TreeItem | Selection; SelectionItem, ExpandCollapse, ScrollItem |
  | table | DataGrid | Grid, Table, Selection |
  | row, cell | DataItem | SelectionItem, ScrollItem; GridItem, TableItem |
  | column header (`macRole` `AXColumn`) | HeaderItem | Invoke |
  | menuBar, menu, menuItem | MenuBar, Menu, MenuItem | Invoke, Toggle, ExpandCollapse |
  | comboBox | ComboBox | ExpandCollapse, Value |
  | slider, progress, scrollBar | Slider, ProgressBar, ScrollBar | RangeValue (read-only for progress) |
  | scrollView | Pane | none in 0.7 |
  | toolbar, statusBar, separator, group, generic | ToolBar, StatusBar, Separator, Group, Group | none |
  | dialog | Window | Window (`IsModal`) |

  Properties: `Name`, `AutomationId` (the test id), `HelpText`, `IsEnabled`, `HasKeyboardFocus`, `IsKeyboardFocusable`,
  `LabeledBy`, `PositionInSet`, `SizeOfSet`, `Level`, `IsPassword` when known. A `generic` node with no name is left out
  of the control view (`IsControlElement` false), so Narrator does not stop on it.
- R48 **Text.** `ITextProvider` and `ITextRangeProvider` answer from `PlatformAxText` (`src/kit/platform/ax-text.byn`),
  kept by `publishText`: units Character, Word, Line, Document (Format as Character, Paragraph and Page as Line and
  Document); `GetBoundingRectangles`, `RangeFromPoint`, `Select`, `GetAttributeValue` for color, underline and weight. A
  range is a counted block with its key and two offsets. Outside the mirror it asks (`ax miss`) and answers what it has.
  Small fields, which have no mirror, answer from `value` and its selection.
- R49 **What an assistive app does.** `SetFocus`, `Select`, `ScrollIntoView`, `ITextRangeProvider::Select` become the
  `ax` events `focus`, `select`, `show`, `range` that exist. Invoke, Toggle, Expand and SetValue need new words: `press
  <key>`, `value <key> <hex>`; macOS has neither yet, so 0.6's accessibility work or this one adds them for both. The
  answer is S_OK at once; the program acts on its next turn.
- R50 **Telling.** `UiaRaiseAutomationPropertyChangedEvent` (Value, ToggleState, ExpandCollapseState, SelectionItem,
  Name), `…AutomationEvent` for focus, text and text selection, `…StructureChangedEvent` per publish that added or
  removed. Only when `UiaClientsAreListening`, which with `SPI_GETSCREENREADER` is also `axActive`. Raised by the pump
  at its own level, never inside an incoming call: calling out from one can fail with
  `RPC_E_CANTCALLOUT_ININPUTSYNCCALL`. `announce` is `UiaRaiseNotificationEvent`, importance most recent.

### Settings, dialogs, ending

- R51 **Settings.** Read at start and again at the messages that announce a change; one `settings` event when `sameLook`
  says no.

  | Field | From | Change |
  |---|---|---|
  | `dark` | `HKCU\…\Themes\Personalize\AppsUseLightTheme` = 0, unless a contrast theme (as winit [S21]) | `WM_SETTINGCHANGE` "ImmersiveColorSet" |
  | `accent` | `HKCU\Software\Microsoft\Windows\DWM\AccentColor` (ABGR), through `nearestAccent` | the same, `WM_DWMCOLORIZATIONCOLORCHANGED` |
  | `contrast` | `SPI_GETHIGHCONTRASTW`, `HCF_HIGHCONTRASTON` | `WM_SETTINGCHANGE`, `WM_THEMECHANGED` |
  | `reducedMotion` | `SPI_GETCLIENTAREAANIMATION` off | `WM_SETTINGCHANGE` |
  | clicks | `GetDoubleClickTime`, half of `SM_CXDOUBLECLK` | `WM_SETTINGCHANGE` |
  | blink | `GetCaretBlinkTime` on and off; `INFINITE` is no blink; `SPI_GETCARETTIMEOUT` | `WM_SETTINGCHANGE` |
  | languages, region | `GetUserPreferredUILanguages`, `GetUserDefaultGeoName` | `WM_SETTINGCHANGE` "intl": `locale` |

  A Windows contrast theme is the user's own colors, not "more contrast". `PlatformSettings` gets `forced`, eight colors
  from `GetSysColor` (window, window text, link, disabled text, highlight, highlight text, button face, button text),
  and the kit's contrast sheet takes them in place of its tokens. `setAppearance` overrides `dark`, the title bar and
  menus.
- R52 **Dialogs.** `alert`: `TaskDialogIndirect`, `message` as the main instruction, the app's own button words, the
  first the default. The button titled "Cancel", else the last of three, gets `IDCANCEL`, which Esc and the close box
  give; with neither there is no close box. The function exists only in version 6 of comctl32, so it is looked up at run
  time under an activation context: linked plainly, a program with no manifest does not start. No version 6:
  `MessageBoxW` with the nearest button set. `chooseFile`: `IFileOpenDialog`, `IFileSaveDialog`, `FOS_FORCEFILESYSTEM`,
  `SetFileName`; cancelled is `HRESULT_FROM_WIN32(ERROR_CANCELLED)`. No Windows dialog takes files and folders at once,
  so `folders` picks folders only (`FOS_PICKFOLDERS`) (owner decision D5). `showBusy`: `IProgressDialog`, marquee,
  modal, no cancel. Off-screen runs show none: an alert answers its first button, a panel cancels, as on macOS.
- R53 **Closing and the end of the session.** `WM_CLOSE`: `closeRequest` when asked for, else the window goes.
  `closeWindow` during a modal loop first ends it (`WM_CANCELMODE`; for a dialog, its cancel button) and destroys on the
  pump's own level. `WM_DESTROY` queues `quit`; `PostQuitMessage` is not used, as `WM_QUIT` would end the wrong loop.
  - `WM_QUERYENDSESSION`: without close requests, 1. With them, `quitRequest` and a turn; if the program answers
    `replyQuit(quit: true)` before it next waits, 1. Else 0 and `ShutdownBlockReasonCreate` with the window's title:
    Windows shows it after five seconds [S22]. A later yes closes the window, a later no removes the reason.
  - `WM_ENDSESSION` with 1: `quit` and a turn, in which the program ends its run. The process can be killed any time
    after the message returns.
- R54 **Running tests.** `--ui-script`: keys and mouse are messages to our own procedure, on the pump, with
  `SetKeyboardState` first so `GetKeyState` and `TranslateMessage` see the modifiers; `press:` takes scan codes.
  `resize:` is `SetWindowPos`. `LAWH_OFFSCREEN`: `WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW`, right of the virtual screen,
  shown without activating. `LAWH_SCALE=1.25` stands for the display's scale, so one display proves them all.
  `--driver`'s channel answers `err not on Windows`: its client reads macOS accessibility (`src/kit/driver/mac.byn`).
- R55 **An app to give away** (outline; each app's build does it): the PE subsystem 2; a manifest (per-monitor DPI v2,
  comctl32 version 6, `longPathAware`, supported OS); an icon and version resource; `AppUserModelID`
  (`SetCurrentProcessExplicitAppUserModelID`); Authenticode with a timestamp; a zip and an MSIX. File types open with
  `"app.exe" --open-files "%1"`: `PlatformOptions` takes the flag and gives `openFiles`, since Windows has no such
  message. An app that asks for one instance (`PlatformOptions.appId`) finds the first by a mutex and its window class,
  sends the paths by `WM_COPYDATA` and leaves.
- R56 **Entry point.** A new module, `kit.platform.native`, has `NativePlatform` with macOS's functions and
  `nativeWaker`, and picks the host with `comptime if`. `import` cannot stand inside one (Bayān 12.4), so it imports
  both hosts; the macOS one must then link on Windows, whose top-level `extern c` blocks (`appkit.byn:107`, `:285`) move
  inside `comptime if`. Apps change one import.

## Every host method

"macOS-shaped" means the body is the same idea with the calls named. Files are under `src/kit/platform/windows/`.

| Method | Windows | Where |
|---|---|---|
| `window` | the `HWND`; 0 for a snapshot | `host.byn` |
| `shape` | R18–R20 | `text.byn` |
| `draw` | R21 | `text.byn` |
| `fill`, `clip`, `fillRounded`, `fillPath`, `drawImage`, `clearRect` | R12 | `frame.byn` |
| `show` | R14; first one shows the window (R8) | `frame.byn` |
| `repaint`, `checkDamage`, `endCheck` | R13 | `frame.byn` |
| `keep` | clears `putOff`; nothing to commit | `host.byn` |
| `next` | R1–R7: a queued event, else a switch to the pump | `pump.byn` |
| `writeImage` | R17 | `frame.byn` |
| `surfaceWidth`, `surfaceHeight` | client pixels / scale | `frame.byn` |
| `scaleFactor` | R9 | `window.byn` |
| `resize` | a new bitmap (R13) | `frame.byn` |
| `channelOn` | false: not in 0.7 (R54) | `driven.byn` |
| `shown` | frames shown | `frame.byn` |
| `writeLine`, `answer` | nothing: no channel (R54) | `driven.byn` |
| `publish` | `AxPublisher` through `WindowsAxSink` (R46) | `ax.byn` |
| `axActive` | R50 | `ax.byn` |
| `publishText` | R48 | `ax-text.byn` |
| `wantTicks`, `wakeIn`, `pollAfter` | R3 | `pump.byn` |
| `seconds` | `QueryPerformanceCounter` since the window opened | `pump.byn` |
| `clipboard`, `setClipboard` | R39; `primary` gives "" and does nothing, as on macOS | `clipboard.byn` |
| `releaseBoard` | drops the host's private one | `clipboard.byn` |
| `beginClipboardText`, `addClipboardText`, `endClipboardText` | R39 | `clipboard.byn` |
| `openClipboardText`, `readClipboardText`, `closeClipboardText` | R39 | `clipboard.byn` |
| `copyFiles`, `pastedFiles`, `clipboardHasFiles`, `clipboardChanges` | R39; paths by `DragQueryFileW` | `clipboard.byn` |
| `beginDrag`, `acceptDrag` | R40 | `drag.byn` |
| `setPointer` | R32 | `pointer.byn` |
| `setTextCaret`, `endComposing` | R37, R38 | `ime.byn` |
| `settings` | R51 | `settings.byn` |
| `languages`, `region` | R51 | `settings.byn` |
| `announce` | R50 | `ax.byn` |
| `languageName` | `GetLocaleInfoEx(LOCALE_SNATIVELANGUAGENAME)` | `settings.byn` |
| `appsToOpen` | `SHAssocEnumHandlers(ext, ASSOC_FILTER_RECOMMENDED)`; `path` is the handler's name (`GetName`), the first is the default | `files.byn` |
| `openWith` | the handler of that name, `Invoke` with the shell data object of R40 | `files.byn` |
| `share` | not in 0.7: `DataTransferManager` is WinRT, whose handlers are generic delegates | `files.byn` |
| `services`, `performService` | empty, false: Windows has no Services | `files.byn` |
| `typeOf` | `PerceivedType` and the content type of the extension, as `public.image`, `public.text`, `public.data`…; `id` is the content type | `files.byn` |
| `tags`, `setTags` | empty, false: Windows has no Finder tags | `files.byn` |
| `configure` | keeps the name and the flag | `host.byn` |
| `wantCloseRequests`, `closeWindow`, `replyQuit` | R53 | `session.byn` |
| `showBusy` | R52 | `dialogs.byn` |
| `setTitle`, `setEdited` | `SetWindowTextW`; edited puts `*` before the title, as Notepad does | `window.byn` |
| `setMenuBar`, `setMenuState` | R41; `EnableMenuItem`, `CheckMenuItem`; rebuilt when an entry changed (`same`) | `menu.byn` |
| `hasQueued` | the queue holds one, or outside a modal loop `GetQueueStatus(QS_INPUT)` says so | `pump.byn` |
| `alert`, `chooseFile` | R52, as jobs (R6) | `dialogs.byn` |
| `report` | stderr | `host.byn` |
| `shareModal` | R5 | `pump.byn` |
| `screenFrame`, `setScreenFrame` | R11 | `window.byn` |
| `setAppearance` | R51 | `settings.byn` |
| `notify` | `Shell_NotifyIconW` with `NIF_INFO`: an icon while the note shows. WinRT toasts not in 0.7 | `shell.byn` |
| `requestAttention` | `FlashWindowEx(FLASHW_TRAY \| FLASHW_TIMERNOFG)`, only when not in front | `shell.byn` |
| `setBadge` | `ITaskbarList3::SetOverlayIcon`, the label drawn into a 16-point icon; more than two characters: a dot | `shell.byn` |
| `setFloating`, `setOpacity` | R44 | `window.byn` |
| `showsMaterials`, `setMaterials` | R44 | `title-bar.byn` |
| `showsMenus`, `popUpMenu` | R42 | `menu.byn` |
| `titleBar`, `moveWindow`, `zoomWindow` | R43 | `title-bar.byn` |

## Every event

| Kind | Windows |
|---|---|
| `quit` | `WM_DESTROY`; `WM_ENDSESSION` (R53) |
| `key`, `text` | R23–R25; `text` also from an input method (R36). `back` is always 0: Windows has no press-and-hold accents |
| `resize` | `WM_SIZE`, `WM_DPICHANGED` (`rescale`) (R10, R15); the latest one only, if several wait |
| `mouseDown`, `mouseUp`, `mouseMove` | R29–R31 |
| `scroll` | R33; `phase` `none`, `pages` false |
| `tick`, `wake` | R3, R4 |
| `focus` | `WM_SETFOCUS`, `WM_KILLFOCUS`; the first is told once, whichever it is |
| `request` | not in 0.7: no `--driver` (R54) |
| `control` | the kit's own (`Platform.post`); no host makes it |
| `settings`, `locale` | R51 |
| `closeRequest`, `quitRequest` | R53 |
| `alertReply`, `fileChosen` | R52 |
| `marked` | R36 |
| `unmark`, `commit`, `cancel` | headless only, on macOS too (`platform.byn:112`); the host gives `text` and `marked` |
| `dragEnter`, `dragOver`, `dragExit`, `drop`, `dragEnd` | R40 |
| `menu` | R41, R42: a pick or a chord |
| `swipe` | the mouse's Back and Forward buttons (R33); from a touchpad not in 0.7: it needs Direct Manipulation |
| `ax` | R49 |
| `openFiles` | `--open-files` at start, `WM_COPYDATA` later (R55) |

## Beside the host

| Piece | Today on Windows | 0.7 |
|---|---|---|
| `ImageFiles.decode`, `icon` (`image.byn`) | a gray stand-in | WIC decode, orientation and scale; `IShellItemImageFactory` for icons |
| Text order (`control/grid-keys.byn:11`) | bytes: "Zoe" before "apple" | `icu.dll`, in Windows since 10 1903 (`work/todo.md`) |
| `Files.keepMetadata`, `hidesContents` | false | false; `ReplaceFileW` in `kit.io` keeps attributes already |
| `PdfFiles.join` | fails | fails: not in 0.7 |
| Tasks off the UI thread (`run/task.byn`) | a second worker panics | B1; nothing in Lawh can stand in for it |
| Theme | the macOS look | a Windows theme is spec 016's and 011's work, not this one's; 0.7 needs it before it ships |

## Owner decisions

| # | Question | This draft |
|---|---|---|
| D1 | Oldest Windows | Windows 10 22H2; Mica only on 11 22H2. The test box is Windows 11, so Windows 10 is unproven |
| D2 | Dark native menus through an undocumented call | yes, looked up at run time, kit-drawn menus without it |
| D3 | Gray text, not ClearType | gray; compared in the parity run |
| D4 | A press while composing commits (as Windows does) rather than cancels (spec 018 R16) | commits, on Windows only |
| D5 | `folders` picks folders only | yes; an app offers two commands there |
| D6 | No menu bar when content is under the title bar | Alt opens it as a popup; a drawn bar is a control of its own |

## Done when

1. `scripts/windows-check.sh` runs the suite with the host's tests and passes; spikes S1 and S2 pass there.
2. On an unattended, logged-on Windows box, `scripts/windows-ui-check.sh` runs the gallery through the UI script macOS
   runs, in English and Arabic, at 100%, 125%, 150% and 200%, and its frames equal the Windows goldens.
3. An idle gallery uses no CPU time over 10 s (its thread cycles do not move but for the caret), and a recorded drag of
   each edge shows no undrawn area.
4. IME sequences recorded from the Microsoft Japanese, Chinese and Korean input methods replay with each commit once
   (L047).
5. A UIA client in another process reads the gallery's tree with a control type and name for every control, and presses,
   toggles and selects through patterns.
6. Dalil and Midad build with one changed import, open, and pass their own UI scripts. Needs B1.
7. By hand, with the build's commit named: Narrator reads the gallery and a Midad document; snap layouts appear; a file
   goes to and from Explorer; a contrast theme shows.
8. `docs/architecture/001` has a Windows section, `005` the recorded arrow style, `work/todo.md` loses what this built.

## Hands-on

What no script can judge, by a person signed in at the Windows box, with the build's commit, the Windows build and the
display scale in the notes (`docs/handoffs/`, as for spec 023). None has been done yet.

1. **Narrator** (Ctrl+Win+Enter) through the gallery by Tab and by Narrator's own keys: every control says its name, type
   and state once, and a change is heard. Then a Midad document by line, word and character, English and Arabic.
   Before it, `scripts/windows/uia-tree.ps1` passes on the same build (T20–T22).
2. **Input methods**, Microsoft Japanese, Pinyin and Korean, in a field and in the text view: the candidate window sits at
   the caret, also at 150% on a second display; each commit comes once; a press elsewhere while composing (D4).
3. **Record from Notepad or another Edit control**, for the kit to match: → and ← held through `abc سلام def` and through
   a line that starts in Arabic, noting each caret place (decision 012, `docs/architecture/005`); and what a press while
   composing does (D4).
4. **Dragging** with Explorer, both ways: one file, several, with Ctrl and with Shift; Esc halfway.
5. **The window**: drag each edge and a corner, slowly and fast, and look for bare strips; the snap flyout over the
   maximize button; Win+arrows; a move between displays of two scales; maximize with the taskbar hidden.
6. **Looks**: dark and light switched in Settings while the gallery and a menu are open (D2); a contrast theme; Mica on
   Windows 11; the gray text beside Notepad's at 100% and 150% (D3).
7. **Menus** by keyboard alone: Alt, F10, letters, arrows, Esc, both directions; with content under the title bar Alt opens
   the popup (D6).
8. **Dalil and Midad** (needs B1): open from Start, open a file by a double click into the running copy, no console.

## Sources

Read 2026-12-24 unless a line says otherwise. Microsoft's pages are at learn.microsoft.com/windows/win32.

- [S1] SFML, `src/SFML/Window/Win32/WindowImplWin32.cpp` (`MessageFiber`, `beginModalLoop`, `WM_NCLBUTTONDOWN`)
- [S2] dbstream/vkfw, `win32/event.cc`
- [S3] Chromium, `ui/views/win/hwnd_message_handler.cc`, comment at `WM_NCLBUTTONDOWN`
- [S4] `SetProcessDpiAwarenessContext`; `WM_DPICHANGED`
- [S5] Direct2D, "About Direct2D": the software rasterizer "is also designed for use in a service context"
- [S6] Qt, `qwindowsbackingstore.cpp` (`BitBlt` in `flush`)
- [S7] Chromium, `software_output_device_win.cc` (`SoftwareOutputDeviceWinDirect`; a swap chain only without a
  redirection bitmap)
- [S8] softbuffer, `src/backends/win32.rs`
- [S9] `IDWriteTextAnalyzer::GetGlyphs`; also `DWRITE_GLYPH_OFFSET`, `DWRITE_GLYPH_RUN`,
  `IDWriteFontFallback::MapCharacters`, `IDWriteFactory2::TranslateColorGlyphRun`
- [S10] `ToUnicodeEx`: bit 2 from Windows 10 1607; Microsoft notes that Alt+numpad state still changes.
  `LoadKeyboardLayoutW`: "This function affects the layout for the entire system"
- [S11] `WM_MOUSEWHEEL`: finer wheels send smaller deltas. That precision touchpads arrive so is unverified (T17)
- [S12] winit, `winit-win32/src/event_loop.rs`, `ime.rs` (Hangul's late result)
- [S13] Chromium, `ui/base/ime/init/input_method_factory.cc` makes `InputMethodWinTSF`
- [S14] Qt, `qwindowsinputcontext.cpp`
- [S15] Standard Clipboard Formats
- [S16] `SHDoDragDrop`
- [S17] Notepad++, `PowerEditor/src/DarkMode/DarkMode.cpp`
- [S18] Windows Terminal, `NonClientIslandWindow.cpp`, `_OnNcCalcSize`; `MinMaxCloseControl.xaml`
- [S19] "Support snap layouts for desktop apps on Windows 11"
- [S20] `ProviderOptions`
- [S21] winit, `winit-win32/src/dark_mode.rs`
- [S22] `WM_QUERYENDSESSION`, `ShutdownBlockReasonCreate`
- Also read: `D2D1_RENDER_TARGET_TYPE`, `DWM_SYSTEMBACKDROP_TYPE` (22621), `DWMWINDOWATTRIBUTE`, `WM_NCCALCSIZE`,
  "Custom Window Frame Using DWM", `FILEOPENDIALOGOPTIONS`, "Window Stations". Zed's Windows source could not be
  fetched, so it is not cited.
- `SetTimer` (10 ms least), `PostMessageW` (10,000 messages), `SystemParametersInfoW` (`SPI_GETCARETTIMEOUT`), Segoe
  Fluent Icons.
- From memory, unverified: `RPC_E_CANTCALLOUT_ININPUTSYNCCALL` in drop calls, Notepad's `*`, the registry values for
  dark and accent on every build, CR LF expected by today's programs.
