# Lawh app API: the recommended shape (review of 019, 021, 022)

Status: **proposal**, 2026-12-19. Nothing here is decided until the owner answers D1–D4 (§7). Additive only: it does
not change in-flight work, today's `Ui`/`NodeId` calls, or the `examples/api-*` gates.

Inputs: 019 (needs and options a/b/c), 021 (shapes side by side), 022 (option d, built on 0.5.6), SPEC 0.5.7, and the
owner's earlier UI decisions (Oct 25: CSS profile, markup, retained vs immediate; Nov 1: `markup` blocks and `@element`).

## 1. Verdict

- The direction is right: retained tree, toolkit not framework, no MVU, typed actions, literals as catalog keys.
- (d) is the best of the four and is close to the hybrid chosen earlier: static retained structure, with only
  regions whose inputs changed updated.
- The gap: 019–022 do not use the `markup` block and `@element` structs the owner decided on Nov 1. (b) brings back an
  XML-like `.lwh` file, which was ruled out (Bayān markup is canonical; XML only through a one-way `bayan import`).
  Markup lowered inline is what (d) is missing, and it removes most of the Bayān asks.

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
| Commands shared by menu and button | Keep |

## 3. Drift from earlier decisions

| Decided | In 019–022 | Fix |
|---|---|---|
| `markup target { … }` + `@element` structs; an element lowers to a call; vocabularies from libraries (Nov 1) | Absent | Make it the surface over (d) (§4) |
| Bayān markup canonical; XML only via one-way `bayan import` (Oct 25) | (b) `.lwh` generator | Drop (b) |
| No `on` prefix for events or handlers (round 3) | `on-press` (b); "`on…:` as arguments" (022) | `for: .action` only |
| Units required (`24px`; bare `24` rejected) | `by: 24.0`, `at: 400.0, by: 320.0` | D4 (unit storage is integer-only in 0.5, SPEC §3.4) |
| Boolean naming rule (BYN5102) | `enabled:`, `ticked:`, `visible:` | Check whether it covers parameters and element fields (open since Oct 25 for `virtual`, `grows`) |
| Acronyms and abbreviations are whole words | `cls:` | `class:`, if `class` is not reserved |
| Typed everywhere | Classes are strings (`cls: "primary"`) | The CSS compiler emits the class names; `class: .primary` is checked, a typo is a compile error |

Stale facts in 019/021: "no enum payloads" (022 showed unions with payloads work); 0.5.7 `dyn` closures exist but do
not help builders (capturing a borrow is still BYN2821).

## 4. The shape: three layers

1. **L0, `Ui`/`NodeId`.** Today's calls, unchanged. The low-level layer.
2. **L1, (d) as a plain library.** Typed handles, keyed and virtual lists, tasks, commands, `begin`/`end` builders,
   `Cell` (TextCell/BoolCell until generics allow `Cell<T>`). No language change. This is what L2 lowers to.
