# Lawh app API: the recommended shape (review of 019, 021, 022)

Status: **answered** by the owner (decision 013: D2–D10 yes, D1 waits on the gate with the criterion fixed), 2026-12-19, rev 5 (rev 4 + round 3: D10 amended, owner agrees with the push-back). Nothing here is decided until the owner answers D1–D10 (§11). Additive
only: it does not change in-flight work, today's `Ui`/`NodeId` calls, or the `examples/api-*` gates.

Revisions: rev 1 first review; rev 2 particles of 0.5.8 (§5) and testing (§8); rev 3 Lawh's round 1 notes; rev 4
Lawh's round 2 notes (§12): proof-gate criterion, element scopes, key routing, testing on the existing kit, one
rename pass.

Inputs: 019, 021, 022, SPEC 0.5.7, the 0.5.8 particle change (`with`, `into`, `through` for inclusive ends only,
BYN5108), `bayan/docs/bayan-views.md` V1–V11 (accepted, provisional), decision 011 (native look), spec 014 (test
kit), 017 R13a (grid key routing), and the owner's UI decisions (Oct 25: CSS profile, markup, retained vs immediate;
Nov 1: `markup` blocks and `@element`).

## 1. Verdict

- The direction is right: retained tree, toolkit not framework, no MVU, typed actions, literals as catalog keys.
- (d) is the best of the four and is close to the hybrid chosen earlier: static retained structure, with only
  regions whose inputs changed updated.
- The gap: 019–022 do not use the `markup` block and `@element` structs (views V1–V11). (b) brings back an XML-like
  `.lwh` file, which was ruled out. Markup lowered inline is what (d) is missing.
- L1 ships first and stands on its own. L2 (markup) is asked of Bayān only if it passes the proof gate (§10 step 0),
  whose criterion is fixed before the port.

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
| `markup target { … }` + `@element` structs (V1–V11, Nov 1) | Absent | Make it the surface over (d) (§4) |
| Bayān markup canonical; XML only via one-way `bayan import` (Oct 25) | (b) `.lwh` generator | Drop (b) |
| No `on` prefix for events or handlers | `on-press` (b); "`on…:` as arguments" (022) | `for: .action` only |
| Units required (`24px`; bare `24` rejected) | `by: 24.0`, `at: 400.0, by: 320.0` | D4: fixed point at the API, `f64` inside |
| Boolean naming (BYN5102) | `enabled:`, `ticked:`, `visible:` | `isEnabled:`, `isTicked:`, `isVisible:` |
| Acronyms and abbreviations are whole words | `cls:` | `class:`, if `class` is not reserved |
| Typed everywhere | `cls: "primary"` | CSS compiler emits class names; `class: .primary` is checked |

Stale facts in 019/021: "no enum payloads" (022 showed they work); 0.5.7 `dyn` closures do not help builders
(capturing a borrow is still BYN2821).

## 4. The shape: three layers

1. **L0, `Ui`/`NodeId`.** Today's calls, unchanged.
2. **L1, (d) as a plain library.** Typed handles, keyed and virtual lists, tasks, commands, `begin`/`end` builders,
   `Cell` (TextCell/BoolCell until generics allow `Cell<T>`). No language change. Operations live on `View`, with
   the handle or cell as the object (`v.text(name)`, `v.set(greeting, to: x)`), never `handle.op(ref v)`.
3. **L2, `markup v { … }` inside `@element` structs.** Lowered **inline** to L1 `begin`/`end` calls, not closures:
   - The body runs in the same frame, so a line can assign a handle to a field (no capturing `ref`).
   - Lowering discards unused results (no `let _ =`, no `@discardable`, no `(ref b) =>`).
   - The compiler knows which fields each attribute reads and generates a `sync` per element (§4.2).
   - A `switch`/`if` region is rebuilt only when its subject changes (§4.1). `for` over a keyed list keeps row nodes.
   - `Cell` stays in L1 for state shared between elements.
   - Attributes are `@element` fields, so they are exempt from the particle rule.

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

`v.text(name)` takes a `Field?` and returns `string?`. About 50 lines (today 189, (a) 111, (d) 158), but a greeter
flatters every API; the real count comes from §10 step 0. One new line form: `field = Element …`, sibling of the
decided `let x = Element …`.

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

- Generated code sets the field to `null` when its region drops, before the nodes are removed.
- A copy kept elsewhere is caught by the handle's generation: `v.text(copy)` answers `null`, never another node.
- The field's type must be optional when the assignment sits inside a region (compile error otherwise).

