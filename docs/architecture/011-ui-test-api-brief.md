# 011 — Brief: a UI testing API people enjoy writing

Status: open question, written 2026-12-17 to hand to a designer (Neon). Nothing here is decided. The answer comes
back as a proposal; the owner picks, then it becomes a spec.

## The ask

Design the API Lawh's UI tests are written in. Today there are two unrelated ones, a comma-separated script string
and a JSON-line driver client, plus shell scripts on top. Both work and are well tested; neither is pleasant. The
owner wants one API that is **elegant, obvious on first read, and fun to write**: a test should read like what a
person did to the window and what they saw. The owner is not attached to a fluent style: if fluent is the better
API, use it; if not, don't. Argue for the shape you pick and against the two strongest alternatives.

Deliver, in one markdown document:

1. The API: every type and method with its Bayān signature, grouped (start, find, act, wait, expect, inspect,
   fail). Keep it small; say what you left out and why.
2. The six tests under "Rewrite these" below, rewritten in it, next to the originals.
3. How one test runs on each backend (headless fake, real macOS window, out of process through the driver) without
   being written three times, and what a backend can refuse (say how a test states that it needs a real window).
4. The failure message for: element not found, two matches, an expectation that never came true, a frame that
   does not match its golden. Show the exact text. A failure must name the step, what was looked for, and what was
   there instead (the nearest elements of the tree).
5. What it needs from Bayān 0.5.5 that is not there (check `~/Developer/ikhbat.org/bayan/docs/bayan-spec.md`; see
   "Language limits" below). Prefer a design that needs nothing new. If one small language feature would make it
   much better, show both versions and name the feature.
6. A migration: what the existing 100+ `UiTest.fake` tests and 11 driver programs become, in what order, and what
   stays (the string script may well survive as the wire and golden format underneath).
7. A short "why this and not that" section: fluent chain vs. one call per line on a session object vs.
   given/when/then vs. table-driven steps vs. keeping the string script with a nicer vocabulary.

## Who writes these tests

- Lawh's own tests (controls, text editing, BiDi, localization, layout, the gallery).
- Apps built on Lawh: Midad (a text editor) is the first. App authors should be able to test their window without
  learning Lawh's internals, and the same API should work for their fuzz tests (seeded, hundreds of events,
  shrunk on failure).
- Agents. Most tests here are written by AI agents; an API that is hard to misuse and gives precise failures
  matters as much as one that is pretty.

## What the API must cover

Input: key chords on every OS convention (`cmd-left`, `ctrl-alt-shift-cmd-down`), typed text in any script
(Arabic, Devanagari, emoji ZWJ sequences, flags, BiDi controls, combining marks), raw key presses that compose
(dead keys, ⌥ letters: `press:<code>+option`), marked text from input methods (`marked:<hex>`, `unmark`), text
inserted with no key (emoji picker), clicks with a count, button and modifiers, drags, pixel and line scrolls with
modifiers, plain pointer moves, resize, waits (ticks, deterministic in tests), focus in/out, close, alert replies
(`alert:<n>`), open/save panel replies (`file:<hex>`, `file:cancel`), clipboard put by another app, locale switch.

Finding: by role and name (as VoiceOver names it), by test id, by visible text, inside another element, the nth.
Also by point, for canvas-like views with no tree.

Expecting: value, text, name, visible, enabled, focused, checked, range, expanded, selected, count, text selection
(start..end), caret position, frame/position (e.g. right-aligned at 888 in RTL), the pointer shape, the calls the
app made (window title, edited dot, alerts shown), the frame matching a golden PNG (whole window or one element).
Waiting must be automatic (an action waits until its target is stable and enabled; an expectation retries until a
timeout) but deterministic in headless runs.

Determinism: headless runs are byte-for-byte reproducible; native runs are checked against the headless snapshot
(event log equal, frame within pixel parity). Whatever the API is, a test's input must still be recordable as a
replayable line list, because ui-check compares a driven window with a snapshot of the same input.

## The current API, in full

### A. The script string (layers 1–3)

`docs/architecture/004-ui-testing.md` "Three layers, one script" has the whole vocabulary. Comma-separated words:

```
right, shift-cmd-z, ctrl-a                key chords
text:d8a7                                 typed text, UTF-8 in hex
click:100x60  click:100x60*2              click, double click (x, y in points)
right-click:XxY  middle-click:XxY  shift-click:XxY  cmd-click:XxY ...
drag:60x80-300x90[*N]                     down, move halfway, move, up
scroll:DXxDY@XxY                          pixel scroll at a point
resize:640x320   wait:16   focus:in   focus:out   close
press:14+option                           raw key press (native only)
insert:<hex>                              text with no key (native only)
marked:<hex>   unmark                     input-method composition
alert:1   file:<hex>   file:cancel        replies to alerts and panels
```

