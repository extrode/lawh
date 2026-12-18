# 019 — The app API: today, and three ways forward

For the owner, to choose Lawh's core app-facing API. The shapes side by side, with full sources and real output, are in
[021](021-app-api-shapes.md). Input: Neon's review (diagnosis and options a/b/c). Every
claim about Bayān below was checked against the 0.5.6 compiler; the BYN codes are the ones it printed. Neon's code
was not compiled, and parts of it do not compile (noted where they matter).

One UI throughout, two screens:

- **Hello:** a text field, a Greet button, an answer label. Greet or Return greets.
- **Settings:** two checkboxes, a theme choice (Light/Dark/System), a Save button enabled only while the draft
  differs from what was saved.

| Variant | Where | Status |
|---|---|---|
| Today | `examples/api-today/main.byn` (189 lines) | compiles, runs headless |
| (a) retained tree, polished | `examples/api-a/main.byn` (111 lines) over `examples/api-a/plus.byn` (prototype layer) | compiles, runs headless, same output |
| (b) `.lwh` markup → Bayān | below | proposed, not compiled |
| (c) MVU | below | proposed, not compiled |

Both real apps run one keyboard script and must print `testdata/demo/api-today.txt` (`scripts/demo-check.sh`).

**Missing controls**, found while writing the app:

- No picker, popup button, radio group or segmented control. The theme choice is a `ui.list` of 3 rows.
- A list's selection can only be set by `focusRow`, which also takes focus (`src/kit/ui/control/ui.byn:595`).
- No tabs or navigation, and no hide/show (`display: none` exists in kit.css, but no class uses it). The app swaps
  screens by `ui.table.remove(page)` and building the other one, so each screen's NodeIds go stale.
- `uiFrame` (needed for any list) is `BYN2001 not defined` from another package unless qualified:
  `control.uiFrame(...)`.

## 1. Side by side

### Today (real, `examples/api-today/main.byn`; excerpt, log lines dropped)

```csharp
struct App : IRows {
    NodeId toHello
    NodeId toSettings
    NodeId page
    bool onSettings = false
    NodeId name
    NodeId greet
    NodeId answer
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

void react(ref Ui ui, for ref App app, by PlatformEvent e) uses alloc {
    return unless e.kind == .control
    let from = e.source
    if e.key == "press" && from == Access.key(app.toHello) {
        show(ref ui, for: ref app, by: false)
    } else if e.key == "press" && from == Access.key(app.toSettings) {
        show(ref ui, for: ref app, by: true)
    } else if app.onSettings {
        if e.key == "change" && from == Access.key(app.wrap) {
            app.draft.wrap = ui.ticked(app.wrap)
        } else if e.key == "change" && from == Access.key(app.autosave) {
            app.draft.autosave = ui.ticked(app.autosave)
        } else if e.key == "select" && from == Access.key(app.themes) {
            app.draft.theme = i64(e.x)
        } else if e.key == "press" && from == Access.key(app.save) {
            app.saved = app.draft
        } else {
            return
        }
        ui.setEnabled(app.save, to: !same(app.draft, as: app.saved))
    } else {
        let pressed = e.key == "press" && from == Access.key(app.greet)
        let submitted = e.key == "submit" && from == Access.key(app.name)
        return if !(pressed || submitted)                     // `unless a || b` is BYN1022
        ui.setText(app.answer, to: Text.verbatim($"Hello, {ui.text(app.name)}!"))
    }
}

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
        control.uiFrame(ref ui, to: ref p, through: ref app)  // plain `uiFrame` is BYN2001 here
    }
    loop.flush(ref p)
    return app.log.take()                                    // `move app.log` is BYN2782
}
```

What hurts: `Text.verbatim` on every literal (and they are not localizable that way, so L027 is satisfied by
opting out); eleven NodeId fields, half of them stale at any moment; event matching by string key and
`Access.key`; `catch {}` after every class; the tree is visible only by following variable names.

### (a) Polished retained tree (real, `examples/api-a/main.byn` over `plus.byn`; excerpt, log lines dropped)

