# P8: callback backend for macOS (drawRect, NSTextInputClient, AX pull, zero idle)

Status: plan only. Nothing under `src/`, `tests/` or `scripts/` changes with this file.

Naming: `work/tasklist.md` already has a "P6 First Lawh release tag". This plan keeps the file name it was asked
for; the tasklist entry needs another label (open question 5).

## Context

`src/kit/platform/appkit.byn` was written before Bayān had callbacks (its header, lines 5-6: "Until Bayān has
callbacks there is no redraw during a live resize and no IME composition"). What that costs today:

- `NativeHost.poll` (appkit.byn:983) waits 0.1 s per pass (`dateWithTimeIntervalSinceNow: 0.1`, line 989) so that
  `NativeHost.collect` (1096) can re-read the input view. An idle window wakes 10 times a second (work/todo.md:90),
  against the constitution's "Zero work when idle".
- The input view is a transparent `NSTextView` (`NativeHost.make`, line 544) that composes by itself. Marked text
  never reaches Lawh (`collect` returns null while `hasMarkedText`), so nothing is drawn while composing and an
  IME's candidate window opens at the window's bottom left (work/todo.md:18, 79, 87).
- A live resize shows the stretched last frame until the drag ends (work/todo.md:80): AppKit runs its own loop
  inside `sendEvent:`, so `NativeHost.step` (797) does not get control.
- Accessibility is setter-only: `NativeAxSink.set` (ax.byn:270) pushes values into `NSAccessibilityElement`s.

Decision `docs/decisions/2026-12-11-003-os-shaper-and-callbacks-first.md` (point 2) stops new IME and
accessibility work on the hidden input view until callbacks exist. The probe `tmp/callbacks-probe/` (result
`tmp/callbacks/probe-run.out`) shows they exist on Bayān dev `18105cdc84`: all eight cases PASS (drawRect, NSRect
return, key "a", option-e e, AX pull, zero idle, state by associated object, state by observer info).

Owner decision 2026-12-11, option A+ (probe `tmp/ax-focus-probe/`, `out-a-plus.txt`): the focused field keeps its
own published element; the input view, identifier `lawh.input`, is the app's `AXFocusedUIElement` and answers
`AXValue` and `AXSelectedTextRange` with the focused field's.

Where the named files are (this worktree is cut from `feat/007-ui-driver`):

| File | Here | Found at |
|---|---|---|
| `src/kit/platform/appkit.byn` | yes (1260 lines) | |
| `src/kit/ui/edit/` | yes | |
| `docs/architecture/004-ui-testing.md` | yes | |
| `src/kit/platform/ax.byn` | no | branch `chore/worker-007-app` (328 lines; its appkit.byn is 1436 lines) |
| `docs/decisions/2026-12-11-003-...md` | no | branch `docs/session-2026-12-11` |

Line numbers below are this branch's for appkit.byn and `chore/worker-007-app`'s for ax.byn. The implementation
branch must be cut after both of those have landed (step 0).

## Approach

Keep the program's side as it is: `Platform.nextEvent()` (platform.byn:432) stays the pull API. Underneath,
`NativeHost` stops reading an NSTextView and stops waking on a clock:

1. Two NSView subclasses are made at run time with `objc_allocateClassPair` + `class_addMethod`, the way
   `setup` in `tmp/callbacks-probe/main.byn` (lines 331-353) does: a content view with a `drawRect:` IMP, and an
   input view that adopts `NSTextInputClient` and overrides the accessibility getters.
2. Every IMP is an `@exportC` function taking `(c_void* self, c_void* cmd, ...)`. It reaches state only through
   `objc_getAssociatedObject(self, key)`, which gives one `NSMutableDictionary` per window (probe `stateOf`,
   main.byn:129). No Bayān global exists (break table: BYN2001, BYN1004) and a `State*` cannot be read (BYN2003,
   BYN2212), so the dictionary is the only store a callback and the loop share.
3. Callbacks that produce input push an event line (the format of `PlatformEvent.line`, platform.byn:76) onto an
   `NSMutableArray` in that dictionary. `NativeHost.next` (783) drains the array before it asks AppKit for
   anything. Callbacks that AppKit asks a question (marked range, selected range, first rect, AX value) answer
   from values the program last pushed into the dictionary.
4. `NativeHost.poll` waits with `untilDate: [NSDate distantFuture]`. Whatever inserts text without an NSEvent
   (emoji picker, an input method, a timer) wakes the wait by posting an application-defined NSEvent from the
   callback.
5. A live resize redraws from the `drawRect:` IMP, which calls a frame function the app registered.

The cost of "no globals, no pointer deref" is in point 5: the app's `Platform` value sits on the stack below
AppKit's resize loop and the IMP cannot reach it. See Data / interfaces, "Frame function", and open question 1.

## Changes by area

| Area | Path | Change |
|---|---|---|
| ObjC runtime externs | `src/kit/platform/appkit.byn` (extern block, line 112) | add `objc_allocateClassPair`, `objc_registerClassPair`, `class_addProtocol`, `objc_getProtocol`, `objc_setAssociatedObject`, `objc_getAssociatedObject`, one `@cName("class_addMethod")` declaration per IMP shape, and the `objc_msgSend` shapes the IMPs need (`NSRange` by value in and out), as declared in the probe's main.byn:54-100 |
| Callbacks | new `src/kit/platform/callbacks.byn` (same package `kit.platform`) | the `@exportC` IMPs, the class setup, the state dictionary accessors (the probe's `putNum`/`getNum`/`putText`/`getText` family) |
| Host loop | `src/kit/platform/appkit.byn` `NativeHost.make`, `next`, `step`, `poll`, `collect`, `idle`, `resetInput`, `clearInput`, `show`, `resize` | views from the new classes; queue drained first; `distantFuture` wait; `collect`, `mirror`, `Native.inputChange` and the NSTextView setup removed once step 5 lands |
| Platform API | `src/kit/platform/platform.byn` | `EventKind.marked`; its line in `PlatformEvent.line` and `platformEvent`; `Platform.setInput` (the answers for the pull callbacks); the frame function registration |
| Script names | `src/kit/platform/options.byn` (`PlatformOptions.appendEvents`) | `marked:<hex>` and `unmark` for fake and snapshot scripts |
| AX | `src/kit/platform/ax.byn` (after it lands) | no change to `AxPublisher` or `NativeAxSink`; the input view's getters live in callbacks.byn |
| Editing | `src/kit/ui/edit/field.byn`, `view.byn` | `TextField` holds a marked range; `TextField.handle` (153) takes `.marked`; `FieldView.draw` (view.byn:32) underlines it |
| Demos | `src/demos/caret/caret.byn`, `src/demos/window/window.byn` | register a frame function; call `setInput` after each frame |
| Tests | `tests/platform-native.test.byn`, `tests/platform.test.byn`, `tests/edit-field.test.byn`, `tests/edit-view.test.byn`, `tests/ui-caret.test.byn`, `scripts/ui-check-macos.sh`, new `tools/native/ax-read.swift` | see Tests |
| Docs | `docs/architecture/001-platform-boundary.md` (lines 52, 71, 73-74), `docs/architecture/004-ui-testing.md` (input view paragraph, lines 75-83), `work/todo.md` (lines 18, 79, 80, 87, 90, 100), `CHANGELOG.md`, `docs/lessons/for-ai.md` | updated in the step that makes each line false |

## Data / interfaces

Names marked (new) are proposals; everything else exists today.

### State dictionary

One `NSMutableDictionary` per window, set on both views with `objc_setAssociatedObject(view, key, dict, 1)` (policy
1 = retain nonatomic, as the probe) under the selector key `lawhState` (new). Values are `NSNumber`, `NSString`,
`NSMutableArray`.

| Key | Written by | Read by |
|---|---|---|
| `queue` (array of event-line strings) | input IMPs, timer IMP | `NativeHost.next` |
| `value`, `selStart`, `selLength` (UTF-16), `markStart`, `markLength`, `caretX/Y/W/H` (content points) | `Platform.setInput` | `markedRange`, `selectedRange`, `firstRectForCharacterRange:actualRange:`, `accessibilityValue`, `accessibilitySelectedTextRange` |
| `ctx`, `width`, `height`, `scale`, `frames`, font handles | host (see Frame function) | `drawRect:` IMP |
| `failed` (new) | any IMP whose guard trips (see Panic containment) | `NativeHost.next` |

### Content view: `LawhView` (new), subclass of NSView

- `drawRect:`, types `"v@:{CGRect={CGPoint=dd}{CGSize=dd}}"`, shape `(c_void*, c_void*, CGRect) -> void` (probe
  `addDraw`, `drawRect`, main.byn:62, 204). `CGRect` is appkit.byn's own struct (line 25).
- The dirty rect covers the bounds but is larger (the probe measured 400x332 for 400x300 bounds, title bar
  included; Swift reference `swift/draw.swift` gets the same). The IMP sizes from `bounds`, never from `dirty`.
- Today the frame reaches the screen through `layer.contents` (`NativeHost.show`, 656; `setWantsLayer:` at 543).
  The probe's view is not layer-backed. Whether AppKit calls `drawRect:` on a view whose layer contents the host
  sets, and whether its own backing store then covers those contents, is not measured. Step 2 measures it first
  and picks one of: (a) keep `setContents:` and use the IMP only as the trigger; (b) drop the layer path, and
  have the IMP draw the bitmap's image into `[NSGraphicsContext currentContext]` while `show` becomes
  `setNeedsDisplay:`. `writeImage` (669) reads the bitmap in both, so snapshots and goldens are untouched.

### Frame function

The IMP must run the app's layout and drawing at the new size. Constraints from the probe: a callback gets only
`self`; a plain function cannot take a pointer (BYN1067) but an `@exportC` one can; a Bayān function name can be
passed where an extern declares a callback type.

- Registration (new): the app's frame function is added to `LawhView` as the IMP of selector `lawhFrame:` (new)
  and the `drawRect:` IMP calls it with `objc_msgSend`. This uses only mechanisms the probe ran. The app function
  is therefore `@exportC`, shape `(c_void* self, c_void* cmd, c_void* sender) -> void`.
- Unproven: passing that function through a Bayān parameter (`Platform.onFrame(fn)`, new) into the
  `class_addMethod` slot. The probe only passed function names at the extern call itself. Step 2 checks it first.
  If it does not compile, the app cannot register through a kit function and the question goes back to Bayān.
- The app's `Platform` is out of reach inside the IMP. The host therefore keeps what drawing needs (`ctx`,
  `width`, `height`, `scale`, `frames`, `fresh`, the `fonts` handles of `NativeHost`, lines 466-477) in the
  dictionary, the frame function gets a `Platform` built from it (`Platform.attached(view)`, new), and
  `NativeHost` reloads those fields after every `sendEvent:` returns (`poll`, 1025 and 1036), since a resize in
  the callback frees and replaces `ctx` (`NativeHost.resize`, 595).
- The app's own model (the caret demo's `TextField`, the window demo's accent) has the same problem. For the two
  demos the plan stores the few values a frame needs through `Platform.keep(key, value)` / `kept(key)` (new,
  strings in the same dictionary). This does not scale to a real app's node tree; it needs a Bayān context pointer
  or globals (open question 1).

### Input view: `LawhInputView` (new), subclass of NSView, replaces the NSTextView

Adopts `NSTextInputClient` with `class_addProtocol(cls, objc_getProtocol(c"NSTextInputClient"))`. Type strings
and shapes are the probe's (main.byn:334-345).

| Selector | IMP does |
|---|---|
| `keyDown:` | `[self interpretKeyEvents:@[event]]` (probe `keyDown`, 282). `NativeHost.poll` keeps calling it directly on the view (line 1016), since a driven window is never key |
| `insertText:replacementRange:` | text from NSString or NSAttributedString (probe `text`, 103; `nativeText`, appkit.byn:1249); pushes `text <hex>`, with `back N` when the replacement range is not NSNotFound (press-and-hold accents); clears the marked state |
| `setMarkedText:selectedRange:replacementRange:` | pushes `marked <hex> sel <start> <length>` (new line, UTF-16 units inside the marked text) |
| `unmarkText` | pushes `marked` with empty text |
| `hasMarkedText`, `markedRange`, `selectedRange` | answer from `markStart/markLength`, `selStart/selLength`; `{NSNotFound, 0}` when nothing is marked |
| `validAttributesForMarkedText` | empty `NSArray` |
| `attributedSubstringForProposedRange:actualRange:` | nil |
| `firstRectForCharacterRange:actualRange:` | the caret rect `caretX/Y/W/H` flipped (`Native.mousePoint`'s inverse), `convertRect:toView:nil`, then the window's `convertRectToScreen:`. `actualRange` is not written. AppKit passes NULL for it |
| `characterIndexForPoint:` | `NSNotFound` (no hit test is reachable from a callback; see Risks) |
| `doCommandBySelector:` | pushes nothing for selectors the key table already gave (`Native.keyEvent`, 275, runs first in `poll`); `insertNewline:` and `insertTab:` reaching here while an input method composes push `text` (closes work/todo.md:91's case) |

`Native.composes` (379) and `Native.inputMethod` (392) keep deciding which keys go to the view; `poll`'s
`hasMarkedText` question (1003) now reaches the IMP. `resetInput`/`clearInput` (1198, 1212) become
`[inputContext discardMarkedText]` plus clearing the marked keys.

### `EventKind.marked` (new) and `Platform.setInput` (new)

- `PlatformEvent { kind: .marked, text, ... }`: `text` is the whole marked string, empty to unmark. The selection
  inside it needs two fields; reuse of `x`/`y` or two new `i64` fields is the implementer's call, the line format
  above is fixed by the tests.
- `Platform.setInput(value, selection, marked, caret)`: recorded as a call line for the fake backend like every
  other call (`note`, as `wantTicks` at platform.byn:380); on a window it writes the dictionary keys. The demos
  call it after each frame with `TextField.axValue()` (field.byn:127), `TextField.axSelection()` (130), the marked
  range, and the caret rect from `FieldLayout.caretX` (layout.byn:44).

### `TextField` marked text

- Two fields, marked start and end in bytes (new), equal when nothing is marked.
- `.marked` with text: replace the marked range (or the selection when none) with the text, keep it marked, place
  the caret by the event's selection; no undo step and `typing` unchanged.
- `.marked` empty, or `.text` while marked: `.text` replaces the marked range and is one undo step; empty marked
  text removes it.
- Any key chord or mouse press while marked: the host has already discarded the marked text (`poll`, 1027-1032),
  so the field gets `marked` empty first.
- `FieldView.draw` underlines the marked range with a `fillRect` one point high in the text colour.
- `utf16At` (field.byn:50) converts for `setInput`; `Utf16Map.byteOffsets` (platform.byn:537) converts the
  event's UTF-16 selection to bytes.

### AX pull (A+)

`LawhInputView` overrides, with the probe's shapes (main.byn:346-349):

| Selector | Answer |
|---|---|
| `isAccessibilityElement` | true |
| `accessibilityRole` | `AXTextField` (as `tmp/ax-focus-probe` variant a-plus) |
| `accessibilityIdentifier` | `lawh.input` (set once with `setAccessibilityIdentifier:`, as `chore/worker-007-app` appkit.byn:711 does today) |
| `accessibilityValue` | `value` |
| `accessibilitySelectedTextRange` | `{selStart, selLength}` |

The focused field's own element stays published by `AxPublisher.publish` (ax.byn:100) through `NativeAxSink`; the
driver keeps leaving `lawh.input` out of its tree. With no field focused the value is the empty string and the
range `{0, 0}` (a nil return needs a nullable callback return, see dependencies).

### Event model

- `NativeHost.next` order per pass: scale change, content size change, window closed, focus change (all as today
  in `step`, 798-827), then `failed`, then one line from `queue`, then `queued` (492), then `drive()` for a driven
  window, then `poll`.
- `poll` waits with `[NSDate distantFuture]` when the window is not driven.
- Wake without an NSEvent: an input IMP that runs outside `poll`'s `keyDown:` call (emoji picker, input method
  commit, press-and-hold popup) posts `+[NSEvent otherEventWithType:location:modifierFlags:timestamp:
  windowNumber:context:subtype:data1:data2:]` of type application-defined through `postEvent:atStart:` (the call
  `drive` already uses, 887). `poll` drops that event and returns null, so `next` loops and drains the queue.
- Ticks: `wantTicks(on: true)` (platform.byn:380) starts a repeating 0.1 s `NSTimer` whose target is the content
  view and whose selector `lawhTick:` (new) is an IMP that pushes `tick <seconds>` and posts the wake event (probe
  `startTimer`/`tick`, main.byn:373, 307). `wantTicks(on: false)` invalidates it. No timer exists otherwise.
- Driven windows (`--ui-script`): `drive` (843) keeps its peek with `distantPast`; `poll`'s wait is bounded by
  `waitUntil` (503) when a `wait:` line is pending. Script timing is unchanged.
- `NativeHost.idle` (1111) goes away with the bounded wait.
- The queue's logic is one pure struct in platform.byn, `EventQueue` (new): `push(line)`, `fail(message)` and
  `take()`, which gives the failure first, then the pushed lines in push order, then null (the caller goes on to
  `queued`, `drive`, the backend's own events). The window's `next` moves the `NSMutableArray`'s lines into it
  each pass and calls `take()`; no ordering rule lives in appkit.byn. `Platform.readEvent` (platform.byn:438)
  calls the same `take()` on the fake backend before it reads `events[nextIndex]`.
- Script name `push:<name>` (new, fake and snapshot only, refused by `--ui-script` as `focus:` is): the event
  line `<name>` gives is pushed on the `EventQueue` when the script event before it is returned, as a callback
  running inside that event's handling would push it. `push:fail` calls `fail`. This is what lets a `UiTest`
  drive the queue.

### Panic containment

Requirement (work/todo.md:100): a Bayān panic must not unwind through AppKit or CoreText frames; fail the frame
instead. The dev compiler has no `try` or `catch` (probe-run.out, "try/catch"), and a panic in a callback is
`SIGABRT` (break `callback-null-arg`). So on this compiler containment is by construction:

- Every `@exportC` body starts with one guard, `stateOf(self)` returning 0 instead of panicking when the view has
  no dictionary, and returns the neutral answer (`{NSNotFound, 0}`, empty string, zero rect, nothing drawn).
- IMP bodies use no `?? panic`, no unchecked index, no `Utf8.tryDecode(...) ?? panic`: every fallible step sets
  `failed` in the dictionary and returns the neutral answer. `NativeHost.next` turns `failed` into a panic on the
  loop's own stack, outside AppKit's frames.
- The app's frame function runs inside `drawRect:` and can panic. Nothing on this compiler stops that
  (dependency row 5).
- A new check script, a grep in the style of `scripts/check-service-callers.sh`, fails when callbacks.byn
  contains `panic(`.

## Bayān dependencies

| # | Dependency | State | Blocks |
|---|---|---|---|
| 1 | Nullable pointer in a callback parameter or return (`c_void*?`): BYN2888 today, and a NULL into `c_void*` aborts (`breaks/callback-nullable-type`, `breaks/callback-null-arg`) | Bayān `fix/callback-nullable`, in progress | `firstRectForCharacterRange:actualRange:` and `attributedSubstringForProposedRange:actualRange:` (AppKit passes NULL `actualRange`); nil returns from `attributedSubstring...` and `accessibilityValue` |
| 2 | Program globals (BYN2001; `static var` BYN1004; `Atomic` at module level) | absent, none planned that this repo records | nothing: the associated object replaces them. Costs the frame-function design above |
| 3 | Struct-pointer deref and address-of (BYN2003, BYN2212, BYN2881 for `ref` across C) | absent | a context pointer to `NativeHost` or app state; `CFRunLoopObserverCreate`'s context by value works on arm64 only, so the plan uses no observer |
| 4 | `@link(os:)` | Bayān 0.5.3 (per the criteria; not mentioned anywhere in this repo, not verified here) | the pin move; Lawh's pin is 0.5.1 (`scripts/install-bayan.sh`, `ver=0.5.1`) |
| 5 | Catching a panic at an `@exportC` entry | no `try`/`catch` on dev `18105cdc84` | real containment for the frame function |
| 6 | Smaller gaps the probe hit: stdout lost after C `exit` (`breaks/exit-stdout`); `bayan check` on a package wants `src/app/` | open | nothing here (the host never calls `exit`) |

What can start on the dev compiler (`tmp/bayan-dev-18105cdc84/bayan`, the probe's):

| Part | Dev compiler | Waits for |
|---|---|---|
| State dictionary, event queue, `distantFuture` wait, tick timer (steps 1, 3, 4) | yes | 0.5.3 pin to merge |
| `drawRect:` and frame function (step 2) | yes, after the function-value check | 0.5.3 pin to merge; open question 1 for real apps |
| `insertText`, `setMarkedText`, `unmarkText`, `hasMarkedText`, `markedRange`, `selectedRange`, `doCommandBySelector`, `characterIndexForPoint`, `keyDown:` (step 5) | yes: the probe ran key "a" and option-e e with these | 0.5.3 pin to merge |
| `firstRectForCharacterRange:actualRange:`, `attributedSubstring...:actualRange:` (step 6) | can be written and run against a non-NULL `actualRange` only | `fix/callback-nullable`; the NSTextView must stay the default input view until then, since an input method passing NULL would abort the app |
| AX pull (step 7) | yes: the probe read value, role and range from outside | 0.5.3 pin to merge; `ax.byn` landed |
| `TextField` marked text, `EventKind.marked`, script names, headless tests (step 1) | yes, and on the pinned compiler too (no FFI) | nothing |

Nothing with an `@exportC` IMP merges to `main` before the pin is 0.5.3, the rule plan 004 used for 0.5.2.

## Steps

Each step ends green: `bayan test`, `scripts/demo-check.sh`, `scripts/ui-check-macos.sh`, laws and goldens.

0. Branch `feat/callback-backend` off the branch that has `ax.byn` and decision 003 merged. Build with
   `BAYAN=tmp/bayan-dev-18105cdc84/bayan`. Confirm the probe still passes with that binary (`tmp/callbacks-probe/run.sh`).
1. Headless marked text. `EventKind.marked`, its line and parse, `marked:<hex>`/`unmark` script names,
   `TextField` marked range, `FieldView` underline, `Platform.setInput` as a recorded call. No FFI. Pinned
   compiler builds it. Could merge alone.
2. Runtime classes and `drawRect:`. Add the runtime externs and callbacks.byn; `NativeHost.make` creates
   `LawhView` as content view with the state dictionary. First two measurements: layer contents against
   `drawRect:` (pick (a) or (b)), and a function value through `Platform.onFrame`. Then the frame function for
   both demos and the host-field reload after `sendEvent:`. Closes work/todo.md:80 and
   001-platform-boundary.md:73-74.
3. Event queue. `queue` in the dictionary, drained in `next`; the wake event; `failed`. The NSTextView stays;
   nothing pushes yet except a test hook (`insert:` script name pushing through the queue). Behaviour unchanged,
   ui-check logs byte-equal.
4. Zero idle. Tick timer behind `wantTicks`; `poll` waits `distantFuture` for a window that is not driven. The
   NSTextView still needs its text read: until step 5 it is read after each event and on the wake event only, and
   its text-did-change notification is not observed, so step 4 lands together with step 5 if the emoji picker
   case (`insert:`) regresses. Closes work/todo.md:90 and retires the 0.1 s wait at appkit.byn:989.
5. `LawhInputView` with the NSTextInputClient methods that need no nullable pointer. `collect`, `mirror`,
   `Native.inputChange`, the NSTextView setup (544-557) and `idle` are deleted. Demos call `setInput`. Selected by
   a `--input-callbacks` option until step 6 (the NSTextView path is the default while NULL `actualRange` can
   abort). Closes work/todo.md:18, 79.
6. After `fix/callback-nullable` is on the dev compiler: `firstRectForCharacterRange:actualRange:` and
   `attributedSubstring...` with `c_void*?`, the option removed, the NSTextView path deleted. Closes
   work/todo.md:87.
7. AX pull on `LawhInputView` (A+). Driver tests unchanged (`lawh.input` still skipped).
8. Docs, CHANGELOG, lessons; the panic check script; the pin move to 0.5.3 as the last commit, then merge.

## Tests

Native, one per callback. New ui-check cases are lines in `scripts/ui-check-macos.sh`'s `cases` array or blocks
beside its compose check (lines 110-130, US/ABC layout only, else skipped).

| Callback | Check | Passes when |
|---|---|---|
| `drawRect:` live resize | new script name `live-resize:WxH` (new): the driven window enters a live resize (`setFrame:display:animate:` inside a tracking-mode pass, as the probe's draw case), and `--log-events` prints `frame <n> <w> <h>` per presented frame | at least one frame at the new size is presented before the resize's own `resize` event is returned by `nextEvent`; the last frame equals the snapshot's. Plus one manual check, recorded in the PR: drag the edge, text reflows during the drag |
| `insertText:` | existing cases (`caret-walk`, `caret-unicode`, `text:` lines) and the compose check, run with the input callbacks | event logs and PNGs byte-equal to today's goldens |
| dead key é | compose check `press:14+option,press:14` (exists, line 112) | log has `marked c2b4 ...` then `text c3a9`; today's log has only the `text` |
| IME marked text via a posted option-e | new case `compose-marked`: `press:14+option`, snapshot taken while marked | the frame shows the underlined `´`; the log has `marked c2b4 sel 1 0`; then `left` gives `marked` empty and no text |
| `firstRectForCharacterRange:actualRange:` | driver test in `tests/driver-mac.test.byn` style, native: `objc_msgSend` with NULL `actualRange` from a test hook, and a screen rect compared with the caret rect of the frame | rect equals the caret rect in screen points; no abort (fails before step 6 by design) |
| `doCommandBySelector:` | compose check with Return while marked (script `press:14+option,press:36`) | `text c2b4` then `text 0a`, no doubled newline |
| `characterIndexForPoint:` | native hook call | `NSNotFound` |
| AX value from outside | `tools/native/ax-read.swift` (from `tmp/callbacks-probe/swift/ax-read.swift`), run by ui-check against the caret demo after `text:` and a shift-selection | `AXValue` equals the field's content and `AXSelectedTextRange` its UTF-16 selection, read from the element whose identifier is `lawh.input`. Needs the Accessibility grant; skipped with a message when `ax-read` prints `trusted false` |
| Idle CPU | ui-check block: window demo (no ticks) opened driven with `wait:8000`, `ps -o cputime=` at 2 s and 7 s (the probe's `cpu()` in run.sh) | under 1% over 5 s, and a key posted afterwards still arrives. Three runs, median: the probe saw one 1.80% outlier |
| Panic containment | a `tools/panics/` program whose input IMP is called on a view with no state dictionary | exits through `next`'s panic with its message, not `SIGABRT` inside AppKit |

Headless (`bayan test`, every OS):

- `tests/platform.test.byn`: `marked` lines read back to the same line; a bad `marked` line is no event.
- `tests/platform-native.test.byn`: the pure parts as `Native` statics, as `Native.composes` and
  `Native.inputChange` are tested today: the `insertText` replacement range to `back` bytes, `setMarkedText`'s UTF-16 selection to the event, the
  `firstRect` flip. `marked:`/`unmark` script names give event lines.
- `tests/edit-field.test.byn`: marked text replaces the selection, is replaced by the next marked text, commits
  as one undo step, is dropped by empty marked text, and a chord while marked acts after it is dropped.
- `tests/edit-view.test.byn`: the underline rect under the marked range, LTR and RTL.
- `tests/ui-caret.test.byn` (`UiTest.fake`): script `marked:c2b4,text:c3a9` gives two frames, the first with the
  underline, the second with `é` and none; `setInput` call lines carry the value, selection and marked range.
- New `tests/ui-queue.test.byn`, the queue logic as layer-1 `UiTest`s (`UiTest.fake` on `Platform.fake`, the
  caret demo's `run`, frames from `UiTest.frames(p.calls.span)`; the order of events is read from the frames,
  one per event, and from the demo's info line, `UiFrame.line`):
  - Order: script `text:61,push:marked:c2b4,push:text:c3a9,left` gives the events `text 61`, `marked c2b4`,
    `text c3a9`, `key left` in that order, one frame each: pushed lines come before the next script event and in
    push order.
  - Drained before quit: a script ending `text:61,push:text:62` gives `text 62` before `quit`, and the last frame
    shows both letters.
  - Several pushes inside one event: `text:61,push:text:62,push:text:63,push:text:64` gives three events, none
    lost or merged.
  - Pushed ticks (the timer IMP's path): `text:61,push:wait:600,push:wait:600` gives two `tick` events after the
    text, and the caret rect (`UiFrame.rects`) is absent in the frame after the first and back after the second.
  - Resize and a pushed line: `resize:640x320,push:text:61` gives `resize 640 320` then `text 61`; the frame
    after the text is at the new width.
  - Empty queue: a script with no `push:` gives the same calls as today (the existing `tests/ui-caret.test.byn`
    and `tests/ui-window.test.byn` stay byte-equal).
  - Failure first: `text:61,push:text:62,push:fail` is a `tools/panics/` program run by
    `scripts/check-panics.sh` (a panic cannot be asserted inside `bayan test`): it exits with the failure's
    message before `text 62` is handled.
  `tests/platform.test.byn` adds `EventQueue` unit cases (take on empty is null, push order kept) and
  `tests/platform-native.test.byn` that `push:` is refused by a ui script.
- `tests/laws-edit.test.byn`: L015-L017 run with marked edits in the random stream.
- Break checks, each must fail its test: read the script event before the queue (`tests/ui-queue.test.byn`
  order case); drain AppKit before the queue; drop the `back` of a replacement range;
  wait 0.1 s instead of `distantFuture` (idle check); return the unflipped first rect.

Retired by this plan: the 0.1 s wait (appkit.byn:989) and `NativeHost.idle`; the stretched-frame todo
(work/todo.md:80); `NativeHost.collect`, `mirror`, `Native.inputChange` and its test
(platform-native.test.byn:150) once step 6 lands.

## Risks

| Risk | Effect | Handling |
|---|---|---|
| App state is unreachable from the frame function | live resize redraw works for the demos only | open question 1; step 2 is the last step that depends on it, steps 3-7 do not |
| A function value may not pass through a Bayān parameter into `class_addMethod` | no `Platform.onFrame` | checked first in step 2; fallback is a Bayān request, not a C shim (decision 003 rejected the shim) |
| Layer contents and `drawRect:` on one view | double draw or blank frames | measured first in step 2, two designs ready |
| Host fields duplicated in the dictionary go stale | drawing into a freed `ctx` after a resize in a callback | one reload function called after every `sendEvent:`; a test resizes inside the callback then draws from the loop |
| NULL `actualRange` before `fix/callback-nullable` | abort with a real input method | step 5 is opt-in, NSTextView stays default until step 6 |
| Panic inside an IMP | `SIGABRT` through AppKit frames | guards and the grep check; the frame function stays exposed (dependency 5) |
| `distantFuture` wait misses text inserted with no NSEvent | emoji picker text arrives late | wake event posted from the input IMPs; `insert:` case covers it |
| `characterIndexForPoint:` gives `NSNotFound` | an input method that maps a click inside its preedit gets no index | accepted for now; a line in work/todo.md |
| Ticks stay a 0.1 s timer while the caret blinks | the caret demo still wakes 10 times a second when focused | within the constitution ("no timers unless ... caret blink runs"); following `PlatformSettings.blinkOn/blinkOff` is a later change |
| Idle measurement noise (one 1.80% probe run, 7459 observer calls, cause unknown) | flaky check | median of three; the plan installs no run-loop observer |
| Input and idle checks activate nothing (driven windows are never key) but the key-window path differs | a dead key pending in a key window is only hand-checked today | the compose-marked case runs driven; the key-window run stays a manual line in the PR |
| arm64 only: struct-by-value shapes (`NSRange`, `CGRect` returns) were probed on arm64 | x86_64 needs `objc_msgSend_stret` for rect returns (002-ffi-extern-declarations.md:12) | out of scope, as for the rest of appkit.byn |

## Coverage

| Criteria item | Where |
|---|---|
| 1 drawRect IMP, runtime NSView subclass, live resize through an app-registered frame function | Data / interfaces: Content view, Frame function; step 2 |
| 1 NSTextInputClient (insertText, setMarkedText/unmarkText, markedRange, selectedRange, firstRect with NULL actualRange, characterIndexForPoint, doCommandBySelector) feeding marked text to kit.ui.edit | Input view table; `EventKind.marked`; `TextField` marked text; steps 1, 5, 6 |
| 1 AX pull under A+ (`lawh.input` answers AXValue/AXSelectedTextRange) | AX pull (A+); step 7 |
| 1 Event model (pull API kept, internal queue, `distantFuture` wait, idle zero CPU) | Event model; steps 3, 4 |
| 1 State by associated object, no globals | State dictionary; Approach 2 |
| 1 Panic containment at every `@exportC` entry | Panic containment; dependency 5 |
| 2 Grounded in the named files and the probe, real symbols | Context table; symbols and lines cited throughout |
| 3 Bayān dependencies with state; dev compiler against 0.5.3 pin | Bayān dependencies, both tables |
| 4 Tests per callback, headless UiTest coverage for the queue logic (`tests/ui-queue.test.byn`, `EventQueue`, `push:`), retirements | Tests; Event model |
| 5 Ordered steps, risks, coverage; only this file changes | Steps, Risks, this table |

## Owner decisions (2026-12-11)

- Q1: live-resize redraw (step 2) waits for a Bayān context pointer; no string store on `Platform`. Steps 3-7 (zero
  idle, IME, AX pull) go ahead. Until then a live resize shows the last frame until the drag ends.
- Q2: "no `panic(` in callback bodies", checked by `scripts/check-panics.sh`, is accepted as an interim for internal
  builds only. Before Midad ships to users, a Bayān catch at the `@exportC` entry is a precondition (it misses
  hidden panics such as an index out of range).
- Q5: this work is **P8** in `work/tasklist.md` (P6 is the release tag, P7 the Windows layer). The file name keeps 006.
- Q3, Q4, Q6 stay open.

## Open questions for the owner

1. App state in the frame function. With no globals and no pointer deref, the frame function can reach only what
   is stored in ObjC objects on the view. The plan gives the demos a string store (`Platform.keep`/`kept`). Is
   that acceptable for this milestone, or should live-resize redraw (step 2) wait for a Bayān context pointer?
2. Panic containment. No catch exists on the dev compiler. Is "no `panic` in IMP bodies, checked by grep, with
   the frame function left exposed" enough to meet the Midad criterion, or is a Bayān catch a precondition?
3. `@link(os:)` and 0.5.3. This repo records neither. What does the backend need `@link(os:)` for (appkit.byn
   uses `@link(framework:)` today), and is 0.5.3 also the tag that carries `fix/callback-nullable`?
4. Base branch. `ax.byn` is on `chore/worker-007-app` and decision 003 on `docs/session-2026-12-11`; neither is in
   `feat/007-ui-driver`. Which branch does the implementation start from?
5. "P6" is taken in `work/tasklist.md` (first release tag). Which label does this work get there?
6. `characterIndexForPoint:` returning `NSNotFound`: acceptable until a callback can run a hit test?
