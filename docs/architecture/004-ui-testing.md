# 004 — UI testing

Plan: `docs/plans/2026-12-11-005-ui-tests.md`. Rule: `docs/constitution.md` Testing — every UI-facing change ships
with a `UiTest`; a change to the windowed path also with a `scripts/ui-check-macos.sh` case.

## Three layers, one script

| Layer | Where | Drives | Checks | Runs on |
|---|---|---|---|---|
| 1 `UiTest` | `tests/ui-*.test.byn` | a demo's `run` on `Platform.fake` | frames read back: fills, glyph runs, shaped text; `assert`s | everywhere (`bayan test`) |
| 2 headless goldens | `tests/ui-goldens.test.byn`, `tests/golden/ui/*.png` | as layer 1 | the last frame rastered (`UiFrame.raster`) against a PNG | everywhere |
| 3 native | `scripts/ui-check-macos.sh`, `testdata/native/<case>.png` | a real NSWindow; the script posted as NSEvents to the app's own queue | the window's event log and last frame equal the snapshot's; the snapshot matches its golden (pixel-parity) | macOS |

The script is the `--keys` list (`PlatformOptions.appendEvents`): key chords `[ctrl-][alt-][shift-][cmd-]<key>`, the
key one of `left right up down home end pageup pagedown backspace delete return tab escape insert f10 menu` or, with
`ctrl-` or `cmd-`, one lowercase character (`cmd-left`, `shift-cmd-z`, `ctrl-a`; `return` alone is text, so it needs
`ctrl-`, `alt-` or `cmd-`; `shift-return` is text too, and its event has the key `shift-return`), `text:<hex UTF-8>`, `click:XxY` (`click:XxY*2`, `*3`: `mouse down X Y clicks 2`),
`right-click:XxY` (`button 1`), `middle-click:XxY` (`button 2`), `shift-click:XxY` (Shift held:
`mouse down X Y shift`; `ctrl-click:`, `alt-click:`, `cmd-click:` likewise, the word after `shift` in event lines),
`scroll:DXxDY@XxY` (a pixel scroll of DX, DY points, signed as `scrollingDeltaX/Y`, the pointer at X, Y: `scroll DX DY at X Y precise`), `drag:X1xY1-X2xY2[*N]` (a down, with click count N, at the first point, moves to halfway and to the second, an up
there), `resize:WxH`, `wait:<ms>` (a `tick` at the sum of the waits so far, in seconds), `focus:in`, `focus:out`,
`close`. A chord's character cannot be a comma or a space: the list is comma-separated, and ⌘Space is no chord.
Under `--ui-script` `wait:` makes the driven window wait that long in real time (its ticks come from its idle wakes,
only after `wantTicks(on: true)`), and `focus:` is refused: a driven window never takes the keyboard.
`UiTest.fake(script, at: w, by: h)` takes the same names; `--ui-script` and `--keys --snapshot` take them on the
command line.

## Layer 1: a test

```
import kit.platform
import kit.ui.testkit
import demos.caret

test "caret: one right moves the caret" {
    var p = UiTest.fake("right", at: 900.0, by: 240.0)
    caret.run(ref p)
    let frames = UiTest.frames(p.calls.span)
    assert frames.length == 2
    assert frames[1].line("slot ") is not null
}
```

