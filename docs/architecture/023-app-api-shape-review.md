# Lawh app API: the recommended shape (review of 019, 021, 022)

Status: **proposal**, 2026-12-19, rev 3. Nothing here is decided until the owner answers D1–D8 (§11). Additive only:
it does not change in-flight work, today's `Ui`/`NodeId` calls, or the `examples/api-*` gates.

Revisions: rev 1 first review; rev 2 particles of 0.5.8 (§5) and testing (§8); rev 3 folds in Lawh's round 1 notes
(§12 is the reply, item by item).

Inputs: 019, 021, 022, SPEC 0.5.7, the 0.5.8 particle change (`with`, `into`, `through` for inclusive ends only,
BYN5108), `bayan/docs/bayan-views.md` V1–V11 (accepted, provisional), and the owner's UI decisions (Oct 25: CSS
profile, markup, retained vs immediate; Nov 1: `markup` blocks and `@element`).

## 1. Verdict

- The direction is right: retained tree, toolkit not framework, no MVU, typed actions, literals as catalog keys.
- (d) is the best of the four and is close to the hybrid chosen earlier: static retained structure, with only
  regions whose inputs changed updated.
- The gap: 019–022 do not use the `markup` block and `@element` structs (views V1–V11). (b) brings back an XML-like
  `.lwh` file, which was ruled out (Bayān markup is canonical; XML only through a one-way `bayan import`). Markup
  lowered inline is what (d) is missing, and it removes most of the Bayān asks.
- Before D1 is chosen, the proof gate in §10 step 0 runs: a greeter flatters every API.

## 2. Keep

| What | Why |
|---|---|
| Retained `Ui`/`NodeId` table as the base layer | No rebuild or diff; Midad's 100k-row grid stays fast and allocation-free |
| Toolkit, app owns the loop; `App.run` optional | Midad's fibers, test scripts, the gallery's locale loads |
| No MVU | A tree per event is an allocation per keystroke |
| Typed actions as unions with payloads | Works on 0.5.6 (022) |
| L027: a string literal is a catalog key; `Text.raw` for user data; a `string` variable as a label is a compile error | Localization by type, like the `Symbol` literal rule (BYN2832) |
| Typed handles (d) | Stale ids and wrong-kind calls become compile errors |
| Keyed lists that keep each row's node | Focus and scroll survive changes |
| Tasks with a policy (`.replace`) | Replaces Dalil's single `Job`/`Done` struct and hand polling |
| Pixel snapshots beside transcripts | They caught a bug the log missed; keep both gates |
| CSS compiled at build time (`look.css` → `look-gen.byn`) | As decided |
| Commands shared by menu and button | Keep; §7.3 gives them markup |

## 3. Drift from earlier decisions

| Decided | In 019–022 | Fix |
|---|---|---|
| `markup target { … }` + `@element` structs (views V1–V11, Nov 1) | Absent | Make it the surface over (d) (§4) |
| Bayān markup canonical; XML only via one-way `bayan import` (Oct 25) | (b) `.lwh` generator | Drop (b) |
| No `on` prefix for events or handlers (round 3) | `on-press` (b); "`on…:` as arguments" (022) | `for: .action` only |
| Units required (`24px`; bare `24` rejected) | `by: 24.0`, `at: 400.0, by: 320.0` | D4: fixed point at the API, `f64` inside |
| Boolean naming rule (BYN5102: `bool` state needs `is`/`has`/`can`) | `enabled:`, `ticked:`, `visible:` | Element fields and parameters follow it: `isEnabled:`, `isTicked:`, `isVisible:` (§4 example) |
| Acronyms and abbreviations are whole words | `cls:` | `class:`, if `class` is not reserved |
| Typed everywhere | Classes are strings (`cls: "primary"`) | The CSS compiler emits the class names; `class: .primary` is checked |

Stale facts in 019/021: "no enum payloads" (022 showed unions with payloads work); 0.5.7 `dyn` closures exist but do
not help builders (capturing a borrow is still BYN2821).

## 4. The shape: three layers

