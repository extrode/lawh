# 021 — The app API: the shape of each option

For the owner, a companion to [019](019-app-api-design.md). 019 argues; this note **shows**: the model behind each
option, the calls an author touches, the same app written five ways, and what it really draws.

One app throughout, two screens:

- **Hello:** a text field, a Greet button, an answer label. Greet or Return greets.
- **Settings:** two checkboxes, a theme choice (Light/Dark/System), a Save button enabled only while the draft
  differs from what was saved.

| Option | In one phrase | Code | Status |
|---|---|---|---|
| Today | imperative tree, NodeIds, string events | `examples/api-today/main.byn` | compiles, runs |
| (a) | today's tree, with ids, classes, typed actions, builders | `examples/api-a/main.byn` + `plus.byn` | compiles, runs |
| (a′) | (a) once five Bayān asks land | §3 | proposed, needs Bayān 0.5.8+ |
| (b) | markup (`.lwh`) with htmx-style `on-press`, generated into (a) | §3 | proposed, not compiled |
| (c) | MVU: `view(model)` rebuilt and diffed, `update(msg)` | §3 | proposed, not compiled |

## 1. Mental model, five lines each

| | Today | (a) / (a′) | (b) | (c) |
|---|---|---|---|---|
| **State lives** | In the app struct, beside a NodeId field for every control it touches; the widgets also hold their own (text, ticked) | In the app struct (`draft`, `saved`); widgets hold their own; nodes are found by `id:` | In a `Model` you write; the generated `AppView` holds the nodes | In one `Model`; the widget tree is a function of it (field text kept in the tree) |
| **UI is described** | Calls: `ui.button(…, to: parent)`, nesting by parent variables | Calls in scoped builders: indentation is the tree | Markup: `<column><button on-press="save">…` | A `view(m)` function returning a value tree, `V.column([…])` |
| **Events reach the app** | Raw `PlatformEvent`: match `e.key == "press"` and `e.source == Access.key(node)` | Typed actions: `for: .greet` on the control, `act(a)` gets `Action` | Action names in markup become a generated `enum Action`; `act(a)` gets it | Messages: `for: .greet` gives `Msg`; `update(m, msg)` |
| **Updates happen** | Set by NodeId: `ui.setText(answer, …)`; screens rebuilt by hand | Set by id: `v.setText("answer", …)`; `v.swap("page", …)` | Change the model; a generated `sync` sets each bound attribute (no-op when equal) | Change the model; the kit rebuilds the tree and diffs it against the last |
| **Localization** | `Text.verbatim("…")` everywhere (an opt-out of L027) or generated `Msg.x()` | A literal is a catalog key that falls back to itself; `raw(s)` for user data | Element text is extracted to the catalog by the generator; `{raw x}` for data | As (a′): literals are keys, `Text.raw` for data |

## 2. The API surface, today → (a) → (b) → (c)

What an app author touches. Platform setup (`PlatformOptions.parse`, `NativePlatform.open`, `UiTest.fake`) is the
same in every option.

