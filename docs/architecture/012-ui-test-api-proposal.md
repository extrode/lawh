# 011 — Proposal: `kit.ui.test`, One UI Testing API for Lawh

Scope note: Only `docs/architecture/011-ui-test-api-brief.md` was provided in context, so Bayān 0.5.5 syntax and limits follow the brief directly, and "before" snippets for tests 2–6 are condensed from the brief's summaries rather than quoted verbatim from disk.

## Core Shape

One live session object (`var ui = Ui.start(...)`) driven one action per line via `ref this` methods, paired with three small, pure-value types:

* **`Target`** (constructed through `By`): a lazy, composable description of an element or point — never a stale node handle.
* **`Expect` / `WindowExpect**`: tagged unions for auto-waiting assertions, using Bayān's `.member` shorthand.
* **`Step`**: a tagged union of every input event. Every action method records a `Step` onto an internal `Tape` and executes it through the active backend, so any test can print its exact replay script (`ui.script()`) and fuzzers can feed generated `List<Step>` sequences directly.

This requires **zero new features** from Bayān 0.5.5.

---

## 1. The API (`kit.ui.test`)

### 1.1 Start

```bayan
enum Capability {
    any,            // runs on headless, native in-process, and subprocess driver
    nativeWindow,   // needs a real OS window (AppKit / compositor)
    rawKeyCompose,  // needs OS dead-key / Option-key composition
    ime,            // needs input-method marked-text pipeline
    frameInspect,   // needs in-process UiFrame glyph/rect access
    inProcess,      // mounted from an in-memory app instance (no subprocess)
}

enum FailMode {
    abort,          // default: fail the test immediately with full diagnostic
    record,         // latch first UiFailure; later ops become no-ops (for fuzzers)
}

struct AppTarget {
    string name,
    List<string> args,
}

AppTarget AppTarget.demo(string name)
AppTarget AppTarget.bin(string path, args ReadOnlySpan<string> args)

// Launch a named app on whichever backend the test runner selects
// (LAWH_UI_BACKEND=headless|native|driver; defaults to headless).
Ui Ui.start(AppTarget app, at f64 width, by f64 height) uses alloc, suspend
Ui Ui.start(AppTarget app, at f64 width, by f64 height, needs Capability cap) uses alloc, suspend

// Mount an in-memory app with custom state (runs on headless or native in-process).
Ui Ui.mount<A>(move A app, at f64 width, by f64 height) uses alloc, suspend
Ui Ui.mount<A>(move A app, at f64 width, by f64 height, needs Capability cap) uses alloc, suspend

void Ui.onFail(ref this, FailMode mode)
void Ui.dispose(ref this) // clean harness teardown; normally `defer ui.dispose()`

```

### 1.2 Find (`Target` and `By`)

`Target` is an immutable value struct, so refinement methods return a new `Target` value and chain cleanly in Bayān 0.5.5.

```bayan
enum Role {
    button, checkbox, radio, textField, textArea, label, heading,
    list, row, cell, menu, menuItem, tab, tabGroup, slider, scrollArea,
    group, dialog, toolbar, window, any,
}

struct Target { /* role?, name?, text?, testId?, axKey?, point?, inside?, nth? */ }

// Common constructors (voice-over role + visible name first; id and point as fallbacks)
Target By.role(Role role, named string name)
Target By.role(Role role)
Target By.button(string name)
Target By.checkbox(string name)
Target By.textField(string name)
Target By.label(string name)
Target By.menuItem(string name)
Target By.text(string visibleText)
Target By.id(string testId)
Target By.point(f64 x, by f64 y)       // canvas-like views with no AX tree
Target By.focused()                    // whichever element currently holds focus
Target By.axKey(i64 key)               // exact node key captured earlier via inspect

// Pure-value refinements (legal chaining in 0.5.5)
Target Target.inside(this, Target container)
Target Target.nth(this, i32 index)
Target Target.named(this, string name)

```

### 1.3 Act

Every action on a `Target` auto-waits until the target resolves to a single visible, stable, enabled element (points execute immediately). Every action appends a `Step` to the session's `Tape`.