### 4.2 When `sync` runs, and what it costs

- **When:** after every handled event, task landing and timer tick.
- **Which elements:** each element has a revision counter, bumped by any call that takes it `ref this` from the
  runner (`act`, a task's completion, a timer). `sync` runs only where the revision moved. Resize and hover run none.
- **Bindings are pure:** no `uses`, so no `alloc`; checked by the effect system. Anything that allocates is computed
  in `act` into a field (`isDirty`). Every `sync` is compares and no-op setters, zero allocations by construction.
- **Cost:** one compare per binding per changed element. Rule of thumb in the docs: derive anything large in `act`.

### 4.3 Element scopes, tasks and timers

Built on the kit's scopes (`src/kit/ui/run/scope.byn`): closing a scope cancels its jobs and its children's, except
`critical` ones.

- Each `@element` instance gets a scope, opened when its region builds and closed when it drops.
- A task or timer launched from that element's `act` registers in its scope, so the runner knows which element's
  revision to bump when it lands.
- A non-critical task whose element drops is cancelled; its result never arrives (Dalil's stale guards go away).
- A `critical` task (a save) outlives its element by design. **It captures the action-mapping chain at launch** (the
  parents' `for: .panel(it)` maps up to the root), because the ancestor's `act` takes its own action union, not the
  child's. On landing, the result is mapped up to the nearest live ancestor and delivered to its `act`; if none is
  live, it is dropped with a log line.

## 5. Particles in the L0/L1 calls (0.5.8)

Markup attributes are exempt; plain calls are not. `with` = service, context or configuration; `into` = container
filled in place; `through` = inclusive end only. Bayān-side review: `claude/BAYAN-PARTICLES-REVIEW.md`.

| Today / 022 | Shape | Why |
|---|---|---|
| `ui.button(text, to: parent)` | `ui.button(text, into: parent)` | the parent is the container that is filled |
| `control.uiFrame(ref ui, to: ref p, through: ref app)` | `ui.frame(with: ref p, rows: ref app)` | platform is a service; `rows:` own name (Q1312) |
| `runView(ref p, for: ref v, by: ref app)` | `v.run(ref app, with: ref p)` | the view runs the app, using the platform |
| `ui.list(to: page, by: 24.0)` | `ui.list(into: page, rowHeight: 24pt)` | own name (Q1312) + unit (D4) |
| `UiTest.fake(keys, at: 400.0, by: 320.0)` | `UiTest.fake(with: Window { size: … })` | `at`/`by` for width/height is the catch-all problem |
| `cell.set(ref v, to: x)`, `name.text(in: v)` | `v.set(cell, to: x)`, `v.text(name)` | handle is the object, `View` the receiver; `in` is not a particle |
| `v.task(key:, policy:, work:, then:)` | unchanged | own-name labels: need Q1312 |
| `for: .action` | unchanged | purpose (لِ) |

**Migration: one breaking change, not two.** Lawh pins Bayān 0.5.6. L1 ships with today's labels. The rename happens
once, when the pin moves to 0.5.8 and Q1312 has landed, in one pass with a `bayan format` fix-it (as the 0.5.5 L22
migration was).

## 6. Other improvements

1. **Tasks live as long as their element** (§4.3).
2. **Show/hide and Tabs before `swap`.** Live screens keep handles valid. 021 already lists `setHidden` and `ui.tabs`.
3. **Per-element actions.** Each `@element` has its own action union; the parent maps it with `for: .panel(it)`.
4. **Text field text stays in the widget** (read on demand) unless bound. Caret, IME and bidi state belong to the
   control (the Loom lesson).

## 7. Accessibility, translators, commands, native look

### 7.1 Accessibility

- **Role** comes from the element type. A custom `@element` declares it once (`static Role role = .group`).
- **Name** defaults to the visible text (its catalog key, so translated too). An element with no text must take
  `name:`, by a `requires` rule. L1's `ui.iconButton(…)` carries the same rule, so this is not an L2-only win.
- **Description** is optional (`description:`).
- Tests find elements by role and name (§8): an element a test cannot find has no name for a screen reader either.

```csharp
Button icon: .trash for: .remove(it.id)                    // error: an icon button needs `name:`
Button icon: .trash name: "Delete" for: .remove(it.id)     // ok
```

### 7.2 Translator context

gettext's `msgctxt` model: one optional attribute, `context:`, that separates keys and tells the translator what the
text is. `tools/l10n` already has the place for it.

```csharp
MenuItem "Open" context: "file menu, verb" for: .open
Label "Open" context: "file state, adjective"
```

Two literals with the same text and different contexts are two catalog entries. No extraction from `//`.

### 7.3 Commands, the menu bar and key routing

State lives on the command once; buttons, menu items and shortcuts read it:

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

- A command's text is a catalog key declared once (`text: "Save"`, or a default from the case name).
- **Spelling (D9):** `mod+s`. Lawh's current `cmd-s` / `shift-cmd-p` parse as a deprecated alias for one release and
  go in the 0.5.8 rename pass. Shown with `Chord.display`. A `keys:` literal is parsed at compile time through ask 2
  (a literal converts to `Shortcut`), so an unknown key name is a compile error in L1 and L2 alike.
- **Key routing (D10), one rule for grids, lists and fields:**
  1. **Modifier tier: commands first.** ⌘ chords on macOS; Ctrl chords on Windows and Linux; F-keys everywhere. A
     command bound to one wins over the focused control (extends 017 R13a beyond grids).
     - Exception: on Windows and Linux, a Ctrl+Alt chord that produces a character on the current layout (AltGr)
       goes to the control first. A `keys:` literal of `mod+alt+<letter or digit>` warns at compile time.
     - On macOS `mod` is ⌘ only; Ctrl chords stay with the control (Emacs-style editing: ⌃A, ⌃E).
     - A `keys:` literal that equals one of the OS's standard editing chords (⌘←, Ctrl+←, ⌥⌫…) warns at compile time:
       binding it takes that edit away from every field.
  2. **Everything else: control first, then bubble.** Plain keys, ⇧, ⌥ on macOS, Ctrl on macOS, Escape, Enter
     and Tab go to the focused control. If it doesn't use the key, the key goes to its parents, then to commands.
     A plain-key command (Dalil's Space for Quick Look) is a fallback: it fires on a list and never takes typing
     from a field.
  3. **Editing keys are commands.** Copy, cut, paste, undo, redo and select-all are built-in commands in the
     modifier tier that act on the focused control (AppKit's first responder). Each control implements them
     once, instead of keeping its own key table; the native Edit menu needs this anyway. New kit work: fields
     move off their per-OS key tables, and the grid gains ⌘C.

This covers Dalil's command registry ask.

### 7.4 Native look (decision 011) and `class:`

Adopted into 011, which sets the goal (native by default, indistinguishable) but listed no properties:

| | Native control (drawn by the OS theme) | Lookless control (`custom`, drawn by Lawh) |
|---|---|---|
| Layout properties (size, margin, padding, gap, order) | allowed, **clamped to the OS's ranges** | allowed |
| Visual properties (color, border, radius, font) | warning, error under strict mode | allowed |

- Clamping happens **at runtime**, because the ranges differ by OS and version (a native button can't be 13 pt tall).
- The compile-time warning covers literal values only; a clamp at runtime logs once per control and property.
- An app that wants a styled button uses the lookless one.

## 8. Testing

**Build on the kit (spec 014); don't add a second API.** Most layers already exist; the examples just don't use them.
Today's key scripts, hand-written transcripts and byte-identical `--snapshot` PNGs stay as gates.

| Layer | What | Exists today | Gap |
|---|---|---|---|
| 1. Logic | Build the element, call `act`, assert fields; no `Ui` | plain `bayan test` | `View.detached()` for `act`'s parameter |
| 2. Interaction | `UiTest.live` over the app's own `run`; `el.button(…)`, `el.role(…).named(…)`, auto-waiting `ui.expect`, failure report naming what was found, replay line | `testkit/el/target.byn`, `session.byn` | **match by catalog key** (the AX node must carry its key) |
| 3. Layout | Text golden of `ui.tree()` (the published AX tree: role, name, rect) | `ui.tree()` | the golden writer (small) |
| 4. Pixels | Ahem metrics, pseudo-locales (`en-XA`, `ar-XB`), dark, 1×/2× | `testkit/ahem.byn`, `pseudo.byn`, `scripts/check-goldens.sh` | `--update-goldens` as a `bayan test` flag (ask 6) |
| 5. Properties | `UiFuzz.run` + `shrink`, a check per step; §8.2 as default checks (laws where permanent) | `UiFuzz` | the default checks |
| 6. Budgets | Peak memory, leaked bytes per event, frame time on 100k rows, zero ticks when idle | `scripts/perf-check.sh`, design language §8 | allocations per keystroke (ask 7) |
| 7. Liveness | Hang detection (`UiStart.hangMs`, `appHung`), `LAWH_DAMAGE_CHECK` | both; both caught real bugs | turn on in every `UiTest.live` run |

Two real gaps, built with L1:
- **Query by catalog key**, so one test runs under every locale, pseudo-locales included. `el` matches the shown
  (translated) name today.
- **A provided clock.** `PlatformClock` is static; events carry `inputNs` and fake scripts have `wait <ms>`.
  `provide clock` with a fake, plus `t.advance(by:)` and `t.settle()` (runs tasks until idle).

Keyboard scripts stay for what they test: focus order and shortcuts.

### 8.1 Shape of a test (proposed)

```csharp
test "Save is enabled only while the draft differs" {
    var t = UiTest.live(GreetApp {}, with: Window { size: Size(400pt, 320pt) })
    t.press(el.button("Settings"))
    t.expect(!el.button("Save").isEnabled)
    t.press(el.checkbox("Autosave"))
    t.expect(el.button("Save").isEnabled)
    t.press(el.button("Save"))
    t.expect(!el.button("Save").isEnabled)
    t.matches(golden: "settings-saved")              // ui.tree() dump + PNG under tests/golden/
}

test "Greet uses the typed name" {
    var t = UiTest.live(GreetApp {})
    t.type("Sy", into: el.field("Name"))             // `into`: the field is filled in place
    t.press(el.button("Greet"))
    t.expect(el.label(Msg.greeting("Sy")))           // catalog key, not English text
}

test "toggling twice restores the draft" {           // layer 1, no Ui
    var app = GreetApp {}
    var v = View<Action>.detached()
    app.act(ref v, for: .toggleWrap)
    app.act(ref v, for: .toggleWrap)
    assert same(app.draft, as: app.saved)
}
```

- Queries fail loudly: no match or two matches fails, naming what was found (never api-a's `node("nmae")` root).
- Layer 1 needs `act` to read widgets only through `View`; `.greet` reading the field is layer 2.
- `el.button(…)` keeps its name; rename only if the 0.5.8 pass says so.

### 8.2 Invariants (`UiFuzz` default checks)

- No panic; focus is always on a live, enabled, visible node.
- After a region drops, the node count returns to its earlier value and its non-critical tasks are cancelled.
- A handle into a dropped region answers `null`, never another node (§4.1).
- `sync` after `sync` with no event patches nothing; an event that changes no field runs no `sync` (§4.2).
- Every interactive node has a role and a name (§7.1).
- No hang past `UiStart.hangMs`; `LAWH_DAMAGE_CHECK` finds no stale region.

## 9. Bayān asks, revised

| # | Ask | Removes | Needed by |
|---|---|---|---|
| 1 | `markup` blocks and `@element` (V1–V11), lowered inline, generated `sync`, region-scoped handle nulling | builder capture asks, `@discardable`, `(ref b) =>`, `let _ =` | L2, only if §10 step 0 passes |
| 2 | A string literal converts to `Text` and `Shortcut`; a `string` variable does not | `Text.literal(…)`; unknown chords caught at compile time | L1 |
| 3 | Own-name labels as the spec says (Q1312; compiler still reports BYN5006) | forcing `rowHeight`, `key`, `policy` into particles | L1 rename pass |
| 4 | Generic structs constrained to unions (`View<A>`) | `View` per app | L1 |
| 5 | Generic methods with several instances | `TextCell`/`BoolCell`, one task type per app | L1 |
| 6 | `bayan test --update-goldens` | the script flag | testing |
| 7 | Allocation counter (todo since 012 R12) | guessing allocations per keystroke | testing, proof gate |

Dropped: enum payloads (they exist), `@discardable`, capturing `ref` in builders, field-level borrows (Dalil's
BYN3004/3005 was a Lawh bug, fixed on dev 2026-12-19).

## 10. Plan (no in-flight disruption)

0. **Proof gate before D1.** Port Dalil's batch rename and Midad's find bar to L1 (real code, compiled); write the
   same two in L2 on paper beside them. L2 is worth ask 1 only if, **on both ports**:
   1. the app code is **at least 30% shorter** than L1; and
   2. **at least two bug classes become compile errors that L1 cannot catch even with asks 2–5.** Candidates: a stale
      handle into a dropped region (the optional-type rule needs regions the compiler can see) and a binding that
      allocates (L1 has no bindings). Unknown shortcut keys (ask 2) and missing accessible names (`requires`) do
      **not** count; L1 gets them too.

   Lines are counted after running `bayan format` on both versions, without blank lines and comments.

   **Parity rule:** the L1 port updates in the same places L2's `sync` would (compare, then set). Allocations per
   keystroke and per idle frame must then be equal. If they differ, check first what the L1 code does differently,
   then the lowering. Neither side scores on it. If either criterion fails, L1 is the API and markup waits.
1. Fix the stale facts in 019/021 (payloads, closures) and `in:` in 022. Docs only.
2. Move (d)'s `plus.byn` into the kit as L1 in 022's phases (handles, cells, keyed lists, tasks), plus `setHidden`,
   `tabs`, `choice`, focus-free `selectRow`, CSS-generated class names, element scopes (§4.3) and key routing
   (§7.3). **Today's labels**; `mod+` chords with the `cmd-` alias.
3. Testing on the kit: catalog-key matching, a provided clock, `ui.tree()` goldens, §8.2 as `UiFuzz` defaults,
   hang and damage checks on in `UiTest.live`; port the `examples/api-today` checks.
4. Adopt §7.4 into decision 011.
5. **Rename pass** at the 0.5.8 pin + Q1312: §5 labels, drop the `cmd-` alias, `bayan format` fix-it.
6. If step 0 passes: spec `markup`/`@element` lowering (inline, `sync`, §4.1–4.3) as a Bayān revision, built after
   the current wave; port `examples/api-d` to L2 as `examples/api-e`. Gates stay: `testdata/demo/api-today.txt` and
   byte-identical snapshots.

## 11. Decisions for the owner

| | Options | Recommendation |
|---|---|---|
| D1 surface | (a) markup over (d); (b) (d) builders only; (c) `.lwh` generator | **(a)** if §10 step 0 passes, else **(b)** |
| D2 state | (a) plain fields synced per changed element, `Cell` for shared state; (b) cells everywhere; (c) MVU | **(a)** |
| D3 events | `for: .action` only, no `on` prefix | **Yes** (existing decision) |
| D4 geometry units | (a) fixed point at the API (1/64 pt, as FreeType 26.6), `f64` inside; (b) float-backed units; (c) keep `f64`, drop the rule for UI | **(a)** (Lawh agrees) |
| D5 particle homes | (a) as §5, one rename pass at 0.5.8 + Q1312; (b) keep today's labels | **(a)** |
| D6 test queries | (a) role + name (catalog key), key scripts only for focus order; (b) key scripts everywhere | **(a)** |
| D7 native look vs `class:` | (a) §7.4: layout on native controls (clamped), visuals on lookless only; (b) any property, falling back to drawn look; (c) `class:` on lookless only | **(a)** |
| D8 translator context | (a) `context:` (gettext `msgctxt`); (b) dotted keys; (c) extracted comments | **(a)** |
| D9 shortcut spelling | (a) `mod+s`, `cmd-s` as an alias for one release; (b) keep `cmd-s`; (c) both forever | **(a)** |
| D10 key routing | (a) modifier chords (⌘ / Ctrl, F-keys) go to commands first, except AltGr; other keys go to the control, then bubble to commands; editing keys are commands acting on the focused control; (b) commands always first; (c) per-control rules (today) | **(a)** |

## 12. Replies to Lawh

### Round 1 (on rev 1)

| Note | Answer | Where |
|---|---|---|
| Markup drift real; V1–V11 accepted, provisional | Agreed | §1, §3 |
| BYN5102 exists | Applied | §3, §4 |
| Layers, drop (b), L1 first, `for:` only, generated classes, control-owned text, scoped tasks | No change | |
| Field-level borrows ask is stale | Dropped | §9 |
| Handles into regions go stale | Nulling + generation + optional type | §4.1 |
| `sync` timing and cost | Per-element revision, pure bindings | §4.2 |
| Missing accessibility, translator context, commands, native look | Added | §7, D7, D8 |
| D4 fixed point at the API | Adopted | §11 |
| Proof gate | Step 0 | §10 |

### Round 2 (on rev 3)

| Note | Answer | Where |
|---|---|---|
| §5 mapping agreed; one rename at the 0.5.8 pin, L1 ships today's labels until Q1312 | Adopted | §5, §10 steps 2, 5 |
| §8 mostly exists in the kit; build on it | Rewritten as a map onto spec 014 | §8 |
| Add hang detection and `LAWH_DAMAGE_CHECK` | Layer 7, on in every `UiTest.live` run, plus an invariant | §8, §8.2 |
| Gaps: catalog-key matching, fake clock | Both in step 3 | §8, §10 |
| `--update-goldens` and allocation counter are Bayān asks | Asks 6, 7 | §9 |
| Q2: scope per element; `critical` outlives, result to nearest live ancestor | Adopted, **plus**: the task captures its action-mapping chain at launch, since the ancestor's `act` takes another union | §4.3 |
| Q3: adopt §7.4 into 011; native layout clamped | Adopted; clamping is **runtime** (ranges vary by OS), the compile-time warning covers literals only | §7.4, §10 step 4 |
| Q4: 30% shorter + two bug classes as compile errors; equal allocations | Adopted, **narrowed**: only classes L1 can't catch with asks 2–5 count (removes shortcut keys and accessible names). Parity rule added | §10 step 0 |
| `mod+s` vs `cmd-s` | `mod`; `cmd-` alias for one release | §7.3, D9 |
| Command chord beats focused control (017 R13a) for one rule | Commands first; editing keys become commands acting on the focused control | §7.3, D10 |
| D8 agreed | No change | |

### Round 3 (on rev 4)

| Note | Answer | Where |
|---|---|---|
| Q1: mapping chain needs a kit change; plain data, built at launch, no allocation on landing | Agreed | §4.3, §10 step 2 |
| Q2: editing keys are per-control today (field key tables, grid ⌘A, no ⌘C) | New kit work; the Edit menu needs it anyway | §7.3, §10 step 2 |
| Q3: narrowed criterion and parity accepted; count lines after one formatter, without blank lines or comments | Adopted | §10 step 0 |
| D10: only ⌘ chords beat the control (Space for Quick Look) | Adopted, plus AltGr exception and plain-key commands as bubbling fallback | §7.3, D10 |

Open questions back to Lawh (round 2):

1. §4.3: can `scope.byn` carry the captured mapping chain for a `critical` task (a list of maps, no allocation after
   launch), or does it need a kit change?
2. §7.3 D10: do Lawh's fields already route copy, cut, paste, undo and select-all through anything command-like, or
   does each control handle them itself today?
3. §10 step 0: do you accept the narrowed bug-class list and the parity rule? Confirm before the port starts.

Lawh's raw notes from rounds 1 and 2 are unchanged and stay in rev 3's appendix.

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

## Lawh's notes, round 3 (2026-12-19, on rev 4)

The owner's chat with the reviewing agent is kept as `docs/design/2026-12-19-api-shape-round-3.md`.

**Q1, the captured mapping chain.** Not today: `ScopeJob` (`src/kit/ui/run/scope.byn`) holds a cancel source, the
critical flag and a state, nothing about where a result goes. It needs a small kit change, and no closures: generated
code knows each parent's `for: .panel(it)` map, so the chain can be data, a list of (element instance id, map
index) pairs made once at launch (one allocation then, none on landing). On landing the runner walks the list from
the child up, skips dropped instances, and calls the generated map function by index for each live one. A
`Task.bind` overload that takes the chain is the L1 surface; L2 generates it.

**Q2, editing keys today.** Each control handles them itself. A field maps chords to `EditCommand`s through per-OS
binding tables (`src/kit/ui/edit/bindings.byn`: `cmd-c|copy`, `cmd-v|paste`, `cmd-z|undo`, `cmd-a|selectAll`; Ctrl on
Windows/GTK), the text view runs the same commands, and the grid takes ⌘A itself (its ⌘C is 017 T21, not done). There is no
first-responder command path yet, and the macOS menu bar (when it lands) has none to send `copy:` to. So D10 point 2
is new kit work: built-in commands whose target is "the focused control", which each control answers through the
`EditCommand` it already has. Small, and it is also what the native Edit menu needs.

**D10, one refinement.** AppKit lets menu key equivalents win only for chords with ⌘ (or ⌃ with a function key);
unmodified keys, ⇧ and ⌥ alone go to the first responder first. Do the same: "a command wins" applies to chords with
⌘ on macOS and Ctrl or Alt on Windows/Linux, and to F-keys. Otherwise an app that binds Space (Quick Look in Dalil) or
Delete would take them from every text field. With this rule Space reaches a field as text, and reaches Dalil's command
only when the grid lets it through (it does, R57).

**Q3, the gate.** Accepted: only bug classes L1 can't catch with asks 2–5 count, which leaves two (stale handle into a
dropped region, binding that allocates), so "at least two" means both. Also accepted: the parity rule. The L1 port
updates in exactly the places L2's `sync` would, and a difference in allocations is first looked for in the L1 code.
One addition: count lines without blank lines and comments, with the same formatter run on both.