| Concern | Today | (a) (real; kit names in brackets) | (b) markup | (c) MVU |
|---|---|---|---|---|
| Handle | `Ui.makeDefault(by:)` | `View.open()` [`Ui.open()`] | generated `AppView` + `Model` | `Model`; the runner owns the `Ui` |
| Make a control | `ui.button(Text, to: parent) -> NodeId` | `v.button("Greet", for: .greet) -> NodeId` | `<button on-press="greet">Greet</button>` | `V.button("Greet", for: .greet) -> VNode` |
| Nest | a `to:` parent variable per level | `v.column(by: (ref b) => { … })` | element nesting | `V.column([ … ])` |
| Name a node | a `NodeId` field on the app | `id: "save"`, `v.node("save")` | `id="save"` → typed field `v.save` | `key: "name"` (for the diff) |
| Class | `ui.table.addClass(n, to: "primary") catch {}` | `cls: "primary"` | `class="primary"` | `cls: "primary"` |
| Shown text | `Text.verbatim(s)`, `Text.message(id, …)`, `Msg.x()` | `"Greet"` (catalog key), `raw(s)` [`Text.raw`] | element text; `{raw greeting}` | `"Greet"`, `Text.raw(s)` |
| Event | `e.kind == .control && e.key == "press" && e.source == Access.key(n)` | `enum Action`; `v.action(e) -> Action?` | `on-press="greet"` → generated `enum Action` | `enum Msg` |
| Event data | `e.x` | `at i64 index` beside the action (a′: `.pickTheme(i64)`) | `index` | `index` (payloads later) |
| Read a widget | `ui.text(n)`, `ui.ticked(n)` | `v.text("name")`, `v.ticked("wrap")` | `v.name.text()` | `f.text("name")` (fields stay in the tree) |
| Change a widget | `ui.setText(n, to:)`, `ui.setEnabled(n, to:)` | `v.setText("answer", to:)`, `v.enable("save", to:)` | set the model; `sync` binds | set the model; `view` + diff |
| Swap a screen | `ui.table.remove(page)`, rebuild, reassign NodeIds | `v.swap("page", by:)` (0.5.6: `refill` … `close`) | `<switch screen="{screen}">` | `m.screen == .hello ? … : …` |
| List rows | `IRows` (`count`, `bind`) on the app | `v.choice([…], for:, selected:)` | `<choice><item>…` | `V.choice([…], …)` |
| Loop | hand-written: `UiLoop`, `ui.handle`, `react`, `control.uiFrame` | `runView(ref p, for: ref v, by: ref app)` calling `IApp.act` [`App.run`] | runner: `act`, then `sync` | runner: `update`, `view`, diff, patch |

## 3. The same app, five ways

Log lines in the real code feed the headless transcript (§4). The proposed versions drop them; a test there reads
the model instead.

### Today (real, compiles: `examples/api-today/main.byn`, 189 lines)