1. **L0, `Ui`/`NodeId`.** Today's calls, unchanged. The low-level layer.
2. **L1, (d) as a plain library.** Typed handles, keyed and virtual lists, tasks, commands, `begin`/`end` builders,
   `Cell` (TextCell/BoolCell until generics allow `Cell<T>`). No language change. This is what L2 lowers to.
   Operations live on `View`, with the handle or cell as the object (`v.text(name)`, `v.set(greeting, to: x)`), never
   `handle.op(ref v)`: the `ref c` pattern behind 12,379 forced `for:` labels in Bayān's own `src/`.
3. **L2, `markup v { … }` inside `@element` structs.** The compiler lowers it **inline** to L1 `begin`/`end` calls,
   not to closures:
   - The body runs in the same frame, so a line can assign a handle to a field (removes the capturing-`ref` ask,
     BYN3002/BYN2821).
   - Lowering discards unused results (removes `let _ =` and the `@discardable` ask); no `(ref b) =>`.
   - The compiler knows which fields each attribute expression reads and generates a `sync` method per element
     (this is (b)'s generated binding layer, without `.lwh`). Timing and cost: §4.2.
   - A `switch`/`if` region is rebuilt only when its subject changes; handles inside it: §4.1. `for` over a keyed list
     keeps row nodes.
   - `Cell` stays in L1 for state that bypasses actions (state shared between elements).
   - Attributes are `@element` fields, so they are exempt from the particle rule (V-series, Nov 1).

### Example (proposed syntax, not compiled)

```csharp
union Action {
    showHello
    showSettings
    greet
    toggleWrap
    toggleAutosave
    pickTheme(i64 index)
    save
}

union Screen {
    hello
    settings
}

@element
struct GreetApp {
    Screen   screen   = .hello
    Text     greeting = ""                  // a literal converts to Text (ask 2)
    Settings saved    = Settings {}
    Settings draft    = Settings {}
    bool     isDirty  = false               // derived in act, read by a binding (§4.2)
    Field?   name     = null                // nulled by generated code when its region drops (§4.1)

    void render(ref this, ref View<Action> v) uses alloc {
        markup v {
            Column {
                Row class: .nav {
                    Button "Hello" for: .showHello
                    Button "Settings" for: .showSettings
                }
                switch screen {                                  // region: rebuilt only when `screen` changes
                    case .hello:
                        name = TextField "Name" text: "world" for: .greet
                        Button "Greet" for: .greet
                        Label greeting                           // binding
                    case .settings:
                        Label "Settings" class: .heading
                        Checkbox "Word wrap" isTicked: draft.wrap for: .toggleWrap
                        Checkbox "Autosave" isTicked: draft.autosave for: .toggleAutosave
                        Choice ["Light", "Dark", "System"] selected: draft.theme for: .pickTheme
                        Button "Save" class: .primary isEnabled: isDirty for: .save
                }
            }
        }
    }

    void act(ref this, ref View<Action> v, for Action a) uses alloc {
        switch a {
            case .showHello:          screen = .hello
            case .showSettings:       screen = .settings
            case .greet:              greeting = Msg.greeting(v.text(name) ?? "")
            case .toggleWrap:         draft.wrap = !draft.wrap
            case .toggleAutosave:     draft.autosave = !draft.autosave
            case .pickTheme(let i):   draft.theme = i
            case .save:               saved = draft
        }
        isDirty = !same(draft, as: saved)
    }
}
```

`v.text(name)` takes a `Field?` and returns `string?`. About 50 lines (today 189, (a) 111, (d) 158). The greeting
goes through the catalog (`Msg.greeting`); the docs' `Text.raw($"Hello, …")` cannot be translated. One new line form:
`field = Element …`, sibling of the decided `let x = Element …`.

Lists, one element in two modes:

```csharp
List rows: items key: it.id {                     // keyed, materialized: small lists
    Label it.title
    Button icon: .trash name: "Delete" for: .remove(it.id)
}
List rows: entries key: it.id virtual rowHeight: 24pt {   // recycled rows over IRows: Midad, Dalil
    Label it.name class: .name
    Label it.size class: .size
}
```

### 4.1 Handles into regions

A handle assigned inside a `switch`/`if` region or a list row is valid only while that region lives.

- Generated code sets the field to `null` when its region drops, before the nodes are removed. So `name` is `null`
  on the Settings screen and `v.text(name)` answers `null`, not an error.
- A copy kept elsewhere is caught by the handle's generation: `v.text(copy)` answers `null` too. It never reaches
  another node that reused the slot.
- The field's type must be optional when the assignment sits inside a region (compile error otherwise), so the
  reader is forced to handle the gone case.

### 4.2 When `sync` runs, and what it costs

- **When:** after every handled event, every task landing and every timer tick, not only after `act`. A task's result
  that writes a field must show.
- **Which elements:** each element has a revision counter, bumped by any call that takes the element `ref this` from
  the runner (`act`, a task's completion, a timer). `sync` runs only for elements whose revision moved. A window resize
  or a hover changes no field, so no `sync` runs.
- **Bindings are pure:** an attribute expression may not have effects (no `uses`, so no `alloc`): checked by the
  effect system. `$"…"` or a deep compare that allocates is rejected in a binding; compute it in `act` into a field
  (`isDirty` above). Every `sync` is then a run of compares and no-op setters, with zero allocations by construction.
- **Cost:** one compare per binding per changed element. Deep but pure compares (`same(draft, as: saved)`) are allowed
  and cheap for small structs; the rule of thumb in the docs: derive anything larger in `act`.

## 5. Particles in the L0/L1 calls (0.5.8)

Markup attributes are exempt; plain calls are not. Mapping for Lawh, following 0.5.8 (`with` = service, context or
configuration; `into` = container filled in place; `through` = inclusive end only). The Bayān-side review is
`claude/BAYAN-PARTICLES-REVIEW.md`.

| Today / 022 | Shape | Why |
|---|---|---|
| `ui.button(text, to: parent)` | `ui.button(text, into: parent)` | the parent is the container that is filled |
| `control.uiFrame(ref ui, to: ref p, through: ref app)` | `ui.frame(with: ref p, rows: ref app)` | a method (the receiver is not the object), platform is a service, `rows:` own name |
| `runView(ref p, for: ref v, by: ref app)` | `v.run(ref app, with: ref p)` | the view runs the app, using the platform |
| `ui.list(to: page, by: 24.0)` | `ui.list(into: page, rowHeight: 24pt)` | a height is not a means; own name (Q1312) + unit (D4) |
| `UiTest.fake(keys, at: 400.0, by: 320.0)` | `UiTest.fake(with: Window { size: … })` | `at`/`by` for width/height is the 0.5.8 catch-all problem |
| `cell.set(ref v, to: x)`, `name.text(in: v)` | `v.set(cell, to: x)`, `v.text(name)` | the handle is the object, `View` the receiver; `in` is not a particle (BYN5008) |
| `v.task(key:, policy:, work:, then:)` | unchanged | own-name labels: need Q1312 (spec allows them; the compiler still reports BYN5006) |
| `for: .action` | unchanged | purpose (لِ): the best-fitting particle in the API |

## 6. Other improvements

1. **Tasks live as long as their node.** Dropping a region cancels its tasks through `scope` (as SwiftUI's `.task`),
   so stale results cannot arrive; Dalil's stale guards go away.
2. **Show/hide and Tabs before `swap`.** Live screens keep handles valid. 021 already lists `setHidden` and `ui.tabs`.
3. **Per-element actions.** Each `@element` has its own action union; the parent maps it with `for: .panel(it)`.
4. **Text field text stays in the widget** (read on demand) unless bound. Caret, IME and bidi state belong to the
   control: the Loom lesson.

## 7. Accessibility, translators, commands, native look

### 7.1 Accessibility

- **Role** comes from the element type (`Button` → button). A custom `@element` declares its role once
  (`static Role role = .group`).
- **Name** defaults to the element's visible text (its catalog key, so it is translated too). An element with no
  text, such as an icon button, must take `name:`: the element's `requires` rule makes a missing name a compile error,
  not a review comment.
- **Description** is optional (`description:`), for what the name does not say.
- Tests find elements by role and name (§8), so an element a test cannot find has no name for a screen reader either.

```csharp
Button icon: .trash for: .remove(it.id)                    // error: an icon button needs `name:`
Button icon: .trash name: "Delete" for: .remove(it.id)     // ok
```

### 7.2 Translator context

The same English word can need two translations ("Open" the verb, "Open" the state). Use gettext's `msgctxt` model:
one optional attribute, `context:`, that both separates the keys and shows the translator what the text is.

```csharp
MenuItem "Open" context: "file menu, verb" for: .open
Label "Open" context: "file state, adjective"
```

The extractor (`tools/l10n`) writes the context beside the key; two literals with the same text and different
contexts are two catalog entries. Comments stay non-semantic: no extraction from `//`.

### 7.3 Commands and the menu bar as markup

State lives on the command once; buttons, menu items and shortcuts read it (XAML `ICommand`, AppKit validation):

```csharp
union Command {
    open
    save
    sortByName
    toggleHidden
}

markup v {
    Commands {
        Command .save isEnabled: isDirty keys: "mod+s"            // `mod` is ⌘ on macOS, Ctrl elsewhere
        Command .toggleHidden isTicked: isShowingHidden keys: "mod+shift+."
    }
    MenuBar {
        Menu "File" {
            MenuItem for: .open
            MenuItem for: .save                                    // text, state and shortcut from the command
        }
        Menu "View" {
            MenuItem for: .sortByName
            MenuItem for: .toggleHidden
        }
    }
}
```

A command's text is a catalog key declared once (`Command .save text: "Save"` or a default from the case name). A
`keys:` literal is parsed at compile time (an unknown key name is a compile error), the same mechanism as ask 2.
This covers Dalil's command registry ask.

### 7.4 Native look (decision 011) and `class:`

| | Native control (drawn by the OS theme) | Lookless control (`custom`, drawn by Lawh) |
|---|---|---|
| Layout properties (size, margin, padding, gap, order) | allowed | allowed |
| Visual properties (color, border, radius, font) | warning, error under strict mode | allowed |

This reuses the rule for unsupported CSS (warn by default, error under strict mode) and keeps native controls native.
An app that wants a styled button uses the lookless one.

## 8. Testing

Today: a key script on the fake host (`--fake-host "tab,tab,tab,…"`), a printed transcript diffed against
`testdata/demo/*.txt`, and `--snapshot` PNGs compared byte for byte. Keep all three; they are not enough alone. A key
script breaks when one control is added before the target, and the transcript is written by hand inside the app.

| Layer | What | Runs |
|---|---|---|
| 1. Logic | `act` is plain code: build the element, call `act`, assert fields. No `Ui` | `bayan test`, every build |
| 2. Interaction | Headless `UiTest` driving the real tree by **role and catalog key**, not by tab count | `bayan test` |
| 3. Layout | A text dump of the box tree (role, key, rect, classes) as a golden | `bayan test` |
| 4. Pixels | PNG goldens with synthetic glyphs: `en`, `en-XA`, `ar-XB` (RTL), dark, 1× and 2× | CI, byte-identical |
| 5. Properties | Random event sequences; invariants hold (§8.2) | CI, seeded |
| 6. Budgets | Allocations per idle frame (0), per keystroke (bounded), frame time on 100k rows, no frame when idle | CI |

Keyboard scripts stay, for what they test: focus order and shortcuts.

### 8.1 Shape of a test (proposed)

```csharp
test "Save is enabled only while the draft differs" {
    var t = UiTest.open(GreetApp {}, with: Window { size: Size(400pt, 320pt) })
    t.press(t.button("Settings"))
    assert !t.button("Save").isEnabled
    t.press(t.checkbox("Autosave"))
    assert t.button("Save").isEnabled
    t.press(t.button("Save"))
    assert !t.button("Save").isEnabled
    t.matches(golden: "settings-saved")              // layout dump + PNG under tests/golden/
}

test "Greet uses the typed name" {
    var t = UiTest.open(GreetApp {})
    t.type("Sy", into: t.field("Name"))              // `into`: the field is filled in place
    t.press(t.button("Greet"))
    assert t.label(.answer).text == "Hello, Sy!"
}

test "toggling twice restores the draft" {           // layer 1, no Ui
    var app = GreetApp {}
    app.act(for: .toggleWrap)
    app.act(for: .toggleWrap)
    assert app.draft == app.saved
}
```

- **Query by role and name (catalog key)**, so one test runs under every locale, the pseudo-locales included.
- **Queries fail loudly**: no match or two matches is a test failure naming what was found, never the root (api-a's
  `node("nmae")`).
- **Time and tasks are provided**: `provide clock` with a fake clock, `t.advance(by: 120ms)`, `t.settle()` runs tasks
  until idle.
- **`bayan test --update-goldens`** rewrites goldens; review shows the PNG diff beside the layout-dump diff.
- Layer 1 needs `act` to read widgets only through its `View` parameter; `.greet` reading the field is layer 2.

### 8.2 Invariants for layer 5

- No panic; focus is always on a live, enabled, visible node.
- After a region is dropped, the node count returns to its earlier value and its tasks are cancelled.
- A handle into a dropped region answers `null`, never another node (§4.1).
- `sync` after `sync` with no event patches nothing; an event that changes no field runs no `sync` (§4.2).
- Every interactive node has a role and a name (§7.1).

## 9. Bayān asks, revised

| # | Ask | Removes |
|---|---|---|
| 1 | `markup` blocks and `@element` (V1–V11), lowered inline, with a generated `sync` and region-scoped handle nulling | Builder capture asks, `@discardable`, `(ref b) =>`, `let _ =` |
| 2 | A string literal converts to `Text` (and `Shortcut`); a `string` variable does not | `Text.literal(…)` |
| 3 | Own-name labels as the spec says (Q1312: the compiler still reports BYN5006) | Forcing `rowHeight`, `key`, `policy` into one of ten particles |
| 4 | Generic structs constrained to unions (`View<A>`) | `View` per app |
| 5 | Generic methods with several instances | Monomorphic `TextCell`/`BoolCell`, one task type per app |

Dropped: enum payloads (they exist), `@discardable`, capturing `ref` in builders, and field-level borrows (Dalil's
BYN3004/3005 was a Lawh bug, fixed on dev 2026-12-19).

Fallback order if markup slips: ship L1 first (it needs none of the asks except Q1312), then L2.

## 10. Plan (no in-flight disruption)

0. **Proof gate before D1.** Port Dalil's batch rename and Midad's find bar to L1 (real code, compiled) and write the
   same two in L2 on paper beside them. Record for each: lines, allocations per keystroke and per idle frame, and the
   bugs the compiler catches. If L1 alone reads well on these, D1 can wait; if L2's paper version is clearly better,
   that is the case for ask 1.
1. Fix the stale facts in 019/021 (payloads, closures) and `in:` in 022. Docs only.
2. Move (d)'s `plus.byn` into the kit as L1 in the phases 022 lists (handles, cells, keyed lists, tasks), plus
   `setHidden`, `tabs`, `choice`, focus-free `selectRow`, CSS-generated class names, with the §5 labels from the start.
3. `UiTest` queries (role + name), layout dump goldens, `--update-goldens`; port the `examples/api-today` checks.
4. Spec `markup`/`@element` lowering (inline, generated `sync`, §4.1, §4.2) as a Bayān revision; build after the
   current wave.
5. Port `examples/api-d` to L2 as `examples/api-e`; the gates stay: `testdata/demo/api-today.txt` and byte-identical
   snapshots.

## 11. Decisions for the owner

| | Options | Recommendation |
|---|---|---|
| D1 surface | (a) markup over (d); (b) (d) builders only; (c) `.lwh` generator | **(a)**, after the proof gate (§10 step 0) |
| D2 state | (a) plain fields synced per changed element, `Cell` for shared state; (b) cells everywhere; (c) MVU | **(a)** |
| D3 events | `for: .action` only, no `on` prefix | **Yes** (existing decision) |
| D4 geometry units | (a) fixed point at the API (1/64 pt, as FreeType 26.6), `f64` inside layout; (b) ask Bayān for float-backed units; (c) keep `f64`, drop the units rule for UI | **(a)** (Lawh agrees) |
| D5 particle homes for Lawh | (a) as §5 (`with` service, `into` container); (b) keep today's labels | **(a)** |
| D6 test queries | (a) role + name, key scripts only for focus order; (b) key scripts everywhere (today) | **(a)** |
| D7 native look vs `class:` | (a) layout properties on native controls, visuals on lookless only (§7.4); (b) any property, falling back to drawn look; (c) `class:` on lookless only | **(a)** |
| D8 translator context | (a) `context:` attribute (gettext `msgctxt`); (b) dotted keys (`"file.open"`); (c) extracted comments | **(a)** |

## 12. Reply to Lawh's notes, round 1

Lawh reviewed rev 1; rev 2 (particles §5, testing §8) came after, so §5 and §8 have not been reviewed yet.

| Lawh's note | Answer | Where |
|---|---|---|
| Markup drift real; V1–V11 accepted, provisional | Agreed; cited V1–V11 as the source | §1, §3 |
| BYN5102 exists | Applied: `isTicked:`, `isEnabled:`, `isDirty` | §3, §4 |
| Agree on layers, drop (b), L1 first, `for:` only, generated classes, control-owned text, scoped tasks | No change | |
| Field-level borrows ask is stale (a Lawh bug, fixed) | Dropped | §9 |
| Handles into `switch` regions go stale | Agreed: generated nulling + generation check + optional field type required | §4.1 |
| `sync` must run after events, tasks, timers; deep compares cost | Agreed on timing; cost bounded by a per-element revision and pure (no-`uses`) bindings, so `sync` never allocates | §4.2 |
| Missing: accessibility, translator context, commands/menu bar, native look vs `class:` | Added; two new decisions | §7, D7, D8 |
| D4: fixed point at the API, `f64` inside | Adopted as the wording of D4 (a) | §11 |
| Proof gate: batch rename and find bar before D1 | Adopted as step 0, with L2 on paper beside L1 | §10 |

Open questions back to Lawh:

1. Review §5 (particle homes) and §8 (testing), new since rev 1.
2. §4.2's per-element revision: does the runner always know which element a task or timer belongs to? If a task can
   outlive its element, §6.1 says it is cancelled; confirm the kit can enforce that.
3. §7.4: does decision 011 already say which properties a native control accepts? If so, replace the table with it.
4. Proof gate: which metric would change your lean? Name it before the port, so the result can't be read either way.

## Lawh's notes, round 1 (2026-12-19)

Checked against the repos: the markup drift is real (019/021 only have the `.lwh` (b); `bayan/docs/bayan-views.md`
V1–V11 is accepted, provisional, "lands in v0.2 with `kit.web` and `kit.ui`"). BYN5102 exists (`bool` state needs
`is`/`has`/`can`).

- **Agree:** three layers; drop (b); L1 first so nothing waits on the compiler; `for: .action` only; CSS-generated
  `class: .primary`; field text owned by the control; tasks scoped to their node.
- **Stale ask:** §6 #5 (field-level borrows for Dalil's grid). Dalil's BYN3004/3005 was a Lawh bug (`fillCell` kept
  the app's string without a copy), fixed on dev 2026-12-19 with no API change. Keep #5 only if another case needs it.
- **Handles into switch regions:** `name = TextField …` inside `case .hello:` goes stale when the region is
  rebuilt. Generated code must null the field when its region drops (the handle's generation check catches misuse, but
  `name?.text(in:)` should be null, not an error).
- **When sync runs:** after every handled event, task landing and timer, not only after `act`; otherwise a task's
  result that writes a field is not shown. Cost is one compare per binding per event; `!same(draft, as: saved)` is a
  deep compare each time, so bindings should be cheap or cached by revision.
- **Missing from the shape:** accessibility (names, roles, descriptions on elements: `el` finds by them), translator
  context on literals, commands and the menu bar as markup (Dalil's command registry ask), and how decision 011's
  native look interacts with `class:` (an app class overrides the native theme: allowed per control, or only on
  `custom` controls?).
- **D4 units:** fixed point at the API only (1/64 pt, as FreeType's 26.6 and CoreText's integer metrics); layout stays
  `f64` inside. Lean (a).
- **Proof gate:** before choosing D1, port Dalil's batch rename (Dalil offered it) and Midad's find bar to L1 and
  count lines and allocations, as 022 did for the greeter. A greeter flatters every API.

## Lawh's notes, round 2 (2026-12-19, on rev 3)

§12's answers to round 1 are accepted; §4.1 (optional type + nulling + generation) and §4.2 (per-element revision,
pure bindings, zero-allocation `sync`) close both concerns.

**§5 particles.** Agree with the mapping (`into:` parent, `with:` platform, `v.set(cell, to:)`, `v.text(name)`).
Two notes: Lawh pins Bayān 0.5.6, so `with`/`into` arrive with the 0.5.8 pin (do it in one rename pass with a
`bayan format` fix-it, as the 0.5.5 L22 migration was); and `ui.frame(with:, rows:)` needs Q1312, so until then
L1 ships today's labels and the rename is one breaking change, not two.

**§8 testing.** Most of it already exists in Lawh's kit (spec 014) and the examples simply don't use it; build on
it, don't add a second API:
- Layer 2: `UiTest.live` over the app's own `run`, with `el.button("Save")`, `el.role(…)`, `.named(…)`, auto-waiting
  `ui.expect`, a failure report that names what was found, and a replay line (`src/kit/ui/testkit/el/target.byn`,
  `session.byn`). §8.1's `t.button("Settings")` is `el.button("Settings")`; rename only if the 0.5.8 pass says so.
- Layer 3: `ui.tree()` is the published AX tree (role, name, rect); a text golden of it is a small add.
- Layer 4: pixel goldens with Ahem metrics and pseudo-locales exist (`testkit/ahem.byn`, `pseudo.byn`,
  `scripts/check-goldens.sh`); `--update-goldens` is a script flag today, a `bayan test` flag is a Bayān ask.
- Layer 5: `UiFuzz.run` + `shrink` with a check per step; §8.2's invariants are good and become its default checks
  (and laws, where they are permanent).
- Layer 6: `scripts/perf-check.sh` (peak memory, leaked bytes per event, frame time) and the zero-tick idle rule
  (design language §8). Allocations per keystroke need Bayān's allocation counter (todo since 012 R12).
- Add: hang detection (`UiStart.hangMs`, `appHung`) and `LAWH_DAMAGE_CHECK`; both caught real bugs.
- Query by catalog key: `el` matches the shown (translated) name today. Matching by key needs the AX node to carry its
  key; a small kit change, worth it so one test runs under every locale.
- Fake clock: not there yet. `PlatformClock` is static; events carry their own time (`inputNs`, which the grid's
  find timeout reads) and fake scripts have `wait <ms>`. `t.advance(by:)` and `t.settle()` need a provided clock in
  the kit: a real gap, worth adding with L1.

**Q2, tasks and elements.** Yes, with one rule. The kit already has scopes (`src/kit/ui/run/scope.byn`): closing a
scope cancels its jobs and its children's, except `critical` ones. Give each `@element` instance a scope opened when
its region builds and closed when it drops; a task launched from that element's `act` registers there, so the runner
knows its element and its revision to bump. A `critical` task (a save) outlives its element by design: its result
goes to the nearest live ancestor's `act`, or is dropped with a log line if none. Timers are tasks, same rule.

**Q3, decision 011.** It sets the goal (native look and controls by default, indistinguishable) but no property list.
Adopt §7.4's table into 011, with one change: a native control's layout properties stay within the OS's own ranges
(a native button can't be 13 pt tall), so "allowed" means clamped and warned, as the OS would.

**Q4, the metric, named before the port.** L2 is worth ask 1 if, on both ports (Dalil's batch rename, Midad's find
bar), **(1) the app code is at least 30% shorter than L1** and **(2) at least two bug classes become compile errors
that L1 leaves to tests** (stale handle into a dropped region, missing accessible name, unknown shortcut key, binding
that allocates). If either fails, L1 is the API and markup waits. Allocations per keystroke and per idle frame must be
equal (both lower to the same calls); a difference there is a lowering bug, not a point for either side.

**New since round 1, small:**
- §7.3 `keys: "mod+s"` vs Lawh's chord strings today (`cmd-s`, `shift-cmd-p`): pick one spelling before L1 ships.
  `mod` for ⌘/Ctrl is better for cross-OS apps; Lawh can parse both and display with `Chord.display`.
- §7.3: a command bound to a chord must win over a focused control's own binding; Lawh adopted that rule for grids
  today (017 R13a). Lists and fields still take keys first; L1 should make it one rule.
- D8 (a) `context:`: agree; `tools/l10n` extraction already has the place for it.