Used three ways: `UiTest.fake(script, at: w, by: h)` in a test; `--ui-script <script>` to drive a real window;
`--keys <script> --snapshot out.png` for the headless snapshot of the same script.

### B. Headless tests (`kit.ui.testkit`)

```
Platform UiTest.fake(string script, at f64 width, by f64 height)
List<UiFrame> UiTest.frames(ReadOnlySpan<string> calls)        // parse p.calls back into frames
List<string> UiTest.budgetReports / traceFrames / hangReports / pointers(ReadOnlySpan<string> calls)
UiFrame.rects(u32 color) -> List<PlatformRect>                  // find the caret by its colour
UiFrame.shows(string part) -> bool                              // some glyph run contains it
UiFrame.line(string prefix) -> string?                          // the run starting with it
UiFrame.raster(width, by:, for: scale) -> PixelBuffer           // for goldens
p.published -> List<PlatformAxNode>                             // the accessibility tree, last frame
PlatformAxNode { key, parent, role ("AXButton"), subrole, name, value, testId, frame, enabled, focused, ... }
```

### C. The driver (`kit.driver`, spec 007): Playwright-shaped, over JSON lines

```
Client<T>.over(InProcess<MacHost>.over(MacHost.make(), as: "macos"))     // or Subprocess
client.hello() / launch(program, at: args) / tree() / resolve(Locator) / wait(ms) / snap(path) / close()
client.act(string action, at: Locator, as: ActOptions)    // click dblclick hover drag type press fill
                                                          // selectText scroll axPress setValue
client.expect(Locator, as: Matcher, by: timeout)
client.resize(w, at: h) / locale(tags, at: region)
Locator { role?, name?, text?, testId?, inside?, nth? }
ActOptions { text, key, chord, modifiers, dx, dy, at, button, clicks, ... }   // ActOptions.make(), then set fields
Matcher { kind: MatcherType, expected: Expected, mode: equals|contains|matches }
Expect.toHaveValue / toHaveText / toBeEnabled / toBeFocused / toHaveSelection / toBeChecked / toHaveRange /
       toBeExpanded / toBeSelected / toHaveCount / toMatchFrame
Response { ok, ... }, errors: ambiguous notFound notActionable timeout untrusted appExited
```

### D. Shell scripts on top (layer 3)

`scripts/ui-check-macos.sh` holds cases as `name|demo|size|script` lines; `scripts/driver-*-macos.sh` build a
demo and a driver program and grep `--log-events` output; `scripts/look-check-macos.sh` checks from outside with
an AX probe.

## Why it is shaped this way (the honest history)

- **The script is a string** because it had to be the same input in three places: a test, a command-line flag for
  a real window, and the snapshot run it is compared with. A string crosses a process boundary, pastes into a shell
  script, and is its own golden. It is also the inverse of the event log (`--log-events`), so a failing run can be
  replayed. Text is hex so commas, spaces and any Unicode survive the comma list and the shell.
- **Coordinates, not names**, because layer 1 came first (spec 004–006), before controls had an accessibility tree.
  The tree arrived with spec 011; the script never learned to use it.
- **The driver is Playwright-shaped** because spec 007 copied Playwright's proven model (locators, actionability,
  auto-waiting expectations) for out-of-process driving, and it is a wire protocol first: every call is one JSON
  request line, and the in-process and subprocess transports must send byte-identical lines (tested). The Bayān
  surface is a thin mirror of the wire, hence `act("click", ...)` with a string and option structs.
- **No fluent builder or callbacks** because Bayān 0.5 has no stored closures, no function-typed fields or returns,
  and no `this` capture; a lambda can only be an argument, borrowed for the call.
- **Each test file grows helpers** (`glById`, `glCount`, `glClick`, `glWaits`) because nothing shared existed; the
  API grew one task at a time and nobody designed the experience of writing a test.

## What is wrong with it (the owner's and our own complaints)

- Two APIs for one job; a headless test and a native one share nothing but the script words.
- `text:d8a7` and `click:100x60` say nothing to a reader. Coordinates break when layout moves.
- Assertions are loops over `p.published` or `p.calls` with string compares; a failure says `assert failed` and no
  more.
- The driver reads like a protocol dump: `client.act("press", at: wrap, as: move space) catch break`,
  `Matcher { kind: .ticked, expected: .flag(true) }`, a `Report` struct per program.
- Waits are counted by hand (`glWaits(8)` builds `wait:16,wait:16,...`).
- Native checks live in bash with `grep -c '^event control change '`.

## Rewrite these

1. `tests/ui-gallery.test.byn`, test T2 (tab, ⌘2 to Arabic, wait, heading text and right edge at 888, focus kept):