```csharp
// Lawh's app API as it is today (docs/architecture/019-app-api-design.md): a two-screen app, written as an outside
// app is, through the path dependency in package.byn beside this file.
//
//   Hello:    a text field, a Greet button and an answer label (Greet or Return greets).
//   Settings: two checkboxes, a theme list (Light/Dark/System; Lawh has no picker or radio group) and a Save button
//             enabled only while the draft differs from what was saved.
//
// use: main.byn                    a window (PlatformOptions flags as demo/hello)
//      main.byn --fake-host <keys> runs headless on the fake platform, driven by the `--keys` script, and prints what
//                                  the app did, one line per action, then the final state
import lawh.kit.ui.access
import lawh.kit.locale
import lawh.kit.platform
import lawh.kit.platform.macos
import lawh.kit.ui.control
import lawh.kit.ui.node
import lawh.kit.ui.render.contract
import lawh.kit.ui.run
import lawh.kit.ui.testkit

/// The settings a user edits and saves.
struct Settings {
    bool wrap = true
    bool autosave = false
    i64 theme = 2
}

bool same(Settings a, as Settings b) => a.wrap == b.wrap && a.autosave == b.autosave && a.theme == b.theme

/// A theme's name; the list's rows show these.
string themeName(i64 i) => i == 0 ? "Light" : i == 1 ? "Dark" : "System"

/// Every node the app reads back or matches an event against, and its state.
struct App : IRows {
    NodeId toHello
    NodeId toSettings
    NodeId page
    bool onSettings = false
    // Hello
    NodeId name
    NodeId greet
    NodeId answer
    // Settings
    NodeId wrap
    NodeId autosave
    NodeId themes
    NodeId save
    Settings saved = Settings {}
    Settings draft = Settings {}
    List<string> log = List<string>()

    public i64 count(NodeId list) => 3

    public void bind(ref Ui ui, for NodeId row, at i64 index) uses alloc {
        let c = ui.table.firstChild(row) catch null
        if c is null {
            let _ = ui.label(Text.verbatim(themeName(index)), to: row)
            return
        }
        ui.setText(c, to: Text.verbatim(themeName(index)))
    }
}

/// The window: a row of two navigation buttons above the page, which holds the hello screen.
App build(ref Ui ui) uses alloc {
    let shell = ui.column(to: ui.root)
    let nav = ui.row(to: shell)
    let toHello = ui.button(Text.verbatim("Hello"), to: nav)
    let toSettings = ui.button(Text.verbatim("Settings"), to: nav)
    let page = ui.column(to: shell)
    let none = ui.root
    var app = App { toHello: toHello, toSettings: toSettings, page: page, name: none, greet: none, answer: none,
        wrap: none, autosave: none, themes: none, save: none }
    buildHello(ref ui, for: ref app)
    return app
}

void buildHello(ref Ui ui, for ref App app) uses alloc {
    app.name = ui.textField(Text.verbatim("Name"), to: app.page, text: "world")
    app.greet = ui.button(Text.verbatim("Greet"), to: app.page)
    app.answer = ui.label(Text.verbatim(""), to: app.page)
}

void buildSettings(ref Ui ui, for ref App app) uses alloc {
    let heading = ui.label(Text.verbatim("Settings"), to: app.page)
    ui.table.addClass(heading, to: "heading") catch {}
    app.wrap = ui.checkbox(Text.verbatim("Word wrap"), to: app.page)
    ui.setTicked(app.wrap, to: app.draft.wrap)
    app.autosave = ui.checkbox(Text.verbatim("Autosave"), to: app.page)
    ui.setTicked(app.autosave, to: app.draft.autosave)
    app.themes = ui.list(to: app.page, by: 24.0)
    ui.focusRow(app.themes, at: app.draft.theme)
    app.save = ui.button(Text.verbatim("Save"), to: app.page)
    ui.table.addClass(app.save, to: "primary") catch {}
    ui.setEnabled(app.save, to: !same(app.draft, as: app.saved))
}

/// Replaces the page with the other screen: its old nodes are gone, so its ids are stale until rebuilt.
void show(ref Ui ui, for ref App app, by bool settings) uses alloc {
    return if app.onSettings == settings
    ui.table.remove(app.page) catch {}
    let shell = ui.table.parent(app.toHello) catch null
    let nav = shell ?? ui.root
    let outer = ui.table.parent(nav) catch null
    app.page = ui.column(to: outer ?? ui.root)
    app.onSettings = settings
    if settings {
        buildSettings(ref ui, for: ref app)
    } else {
        buildHello(ref ui, for: ref app)
    }
}

/// What a control event means to the app.
void react(ref Ui ui, for ref App app, by PlatformEvent e) uses alloc {
    return unless e.kind == .control
    let from = e.source
    if e.key == "press" && from == Access.key(app.toHello) {
        show(ref ui, for: ref app, by: false)
        app.log.append("screen: hello")
    } else if e.key == "press" && from == Access.key(app.toSettings) {
        show(ref ui, for: ref app, by: true)
        app.log.append("screen: settings")
    } else if app.onSettings {
        if e.key == "change" && from == Access.key(app.wrap) {
            app.draft.wrap = ui.ticked(app.wrap)
        } else if e.key == "change" && from == Access.key(app.autosave) {
            app.draft.autosave = ui.ticked(app.autosave)
        } else if e.key == "select" && from == Access.key(app.themes) {
            app.draft.theme = i64(e.x)
        } else if e.key == "press" && from == Access.key(app.save) {
            app.saved = app.draft
            app.log.append($"saved: wrap {app.saved.wrap}, autosave {app.saved.autosave}, theme {themeName(app.saved.theme)}")
        } else {
            return
        }
        let dirty = !same(app.draft, as: app.saved)
        ui.setEnabled(app.save, to: dirty)
        app.log.append($"draft: wrap {app.draft.wrap}, autosave {app.draft.autosave}, theme {themeName(app.draft.theme)}, save enabled {dirty}")
    } else {
        let pressed = e.key == "press" && from == Access.key(app.greet)
        let submitted = e.key == "submit" && from == Access.key(app.name)
        return if !(pressed || submitted)
        let greeting = $"Hello, {ui.text(app.name)}!"
        ui.setText(app.answer, to: Text.verbatim(greeting))
        app.log.append($"answer: {greeting}")
    }
}

/// Runs the app on `p` until the window closes; returns what it did.
List<string> run(ref Platform p) uses alloc, console, suspend {
    var ui = Ui.makeDefault(by: GlyphSource.synthetic())
    var app = build(ref ui)
    var loop = UiLoop.make()
    while true {
        loop.endTurn()
        let e = loop.next(ref p, busy: false)
        break if e.kind == .quit
        let _ = ui.handle(e, to: ref p)
        react(ref ui, for: ref app, by: e)
        loop.frame()
        control.uiFrame(ref ui, to: ref p, through: ref app)
    }
    loop.flush(ref p)
    return app.log.take()
}

i32 main(ReadOnlySpan<string> args) uses alloc, console, suspend {
    if args.length == 2 && args[0] == "--fake-host" {
        var p = UiTest.fake(args[1], at: 400.0, by: 320.0)
        let log = run(ref p)
        for line in log {
            print(line)
        }
        return 0
    }
    var options = PlatformOptions.parse(args, for: "Lawh API today", at: 400.0, by: 320.0)
    if options.error != "" {
        print($"main.byn: {options.error}", to: .stderr)
        return 2
    }
    if options.rest.length > 0 {
        print($"main.byn: unknown argument `{options.rest[0]}`", to: .stderr)
        return 2
    }
    var p = NativePlatform.open(ref options)
    let _ = run(ref p)
    return 0
}
```