```csharp
enum Action {
    showHello
    showSettings
    greet
    toggleWrap
    toggleAutosave
    pickTheme
    save
}

struct App : IApp {
    Settings saved = Settings {}
    Settings draft = Settings {}

    public void act(ref this, ref View v, for Action a, at i64 index) uses alloc {
        switch a {
            case .showHello:
                v.swap("page", by: (ref b) => hello(ref b))
            case .showSettings:
                v.refill("page")                  // a lambda capturing `draft` here is BYN3002
                settings(ref v, for: draft)
                v.close()
            case .greet:
                let greeting = $"Hello, {v.text("name")}!"
                v.setText("answer", to: greeting)
            case .toggleWrap:
                draft.wrap = v.ticked("wrap")
            case .toggleAutosave:
                draft.autosave = v.ticked("autosave")
            case .pickTheme:
                draft.theme = index               // no enum payloads: `.pickTheme(i)` does not exist
            case .save:
                saved = draft
        }
        v.enable("save", to: !same(draft, as: saved))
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
```

No NodeId in app code, no `Access.key`, no `Text`, no `catch {}`; the indentation is the tree. Still awkward:
`let _ =` on every control (a public result must be used), `(ref b) =>`, the `refill`/`close` pair, `cls:`.

### (a) as it would read in the kit, with two small Bayān features (proposed)

```csharp
ui.column(by: (ref page) => {
    page.row(by: (ref nav) => {
        nav.button("Hello", for: .showHello)              // literal converts to Text (as it does to Symbol)
        nav.button("Settings", for: .showSettings)
    })
    page.column(id: "page", by: (ref b) => hello(ref b))
})
...
ui.setText("answer", to: Text.raw($"Hello, {ui.text("name")}!"))  // a string *variable* needs Text.raw
```

Needs: a `@discardable` result (or the builder returning `void` and `v.last` for the id); a library type that a
string literal converts to (Bayān already does this for `Symbol`, BYN2832: "only a string literal converts").

### (b) `.lwh` markup compiled to Bayān (proposed, not compiled)

```html
<!-- examples/api-b/app.lwh → app-view-gen.byn -->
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
import app.view   // generated: enum Action, struct AppView { NodeIds; void sync(ref Ui, for Model) }

struct Model {
    Screen screen = .hello
    string greeting = ""
    Settings saved = Settings {}
    Settings draft = Settings {}
    bool dirty => !same(draft, as: saved)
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
}   // the runner calls v.sync(ref ui, for: m) after each action: a setter per bound attribute, no-op when equal
```

Work it needs: a `tools/lwh/compile.byn` generator and a `--check` freshness gate, as `look.css`→`look-gen.byn` and
`.ftl`→`l10n-gen.byn` have; element/attribute schema per control; `{…}` bindings typed against `Model` (errors
mapped back to `.lwh` lines); `on-*` names generating `enum Action`; literal text into the app catalog (L027 at
generate time); `<switch>` building and dropping subtrees. Bayān: none required; editor support for `.lwh` is new.
Neon's version wrote `onEvent: (ref m, ref v, AppEvent e) => { m.greeting = … }` (needs `(ref m, ref v, e)` and a
function type for it; an untyped `e` is fine) and `case .pickTheme(let i)` (no enum payloads in 0.5.6).

### (c) MVU (proposed, not compiled)

```csharp
enum Msg { showHello  showSettings  greet  toggleWrap  toggleAutosave  pickTheme  save }

void update(ref Model m, for Msg msg, at i64 index, from Fields f) uses alloc { /* as (b)'s act */ }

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
```

Work it needs: `VNode` as a recursive `unique` struct holding `List<VNode>` (every child list `move`d, BYN2780); a
keyed reconciler in the kit; field text kept in the tree, not the model (Neon's `nameChanged(string)` needs enum
payloads, which 0.5.6 lacks); and above all a runtime that frees dropped lists and strings: today none are
(`src/kit/ui/control/ui.byn:4`, lessons 2026-12-18 leak hunt), so a fresh tree per update leaks per keystroke.

## 2. What compiled, what didn't (Bayān 0.5.6)