```bayan
enum Key {
    tab, enter, escape, space, backspace, delete,
    left, right, up, down, home, end, pageUp, pageDown,
    a, b, c, d, e, f, g, h, i, j, k, l, m,
    n, o, p, q, r, s, t, u, v, w, x, y, z,
    char(string),   // e.g. .char("2"), .char("/")
    fn(i32),        // .fn(1) .. .fn(12)
}

struct Mods { u8 bits }
Mods Mods.none
Mods Mods.shift
Mods Mods.ctrl
Mods Mods.alt       // Option on macOS
Mods Mods.cmd       // Command on macOS / Meta
Mods Mods.and(this, Mods other)        // e.g. Mods.cmd.and(.shift)

enum MouseButton { left, right, middle }
enum ScrollUnit  { pixels, lines }

// Keyboard & text
void Ui.press(ref this, Key key) uses suspend
void Ui.press(ref this, Key key, with Mods mods) uses suspend
void Ui.pressRaw(ref this, u16 keyCode, with Mods mods) uses suspend  // dead keys / Option compose
void Ui.type(ref this, string text) uses suspend                      // any UTF-8 script, ZWJ, BiDi
void Ui.type(ref this, string text, into Target target) uses suspend  // click/focus target, then type
void Ui.fill(ref this, Target target, with string text) uses suspend  // focus, select-all, replace
void Ui.insertText(ref this, string text) uses suspend                // text with no key (emoji picker)

// Input method (IME)
void Ui.imeMark(ref this, string text) uses suspend
void Ui.imeCommit(ref this, string text) uses suspend                 // unmark + commit
void Ui.imeUnmark(ref this) uses suspend

// Pointer
void Ui.click(ref this, Target target) uses suspend
void Ui.click(ref this, Target target, with Mods mods) uses suspend
void Ui.click(ref this, Target target, button MouseButton btn, times i32 count, with Mods mods) uses suspend
void Ui.doubleClick(ref this, Target target) uses suspend
void Ui.rightClick(ref this, Target target) uses suspend
void Ui.hover(ref this, Target target) uses suspend
void Ui.drag(ref this, from Target start, to Target end) uses suspend
void Ui.drag(ref this, from Target start, to Target end, steps i32 n, with Mods mods) uses suspend
void Ui.scroll(ref this, Target target, dx f64 x, dy f64 y) uses suspend
void Ui.scroll(ref this, Target target, dx f64 x, dy f64 y, unit ScrollUnit u, with Mods mods) uses suspend

// Window, system, dialogs, clipboard, locale
void Ui.resize(ref this, at f64 width, by f64 height) uses suspend
void Ui.focusWindow(ref this, bool active) uses suspend               // focus:in / focus:out
void Ui.requestClose(ref this) uses suspend                           // user close (triggers unsaved prompt)
void Ui.replyAlert(ref this, i32 buttonIndex) uses suspend            // alert:<n>
void Ui.replyAlert(ref this, named string buttonLabel) uses suspend
void Ui.replyFile(ref this, string path) uses suspend                 // file:<hex>
void Ui.cancelFile(ref this) uses suspend                             // file:cancel
void Ui.setClipboard(ref this, string text) uses suspend
void Ui.setLocale(ref this, string langTag, region string region) uses suspend

// Semantic accessibility escape hatches (spec 007)
void Ui.axPress(ref this, Target target) uses suspend
void Ui.setValue(ref this, Target target, to string value) uses suspend

// First-class Step execution (fuzzing & replay)
union Step {
    press(Key, Mods),
    pressRaw(u16, Mods),
    typeText(string),
    insertText(string),
    imeMark(string),
    imeCommit(string),
    imeUnmark,
    click(Target, MouseButton, i32, Mods),
    hover(Target),
    drag(Target, Target, i32, Mods),
    scroll(Target, f64, f64, ScrollUnit, Mods),
    resize(f64, f64),
    waitMs(i32),
    focusWindow(bool),
    requestClose,
    replyAlert(i32),
    replyFile(string),
    cancelFile,
    setClipboard(string),
    setLocale(string, string),
}

void Ui.run(ref this, Step step) uses suspend
void Ui.runAll(ref this, ReadOnlySpan<Step> steps) uses suspend
void Ui.tryRun(ref this, Step step) fails UiFailure uses suspend
string Step.toScript(ReadOnlySpan<Step> steps) uses alloc

```

### 1.4 Wait

Auto-waiting handles actions and expectations. Explicit waits exist only for deterministic animation ticks, debounce timers, or custom conditions.

```bayan
// Headless: advances deterministic 16ms frame ticks up to `ms`.
// Native/Driver: waits real clock `ms`.
void Ui.wait(ref this, ms i32 ms) uses suspend

// Uses Bayān 0.5.5 borrowed argument lambda (works today, no stored closure needed).
void Ui.waitUntil(ref this, string label, within i32 timeoutMs, by (ref Ui) -> bool ready) uses suspend

```