### (a) (real, compiles: `examples/api-a/main.byn`, 111 lines)

Over `examples/api-a/plus.byn` (236 lines): `View`, `IApp`, `runView`, `choice`, the prototype of what the kit absorbs.

```csharp
// The app of examples/api-today/, written against the option (a) prototype in plus.byn beside it
// (docs/architecture/019-app-api-design.md). Same UI, same headless script, same output.
//
// use: main.byn --fake-host <keys>   runs headless on the fake platform and prints what the app did
//      main.byn                      a window (PlatformOptions flags as demo/hello)
import lawh.kit.platform
import lawh.kit.platform.macos
import lawh.kit.ui.testkit

enum Action {
    showHello
    showSettings
    greet
    toggleWrap
    toggleAutosave
    pickTheme
    save
}

struct Settings {
    bool wrap = true
    bool autosave = false
    i64 theme = 2
}

bool same(Settings a, as Settings b) => a.wrap == b.wrap && a.autosave == b.autosave && a.theme == b.theme

string themeName(i64 i) => i == 0 ? "Light" : i == 1 ? "Dark" : "System"

struct App : IApp {
    Settings saved = Settings {}
    Settings draft = Settings {}
    List<string> log = List<string>()

    public void act(ref this, ref View v, for Action a, at i64 index) uses alloc {
        switch a {
            case .showHello:
                v.swap("page", by: (ref b) => hello(ref b))
                log.append("screen: hello")
            case .showSettings:
                v.refill("page")
                settings(ref v, for: draft)
                v.close()
                log.append("screen: settings")
            case .greet:
                let greeting = $"Hello, {v.text("name")}!"
                v.setText("answer", to: greeting)
                log.append($"answer: {greeting}")
            case .toggleWrap:
                draft.wrap = v.ticked("wrap")
            case .toggleAutosave:
                draft.autosave = v.ticked("autosave")
            case .pickTheme:
                draft.theme = index
            case .save:
                saved = draft
                log.append($"saved: wrap {saved.wrap}, autosave {saved.autosave}, theme {themeName(saved.theme)}")
        }
        return if a == .showHello || a == .showSettings || a == .greet
        let dirty = !same(draft, as: saved)
        v.enable("save", to: dirty)
        log.append($"draft: wrap {draft.wrap}, autosave {draft.autosave}, theme {themeName(draft.theme)}, save enabled {dirty}")
    }
}

void hello(ref View v) uses alloc {
    let _ = v.textField("Name", for: .greet, text: "world", id: "name")
    let _ = v.button("Greet", for: .greet)
    let _ = v.label("", id: "answer")
}

void settings(ref View v, for Settings d) uses alloc {
    let _ = v.label("Settings", cls: "heading")
    let _ = v.checkbox("Word wrap", for: .toggleWrap, ticked: d.wrap, id: "wrap")
    let _ = v.checkbox("Autosave", for: .toggleAutosave, ticked: d.autosave, id: "autosave")
    let _ = v.choice(["Light", "Dark", "System"], for: .pickTheme, selected: d.theme)
    let _ = v.button("Save", for: .save, cls: "primary", id: "save", enabled: false)
}

List<string> run(ref Platform p) uses alloc, console, suspend {
    var v = View.open()
    let _ = v.column(by: (ref shell) => {
        let _ = shell.row(by: (ref nav) => {
            let _ = nav.button("Hello", for: .showHello)
            let _ = nav.button("Settings", for: .showSettings)
        })
        let _ = shell.column(id: "page", by: (ref page) => hello(ref page))
    })
    var app = App {}
    runView(ref p, for: ref v, by: ref app)
    return app.log.take()
}

i32 main(ReadOnlySpan<string> args) uses alloc, console, suspend {
    if args.length == 2 && args[0] == "--fake-host" {
        var p = UiTest.fake(args[1], at: 400.0, by: 320.0)
        let log = run(ref p)
        for line in log {
            print(line)
        }
        return 0
    }
    var options = PlatformOptions.parse(args, for: "Lawh API (a)", at: 400.0, by: 320.0)
    if options.error != "" || options.rest.length > 0 {
        print("main.byn: bad arguments", to: .stderr)
        return 2
    }
    var p = NativePlatform.open(ref options)
    let _ = run(ref p)
    return 0
}
```

