# 022 — Plan

Spec: `022-spec.md`. Tasks: `022-tasks.md`.

## Start now

Proposed 2026-12-27, waiting for the owner. Windows starts beside the macOS releases instead of after 0.6: slices 1–5
merge to `dev` as they are done, and 0.7 stays the release that promises Windows. The spec's design holds; this section
says what to do first. Choices: Bayān FFI first, with a C bridge as the fallback; IMM32, not TSF; Direct2D in software;
the standard title bar (R43 and R44 come after slice 5).

### What works on Windows today

| Works | Evidence |
|---|---|
| The kit without a window: controls, layout, text, raster, saving files | `scripts/windows-check.sh` on `wlt1` during the 0.4.1 release check, 2026-12-26: 3,217 passed, 48 for other targets skipped |
| Building for Windows from the Mac | 2026-12-27, Bayān 0.5.8: `demo/hello`, `demo/platform-fake` and `demo/gallery` link for `windows-x64` (the gallery is 6.2 MB in 111 s). They have no host, so nothing opens; not run there |
| Both spikes link and need nothing installed | `pump` and `com`, 0.45 MB each, import only DLLs that are part of Windows |

Not proven: a Bayān window procedure, a COM call either way and small structs by value have never run on Windows.
Bayān's own tests of function fields in structs are `// os: unix` (B8). Slice 1 settles this.

### What blocks on Bayān

| Need | State | Blocks |
|---|---|---|
| FFI: function pointers in structs, COM, `@exportC`, `@link` | in 0.5.8, with work-arounds B4–B7 | nothing, once slice 1 passes |
| Worker threads (B1) | still panic at v0.5.8 and on Bayān `dev` (`4093e2e04c`); not in the 0.5.9 roadmap, no date found | Dalil and Midad, and any app that uses `run/task.byn` or the watchdog; **no slice below** |
| `bayan cc`, `--link-object` | on Bayān `dev` for 0.5.9, not in 0.5.8 | only the C bridge. `bayan test` does not take the option (Q1419), so with a bridge the suite could not link the host: a reason to stay in Bayān |
| Windowed program, manifest, icon (B2, B3) | not built; B3 can use `--link-object` | release only. Until then a console shows, and DPI awareness is set by a call |
| `Io.Hosted` (Q1403) | panics on Windows | nothing: Lawh does not use it |

The handoff `lawh-bayan-2026-12-26-windows-ffi` has no answer yet. Do not wait for one: slice 1 answers its questions 1
to 3, and only the date for B1 matters.

### The first five slices

Each is one branch that merges alone, with the Mac's suite unchanged. M, S and U are defined under Order.

| # | Slice | Tasks | Accepted when |
|---|---|---|---|
| 1 | **A window opens.** Run both spikes. First give `pump --show` an end with nobody there (it now waits for a click on close), and `com` a method that takes `D2D1_POINT_2F` and a rectangle by value. Write the smallest `scripts/windows-ui-check.sh` | T1, T2 | S: both exit 0, every line `ok`, and `com` prints glyphs for `Office` and `سلام`. U: a screenshot shows the window with its standard title bar; the turn count grows during a real move, a real edge drag and the system menu; no process, task or file is left. The answers are written here |
| 2 | **The host's skeleton, and paint timed.** `kit.platform.windows` with empty answers, `kit.platform.native`, demos import it; the paint spike | T3, T5 | M: the gallery links with the Windows host, the Mac's UI scripts are unchanged. S: milliseconds for a whole and a damaged 1920×1080 frame, against 16 ms |
| 3 | **The gallery as a picture.** Direct2D shapes and DirectWrite text into a PNG | T6, T7 | S: the gallery's `--snapshot` in English and Arabic equals its Windows golden twice; the text corpus passes |
| 4 | **The gallery in a window.** Pump, showing, DPI, pointer, `--ui-script` | T8, T9, T11 | U: it opens at 100, 125, 150 and 200%, a script clicks through it, and frames equal goldens; a recorded edge drag has no undrawn strip. S: 10 s idle with no wake |
| 5 | **Typing.** Keys, then IMM32 | T10, T17 | M: key tables for five layouts; recorded Japanese, Pinyin and Korean input commits once. U: keys through `SendInput`. By hand, once: the candidate window sits at the caret |