### 1.5 Expect

Both `expect` and `expectWindow` poll until the condition holds or `timeoutMs` expires (default: 2000ms on real windows, 16 deterministic ticks / settled frames on headless).

```bayan
union FrameCheck {
    exact(f64 x, f64 y, f64 w, f64 h),
    leftEdge(f64 x),
    rightEdge(f64 x),       // x + w
    topEdge(f64 y),
    bottomEdge(f64 y),      // y + h
    size(f64 w, f64 h),
    within(f64 tol, FrameCheck inner), // or tolerance parameter on Expect.frame
}

union Expect {
    named(string),
    nameContains(string),
    text(string),
    textContains(string),
    textMatches(string),
    value(string),
    valueContains(string),
    visible(bool),
    enabled(bool),
    focused(bool),
    checked(bool),
    expanded(bool),
    selected(bool),
    count(i64),
    range(f64 val, f64 min, f64 max),
    selection(i64 start, i64 end),
    caretAt(f64 x, f64 y, f64 tolerance),
    frame(FrameCheck, f64 tolerance),
    golden(string path),                    // single-element PNG golden
}

enum PointerShape { arrow, ibeam, hand, crosshair, resizeH, resizeV }

union WindowExpect {
    title(string),
    edited(bool),
    pointer(PointerShape),
    alert(string containing),
    filePanelOpen(bool),
    closed,
    golden(string path),                    // whole-window PNG golden
}

void Ui.expect(ref this, Target target, to Expect check) uses suspend
void Ui.expect(ref this, Target target, to Expect check, within i32 timeoutMs) uses suspend
void Ui.expectWindow(ref this, to WindowExpect check) uses suspend
void Ui.expectWindow(ref this, to WindowExpect check, within i32 timeoutMs) uses suspend

// Fallible variants for custom loops / fuzzers
void Ui.tryExpect(ref this, Target target, to Expect check, within i32 timeoutMs) fails UiFailure uses suspend

```

*Note on `FrameCheck.within*`: to avoid recursive union boxing in Bayān 0.5.5, tolerance is carried on `Expect.frame(FrameCheck, f64 tolerance)` directly (`FrameCheck` stays flat and unboxed), with a helper `Expect.rightEdge(f64 x) => Expect.frame(.rightEdge(x), 0.5)` for clean call sites.

### 1.6 Inspect

Read-only snapshots for tests that need to capture values before an action, verify custom app invariants, or inspect rendered frames.

```bayan
AxNode Ui.node(ref this, Target target) uses suspend    // resolves single node or fails richly
List<AxNode> Ui.nodes(ref this, Target target) uses alloc
List<AxNode> Ui.tree(ref this) uses alloc
UiFrame Ui.frame(ref this)                              // requires .frameInspect (headless/in-process)
WindowCalls Ui.calls(ref this)                          // title, edited, alerts, pointers, budget/hang reports
string Ui.clipboard(ref this) uses alloc
ReadOnlySpan<Step> Ui.steps(this)                       // recorded input tape
string Ui.script(this) uses alloc                       // canonical comma-separated replay string

```

### 1.7 Fail

```bayan
enum FailureKind {
    notFound,
    ambiguous,
    notActionable,
    timeout,
    goldenMismatch,
    backendUnsupported,
    appExited,
    assertion,
}

struct UiFailure {
    FailureKind kind,
    i32 stepIndex,
    string stepText,
    string expected,
    string actual,
    string hint,
    string replayScript,
    List<AxNode> nearest,
}

UiFailure? Ui.failure(this)
void Ui.fail(ref this, string reason) // aborts with full step history, AX summary, and replay script

```

### What Was Left Out (and Why)

* **Option structs (`ActOptions`, `ClickOptions`, `Matcher`)**: replaced with particles and tagged unions so call sites read like prose and agents cannot forget to initialize a struct field.


* **Raw string action dispatch (`act("click", ...)`, `"shift-cmd-z"`)**: stringly typed verbs hide typos until runtime; `Key`, `Mods`, and typed methods catch mistakes at compile time while `Step.toScript(...)` still emits the exact wire strings underneath.


* **XPath / CSS / regex locator engines**: VoiceOver role + name, `testId`, visible text, `.inside(...)`, and `.nth(...)` cover every real widget tree without coupling tests to layout structure.