### (a′) (a) after the five Bayān asks (proposed, needs Bayān 0.5.8+)

The asks: a string literal converting to `Text` (as it already does to `Symbol`); a discardable result (no `let _ =`);
enum payloads (`pickTheme(i64)`); capturing lambdas passed to `ref this` callees (no `refill`/`close`);
`where A : struct` (a generic `View<A>`, so the kit, not the app, owns `View`). The kit has absorbed `plus.byn`.

```csharp
import lawh.kit.platform
import lawh.kit.platform.macos
import lawh.kit.ui.view                 // View<A>, IApp<A>, App.run: plus.byn, in the kit

enum Action {
    showHello
    showSettings
    greet
    toggleWrap
    toggleAutosave
    pickTheme(i64)
    save
}

struct Settings {
    bool wrap = true
    bool autosave = false
    i64 theme = 2
}

bool same(Settings a, as Settings b) => a.wrap == b.wrap && a.autosave == b.autosave && a.theme == b.theme

struct App : IApp<Action> {
    Settings saved = Settings {}
    Settings draft = Settings {}

    public void act(ref this, ref View<Action> v, for Action a) uses alloc {
        switch a {
            case .showHello:        v.swap("page", by: (ref b) => hello(ref b))
            case .showSettings:     v.swap("page", by: (ref b) => settings(ref b, for: draft))   // captures `draft`
            case .greet:            v.setText("answer", to: Text.raw($"Hello, {v.text("name")}!"))
            case .toggleWrap:       draft.wrap = v.ticked("wrap")
            case .toggleAutosave:   draft.autosave = v.ticked("autosave")
            case .pickTheme(let i): draft.theme = i
            case .save:             saved = draft
        }
        v.enable("save", to: !same(draft, as: saved))      // no node named "save" on Hello: a no-op
    }
}

void hello(ref View<Action> v) uses alloc {
    v.textField("Name", for: .greet, text: "world", id: "name")
    v.button("Greet", for: .greet)
    v.label("", id: "answer")
}

void settings(ref View<Action> v, for Settings d) uses alloc {
    v.label("Settings", cls: "heading")
    v.checkbox("Word wrap", for: .toggleWrap, ticked: d.wrap, id: "wrap")
    v.checkbox("Autosave", for: .toggleAutosave, ticked: d.autosave, id: "autosave")
    v.choice(["Light", "Dark", "System"], for: (i) => .pickTheme(i), selected: d.theme)
    v.button("Save", for: .save, cls: "primary", id: "save", enabled: false)
}

i32 main(ReadOnlySpan<string> args) uses alloc, console, suspend {
    var options = PlatformOptions.parse(args, for: "Lawh API (a′)", at: 400.0, by: 320.0)
    return 2 if options.error != ""
    var p = NativePlatform.open(ref options)
    var v = View<Action>.open()
    v.column(by: (ref shell) => {
        shell.row(by: (ref nav) => {
            nav.button("Hello", for: .showHello)
            nav.button("Settings", for: .showSettings)
        })
        shell.column(id: "page", by: (ref page) => hello(ref page))
    })
    var app = App {}
    App.run(ref p, for: ref v, by: ref app)
    return 0
}
```