After slice 5: clipboard, settings, menus and dialogs (T4 first), then the order under Steps.

**To keep it short:** a spike answers yes or no and is not polished. If the pump fails, take R1's fallback (own edge
tracking) and go on. If COM fails for a reason other than a mistake in our tables, move the pin to 0.5.9 and write that
part in C. Mica, title-bar content, dragging, UI Automation, TSF and the GPU stay out of these five.

### What slice 1 needs on `wlt1`

Looked at over ssh on 2026-12-27, read-only: Windows 11 (build 26300), 3840×2160 display, Ryzen 9 5900HX, 31 GB. Direct2D,
DirectWrite, WIC, IMM32 and UI Automation are there; no compiler is needed, as the programs are built on the Mac.

- **To install:** nothing. **To change in settings:** nothing.
- **S half:** ssh as `sy`, as the suite uses it. Copy two programs to `%USERPROFILE%\lawh-windows\spike\`, run them,
  delete them. Needs no one at the box.
- **U half, from the owner once:** sign in at the box's own screen as `agent` (a standard user, already there) and leave
  it signed in, unlocked and with the display connected. On 2026-12-27 both `sy` and `agent` were signed in but
  disconnected, automatic logon was off, and a disconnected session does not count. A restart needs a new sign-in.
- **U half, from the script:** copy to `C:\Users\Public\lawh-ui\` (`agent` cannot read `sy`'s folder), start with one
  scheduled task `lawh-ui` as `agent` ("only when signed in", so no password is stored), copy the log and screenshot
  back, delete the task and the folder. The display turns off after 10 minutes, so the program asks to keep it on while
  it runs. That `sy` can start a task for `agent` this way is unproven.
- **Timing:** slice 2's numbers wait for a quiet box; Bayān's 0.5.9 checks run there for about 4.5 hours.
- **Before slice 5:** the Microsoft Japanese, Pinyin and Korean input methods. Only the US keyboard was listed.

### For the owner

| # | Decide | Recommended | Needed before |
|---|---|---|---|
| W1 | Start now, beside the macOS releases, or at 0.7? | Now, slices 1–5; no release promises Windows before 0.7 | slice 1 |
| W2 | Which session on `wlt1` may be used unattended? | `agent`, signed in at the screen, as above | slice 1, U half |
| W3 | B1 has no date. Ask Bayān to schedule it now? | Yes, for the release after 0.5.9. If it slips, 0.7 is a preview for apps without background tasks | Dalil and Midad |
| W4 | Approve spec 022 with D1–D6 as drafted? | Yes; D3 (gray text) and D4 (a press while composing commits) matter first | D3: slice 3. D4: slice 5 |
| W5 | May the three input methods be added on `wlt1`? | Yes, for `agent` only | slice 5 |

## Order

The unknowns that could change the design go first, as spikes that need no kit code. Then a picture with no window, then
a window, then input, then each service alone. After step 3 every step is a commit that can land by itself: the host
answers what it does not do yet with the empty value the interface allows (`showsMenus` false, `settings` all unknown,
no event).

Three places to prove things:

| Mark | Where | What works there |
|---|---|---|
| **M** | the Mac: `bayan check`, `bayan test`, `bayan build --target windows-x64` | types of every branch, linking, and all logic kept in plain functions |
| **S** | the Windows box over ssh, `scripts/windows-check.sh` | ssh's window station shows nothing and takes no input ("Window Stations", spec sources). DirectWrite, Direct2D in software, WIC and hidden windows should work there; T1–T3 say so or not |
| **U** | the same box, a user logged on and unlocked, nobody at it: `scripts/windows-ui-check.sh` starts the program in that session with a scheduled task (`schtasks /create /it`, `/run`), waits for its exit file, copies logs and PNGs back | windows, focus, input methods, dialogs, dragging, a UIA client in another process |

The box needs automatic logon, no lock, no sleep, and a display or a virtual one; a remote desktop session that is
disconnected does not count. This is set up once, by the owner. Nothing runs there while a person uses it.

**So that most of it is M:** each file splits what Windows said (a small struct) from what it means (a function with no
Windows call), as `keys.byn` does for macOS. The second half has tests beside it that run on every OS.

## Spikes

| Spike | Question | If the answer is no |
|---|---|---|
| S1 `tools/windows-spike/pump` **written, not run** | Does a Bayān program get turns while a modal loop runs on another fiber? Does it idle with no wakes? | R1's fallback: own edge tracking, the program stands still in the other loops |
| S2 `tools/windows-spike/com` **written, not run** | Does DirectWrite take objects written in Bayān, and give glyphs and advances? | A C shim linked with `--link-object` (0.5.9), the same tables in C |
| S3 `tools/windows-spike/paint` **done 2026-12-31 (`881d587c`)** | Direct2D into a WIC bitmap: a 1920×1080 page of 200 rounded rects and 5,000 glyphs, whole and one 200×40 damage rect; private memory. Does `SetDIBitsToDevice` from the lock work? | **Yes (wlt1, Bayān 0.5.8):** whole 2.57 ms avg (2.41–3.03 ms, warm, pre-built `DrawTextLayout`), damaged 200×40 0.16 ms avg (0.14–0.17 ms), private memory 22.93 MB (1.25 MB before D2D), `SetDIBitsToDevice` 1080 scanlines in 2.72 ms (0/32,400 sampled pixels differ, 2,424 text pixels: `ok`) |
| S4 `tools/windows-spike/shell` | On the pump fiber: `IFileOpenDialog`, `TaskDialogIndirect`, `SHDoDragDrop` onto our own `IDropTarget`, each while the program draws. COM keeps per-thread state; nesting is in order, but no source says fibers are fine | That call blocks the program, as macOS's do; the pump stays for the rest |

S1 and S2 were checked and linked from the Mac on 2026-12-24 with Bayān 0.5.8 and Zig 0.17.0 (0.46 MB each) and the
programs deleted.

## Files

All under `src/kit/platform/windows/` unless a path says otherwise. `.test.byn` files sit beside them (they read private
names).

| File | Holds | Tests with no Windows |
|---|---|---|
| `win32.byn` | `extern c` blocks, `@cLayout` structs, constants, each with its header's name; `wide`, `must` | struct sizes against numbers from the headers |
| `com.byn` | `Guid`; `ComPart` (table, block), counting, `query`, `drop`; `Variant`, `Bstr`; the tables of functions, one per interface | a mock object called both ways |
| `host.byn` | `WindowsHost : IPlatformHost`; every method one line into the files below | |
| `pump.byn` | the fibers, `WindowBlock`, `next`, deadlines, jobs, `WindowsWaker` | `EventQueue`: order, resize merged, who may switch (W-a) |
| `window.byn` | class, procedure, opening, scale, frame, title, modes | `WindowPlace`: points to pixels and back over made-up monitors; W-b |
| `frame.byn` | Direct2D, WIC, showing, damage check, PNG | |
| `text.byn` | `shape`, `draw`, the analysis source and sink | `GlyphOrder`: clusters, reversal, parts cut by font and script |
| `fonts.byn` | families, faces, handles | name lists |
| `keys.byn` | `KeyPress` → `PlatformEvent` | the whole of R23–R26, from recorded presses on US, German, French, Arabic, Russian |
| `pointer.byn` | presses, clicks, capture, wheel, shapes | `ClickCount`, `WheelStep` |
| `ime.byn` | IMM32 | `ImeSteps`: message in, events out; recorded sequences |
| `clipboard.byn` | clipboard, `CF_HDROP` | line ends, `DROPFILES` bytes |
| `drag.byn` | the drop target, `beginDrag` | effects and modifiers |
| `menu.byn` | bar, popups, chords | titles, order, standard items left out |
| `title-bar.byn` | `WM_NCCALCSIZE`, hit test, buttons, materials | `TitleHit`: a point to a hit code |
| `dialogs.byn` | alert, files, busy | `TASKDIALOGCONFIG` bytes: 160, packed |
| `session.byn` | closing, ending, one instance | |
| `settings.byn` | R51 | from raw values to `PlatformSettings` |
| `shell.byn`, `files.byn` | notes, badge, attention; apps, types | |
| `ax.byn`, `ax-text.byn` | sink, elements, patterns; text ranges | roles to types; navigation, hit test and unit moves over a tree given as data |
| `driven.byn` | `--ui-script`, off-screen | |
| `src/kit/platform/native/native.byn` | `NativePlatform`, `nativeWaker` for the OS built for | |
| `src/kit/platform/shape-cuts.byn` | the 4,096-byte cutting, out of `appkit.byn:1438` | |
| `scripts/windows-ui-check.sh`, `scripts/windows/uia-tree.ps1` | runs in U; dumps the tree with .NET's UIAutomationClient | |

## Shapes everyone uses

```
/// One per window, zeroed, C's memory; its address is the window's GWLP_USERDATA.
@cLayout
struct WindowBlock {
    i64 window
    i64 program      // fibers
    i64 pump
    i64 pumping      // 1 while the pump fiber runs: only then may the procedure switch
    i64 modal        // depth
    u64 queue        // the bits of a PermanentKey<IEventQueue>
    i64 scale96      // the DPI
    i64 dropping     // R37: the input method's messages are our own cancel
    PlatformHit hit  // what WM_NCHITTEST needs
}
```

- **The queue** is `Callbacks.reserve(Owned(EventQueue {…}))`, a permanent key, its bits in the block, read back by
  `bitcast` as `ax-mirror.byn:375` does. Its methods are plain code: they take a filled `PlatformEvent` and call
  nothing.
- **The switch** is one function, `turn(block)`: does nothing unless `pumping == 1`; sets it to 0;
  `SwitchToFiber(program)`. The other way is one function too, in `next`: stores the current fiber (B7), sets `pumping`
  to 1, `SwitchToFiber(pump)`.
- **The pump** repeats: do the oldest job if `modal` is 0; `PeekMessageW`, translate, dispatch until the queue holds an
  event; if it does, or a deadline passed, `turn`; else wait (R3).
- **A COM part** is `{ table, block }`, 16 bytes; an object is a block, `{ count, key, window }` and its parts in a row.
  `query` gives the address of the part asked for, so `this` always finds its block at +8, and there its window's state:
  a callback can read no module `var`. The drop target is such an object too. Tables are filled once per process and
  never freed.
- **Results.** `must(hr, for: "call")` panics with the call's name. Not a panic: every clipboard, dialog, shell and UIA
  call, `EndDraw`'s recreate, `DWRITE_E_NOCOLOR`; those answer the interface's empty value.
- **A callback's type** names its effects: `(c_void*, u32, u64, i64) -> i64 uses alloc procedure`.
- **Table order and ids** are copied from mingw-w64's headers in Zig's `lib/libc/include/any-windows-any/` (order and
  ids only, no text). Slots not used are `i64[n] skip…`. An error there is a crash, so each table's first use is in a
  test that runs in S.

## Steps

The first five slices above take T1–T3 and T5–T11 and T17 from this list; T4 comes before T16.

1. **T1–T4 Spikes.** Run S1 and S2 in S, S1 with `--show` in U. Write and run S3, S4. Each answer goes into this plan
   before step 2.
2. **T5 The module.** `win32.byn`, `com.byn`, `host.byn` with empty answers, `kit.platform.native`; `appkit.byn`'s two
   top-level `extern c` blocks move inside `comptime if`; the gallery and the demos import the new module. Proof: M,
   `build-check.sh` builds the gallery for `windows-x64`; the Mac's `ui-check` is unchanged.
3. **T6 Pictures.** `frame.byn`, snapshots without text. Proof: S, `--snapshot` of the shapes scene equals its golden,
   twice.
4. **T7 Text.** `shape-cuts.byn`, `fonts.byn`, `text.byn`. Proof: S, spec 008's corpus, W-c, goldens of the gallery in
   English and Arabic; the box's Windows build is written beside the goldens, since fonts change with it.
5. **T8 The pump. T9 The window.** `pump.byn`, `window.byn`, `frame.byn`'s showing. Proof: M for the queue and places;
   S, a hidden window gives `resize`, takes a sent `WM_DPICHANGED`, idles; U, the gallery opens at each scale and a
   recording of a held drag of every edge has no undrawn strip.
6. **T10 Keys. T11 Pointer and `--ui-script`.** From here the kit's UI scripts run in U.
7. **T12 Settings,** `Conventions.running()`, dark title bar. **T13 Contrast colors** needs a design in the kit first:
   how a sheet takes eight colors at run time (decision 020 lets it swap sheets, not tokens).
8. **T14 Title bar and materials.**
9. **T15 Clipboard. T16 Menus.**
10. **T17 Input methods.** First record: a person types with the Microsoft Japanese, Pinyin and Korean input methods in
    the driven build with `--log-messages`, once; also what an Edit control does on a press while composing (D4), how a
    touchpad's wheel messages look (R33) and how arrows move in mixed text (decision 012). The recordings are test data.
    Then `ime.byn`.
11. **T18 Dialogs, closing, session end. T19 Dragging.**
12. **T20 The tree, roles, focus. T21 Actions (`press`, `value`; the kit takes them on macOS too). T22 Text.** T21
    follows 0.6 if that release adds the words first.
13. **T23 Shell and files. T24 Pictures and sorting (WIC, `icu.dll`).**
14. **T25 Apps:** subsystem, manifest, icon, one instance, MSIX; Dalil and Midad change their import. Needs B1, B3.
15. **T26 Closing:** the Windows twin and parity run (spec 016 phase 4), the hands-on list, docs.

## Risks

| Risk | Sign | Answer |
|---|---|---|
| Fibers and something in the process that dislikes them (COM, a shell extension) | S4; crashes only inside dialogs | That call runs with the program stopped (one flag per job) |
| Direct2D's software renderer is slow at 4K | S3's numbers × 4 | Damage-only frames first; then 0.8's GPU back end, sooner |
| The GDI copy and the window's new edge are shown apart | T9's recording | Compare with a DirectComposition swap chain before changing R14 |
| B1 slips | the board | 0.7 ships as a preview for single-task apps; Dalil and Midad wait |
| Windows updates change fonts and so goldens | goldens fail together | The build beside them; a script that writes them again and shows the pairs |
| Nothing here has run on Windows 10 | | D1: say so, or find a box |

## Review: what a hostile reader found, and what changed

By the author, reading as someone who must build it. Most points came up while drafting; 15 and 16 changed the
finished draft.

1. *"`next` switches fibers. Which fiber is the program?"* Not a constant: `UiLoop.next` yields between Bayān fibers,
   and Bayān may have converted the thread before us, when `ConvertThreadToFiberEx` fails. Now read at each call,
   through the TEB; in the spike.
2. *"`setWindowFrame` sends `WM_SIZE` while the program runs."* The first rule ("switch when modal") would have entered
   the program inside its own call. R2 now says who may switch, and W-a is a law with a test on the Mac.
3. *"What blocks, and on which fiber?"* Dialogs called from the program would freeze it, pump or not. R6 makes them
   jobs.
4. *"A dialog is up and the app closes the window."* R53: end the loop, then destroy.
5. *"The session ends."* `WM_QUERYENDSESSION` must be answered inside the message; `quitRequest` is answered later. R53
   gives the turn and the default, no.
6. *"Fractional scale: 800.8 points into whole-pixel layout?"* R9 names where it rounds, and W-b walks every size.
7. *"Right-to-left glyphs come in which order?"* DirectWrite's is reading order, and its offsets flip sign; the contract
   is screen order. R18 says both, and R21 sidesteps direction when drawing.
8. *"Is Ctrl+Alt+E a chord or €?"* What the layout types wins (R23, 4); a chord only when it types nothing.
9. *"Korean commits after the end message; you drop it or do it twice."* R36.
10. *"UIA calls from another thread and Bayān panics."* `UseComThreading` is a requirement now, and events are raised
    only at the pump's level.
11. *"`AXGroup` is four different roles."* R47 adds `kind`; the table maps kit roles, not macOS strings.
12. *"`TaskDialogIndirect` linked plainly"* stops a program with no manifest from starting, and its struct is packed.
    R52, B6.
13. *"The drag rule is Finder's."* On Windows Ctrl copies and Shift moves; R40 adds both to the event and a rule to
    `pick`.
14. *"Nobody owns `Conventions.running()`."* R28; it returns `.mac` on every OS today.
15. *"Tests in ssh cannot show a window."* The plan's M, S and U say what is proven where; `LAWH_SCALE` gives the scales
    with one display.
16. *"A UIA method gets `this`. How does it find the tree?"* The first draft gave it the element's key and nothing else.
    The part now points at its block, and the block at the window's.
17. *"B1 is a footnote."* It stops both apps. It is first in the asks and in "done when".