* **Implicit `sleep` or retry-count knobs per call**: auto-waiting uses one deterministic policy (16ms ticks in headless, wall clock with sensible default timeout in native); only `within:` overrides timeout when a genuinely slow operation needs it.
* **Custom screenshot diff algorithms in test code**: golden comparison belongs inside the runner with pixel-parity thresholds configured per backend, not ad-hoc `PixelBuffer` loops in individual tests.

---

## 2. Rewriting the Six Tests

### Test 1 — `tests/ui-gallery.test.byn`, T2

Original:

```bayan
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

**Proposed API:**

```bayan
test "ui-gallery T2: cmd-2 shows the Arabic texts right to left and keeps the focus" {
    var ui = Ui.start(AppTarget.demo("ui-gallery"), at: 900.0, by: 600.0)
    defer ui.dispose()

    ui.press(.tab)
    let focused = ui.node(By.focused())
    assert focused.key == 4294967300

    ui.press(.char("2"), with: .cmd)
    let heading = By.id("heading")
    ui.expect(heading, to: .named("كل عناصر التحكم"))
    ui.expect(heading, to: Expect.rightEdge(888.0))
    ui.expect(By.id("button-press"), to: .named("اضغطني"))
    ui.expect(By.axKey(focused.key), to: .focused(true))
}

```

One session instead of running the app twice; `glWaits(8)` disappears because `expect` auto-waits deterministically; every assertion produces a full tree diagnostic on failure.

---

### Test 2 — `driver/checkbox-drive/main.byn`

Original pattern (~80 lines in driver protocol style, condensed from brief):

```bayan
var client = Client<InProcess<MacHost>>.over(InProcess<MacHost>.over(MacHost.make(), as: "macos"))
try client.hello() catch break
try client.launch("checkbox-demo", at: args) catch break
let wrap = Locator { role: .checkbox, name: "Wrap" }
try client.expect(wrap, as: Matcher { kind: .ticked, expected: .flag(false) }, by: 2000) catch break
var clickOpts = ActOptions.make()
try client.act("click", at: wrap, as: move clickOpts) catch break
try client.expect(wrap, as: Matcher { kind: .ticked, expected: .flag(true) }, by: 2000) catch break
var space = ActOptions.make(); space.key = "space"
try client.act("press", at: wrap, as: move space) catch break
try client.expect(wrap, as: Matcher { kind: .ticked, expected: .flag(false) }, by: 2000) catch break
// + Report struct, manual error reporting, shell wrapper script

```

**Proposed API:**

```bayan
test "checkbox: click ticks Wrap and Space unticks it" {
    var ui = Ui.start(AppTarget.demo("checkbox"), at: 400.0, by: 240.0)
    defer ui.dispose()

    let wrap = By.checkbox("Wrap")
    ui.expect(wrap, to: .checked(false))
    ui.click(wrap)
    ui.expect(wrap, to: .checked(true))
    ui.press(.space)
    ui.expect(wrap, to: .checked(false))
}

```

Runs unchanged on headless, real macOS window, and out-of-process driver.

---

### Test 3 — `caret-mouse` (`ui-check`)

Original (`scripts/ui-check-macos.sh` line, from brief):

```
caret-mouse|caret-bidi|760x420|click:150x80,text:41,drag:60x80-300x90,shift-click:520x70,click:100x10,shift-click:700x60

```

**Proposed API:**

```bayan
test "caret-mouse: BiDi click, type, drag, and shift-click match golden" {
    var ui = Ui.start(AppTarget.demo("caret-bidi"), at: 760.0, by: 420.0)
    defer ui.dispose()

    ui.click(By.point(150.0, by: 80.0))
    ui.type("A")
    ui.drag(from: By.point(60.0, by: 80.0), to: By.point(300.0, by: 90.0))
    ui.click(By.point(520.0, by: 70.0), with: .shift)
    ui.click(By.point(100.0, by: 10.0))
    ui.click(By.point(700.0, by: 60.0), with: .shift)

    ui.expectWindow(to: .golden("testdata/native/caret-mouse.png"))
}