### (b) markup with htmx-style actions (proposed, not compiled)

`app.lwh` is compiled by a generator (as `look.css` → `look-gen.byn` and `.ftl` → `l10n-gen.byn` are today) into
`app-view-gen.byn`: `enum Action` from the `on-*` names, `struct AppView` with a typed field per `id`, and
`sync(ref Ui, for Model)` setting each `{…}` binding. Literal text goes to the app catalog at generate time.

```html
<!-- app.lwh -->
<column>
  <row>
    <button on-press="showHello">Hello</button>
    <button on-press="showSettings">Settings</button>
  </row>
  <switch screen="{screen}">
    <column case="hello">
      <text-field id="name" label="Name" text="world" on-submit="greet" />
      <button on-press="greet">Greet</button>
      <label text="{raw greeting}" />
    </column>
    <column case="settings">
      <label class="heading">Settings</label>
      <checkbox ticked="{draft.wrap}" on-change="toggleWrap">Word wrap</checkbox>
      <checkbox ticked="{draft.autosave}" on-change="toggleAutosave">Autosave</checkbox>
      <choice selected="{draft.theme}" on-select="pickTheme">
        <item>Light</item><item>Dark</item><item>System</item>
      </choice>
      <button class="primary" enabled="{dirty}" on-press="save">Save</button>
    </column>
  </switch>
</column>
```

```csharp
// main.byn
import lawh.kit.platform
import lawh.kit.platform.macos
import lawh.kit.ui.view
import app.view                         // generated from app.lwh: Action, AppView, Screen

struct Settings {
    bool wrap = true
    bool autosave = false
    i64 theme = 2
}

bool same(Settings a, as Settings b) => a.wrap == b.wrap && a.autosave == b.autosave && a.theme == b.theme

struct Model {
    Screen screen = .hello
    string greeting = ""
    Settings saved = Settings {}
    Settings draft = Settings {}

    bool dirty() => !same(draft, as: saved)
}

void act(ref Model m, ref AppView v, for Action a, at i64 index) uses alloc {
    switch a {
        case .showHello:      m.screen = .hello
        case .showSettings:   m.screen = .settings
        case .greet:          m.greeting = $"Hello, {v.name.text()}!"
        case .toggleWrap:     m.draft.wrap = !m.draft.wrap
        case .toggleAutosave: m.draft.autosave = !m.draft.autosave
        case .pickTheme:      m.draft.theme = index
        case .save:           m.saved = m.draft
    }
}   // the runner then calls v.sync(ref ui, for: m): one setter per binding, a no-op when equal

i32 main(ReadOnlySpan<string> args) uses alloc, console, suspend {
    var options = PlatformOptions.parse(args, for: "Lawh API (b)", at: 400.0, by: 320.0)
    return 2 if options.error != ""
    var p = NativePlatform.open(ref options)
    var m = Model {}
    AppView.run(ref p, for: ref m, by: act)
    return 0
}
```

### (c) MVU (proposed, not compiled)