3. **L2, `markup v { … }` inside `@element` structs.** The compiler lowers it **inline** to L1 `begin`/`end` calls,
   not to closures:
   - The body runs in the same frame, so a line can assign a handle to a field (removes the capturing-`ref` ask,
     BYN3002/BYN2821).
   - Lowering discards unused results (removes `let _ =` and the `@discardable` ask); no `(ref b) =>`.
   - The compiler knows which fields each attribute expression reads and generates a `sync` method per element
     (this is (b)'s generated binding layer, without `.lwh`). After each action, plain-field bindings are re-checked
     (one compare; the setter is a no-op when equal). A `switch`/`if` region is rebuilt only when its subject changes.
     `for` over a keyed list keeps row nodes.
   - `Cell` stays in L1 for state that bypasses actions (task progress, state shared between elements, timers).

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
    Field?   name     = null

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
                        Label greeting                           // binding: patched when `greeting` changes
                    case .settings:
                        Label "Settings" class: .heading
                        Checkbox "Word wrap" ticked: draft.wrap for: .toggleWrap
                        Checkbox "Autosave" ticked: draft.autosave for: .toggleAutosave
                        Choice ["Light", "Dark", "System"] selected: draft.theme for: .pickTheme
                        Button "Save" class: .primary enabled: !same(draft, as: saved) for: .save
                }
            }
        }
    }

    void act(ref this, ref View<Action> v, for Action a) uses alloc {
        switch a {
            case .showHello:          screen = .hello
            case .showSettings:       screen = .settings
            case .greet:              greeting = Msg.greeting(name?.text(in: v) ?? "")
            case .toggleWrap:         draft.wrap = !draft.wrap
            case .toggleAutosave:     draft.autosave = !draft.autosave
            case .pickTheme(let i):   draft.theme = i
            case .save:               saved = draft
        }
    }   // the runner then calls the generated sync(): one compare per binding
}
```

About 50 lines (today 189, (a) 111, (d) 158). The greeting goes through the catalog (`Msg.greeting`); the docs'
`Text.raw($"Hello, …")` cannot be translated. One new line form: `field = Element …`, sibling of the decided
`let x = Element …`.

Lists, one element in two modes:

```csharp
List rows: items key: it.id {                     // keyed, materialized: small lists
    Label it.title
    Button "Delete" for: .remove(it.id)
}
List rows: entries key: it.id virtual rowHeight: 24px {   // recycled rows over IRows: Midad, Dalil
    Label it.name class: .name
    Label it.size class: .size
}
```

## 5. Other improvements

1. **Tasks live as long as their node.** Dropping a region cancels its tasks through `scope` (as SwiftUI's `.task`),
   so stale results cannot arrive; Dalil's stale guards go away.
2. **Show/hide and Tabs before `swap`.** Live screens keep handles valid. 021 already lists `setHidden` and `ui.tabs`.
3. **Per-element actions.** Each `@element` has its own action union; the parent maps it with `for: .panel(it)`.
   Replaces 022's scoped actions without a global enum.
4. **Text field text stays in the widget** (read on demand) unless bound. Caret, IME and bidi state belong to the
   control: the Loom lesson.

## 6. Bayān asks, revised

| # | Ask | Removes |
|---|---|---|
| 1 | `markup` blocks and `@element`, lowered inline, with a generated `sync` | Builder capture asks, `@discardable`, `(ref b) =>`, `let _ =` |
| 2 | A string literal converts to `Text`; a `string` variable does not | `Text.literal(…)` |
| 3 | Generic structs constrained to unions (`View<A>`) | `View` per app |
| 4 | Generic methods with several instances | Monomorphic `TextCell`/`BoolCell`, one task type per app |
| 5 | Field-level borrows | Dalil's grid workaround (BYN3004/3005); independent of UI syntax |

Dropped from 021/022: enum payloads (they exist), `@discardable`, capturing `ref` in builders.

Fallback order if markup slips: ship L1 first (it needs none of the asks), then L2.

## 7. Decisions for the owner

| | Options | Recommendation |
|---|---|---|
| D1 surface | (a) markup over (d); (b) (d) builders only; (c) `.lwh` generator | **(a)** |
| D2 state | (a) plain fields re-checked per action, `Cell` for async/shared; (b) cells everywhere; (c) MVU | **(a)** |
| D3 events | `for: .action` only, no `on` prefix | **Yes** (existing decision) |
| D4 geometry units | (a) fixed-point integer unit, e.g. 1/64 pt; (b) ask Bayān for float-backed units; (c) keep `f64`, drop the units rule for UI | **(a)** |

## 8. Plan (no in-flight disruption)

1. Fix the stale facts in 019/021 (payloads, closures). Docs only.
2. Move (d)'s `plus.byn` into the kit as L1 in the phases 022 lists (handles, cells, keyed lists, tasks), plus
   `setHidden`, `tabs`, `choice`, focus-free `selectRow`, CSS-generated class names.
3. Spec `markup`/`@element` lowering (inline, generated `sync`) as a Bayān revision; build after the current wave.
4. Port `examples/api-d` to L2 as `examples/api-e`; the gates stay: `testdata/demo/api-today.txt` and byte-identical
   snapshots.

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