```

Because `caret-mouse` tests geometry on a canvas-like text view, `By.point` is explicit, `"A"` replaces `text:41`, and `ui.script()` still emits the exact `click:150x80,text:41,drag:60x80-300x90,...` string for cross-backend `ui-check` parity.

---

### Test 4 — Midad Unsaved-Changes Alert (replaces `platform-window-calls` alert test)

Original approach (summarized from brief):
Drive `Platform.fake("...,close,alert:1")`, then scan `p.calls` strings for the alert title/buttons and assert `alertReply` equals `1`.

**Proposed API:**

```bayan
test "midad: closing a dirty document asks to save and Don't Save discards edits" {
    var files = MemoryFiles.with("notes.txt", text: "original")
    var ui = Ui.mount(MidadApp.open("notes.txt", in: ref files), at: 900.0, by: 600.0)
    defer ui.dispose()

    ui.click(By.textField("Editor"))
    ui.type(" — unsaved edit")
    ui.expectWindow(to: .edited(true))

    ui.press(.w, with: .cmd)
    ui.expectWindow(to: .alert(containing: "Save changes to notes.txt?"))

    ui.replyAlert(named: "Don't Save") // records alert:1 on the tape
    ui.expectWindow(to: .closed)
    assert files.read("notes.txt") == "original"
}

```

For lower-level Lawh platform tests that specifically verify the wire index, `ui.replyAlert(1)` and `assert ui.calls().lastAlertReply == 1` are equally direct.

---

### Test 5 — Input-Method Composition (`tests/edit-field.test.byn`)

Original approach (summarized from brief):
Hex-encoded `marked:e3818b,unmark,insert:e6bca2,cmd-z` inside a `UiTest.fake` script, followed by manual `UiFrame` / `published` inspection.

**Proposed API:**

```bayan
test "edit-field: IME mark, commit, and single-step undo" {
    var ui = Ui.start(AppTarget.demo("edit-field"), at: 480.0, by: 200.0, needs: .ime)
    defer ui.dispose()

    let field = By.textField("Input")
    ui.click(field)
    ui.type("k")
    ui.imeMark("か")
    ui.expect(field, to: .value("か"))

    ui.imeCommit("漢")
    ui.expect(field, to: .value("漢"))

    ui.press(.z, with: .cmd)
    ui.expect(field, to: .value(""))
}

```

---

### Test 6 — Midad Window Fuzz Test (`../midad/tests/window-fuzz.test.byn`)

Original approach (summarized from brief):
Generate random script strings or raw platform events across 200 seeds × 300 events, manually check invariants, and shrink custom event arrays without sharing the regular UI test API.

**Proposed API:**

```bayan
string? checkMidadInvariants(ref Ui ui, ref MidadAppState model) {
    let editor = ui.node(By.id("editor"))
    if editor.frame.w <= 0.0 || editor.frame.h <= 0.0 {
        return "editor frame collapsed"
    }
    if editor.selectionStart > editor.selectionEnd || editor.selectionEnd > editor.value.byteLen {
        return $"selection out of bounds: {editor.selectionStart}..{editor.selectionEnd}"
    }
    return null
}

string? runMidadTape(ReadOnlySpan<Step> tape) uses alloc, suspend {
    var model = MidadAppState.empty()
    var ui = Ui.mount(MidadApp.from(ref model), at: 900.0, by: 600.0)
    defer ui.dispose()
    ui.onFail(.record)

    for step in tape {
        ui.run(step)
        if let err = ui.failure() {
            return err.actual
        }
        if let broken = checkMidadInvariants(ref ui, ref model) {
            return broken
        }
    }
    return null
}

List<Step> shrinkTape(List<Step> failing) uses alloc, suspend {
    var best = failing
    var chunk = best.length / 2
    while chunk >= 1 {
        var i = 0
        while i + chunk <= best.length {
            let candidate = best.withoutRange(i, count: chunk)
            if runMidadTape(candidate.asSpan()) is not null {
                best = candidate
            } else {
                i += chunk
            }
        }
        chunk /= 2
    }
    return best
}

test "midad fuzz: 200 seeds x 300 events hold invariants" {
    for u64 seed in 0..200 {
        var rng = Rng.seeded(seed)
        let tape = genMidadSteps(ref rng, count: 300) // produces List<Step>
        if let err = runMidadTape(tape.asSpan()) {
            let minimal = shrinkTape(tape)
            let script = Step.toScript(minimal.asSpan())
            assert false, $"seed {seed} failed ({err}) after shrinking to {minimal.length} steps:\n--ui-script \"{script}\""
        }
    }
}