| Tried | Result | Workaround in the prototype |
|---|---|---|
| `ui.button("Greet", …)` beside `ui.button(Text, …)` | type overloads not in 0.5 (spec §10, BYN2006); extensions BYN2022 | a wrapper `View` with its own methods |
| `View<A> where A : struct` (generic action type) | BYN1003 "expected a type, found keyword `struct`"; unconstrained `A` is BYN2780 | `View` names the app's `Action` |
| scoped builder `v.column(by: b => …)` | BYN2853 "must be written `ref b`"; `ref b => …` is BYN2306 | `(ref b) => …` **compiles** |
| builder body assigning an outer `var` | BYN2821 | `id: "name"` and `v.node("name")` |
| capturing lambda passed to a `ref this` method, inside a method with `ref View v` | BYN3002 | `v.refill("page")` … `v.close()` |
| `addClass(n, to: cls)` with a `string` variable | BYN2832 (literal only) | `Symbol.intern(cls)` |
| `uiFrame(ref v.ui, …, through: ref v.choices)` | BYN3005 (two `ref`s into `v`) | lend the rows out with `.take()` and back |
| `interface IApp { void act(ref View v, …) }`, implemented with `ref this` | BYN2814 | `ref this` in the interface too |
| labels `raw:`, `when:` | BYN5008 (particles only) | `to:` |
| `uiFrame(...)` from a dependent package | BYN2001 | `control.uiFrame(...)` |
| `return move app.log` | BYN2782 | `app.log.take()` |
| `.pickTheme(i)` (enum payload) | Java-style enums, no payloads | index passed beside the action |
| string literal as a catalog key, falling back to itself | `Catalogs.resolve` shows `⟦id⟧` on a miss in development (`src/kit/locale/catalog.byn:446`) and does not pseudo-localize it | prototype shows the literal (`literal()` in plus.byn); the kit needs the change in §5 |

## 3. Borrowed ideas

| Idea | From | Take? |
|---|---|---|
| Classes on elements, styled by a sheet (`cls: "primary"`) | HTML/CSS | **Yes** (a); Lawh already has the sheet |
| `id` and lookup by id (`v.node("save")`) | HTML (`getElementById`) | **Yes** (a) |
| Indentation is the tree (scoped builders) | SwiftUI result builders, Flutter `children:` | **Yes** (a), with `(ref b) =>` |
| Action named on the control (`for: .save`, `on-press="save"`) | htmx `hx-*`, XAML `Command=` | **Yes** (a) typed, (b) by name |
| Commands with enabled/ticked state shared by menu and button | XAML `ICommand`, AppKit responder | **Have it** (`ui.commands`, `for: command`) |
| Two-way bindings `{draft.wrap}` | XAML/WPF bindings, Angular | (b) only, one-way + action; no two-way |
| Markup + code-behind | XAML, HTML+JS | Later (b) |
| `view(model)`, `update(model, msg)` | Elm, React, SwiftUI `body` | Not now (c): needs freeing |
| Virtual DOM diffing | React | No: retained tree, setters are no-ops when equal |
| Partial swap of a region (`hx-swap`, `refill("page")`) | htmx | **Yes** (a) |
| String literals are localizable by default, `Text(verbatim:)` to opt out | SwiftUI `Text("…")` / `LocalizedStringKey` | **Yes**: the localization story below |
| Environment / dependency injection | SwiftUI `@Environment`, React context | No |
| Stateful widgets owning state | Flutter `StatefulWidget` | No: the app owns state |

## 4. Architecture patterns sit on top

Lawh gives the mechanism: a retained tree, typed actions, a sync hook (a function the runner calls after each
action). It prescribes no pattern:

- **MVC:** `App` is the controller; `act` changes the model and pokes the view (`v.enable("save", …)`). This is
  `examples/api-a/` as written.
- **MVVM:** a `SettingsVm { draft, saved, bool canSave }` holds view state; `act` calls `vm.toggleWrap()`; the sync hook
  copies `vm` fields to nodes (`v.enable("save", to: vm.canSave)`). (b)'s generated `sync` is exactly this binding
  layer.
- **MVU:** `act` is `update`; the sync hook is a hand-written `view` that sets, rather than rebuilds, nodes. Real MVU
  (rebuild + diff) waits for (c)'s prerequisites.