```csharp
import lawh.kit.platform
import lawh.kit.platform.macos
import lawh.kit.ui.mvu                  // VNode, V, Fields, Mvu.run: a keyed reconciler in the kit

enum Msg { showHello  showSettings  greet  toggleWrap  toggleAutosave  pickTheme  save }
enum Screen { hello  settings }

struct Settings {
    bool wrap = true
    bool autosave = false
    i64 theme = 2
}

bool same(Settings a, as Settings b) => a.wrap == b.wrap && a.autosave == b.autosave && a.theme == b.theme

struct Model {
    Screen screen = .hello
    string greeting = ""
    Settings saved = Settings {}
    Settings draft = Settings {}
}

void update(ref Model m, for Msg msg, at i64 index, from Fields f) uses alloc {
    switch msg {
        case .showHello:      m.screen = .hello
        case .showSettings:   m.screen = .settings
        case .greet:          m.greeting = $"Hello, {f.text("name")}!"   // field text stays in the tree
        case .toggleWrap:     m.draft.wrap = !m.draft.wrap
        case .toggleAutosave: m.draft.autosave = !m.draft.autosave
        case .pickTheme:      m.draft.theme = index
        case .save:           m.saved = m.draft
    }
}

VNode view(Model m) uses alloc {
    return V.column([
        V.row([V.button("Hello", for: .showHello), V.button("Settings", for: .showSettings)]),
        m.screen == .hello ? V.column([
            V.textField("Name", for: .greet, text: "world", key: "name"),
            V.button("Greet", for: .greet),
            V.label(Text.raw(m.greeting)),
        ]) : V.column([
            V.label("Settings", cls: "heading"),
            V.checkbox("Word wrap", for: .toggleWrap, ticked: m.draft.wrap),
            V.checkbox("Autosave", for: .toggleAutosave, ticked: m.draft.autosave),
            V.choice(["Light", "Dark", "System"], for: .pickTheme, selected: m.draft.theme),
            V.button("Save", for: .save, cls: "primary", enabled: !same(m.draft, as: m.saved)),
        ]),
    ])
}

i32 main(ReadOnlySpan<string> args) uses alloc, console, suspend {
    var options = PlatformOptions.parse(args, for: "Lawh API (c)", at: 400.0, by: 320.0)
    return 2 if options.error != ""
    var p = NativePlatform.open(ref options)
    Mvu.run(ref p, from: Model {}, by: update, as: view)   // each event: update, view, diff, patch the Ui
    return 0
}
```

Size for the same app: today 189 lines, (a) 111 (+236 of layer), (a′) ~75, (b) ~25 markup + ~55 code, (c) ~70.

## 4. Real output

Both working examples, rendered off-screen with the `--snapshot` path at 400×320 pt (no window, no global input):

```sh
bayan build examples/api-today/main.byn -o tmp/demo/api-today
bayan build examples/api-a/main.byn -o tmp/demo/api-a
s=tab,tab,tab,end,text:21,text:0a,tab,text:20,shift-tab,shift-tab,text:20,up,shift-tab,text:20
tmp/demo/api-today --snapshot docs/assets/api/api-today.png --keys "$s"   # 14 frames
tmp/demo/api-a     --snapshot docs/assets/api/api-a.png     --keys "$s"   # 14 frames
cmp docs/assets/api/api-today.png docs/assets/api/api-a.png               # identical
```

The keys greet twice, open Settings, pick Dark and tick Autosave. The two PNGs are **byte-identical**, and so are
the Hello screen (the first six keys) and the end of the full demo-check script.