```

The exact same `Step` union and `Ui` session drive hand-written tests, fuzzers, shrinkers, and `--ui-script` reproducers.

---

## 3. Running One Test Across Three Backends

`Ui` delegates to an internal backend selected once at `Ui.start` from the runner configuration (`LAWH_UI_BACKEND=headless|native|driver`, defaulting to `headless`):

1. **Headless fake (`Platform.fake`)**: looks up `AppTarget.name` in a static compile-time app table (a plain `match` function — no stored closures needed), runs the app in-process on `Platform.fake`, ticks frames deterministically in 16ms increments, and renders goldens via `UiFrame.raster`.


2. **Real macOS window (`InProcess<MacHost>`)**: launches the same app in-process backed by a real AppKit window and real macOS AX tree via `kit.driver`'s in-process transport, speaking the exact spec 007 JSON-line messages.


3. **Out-of-process driver (`Subprocess`)**: spawns `AppTarget.bin` (or the compiled demo binary for `AppTarget.demo`) and drives it over stdin/stdout with byte-identical JSON lines.



### Cross-Backend Determinism (`ui-check`)

When the harness runs in parity mode (`--check-parity`), the test executes first on `headless` to capture its resolved `Tape` (recording the concrete script string plus resolved element click points) and headless golden raster, then replays that exact `Tape` on `native` and checks event-log equality and pixel parity.

### Capability Matrix & Backend Refusals

| Capability / Operation | Headless Fake | Native In-Process | Subprocess Driver |
| --- | --- | --- | --- |
| Semantic `By` + `Act` + `Expect` | Supported | Supported | Supported |
| `imeMark` / `imeCommit` / `imeUnmark` | Supported | Supported | Supported |
| Whole-window & element `.golden(...)` | Supported (`UiFrame.raster`) | Supported (`snap`) | Supported (`snap`) |
| `needs: .nativeWindow` | **Skip** | Supported | Supported |
| `pressRaw` (`press:<code>+option`) | **Refuse** (needs `.rawKeyCompose`) | Supported | Supported |
| `insertText` (no-key OS picker) | **Refuse** (needs `.nativeWindow`) | Supported | Supported |
| `Ui.mount<A>(app)` (custom in-memory state) | Supported | Supported | **Skip** (needs `.inProcess`) |
| `ui.frame()` (`UiFrame` glyph/rect inspection) | Supported | **Refuse** (needs `.frameInspect`) | **Refuse** (needs `.frameInspect`) |

How refusal behaves:

* **Declared up front (`needs: .nativeWindow`)**: the test runner marks the test **`SKIP`** with the reason (`requires nativeWindow; backend is headless`) — never a false pass and never a red CI build on headless-only machines.
* **Undeclared call on an incapable backend**: fails immediately with `FailureKind.backendUnsupported`, naming the offending call and the `needs:` flag to add.

---

## 4. Exact Failure Messages

Every failure names the step number and call, what was sought, what the window actually contained (nearest AX elements with role, name, id, frame, and state), an actionable hint, and the exact replay script.

### 4.1 Element Not Found

```text
[FAIL] ui-gallery T2 (headless) — element not found at step #3
  step:   ui.click(By.button("Save Changes"))
  sought: role=button, name="Save Changes" (waited 16 ticks)
  found:  0 matches in AX tree (14 nodes total)

  nearest elements:
    1. [AXButton]  name="Save"       id="btn-save"    frame=(740,540 96x28)  enabled focused=false
    2. [AXButton]  name="Don't Save" id="btn-discard" frame=(624,540 108x28) enabled focused=false
    3. [AXButton]  name="Cancel"     id="btn-cancel"  frame=(544,540 72x28)  enabled focused=false

  hint:   check button name — closest match is "Save" (id="btn-save").
  replay: --ui-script "tab,text:68656c6c6f"

```

### 4.2 Two Matches (Ambiguous)

```text
[FAIL] settings-dialog (native) — ambiguous target at step #5
  step:   ui.click(By.button("Delete"))
  sought: role=button, name="Delete"
  found:  2 matches (expected exactly 1)

  matching elements:
    1. [AXButton]  name="Delete"  id="row-0-del"  parent=[AXRow id="row-0" name="notes.txt"]  frame=(780,120 64x24) enabled
    2. [AXButton]  name="Delete"  id="row-1-del"  parent=[AXRow id="row-1" name="todo.md"]    frame=(780,152 64x24) enabled

  hint:   scope with .inside(By.id("row-0")) or disambiguate with .nth(0).
  replay: --ui-script "cmd-comma,click:140x88"