A demo's loop lives in `src/demos/<name>/` as `public void run(ref Platform p)`, so tests call it directly; the
`demo/<name>/main.byn` keeps only argument parsing. `UiFrame` helpers: `rects(color)` (find the caret or a card),
`shows(part)` (some run's text contains it), `line(prefix)` (the run starting with it).

## Layer 2: headless goldens

`UiFrame.raster(width, by: height, for: scale)` paints fills source-over and each glyph as a 6-unit box 0.7 × the
run's size tall. It uses `Blend` and `PixelBuffer` directly, not `kit.ui.raster.Software` with the testkit
shaper as the plan said: frames are already placed, so there is nothing for `Software` to lay out, and boxes keep
the goldens free of font changes. A case is a name in `UiGoldens.names()` (`src/demos/goldens/`).

Regenerate after an intended visual change, never to make a test pass: `scripts/gen-goldens.sh ui` then
`scripts/gen-goldens.sh ui-embed`, look at the PNGs, commit them with the change. `scripts/check-goldens.sh` fails
when the committed embed is stale.

## Layer 3: the real window

`--ui-script k,… [--snapshot <png>]` opens a window that is shown but never made active (typing elsewhere goes on
to the front app) and has no open animation. When the program waits and AppKit's queue is empty, the next script
line is posted: keys through `Native.keyFor` (the inverse of the key table `Native.keyEvent` reads), text as a
CGEvent carrying the characters (`CGEventKeyboardSetUnicodeString`; a posted `keyEventWithType:` event keeps
its characters only when they are one UTF-16 unit), clicks at the flipped point (a script's `mouse move` as
mouseDragged, `shift` as the Shift modifier flag), `resize` as `setContentSize:`, `close`/the end as
`performClose:` after writing the last frame. A scroll is a `CGEventCreateScrollWheelEvent2` (pixel units, two wheels) with the modifier flags and a screen location,
wrapped by `eventWithCGEvent:` (which gives it no window: the host takes its screen point into the window's) and posted
like the rest; its line is `scroll <dx> <dy> at <x> <y>` + ` precise` + the modifier words `shift ctrl alt cmd`. A
real wheel's line deltas are multiplied by 10 points per line before they become `dx`, `dy`, so deltas are always
points. Mouse lines carry the same modifier words. The caret demo shows the last scroll or modified click in its
info line (case `caret-scroll`). `--log-events` prints `event <line>` (`PlatformEvent.line`) for every
event the program gets.

A window types through an input view: a transparent NSTextView, first responder, that gets every key that types
text or nothing yet (`Native.composes`), so dead keys, press-and-hold accents, the emoji picker (⌃⌘Space) and input
methods compose there with no callbacks. `NativeHost.collect` reads its text after each event and each 0.1 s wait
and sends the change as a `text` event (`Native.inputChange`); a press-and-hold accent replaces the letter before
it, so its event carries `back` (the bytes it replaces, `text c3a9 back 1`). Window-only script name
`press:<code>[+option|+shift|+control]` posts a raw key press whose characters AppKit derives from the keyboard
layout; ui-check runs dead keys and ⌥ letters that way (US/ABC layout, else skipped) and requires the same events
and frame as the composed text typed as `text:` events. `insert:<hex>` puts text into the input view with no event,
as the emoji picker does, and posts the next line at once: a click right after it must still arrive, after the text.

A driven window's app never activates (activation policy prohibited), so its window is never key: the user's typing
elsewhere cannot reach it, and a dead key composes the same in every run. Real pointer moves over it are dropped
(the script's moves are posted as drags). The key-window path, where a dead key pending is marked text, is covered
by `Native.composes`/`Native.inputMethod` unit tests and by hand.

`scripts/ui-check-macos.sh` runs each case driven and as a snapshot, and requires equal logs, byte-equal PNGs, and
the snapshot within pixel-parity of `testdata/native/<case>.png`; a snapshot one key short must fail the golden.
`--write` rewrites the goldens (at the main display's backing scale, 2x when written). Proven by breaking it: a
wrong key code in `keyFor` and an unflipped mouse y each fail the event-log check.

To add a case: one line in the script's `cases` array (`name|demo|size|script`), run with `--write`, view the PNG,
commit it.

`scripts/ui-fuzz-macos.py [runs]` drives the caret demo's window with seeded random scripts (keys, and typed text
both visible and invisible: marks alone, ZWJ sequences, flags, BiDi controls, BOM, private use, very long runs) and
checks each like a ui-check case, minus the golden. Its in-process twin is `tests/edit-fuzz.test.byn`, which
checks the field's invariants after every step.

## Off-screen macOS control matrix

Run `BAYAN=<pinned bayan> bash scripts/look-matrix-macos.sh --out /tmp/lawh-look-matrix` (Python 3 with Pillow).
Use `--only field-name` for a single control. Open `index.html` for the zoomed Lawh/AppKit contact sheets;
`checks.txt` reports geometry failures and `states.tsv` lists pixel changes from rest for both backends.
The gallery uses the native bitmap backend and sends state changes directly to `Ui`. The AppKit twin draws
actual views in an unordered window. It never opens native menus, popovers or sheets that need a displayed
window, and marks those references unavailable. The matrix does not post events or require capture permissions.

## Outside the window: focus and resize (spec 011)

`scripts/look-check-macos.sh` checks `driver/look` from another process, as VoiceOver and the window server see it,
so VoiceOver focus, resize, the pointer shape, the checkbox look and focus loss need no hand check. Its probe is `scripts/ax/axprobe.swift`, built with `swiftc`
into `tmp/look-check/`. It exits 2 without running when the screen is locked (`CGSSessionScreenIsLocked`, before
building) or the terminal lacks Accessibility or Screen Recording permission, and says which.

- Tab walk: a plain window (a driven one is never key, so Tabs would not reach it) gets 14 Tabs posted to its pid
  only (`CGEvent.postToPid`). After each one, an AXObserver waits for the focus change, then the probe reads the
  app's focused element (`AXRole|AXTitle`, else `AXDescription`). The walk must equal `scripts/ax/look-tab-walk.txt`
  line by line, and the disabled `Off` button never takes the focus. A mismatch names the step. Proven by breaking
  it: with `Platform.publish` returning early, step 1 is `AXTextArea|` (the hidden input view), the bug VoiceOver
  showed before the tree was published without `--driver`.
- Resize: a driven window at 720x560 is resized larger (1000x720), smaller (560x420), below the controls' size
  (200x150), and through 10 sizes in a row. Once its width is the script's last, plus 1 s, `screencapture -l<id> -o`
  captures it. The probe takes the content view (the bottom WxH points, less the last 32, which hold the window's
  rounded corners) in sRGB. That must match the same cut of the `--keys --snapshot` of the same script within
  pixel-parity. Measured: 0 pixels over 3/255. Removing `setContentsGravity` does not fail it. A driven
  `setContentSize:` is followed by the program's frame before the window server shows it: settled and mid-sequence
  captures both match with the gravity removed. The stretch shows only during a user's live drag, when the program
  gets no events: `--live-drag` below. A fifth case, still (`resize:720x560`), feeds the checkbox check.
- Pointer: a driven window gets 7 plain mouse moves posted to its pid (`axprobe move`): over Cancel, empty space,
  the Name field's text, the title bar, the field again, the Notes area's text, the title bar again. Under
  `--log-events` the native host prints `pointer <shape>` at each `setPointer`; the lines must be `arrow arrow text
  arrow text text arrow`. A move posted to a pid has no window; the host takes such a plain move as one over the
  window (`mouseEvent`), and a driven window drops the plain moves that carry the window, the real pointer's, so the
  owner's pointer adds no lines. Proven by breaking it: `Native.outsideShape` returning null gives `arrow arrow text
  text text` (no title bar arrow); without `Ui.hover`'s `setPointer` it gives `arrow arrow`.
- Checkbox: the ticked Wrap box of the still case (14,104 points, 16x16) with 4 points round it, 48x48 px at 2x,
  must match between the capture and the snapshot within pixel-parity (measured: 0 pixels over 3). Then the
  snapshot's box against the look golden (`tests/golden/look/checkbox-light.png`, its ticked default box E with
  1 px of page round it, 10x10 px), within pixel-parity: the golden is kit.ui.testkit's software raster at half
  scale, so `axprobe shrink` averages each 4x4 px block of the 2x snapshot into one pixel. That raster draws the
  box's 4 pt radius square at that scale, so the box's 4 corner pixels differ by 145 (the whole 10x10 fails on
  exactly those 4); the check compares two bands that leave only them out, the middle 6 columns and the middle 6
  rows, each across the box and its page. Measured: 4 pixels over 3 in each (max 28, beside the corners), 0 over
  40. Proven by emptying the `checkbox::part(box)` rule (order 261) in `look-gen.byn`: 39 and 36 pixels over 3
  (max 209).
- Focus loss: a window driven by `--ui-script` is never key (activation policy prohibited; measured: `makeKey`
  leaves `isKeyWindow` false, and a regular app started from the terminal stayed non-key for 6 s, `AXFrontmost`
  failing with -25201). So the check drives the flag instead: `focus:out` makes the host count the window as not key
  until `focus:in`, and the app gets `event focus out`/`in` as from a real key change. From the app's own last frame
  (`--snapshot`): after a Tab and `focus:out` the ring round Cancel is gone (the region equals the unfocused frame),
  after `focus:in` it is back; after a click in the Name field and `focus:out` the caret is gone, after `focus:in`
  back. The field's border keeps its focus colour while out (work/todo.md). Each log must hold `event focus out`.
  No input goes to another app. Proven by breaking it: without `ringOwner`'s `windowOut` return the ring still
  shows; without the field edit in `Ui.route`'s `.focus` branch the caret still shows. Headless, the same is in
  `tests/look-states.test.byn` and `tests/control-field.test.byn`.
- `scripts/driver-look-macos.sh` (spec 011 T7) runs last.
- `--live-drag`, off by default: it moves the owner's pointer and holds its button. A plain window's bottom-right
  corner is dragged with HID events (`axprobe drag`) by 80,60, 160,120 and 40,30 points, 10 steps each, and
  captured 0.1 s after each stop. The probe refuses (exit 5) unless the corner is this window's and every point is
  in a screen's visible frame (off the Dock and the menu bar), and puts the pointer back. The top-left 300x200
  points of each capture's content must equal the 720x560 snapshot's: the layout there is the same at every size,
  so a stale frame passes and a stretched one does not. Measured: 0 pixels over 3 at 800x620, 880x680 and 760x590.
  Proven by breaking it (2026-12-12, the owner's run): with `setContentsGravity` removed the captures during the
  drag show the controls scaled up; captures 1 to 3 have 79829, 99844 and 54454 pixels over 3 (max 227), the
  capture before the drag 0.

Only the processes the script starts are stopped, by pid (a `trap` on exit), and their windows close with them. The
Tab walk's window, and with `--live-drag` the drag's, comes to the front for a few seconds.

## Text-editing defaults (spec 006)

The editing rows of `docs/architecture/005-text-editing-defaults.md` are tested at each layer:

- Headless, per convention: `tests/edit-{mac,windows,gtk,mouse}.test.byn` drive `TextField.handle` with each OS's
  binding table; `tests/edit-catalogue.test.byn` keeps the tables equal to the catalogue doc, and
  `tests/edit-catalogue-cases.test.byn` runs one case per row. `tests/edit-view.test.byn` checks what `FieldView`
  draws. Laws L015–L017 (`tests/laws-edit.test.byn`) hold over seeded random texts and edits on all three
  conventions.
- Native (macOS): the `edit-*` cases of `scripts/ui-check-macos.sh` run word moves, ⌘⌫, ⌃K/⌃Y, double and
  triple click, a word-granular drag and ⌘C/⌘V through the real general pasteboard. The script saves the
  pasteboard's string before the first case and restores it on exit (a `trap`, also on failure or interrupt), so
  the user's clipboard survives a run.

- Gallery (P5e): `tests/ui-gallery.test.byn` drives the controls gallery headless (every control role, the en/ar/pseudo
  switch, a stale switch, resize, overlays); the native `gallery-switch` case switches to Arabic in a real window and
  resizes. Its frames come from resizes, not `wait:` lines: a window's ticks carry real times the snapshot's cannot.

Windows and GTK conventions run headless only until those native backends exist.