| Today | (a) |
|---|---|
| ![Settings screen, today's API](../assets/api/api-today.png) | ![Settings screen, option (a)](../assets/api/api-a.png) |
| ![Hello screen, today's API](../assets/api/api-today-hello.png) | ![Hello screen, option (a)](../assets/api/api-a-hello.png) |

**The snapshot caught a bug the transcript did not.** The first (a) render drew Settings at the window's root, not in
the page: after `swap`, `v.node("page")` returned the stale first entry. The text log matched anyway because it
reads ids, not layout. Fixed in `plus.byn` (`node` now takes the newest entry). Lesson for every option: compare
pixels, not only logs.

Headless transcript, `bash scripts/demo-check.sh` (both examples run the full script on the fake platform and diff
with `testdata/demo/api-today.txt`):

```text
demo-check: 44 keys, 45 frames match testdata/demo/caret-walk.txt
demo-check: 12 edit events, 13 frames match testdata/demo/edit-keys.txt
demo-check: window demo, 3 frames match testdata/demo/window.txt
demo-check: window demo, a rescale redraws in full (2 frames)
demo-check: hello demo, Return and a click greet, match testdata/demo/hello.txt
demo-check: examples/api-today matches testdata/demo/api-today.txt
demo-check: examples/api-a matches testdata/demo/api-today.txt
```

What both apps print (`testdata/demo/api-today.txt`):

```text
answer: Hello, world!!
answer: Hello, world!!
screen: settings
draft: wrap true, autosave false, theme Dark, save enabled true
draft: wrap true, autosave true, theme Dark, save enabled true
saved: wrap true, autosave true, theme Dark
draft: wrap true, autosave true, theme Dark, save enabled false
draft: wrap true, autosave true, theme System, save enabled true
screen: hello
```

## 5. Scoring

1 = poor, 5 = best. Borrowed from: (a) SwiftUI builders, HTML `id`/`class`, XAML commands; (b) HTML/htmx, XAML
bindings; (c) Elm, React.

| | Today | (a) | (a′) | (b) | (c) |
|---|---|---|---|---|---|
| Clarity: does the code look like the UI? | 2 tree hidden in variables | 3 indentation is the tree; `let _ =`, `refill`/`close` | 4 | 4 the tree is the file; logic in another | 4 one function per screen |
| Fun: lines to add a checkbox | 1 field + maker + setter + match arm | 3 one line + one case | 4 | 4 one element + one case | 4 one call + one case |
| Type safety | 2 string event keys; stale NodeIds compile | 3 typed actions; string ids unchecked | 4 payloads | 4 generator checks ids, bindings, actions | 4 model typed; keys unchecked |
| Localization (L027) | 2 verbatim everywhere is an opt-out | 3 prototype shows the literal; 4 with `Text.literal` | 5 a `string` variable as a label is a compile error | 5 extracted at generate time | 5 as (a′) |
| Testability | 3 fake host + logs written by hand | 3 same; `act` takes typed actions | 3 | 4 `act` is plain model code | 5 `update` and `view` are pure |
| Performance | 5 set what changed | 5 same (id lookup a map in the kit) | 5 | 4 `sync` compares every binding per action | 2 rebuild + diff per event; leaks per key on 0.5.6 |
| Bayān readiness (0.5.6) | 5 | 5 compiles | 2 five asks | 4 a generator, no language change | 1 needs freeing of dropped values, recursive `unique` trees |

## 6. Recommendation and migration

**Take (a) into the kit now, additively. Grow toward (a′) as Bayān lands its asks. Maybe (b) later, as a generator
that emits (a). Not (c)** until Bayān frees dropped values, and not as the default even then: the editor and grid
(100k rows, virtualized) need a retained tree.

```text
today ──(kit, additive, 0.2.x)──▶ (a) ──(Bayān 0.5.8+)──▶ (a′) ──(optional generator)──▶ (b) on top
  old calls keep working;            same code, fewer           .lwh → (a) calls; hand-written
  documented as low level from 0.3   workarounds                (a) stays valid beside it
```

What changes in the kit itself, beyond the example layer:

| Change | Where | Why |
|---|---|---|
| **Catalog-key strings:** `Text.literal(s)`; on a catalog miss resolve to the literal run through `PseudoText.apply`, not `⟦id⟧` | `src/kit/locale/text.byn:64`, `src/kit/locale/catalog.byn:445-447`; `tools/l10n` extracts literals from label positions | `"Greet"` is translatable with no code change; pseudo runs still show untranslated text |
| `Text.raw` (alias of `verbatim`) | `text.byn` | the one spelling of user data |
| **Picker:** `ui.choice(items, …)` as popup, segmented control or radio group, with its own accessibility role | new `src/kit/ui/control/choice.byn` | the theme choice is a 3-row list today |
| **Tabs / navigation:** `ui.tabs` with pages | new control | every app writes its own nav row + page swap |
| **Show/hide:** `ui.setHidden(n, to:)` via a `display: none` class | `ui.byn`, kit.css | screens stay alive: NodeIds and ids never go stale, `swap` becomes optional |
| **Focus-free selection:** `ui.selectRow(list, at:)` beside `focusRow` | `src/kit/ui/control/ui.byn:595` | today setting a selection takes focus |
| `id:` and `cls:` on every maker; `ui.node(id)` backed by a map; infallible `addClass` | `ui.byn` | no NodeId fields, no `catch {}` |
| Typed actions: `for: action` stored as an ordinal; `ui.action(e)` | `ui.byn` | no `Access.key` in app code |
| Scoped builders `ui.column(by: (ref b) => …)` beside `to:`; `ui.swap(id, by:)` | `ui.byn` | indentation is the tree |
| Optional runner `App.run` (`runView`) | `src/kit/ui/run/` | the app still may own its loop (Midad, gallery) |
| `uiFrame` callable bare from a dependent package | Bayān or a re-export | `control.uiFrame` today (BYN2001) |

Gate for each step: `scripts/demo-check.sh` keeps both examples on `testdata/demo/api-today.txt`, and the two
snapshots above stay byte-identical.