```

### 4.3 Expectation Never Came True (Timeout)

```text
[FAIL] ui-gallery T2 (native) — expectation timed out at step #4
  step:     ui.expect(By.id("heading"), to: .named("كل عناصر التحكم"))
  target:   id="heading" -> [AXStaticText] id="heading" frame=(24,20 210x28) enabled
  expected: name == "كل عناصر التحكم"
  actual:   name == "All Controls" (unchanged for 2000ms; 124 polls)

  nearby tree:
    - [AXWindow]     name="UI Gallery"     frame=(0,0 900x600)
      - [AXStaticText] name="All Controls" id="heading"       frame=(24,20 210x28)
      - [AXButton]     name="Press Me"     id="button-press"  frame=(24,64 96x28) focused

  hint:   element stayed in English; verify that step #3 (cmd-2) triggered locale switch.
  replay: --ui-script "tab,cmd-2"

```

### 4.4 Frame Does Not Match Golden

```text
[FAIL] caret-mouse (native) — golden frame mismatch at step #7
  step:     ui.expectWindow(to: .golden("testdata/native/caret-mouse.png"))
  expected: testdata/native/caret-mouse.png (760x420 @2x)
  actual:   1,428 differing pixels (0.22% > 0.00% tolerance), max channel delta=255
  diff box: x=292..306, y=76..102 (14x26 px)

  artifacts:
    expected: testdata/native/caret-mouse.png
    actual:   .tmp/ui-failures/caret-mouse.actual.png
    diff:     .tmp/ui-failures/caret-mouse.diff.png

  tree near diff box (292..306, 76..102):
    - [AXTextArea] id="bidi-canvas" value="A..." selection=1..4 frame=(40,40 680x340) focused

  hint:   diff is localized to the caret rect; run `LAWH_UPDATE_GOLDENS=1` only if intentional.
  replay: --ui-script "click:150x80,text:41,drag:60x80-300x90,shift-click:520x70,click:100x10,shift-click:700x60"

```

---

## 5. Bayān 0.5.5 Baseline vs. Future Language Features

### 5.1 What the Design Needs From Bayān 0.5.5

**Nothing new.** Everything in Sections 1–4 compiles within Bayān 0.5.5's documented limits:

* `ref this` one-call-per-line session methods (no `ref` returns).
* Pure-value `Target` chaining (`By.button("Delete").inside(By.id("row-0"))`).
* Tagged unions with payloads and `.member` shorthand (`Expect`, `WindowExpect`, `Step`, `Key`).
* Borrowed argument lambdas for `ui.waitUntil(..., by: (ref u) => ...)` (no stored closures).
* Static `AppTarget` dispatch table for multi-backend demos; generics (`Ui.mount<A>`) for custom in-memory apps.

### 5.2 What Changes If `ref` Returns Land

If `ref Ui press(ref this, Key k) { ...; return ref this }` compiles:

1. **Optional short action chains** become possible without breaking one-call-per-line code:
```bayan
ui.click(By.textField("Editor")).type(" — unsaved edit")
ui.press(.tab).press(.char("2"), with: .cmd)

```


2. **Important caveat on Playwright-style `ui.at(wrap).click()**`: returning `ref Ui` alone does *not* unlock `ui.at(Target)` handles; a handle holding a borrowed reference to `Ui` would also require lifetime-checked reference fields in structs.
3. **Verdict**: low value. One action per line is already cleaner to diff, step through, and map to step numbers in failures. If `ref` returns land later, changing action return types from `void` to `ref Ui` is backwards-compatible, so there is no reason to wait for it.

### 5.3 What Changes If Stored Closures (`dyn (A -> B)`) + Lambda Collection Methods Land

If capturing closures can be stored in fields and `List` gets `.where` / `.first` / `.any`:

1. **Dynamic app registration (biggest win for external apps like Midad)**:
Instead of editing a central `match` table for `AppTarget.demo`, apps register factories anywhere:
```bayan
Ui.register("midad", by: () => MidadApp.open("untitled.txt"))

```


2. **Reusable fuzz & shrink harness in `kit.ui.test**`:
Test 6 shrinks from ~50 lines of boilerplate to one call:
```bayan
Fuzz.window(
    seeds: 200,
    steps: 300,
    open: () => MidadApp.empty(),
    gen: (ref rng) => genMidadStep(ref rng),
    invariant: (ref ui) => checkMidad(ref ui),
)

```


3. **Custom auto-waiting expectations inside `Expect**`:
```bayan
Expect.satisfies(string description, dyn (AxNode) -> bool check)