Prescribing MVU would cost the editor and grid (Midad: 100k rows, retained, virtualized); prescribing MVVM would add a
layer to hello.

## 5. What Lawh is

A **toolkit** (a library): the app calls Lawh, and the app owns the loop (`docs/architecture/010-using-lawh.md:43`).
Inversion of control is the line between library and framework: a framework calls you. Lawh keeps control with the
app because its first real users need it: Midad schedules its own fibers and work per frame, the gallery loads a
locale between events, tests drive the loop from a script. An **optional runner** (`runView` in plus.byn,
`App.run` in the kit) is a dozen lines of the same loop for apps that want nothing else; leaving it costs nothing,
because it is just the loop the app would write. Framework convenience, library contract.

## 6. Localization story

Keep L027 (`docs/laws/027-shown-text-is-catalog-or-verbatim.md`): every shown string is a catalog message or
explicitly verbatim. Change what the default spelling means:

- A **string literal** passed as a label is a **catalog key**: the catalog's message when there is one; else the
  literal itself, still run through the pseudo-locales (`en-XA`, `ar-XB`), so untranslated text is visible in a
  pseudo run and becomes translatable by adding a catalog entry, with no code change. Kit change: a third `Text`
  kind (`Text.literal`) and its miss path in `Catalogs.resolve` (`catalog.byn:444-447`): literal + `PseudoText.apply`,
  not `⟦id⟧`. The extractor (`tools/l10n`) collects literals from label positions.
- **`Text.raw(s)`** (alias of `Text.verbatim`) is only for user data: names, file names, `$"Hello, {name}!"`.
- With the Bayān literal conversion (§1, as for `Symbol`), a `string` variable passed as a label is a compile error,
  so user data cannot be "translated" by accident: the type system keeps L027 without anyone typing `Text`.
- Interpolated messages stay generated `Msg.greeting(name)` calls; a `t"Hello, {name}!"` literal is a later Bayān ask.

## 7. Recommendation and migration

**Take (a) now**, in the kit, additively; **(b) later** as a generator that emits (a); **not (c)** until Bayān frees
dropped values.

1. **Kit, additive (no breakage):** `Text.raw`, `Text.literal` + resolve miss path; `cls:`/`id:` defaults on every
   control maker; `ui.node(id)`; infallible `ui.addClass/removeClass/toggleClass`; typed actions (`for: action`) with
   `ui.action(e)` — as an `i64` ordinal (`Action.fromOrdinal`) until generic constraints exist; scoped builders
   (`ui.column(by: (ref b) => …)`) beside `ui.column(to:)`; `ui.swap(id, by:)`; `Ui.open()`; `App.run`. Missing
   controls: a `choice` (popup/segmented/radio group), select-without-focus on lists, hidden.
2. **Bayān asks** (coordination board): string-literal conversion for a library type; `@discardable` results (or
   builder methods returning `void`); `where A : struct`; enum payloads (or unions) for actions with data; capturing
   lambdas into `ref this` callees (BYN3002 case above).
3. **Dogfood:** port `demo/hello`, then the gallery; `scripts/demo-check.sh` goldens must not change.
4. **Deprecate, don't break:** `to:` parents and `Text.verbatim` keep working through 0.2.x; documented as the
   low-level layer from 0.3.

## 8. Hands-on

Open side by side: `examples/api-today/main.byn` and `examples/api-a/main.byn`; then `examples/api-a/plus.byn` (the
prototype layer, ~230 lines, what the kit would absorb).

```sh
bayan build examples/api-today/main.byn -o tmp/today
bayan build examples/api-a/main.byn -o tmp/api-a
s=tab,tab,tab,end,text:21,text:0a,tab,text:20,shift-tab,shift-tab,text:20,up,shift-tab,text:20,tab,tab,text:20
s=$s,shift-tab,down,shift-tab,shift-tab,shift-tab,shift-tab,shift-tab,shift-tab,text:20
tmp/today --fake-host "$s"; tmp/api-a --fake-host "$s"     # same lines as testdata/demo/api-today.txt
tmp/today; tmp/api-a                                        # the real windows, to try by hand
bash scripts/demo-check.sh                                  # gates both
```

Try: change a label in each; add a third checkbox in each; count the places you touched.