```
test "ui-gallery T2: cmd-2 shows the Arabic texts right to left and keeps the focus" {
    let before = glRun("tab")
    var i64 focus = -1
    for n in before.published {
        focus = n.key if n.focused
    }
    assert focus == 4294967300
    var p = glRun($"tab,cmd-2,{glWaits(8)}")
    let heading = glById(ref p, for: "heading")
    assert heading.name == "كل عناصر التحكم"
    assert heading.frame.x + heading.frame.w == 888.0
    assert glById(ref p, for: "button-press").name == "اضغطني"
    var i64 focused = -1
    for n in p.published {
        focused = n.key if n.focused
    }
    assert focused == focus
}
```

2. `driver/checkbox-drive/main.byn` (launch the checkbox demo, Wrap starts unticked, click ticks it, Space unticks
   it), today ~80 lines with `catch break` after every call.
3. The `caret-mouse` ui-check case: `click:150x80,text:41,drag:60x80-300x90,shift-click:520x70,click:100x10,
   shift-click:700x60` on the BiDi caret demo, checked against `testdata/native/caret-mouse.png`.
4. `tests/platform-window-calls.test.byn`, the alert test: the app asks "Save changes to notes.txt?" with Save /
   Don't Save / Cancel, the user picks Don't Save, the app gets `alertReply` 1. Write it as Midad would test its
   unsaved-changes flow: type, ⌘W, see the alert, answer it, see the window close without saving.
5. An input-method composition: type `k`, the IME marks `か`, then commits `漢`, in a text field; one undo step
   removes it (`tests/edit-field.test.byn` has the headless version).
6. Midad's window fuzz test (`../midad/tests/window-fuzz.test.byn`): 200 seeds × 300 random events, invariants
   after each, shrink on failure. Show how a generated event list feeds the API.

## Language limits (Bayān 0.5.5; verify in the spec)

Measured on v0.5.5, 2026-12-17:

- **No `ref` return types.** `ref Session press(ref this, …) { …; return ref this }` is BYN1004. So a chain
  `ui.press(.tab).type("x")` on a mutable session that owns a window does not compile. What does compile: a chain
  of **values** (`S press(string k) => S { … }` returns a new value; fine for an immutable step list or matcher
  description, not for a live session), and one `ref this` call per line on a `var`.
- **Lambdas only as arguments**, captured by copy: `within(ref s, by: (ref x) => { x.n += k })` works (a lambda
  may take a `ref` parameter). A capturing lambda stored in a field is BYN3223; no `dyn (A -> B)`, no `move` lambdas,
  no `this` capture, no lambda-taking `where`/`first`/`sort(by:)` on `List`. Spec §3.16.
- Lawh asked Bayān on 2026-12-17 for `dyn (A -> B)` closures (designed, prerequisite done), `ref` returns, and the
  lambda-taking collection methods (board, and `~/Developer/ikhbat.org/handoff/lawh-bayan-2026-12-17/`). None is
  promised or dated. **Design for 0.5.5 first.** Then show, separately, what changes if `ref` returns land and what
  changes if closures land, so the owner can see what each is worth.
- Call sites use particles: `find(role: .button, named: "Save")`, `click(at: x, by: y)`. Use them; they read well.
- Errors are `fails E` with `try`/`catch`; tests use `assert`. A failing expectation should probably end the test
  with a good message rather than return an error every caller must catch.
- Effects are declared (`uses alloc, console, suspend`); a test API that suspends is fine in a test block.
- Generics exist; unions with payloads; enums with `.member` shorthand; string interpolation `$"..."`.

## Files to read

- `docs/architecture/004-ui-testing.md` (layers and the script), `docs/architecture/007-ui-driver.md`,
  `docs/specs/007-ui-driver/007-spec.md` (driver semantics: actionability, auto-wait, errors).
- `src/kit/ui/testkit/ui.byn` (`UiTest`, `UiFrame`), `src/kit/platform/options.byn` (script words),
  `src/kit/platform/platform.byn` (`Platform.fake`, events, calls), `src/kit/platform/ax.byn` (the tree).
- `src/kit/driver/{client,protocol,locator,actions,expect}.byn`.
- Tests: `tests/ui-gallery.test.byn`, `tests/driver-*.test.byn`, `tests/edit-field.test.byn`,
  `tests/platform-window-calls.test.byn`; `driver/checkbox-drive/main.byn`; `scripts/ui-check-macos.sh`.
- `docs/architecture/010-using-lawh.md` (how an outside app uses Lawh).

## Taste

Short names; particles over option structs; one obvious way. Real words over encodings (`type("سلام")`, not
`text:d8b3...`). Find by what a user sees, fall back to test ids, never coordinates unless the test is about
coordinates. A test reads top to bottom as a story. Failures that an agent can act on without rerunning. No magic
that hides what input was sent: the input list must be printable.