```


4. **Concise `inspect` queries**:
`ui.tree().where((n) => n.enabled && n.role == .button)` replaces manual `for` loops.
5. **Verdict**: **much higher leverage than `ref` returns** — especially for Midad and future external apps — while still being cleanly additive on top of the 0.5.5 API (nothing in Section 1 has to break when closures arrive).

---

## 6. Migration Plan

### What Stays Underneath

* **The comma-separated script string** stays as the canonical wire/CLI/replay format (`--ui-script`, `--keys --snapshot`, `--log-events` inverse, and `Step.toScript` output). Nobody writes hex strings by hand anymore; `Step.toScript` generates them.


* **The spec 007 JSON-line wire protocol** (`InProcess<MacHost>` and `Subprocess`) stays untouched as the transport inside the `native` and `driver` backends of `Ui`.


* **`UiFrame`** stays as the underlying value returned by `ui.frame()` for headless glyph/caret/raster checks.



### Phased Order

1. **Phase 1 — Build `kit.ui.test` over existing engines (1 PR, zero breaking changes)**:
Implement `Ui`, `By`/`Target`, `Expect`, `Step`, `Tape`, and the rich failure formatter wrapping `Platform.fake` (headless) and `kit.driver.Client` (`native` + `driver`). Keep `UiTest.fake` and `kit.driver` public.
2. **Phase 2 — Migrate the 11 driver programs & bash wrappers first (highest pain-to-line ratio)**:
Convert `driver/*-drive/main.byn` (e.g., `checkbox-drive`) into regular `test` blocks using `Ui.start(...)` and delete the per-program `Report` structs and `grep '^event control change '` shell assertions.


3. **Phase 3 — Convert `scripts/ui-check-macos.sh` cases**:
Turn the `name|demo|size|script` lines into `Ui.start` tests (like Test 3 above) driven by `--check-parity`, retiring hand-authored hex strings while preserving byte-for-byte script replay underneath.


4. **Phase 4 — Migrate the 100+ `UiTest.fake` tests incrementally by suite**:
Start with the largest helper-heavy files (`ui-gallery.test.byn`, `edit-field.test.byn`, `platform-window-calls.test.byn`), deleting file-local `glById` / `glWaits` / `glClick` helpers as each file converts. Leave low-level parser/protocol unit tests on `UiTest.fake` / `kit.driver` directly — those are testing the plumbing itself.


5. **Phase 5 — Deprecate direct `UiTest.fake` for new UI tests**:
Document `kit.ui.test` in `010-using-lawh.md` as the single public testing surface for Midad and downstream apps.



---

## 7. Why This and Not That

| Shape | Verdict | Why |
| --- | --- | --- |
| **Session (`var ui`) + one call per line + value `Target`/`Expect` + `Step` tape** | **Chosen** | Works natively in Bayān 0.5.5; reads top-to-bottom like a user's actions; maps 1:1 to step numbers in failures; compiles every key/role/matcher; feeds fuzzers via `Step` without a second API. |
| **Fluent chain (`ui.click(...).type(...).expect(...)`)** | **Rejected (strongest alt #1)** | Impossible on a live mutable session in Bayān 0.5.5 (no `ref` returns); even with `ref` returns, long chains make diffs noisier, hide intermediate `let` captures (like `focused.key` in T2), and complicate conditional/looping test logic. Pure-value chaining is kept *only* where it fits (`By.button("Delete").inside(...)`).

 |
| **Table-driven steps (`ui.run([.click(...), .expect(...)])`)** | **Rejected as primary (strongest alt #2)** | Awkward whenever a test inspects mid-flight state (capturing `focused.key`, asserting `files.read(...)`, branching on invariants) and forces every simple test into array/union noise. Kept as a **first-class secondary layer** (`Step` + `ui.runAll`) specifically for fuzzing, shrinking, and replay. |
| **Given / When / Then (BDD blocks)** | **Rejected** | Without stored closures, block callbacks either can't capture state ergonomically or turn into ceremonial wrapper structs. Short imperative statements with blank lines between setup, action, and assertion already read cleanly without macro/framework ceremony. |
| **String script with nicer vocabulary** | **Rejected** | Loses compile-time checking of keys, roles, and matchers; requires parsing/escaping arbitrary Unicode and quotes; cannot mix with Bayān variables (`focused.key`, `MemoryFiles`) or IDE/agent autocomplete. The compact script survives underneath as the machine-generated replay format, not the authoring language.

 |