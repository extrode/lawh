# 011 — Standard controls and the control model: plan
Status: draft
Created: 2026-12-11
Spec: ./011-spec.md (Q1 and Q3 decided by the owner).
Inputs: Neon critiques `tmp/controls/neon-n1.out`, `tmp/controls/neon-n2.out`; brief `tmp/controls/neon-brief.md`.

Every `file:line` below was read on branch `chore/worker-011-plan`. A name marked **new** does not exist yet.
Nothing marked new is cited with a line.

## Approach
Controls are a new package, `kit.ui.control` (**new**, `src/kit/ui/control/`), above the layers that exist: the node
table (`src/kit/ui/node/node.byn:115`), the style pipeline (`src/kit/ui/style/pipeline.byn:9`), layout, renderer,
the text field (`src/kit/ui/edit/field.byn:79`) and the accessibility bridge.

Five decisions shape the plan. Each comes from the probes below or from the code.

1. **A control is nodes plus a behaviour struct.** A control is one node with a role, child nodes that are its named
   parts, and a plain behaviour struct kept by the kit in a per-kind list. The behaviour reads events and writes
   only state flags (`Table.setFlag`, `node.byn:379`) and control events. It never paints. The look is styles on
   role, part and flags. Replacing the look means building other nodes and attaching the same behaviour. No
   subclassing, no templates (both Neon reads).
2. **Builder API: parent-explicit calls.** `ui.button("Save", to: form)` returns a `NodeId`. It is the idiom the
   node table already has (`Table.append`, `node.byn:312`; used at `src/demos/accept/accept.byn:129`). Markup lowers
   onto it: a nested element becomes a call with its parent's id. See Probes for why not blocks.
3. **M2 state model: retained nodes, setters in, events out.** The app builds nodes once, keeps the ids it needs,
   and changes them with setters. What the user does comes back as control events on the platform's event queue,
   tagged with the control (R7a). The kit stores no function value. Reactive bindings are rejected for M2: Bayān
   0.5.1 cannot store a closure that captures (Probes).
4. **No rebuild per frame.** Bayān 0.5.1 never frees a dropped or overwritten `List` (`tmp/009-rss.out`; fix pending
   on Bayān `feat/list-drop`). So nothing in this plan rebuilds a subtree per frame or per update. Lists recycle a
   fixed pool of row nodes; updates change nodes in place; a setter does nothing when the value is unchanged.
5. **Missing layers first.** The code lacks several things the spec assumes (see Contradictions). Each gets its own
   step before the control that needs it, not inside it.

macOS first: every native piece is on the AppKit backend (`src/kit/platform/appkit.byn:498`).

## Probes
Compiler: `bayan 0.5.1` at `tmp/bayan-land-bin/bayan-stage1`. Sources: `tmp/011/probe/<name>/main.byn` in this
worktree. `tmp/` is ignored by git (`.gitignore:1`), so the sources are not committed; the shapes that matter are
quoted under Data / interfaces. Run: `"$BAYAN" run tmp/011/probe/<name>/main.byn`.

| Probe | What it tries | Result |
|---|---|---|
| p01-lambda-let | lambda argument capturing a `let`; typed local `let add: i64 -> i64` | compiles; prints 15, 50 |
| p02-lambda-var | lambda that changes a captured `var` | BYN2821 |
| p03-lambda-this | lambda in a method reading a field through `this` | BYN2821 |
| p04-stored-capturing | struct field written `() -> void onClick` | BYN1001 (field syntax) |
| p04b-fn-field-direct | field `i64 -> void onPress` holding a function that prints | BYN6005 (stored type is pure) |
| p04c-fn-field-uses | `type Handler = i64 -> void uses alloc, console`; field and `List<Handler>` | compiles; prints as expected |
| p05-stored-plain | field `(ref App, i64) -> void onClick` | BYN1001 (a `type` alias is needed) |
| p06-trailing-block | `ui.column() { … }` | BYN1005 (no trailing blocks) |
| p07-builder-lambda-ref | `ui.column(ref app, by: (ref u, ref a) => { … })`, nested, body allocates | compiles; prints `2 2 0` |
| p08-builder-capture-ref | children block capturing `var ui` | BYN2821 |
| p09-dyn-ref | `dyn ref IControl` parameter | compiles; prints 1 |
| p10-dyn-stored | `List<dyn IControl>` (owned `dyn`) | BYN2809 (not supported yet) |
| p11-dyn-fn-stored | `dyn (i64 -> void)` | BYN1004, BYN1001 |
| p12-move-capture | `move () => …` | BYN2782 (also BYN2821, BYN6005) |
| p13-fn-field | `Ui<A>` holding `List<(ref A, i64) -> void>`; named function stored, called later | compiles; prints 14 |
| p13b-fn-field-lambda | same table given a lambda that captures a `let` | BYN3223 |
| p13c-fn-field-plain-lambda | same table given a lambda that captures nothing | compiles; prints 1 |
| p14-fn-local-list | local `List<(ref App, i64) -> void>` of named functions | compiles; prints 7, 10 |
| p15-dyn-ref-stored | local `List<dyn ref IControl>` | compiles; prints true |
| p16-generic-host | `Host<T> where T: IControl { List<T> customs }`, static dispatch | compiles; prints 2 |
| p17-messages | controls post messages; the app loop `switch`es and changes its own `var`s | compiles; prints `1 true` |
| p18-dyn-ref-escape | `dyn ref` kept in a registry that outlives the value | BYN3002 |
| p19-dyn-ref-alias | registry of `dyn ref` in the owner's frame; both mutate | compiles; prints `12 12` |
| p20-list-source | app implements `ISource`; `ui.fill(first, through: app)` calls `source.bind(ref this, for: row, at: index)` | compiles; prints `item 500 item 502` |

### Q4: builder API shape
Chosen: **parent-explicit calls** returning `NodeId`.

Rejected: **children blocks.** A trailing block does not parse (p06, BYN1005). A block as a lambda argument compiles
only when the builder and the app state come back as `ref` parameters (p07). Such a block cannot read `this` (p03,
BYN2821) or a `var` (p02, p08, BYN2821), so an app method `build(ref this, ref Ui ui)` could not read its own fields
inside a block. Passing the app in as `ref A` (p07) would make `Ui` and every container generic over the app type.
Parent-explicit calls need none of that and run in the app's own scope. Blocks can be added later as sugar over the
same calls; that adds no second API (R4).

### Q2: M2 state model
Chosen: **retained nodes, setters in, control events out on the one event queue** (p17 shape; R7a requires the
queue).

Rejected for M2: **fine-grained reactive bindings.** A signal needs stored subscribers that capture what they
update. A stored function value cannot capture (p13b, BYN3223); a lambda cannot capture `var` or `this` (p02, p03,
BYN2821); `move` capture does not exist (p12, BYN2782); an owned `dyn` and a `dyn` function do not exist (p10
BYN2809, p11 BYN1004). What does compile is a table of non-capturing handlers generic over the app type (p13,
p13c); that is callbacks, not bindings, and it is not needed once events go through the queue. Revisit when Bayān
ships owning closures or owned `dyn` (n2's M3 timing; n1's "from the start" is not expressible today).

Also rejected: **a stored handler table `Ui<A>`** (p13). It compiles, but it is a second path next to the queue R7a
requires, and it makes `Ui` generic.

### Other conclusions
- Data the kit must pull at frame time (list rows) comes through a `dyn ref` argument of the call (p09, p20). The
  kit cannot own app objects (p10) or keep a borrowed one (p18, BYN3002).
- A low-level custom control is a struct the app owns and calls, the shape `TextField.handle` already has
  (`field.byn:153`). The kit holds only its node and what it pushed (size, paint, accessibility).

## Tech / dependencies
- Bayān 0.5.1 (land build above). No new language feature is assumed. `type` aliases for function types (p04c).
- New package `kit.ui.control`. It imports `kit.ui.node`, `kit.ui.style`, `kit.ui.layout`, `kit.ui.render`,
  `kit.ui.edit`, `kit.ui.access`, `kit.platform`. Nothing below it imports it.
- AppKit only, through the existing FFI in `appkit.byn`. New AppKit classes used: `NSMenu`, `NSMenuItem`,
  `NSOpenPanel`, `NSSavePanel`, and the appearance and accessibility settings of `NSApplication`/`NSWorkspace`.
  None is referenced in `appkit.byn` today (grep for `NSMenu`, `NSOpenPanel`, `NSSavePanel`, `NSAlert`,
  `appearance`, `contrast`: no match). The exact selectors are checked against the SDK in the step that adds them.
- Timing for the budget run: `clock_gettime_nsec_np` is already declared (`src/kit/driver/mac.byn:116`);
  `nativeNow` exists in the backend (`appkit.byn:1402`).
- `package.byn` grammar: member names are checked word by word (BYN5014, `docs/lessons/for-ai.md:17`). New words
  (for example `button`, `tick`, `overlay`, `dismiss`) go into `grammar` in the step that first uses them.
- Tests read no files (BYN6004, `docs/lessons/for-ai.md:16`); golden bytes are generated into
  `tests/*-cases.test.byn` by `scripts/gen-goldens.sh`, as `tests/ui-goldens-cases.test.byn` is today.

## Changes by area
Paths under `src/kit/ui/control/` are new. Other paths exist and change.

| Area | Path | Change | R# |
|---|---|---|---|
| Node table | `src/kit/ui/node/node.byn` | New per-node `part` name column and `setPart`/`part` (**new**); new roles the set needs that `Role` (`:7–38`) lacks: comboBox, tooltip, menuBar, group, canvas (owner approved all five, 2026-12-11); `axTree` (`:491`) stops special-casing `.textInput` (`:507`) and reads capabilities | R2, R6, R7, R11 |
| Accessibility data | `src/kit/ui/node/ax.byn` | `AxNode` (`:26–39`) gains capability fields (see Data); `MacRole.of` (`:50–83`) maps the new roles | R11, R12 |
| Accessibility bridge | `src/kit/platform/ax.byn`, `src/kit/ui/access/access.byn` | `PlatformAxNode` (`:8–25`) and `Access.nodes` (`:13`) carry the capabilities; `AxPublisher.publish` (`:143`) exposes them as AX attributes | R11, R12 |
| CSS front end | `src/kit/css/selectors.byn` | `pseudoElement` (`:501`) accepts `::part(name)`; today only `::placeholder` (`:510`) and `::selection` (`:513`), all else rejected (`:519`) | R2 |
| Style sheet | `src/kit/ui/style/sheet.byn` | `Compound` (`:109–121`) gains a part name; `GuardKind` (`:136–142`) gains increased contrast; `Conditions` (`:167`) carries it | R2, R13 |
| Style pipeline | `src/kit/ui/style/pipeline.byn` | `contrast` beside `dark`/`reducedMotion` (`:14–15`); text colour and size reach glyph runs (`work/todo.md:70`) | R13 |
| Display list | `src/kit/ui/render/contract/list.byn` | New image and vector-path primitives; today a `Chunk` (`:82`) holds one `RectPrim` (`:57`) and glyph runs (`:73`) only. Canvas needs more than one rect per node (open, see Risks) | R6 |
| Renderer, raster, present | `src/kit/ui/render/recorder.byn`, `src/kit/ui/raster/`, `src/kit/ui/present/present.byn` | Record, rasterise and present the new primitives; rounded-rect fill in present (`work/todo.md:74`) | R6, R13 |
| Platform | `src/kit/platform/platform.byn` | `EventKind` (`:23–42`) gains `control`; `PlatformEvent` (`:57`) gains `source`; `Platform.post` (**new**); `PlatformSettings` (`:122–128`) gains dark, contrast, reduced motion, accent, text scale; `PointerShape` (`:113–117`) gains resize shapes for the split view | R7a, R13, R6 |
| AppKit backend | `src/kit/platform/appkit.byn` | Read OS appearance settings and post a change event; `NSMenu` menu bar; `NSOpenPanel`/`NSSavePanel`; new cursors in `setPointer` (`:1352–1361`) | R13, R6 |
| Text field | `src/kit/ui/edit/field.byn` | Unchanged behaviour. The control wraps `TextField` (`:79`) and binds it to a node; `singleLine` (`:86`) false gives the text area. Its own `p.setPointer` call (`:733`) moves behind the kit's pointer rule | R6 |
| Controls | `src/kit/ui/control/ui.byn`, `event.byn`, `behaviour.byn`, `focus.byn`, `command.byn`, `overlay.byn`, `list.byn`, one file per control | The builder, the event loop glue, behaviours, focus, commands, overlays, virtualized list | R1–R10 |
| Tokens and look | `src/kit/ui/control/tokens.css`, `controls.css` (**new**), compiled by `scripts/style-compile.sh` | Design tokens and the default look | R13, R14, R16 |
| Design language | `docs/specs/011-standard-controls/011-design-language.md` (**new**) | Tokens, each control's states, the golden sheets | R14 |
| Internal hooks | `docs/specs/011-standard-controls/011-internal-hooks.md` (**new**) | The register R3 asks for | R3, R4 |
| Driver | `src/kit/driver/expect.byn`, `checks.byn`, `protocol.byn` | `Expect` (`expect.byn:32–47`) gains toBeChecked, toBeExpanded, toHaveRange, toBeSelected; `Kind` (`checks.byn:5–17`) to match | R12, R17 |
| Testkit | `src/kit/ui/testkit/ui.byn`, `golden.byn` | `UiTest` (`ui.byn:117`) records `setPointer` calls; golden size cap of 256 by 256 (`golden.byn:14`) stays, sheets are cut to fit | R17 |
| Tests | `tests/control-<name>.test.byn`, `tests/control-goldens.test.byn`, `tests/control-goldens-cases.test.byn`, `tests/golden/control/*.png`, `tests/laws-control.test.byn` (all **new**) | Headless behaviour tests, goldens, laws | R17, LC1–LC4 |
| Native checks | `scripts/ui-check-macos.sh`, `testdata/native/`, `scripts/driver-accept-macos.sh` pattern | One windowed case and one driver case per control | R12, R17 |
| Demo | `src/demos/controls/` (**new**) | The sample app | R18 |
| Budget run | `tools/budget/`, `scripts/budget-macos.sh`, `docs/specs/011-standard-controls/budget/` (all **new**) | Measure, store with machine and commit | R15 |
| Laws | `docs/laws/020`–`023` (**new**) | LC1–LC4 | LC1–LC4 |
| Constitution | `docs/constitution.md` | `:38` amended: the spec 011 standard set is built ahead (owner, 2026-12-11) | R7 |

## Data / interfaces
All names in this section are **new** unless a line is cited. Signatures are the intended shape, not code.

### Control behaviour struct
One struct per behaviour kind, kept in `Ui` in a list per kind. Two columns by node slot say which kind a node has
and where its state is.

```
enum Behaviour { none, press, toggle, field, range, scroll, split, list, canvas }

struct Press  { bool armed }                       // button, link, menu item
struct Toggle { bool armed }                       // checkbox, toggle, radio; value is the `ticked` flag
struct Range  { f64 low; f64 high; f64 value; f64 page }   // progress, slider, scroll bar
struct Scroll { f64 x; f64 y }                     // scroll view; offsets go to ScrollOffsets (hit.byn:5)
struct Split  { f64 ratio; bool dragging }
// field: TextField (field.byn:79), unchanged
```

Each has one entry point with the shape `TextField.handle` has today (`field.byn:153`):
`bool handle(ref this, PlatformEvent e, for NodeId id, to ref Ui ui)`. It returns false for an event it does not
use (R7a). It may set flags, change its own state and post control events. It does nothing else.

`ui.attach(.press, to: node)` gives any node a behaviour. `ui.button(...)` is: append a `.button` node, append its
part nodes, attach `.press`. That is the whole difference between a built-in and a restyled or replaced look (R1).

### Parts and state style hooks
- A part is a child node with a part name (`Table.setPart`). `ui.part(control, "thumb")` finds it.
- CSS: `scrollBar::part(thumb)`, lowered at build time to a compound that matches the part name under the control.
  Today the only sub-targets are `placeholder` and `selection` (`sheet.byn:75–79`).
- States are the existing flags (`node.byn:42–52`): hover, pressed, focused, focusVisible, disabled, selected,
  ticked, expanded, loading. `ticked` is CSS `:checked`. The pseudo-class names already parse (`selectors.byn:289`).
  All eight states of R2 exist; none is added.
- Rejected: a reserved class per part. `Table.setClasses` (`node.byn:390`) replaces the whole class set, so an app
  restyle would drop it.

### Builder API
```
var ui = Ui.make(move sheet, by: source)            // owns Table and Pipeline (pipeline.byn:27)
let form  = ui.column(to: ui.root)
let name  = ui.textField("Name", to: form)
let save  = ui.button("Save", to: form)
let agree = ui.checkbox("I agree", to: form)
ui.setEnabled(save, to: false)
ui.setText(name, to: "…")
```
- Every builder call takes the parent and returns the control's `NodeId` (`node.byn:85`).
- Setters do nothing when the value is unchanged (no allocation, no mark).
- Composition (R3a) is a function that makes several calls and returns the outer id. The status bar is built that
  way inside the kit.
- The app loop:
```
let e = p.nextEvent()                               // platform.byn:474
if !ui.handle(e, to: ref p) {                       // false: no control used it
    switch e.kind {
        case .control: …                            // e.source says which control, e.key what happened
        case .key: …                                // chords no control used (R7a)
    }
}
control.uiFrame(ref ui, to: ref p, through: ref app) // after every event, used or not: style, layout, record, present, publish accessibility
```
(Corrected 2026-12-12 at T4: the first draft skipped `ui.frame` when a control used the event, so a press would not redraw.)
- A control event is a `PlatformEvent` with `kind: .control`, `source` (the node's key, as `Access.key` gives it,
  `access.byn:9`), `key` naming what happened from a closed list (`press`, `change`, `submit`, `scroll`, `select`,
  `activate`, `dismiss`, `command`, `settings`), and the number fields for values. The kit posts it with
  `Platform.post`; `nextEvent` returns posted events before OS events.

### Low-level custom control (R3b)
A canvas node plus four pushes. The app owns the control's struct and calls it, as demos call `TextField` today.

| Need | Call |
|---|---|
| measuring | `ui.setSize(node, width, by: height)` (intrinsic size into layout) |
| painting | `ui.setPaint(node, to: prims)` when its content changes; kept until changed (zero work when idle, `docs/constitution.md:26`) |
| input | raw key, text, pointer and scroll events arrive as control events tagged with the node, pointer in node coordinates; `ui.setFocusable(node, to: true)` puts it in tab order |
| accessibility | role and name through the table (`node.byn:474`); `ui.setAccess(node, to: caps)` |

The built-in canvas (R6) is this, with nothing added. Built-ins use the same four calls plus the hooks in the
register.

### Internal-hooks register
`011-internal-hooks.md`, one row per hook: name, file, who uses it, why internal, condition to make it public.
First rows: text input and IME session (`TextField`), overlay layer, native menu bar, native file panels, OS
settings read. A test lists the non-public members `kit.ui.control` calls and fails when one is missing from the
register (R4 acceptance).

### Command registry (R9)
```
struct Command { string id; string title; string shortcut; bool enabled; bool ticked }
ui.commands.add("file.save", as: "Save", by: "cmd-s")
ui.commands.setEnabled("file.save", to: false)
ui.button("Save", to: bar, for: "file.save")       // title, enabled and ticked come from the command
```
- A bound control reads its state from the command; changing the command marks every bound control.
- A key chord no control used is looked up in the registry before `ui.handle` returns false. A hit posts a
  `command` control event with the id in `text`.
- The native menu bar and context menus are built from command ids, so their enabled, ticked and shortcut labels
  come from the same place.

### Focus model (R10)
- One focused node per window, held by `Ui`; it sets `.focused` and `.focusVisible` (`node.byn:42–52`).
  `.focusVisible` is set for keyboard moves, cleared for pointer focus.
- Tab order is tree order over focusable, enabled, visible nodes. `tab` and `shift-tab` chords are named in
  `PlatformEvent` (`platform.byn:57` doc).
- A group (toolbar, tabs, menu, radio group, list) is one tab stop. Arrow keys move inside it; the group remembers
  its last focused item.
- A scope stack: a modal overlay pushes a scope. Tab cycles inside the top scope. On pop, focus returns to the
  node focused before the push when it is still present (`Table.contains`, `node.byn:192`); otherwise to the next
  focusable after where it was (LC4).
- Key routing: focused control, then its ancestors' behaviours, then the command registry, then the app (R7a).
- Window focus in and out arrive as `focus` events (`platform.byn:23–42`).

### Pointer and hover
- `ui.handle` on every `mouseMove` hit-tests (`Layout.hitTest`, `layout.byn:867`), moves the `.hover` flag, and
  sets the pointer: arrow by default, the control's shape when it claims one (text field: `.text`). This is the
  fix for `work/todo.md:106`: today only `TextField.point` sets a pointer (`field.byn:729–733`) and the demo
  forwards moves only while pressed (`src/demos/accept/accept.byn:272–273`).
- `UiTest` records the `setPointer` calls so a headless test asserts them.

### Accessibility capabilities (R11)
`AxNode` gains optional capability data; a role no longer implies fields.

```
struct AxCaps {
    Tick?  tick        // off, on, mixed                    toggle
    string? value      // text value                        value
    AxSpan? range      // low, high, now                    range
    bool?  expanded    //                                   expand/collapse
    bool?  selected    //                                   selection
    AxPlace? place     // index, count, level               position in list or tree
    NodeId? labelledBy //                                   labelled-by
}
```
- `Table.axTree` (`node.byn:491`) fills them from flags and from the behaviour, with no role test; the
  `.textInput` case (`:507`) becomes the value capability.
- `PlatformAxNode` (`src/kit/platform/ax.byn:8–25`) mirrors them; `AxPublisher` maps each to its AX attribute.
- Driver: new `Expect` matchers read them back through the tree op (`src/kit/driver/protocol.byn:25–35`).
- Law 019 (`docs/laws/019-ax-tree-matches-nodes.md`) is extended to the capabilities.

### Virtualized list contract (R8)

_2026-12-17:_ a list also posts `open` (`x` the row) on Return with a focused row or a double click (`clicks` 2); `Ui.focusRow`, `scrollRows`, `topRow` drive it from the app. See architecture 010, "Lists".
```
interface IRows {
    i64 count(NodeId list)
    void bind(ref Ui ui, for NodeId row, at i64 index) uses alloc
}
let files = ui.list(to: pane, by: rowHeight)       // fixed row height in M2
uiFrame(ref ui, to: ref p, through: ref app)      // app implements IRows; generic free fn (corrected at T13)
ui.rowsChanged(files, from: index, by: delta)      // insert (delta > 0) or remove (delta < 0)
```
- The list owns a pool of row nodes: visible rows plus a fixed overscan. Pool size depends on the viewport only.
- Scrolling moves pool rows (`Table.relocate`, `node.byn:340`, keeps ids) and calls `bind` for rows whose index
  changed. No node is created or removed while scrolling. A resize that shows more rows grows the pool once.
- `rowsChanged` shifts indices. A row that remains visible keeps its node, so its focus, caret and field state
  stay (LC2). A row that scrolls out while it holds focus or a field with a caret is kept out of the pool until it
  loses both.
- `bind` uses setters, which do nothing for an unchanged value, so a bind of the same data allocates nothing.
- Selection and the focused index are kept by index in the list behaviour, not in row nodes.
- Position capability: every row publishes index and count.
- Corrected at T13 (2026-12-12): `ui.frame(to:, through: dyn ref IRows)` with `rows.bind(ref this, ...)` makes the
  land compiler infer that `ui` borrows `app` for good (BYN3004 on the next frame). A generic free function
  `uiFrame<R>(ref Ui ui, to:, through ref R rows) where R : IRows` compiles and runs (probe: 3 binds over two frames).
- Tree and table (M3) reuse the pool: a tree is a list whose rows carry a level and `expanded`; a table is a list
  whose row has column parts.
- Apps with no list pass the kit's empty source.

### Overlay facility
Needed in M2 by the context menu and the dialog (spec R6), then by every M3 popup.

- One overlay layer per window: a second root under the window root, painted after the content and hit-tested
  first. `z-index` is not supported by the style compiler (`src/kit/css/properties.byn:202`, inside
  `notSupportedYet`, `:179`), so order is the layer's child order.
- `ui.overlay(for: anchor, as: .menu | .modal | .tip)` returns the overlay's root id. The app or the kit builds
  content under it with the same builder calls.
- Placement: below or beside the anchor's border box (`Layout.borderBox`, `layout.byn:812`), flipped and shifted
  to stay inside the window. Positioned layout exists (`Position.absolute`, `src/kit/ui/layout/style.byn:12–16`).
- `ui.overlayAt(area, as: kind)` places one from a rect in window points instead of an anchor node (a point is a
  0 by 0 rect): as an AppKit context menu, top left at the area's bottom left, flipped to end at its left edge and
  above it at the window's edges, then shifted; mirrored in RTL. `ui.rowRect(grid, at: row)` gives a grid view row's
  rect for a menu under the cursor row.
- Menu keys (`.menu` on top, NSMenu's): ↑/↓ move the highlight (focus) over enabled items without wrapping, Return
  and Space press it (none highlighted: dismiss), typed text selects by caseless title prefix (1 s reset), Escape
  dismisses and focus goes back to the node focused when the menu opened. `ui.menuItem(text, to: menu, for:
  command, by: chord)` is a button with a `shortcut` label (`Chord.display`) at its inline end.
- Dismissal: Escape, a press outside, window focus out (`.menu`, `.tip`); `.modal` closes only through its own
  controls and Escape. Each posts a `dismiss` control event.
- A `.modal` overlay pushes a focus scope and blocks hit tests below it.
- Limit: overlays stay inside the window. The platform has one window (`Platform.window`, `platform.byn:204`). A
  popup that must leave the window (a menu near the edge of a small window) needs a second native window; that is
  an internal hook, not built in M2.

## Contradictions between code and spec
1. **Named parts (R2).** The style system has no parts: sub-targets are `placeholder` and `selection` only
   (`sheet.byn:75–79`, `selectors.byn:510–519`); the node table has no part name.
2. **OS settings (R13).** `PlatformSettings` (`platform.byn:122–128`) holds double-click and blink values only.
   `appkit.byn` reads no appearance, contrast, motion, accent or text-size setting. `GuardKind`
   (`sheet.byn:136–142`) has no contrast guard. A grep of `src/demos`, `src/kit/ui/present` and `src/kit/platform` finds nothing that sets `Pipeline.dark`.
3. **Accent colour and text size (R13).** Styles compile at build time and there is no runtime CSS
   (`docs/constitution.md:14`). No path exists for a runtime colour or scale to enter computed styles. Missing
   design; see Risks.
4. **Elevation and motion tokens (R13, R16).** `box-shadow`, `outline`, `z-index`, `cursor`, `text-decoration`,
   `text-overflow`, `transform`, `@keyframes` and `animation` are all in `notSupportedYet`
   (`properties.byn:179–222`). `transition` is not a known property at all. So a shadow, an outline focus ring, a
   link underline, an ellipsis and any styled animation cannot be written today.
5. **Icon and image (R6).** The display list holds rectangles and glyph runs only (`list.byn:57–91`);
   `background-image` is not supported (`properties.byn:192`).
6. **Capabilities (R11).** `AxNode` (`node/ax.byn:26–39`) and `PlatformAxNode` (`platform/ax.byn:8–25`) carry
   value, enabled, focused and selection range only; `axTree` special-cases `.textInput` (`node.byn:507`); the
   driver has no matcher for checked, expanded, selected or range (`expect.byn:32–47`).
7. **Roles (R6, R7).** `Role` (`node.byn:7–38`) has no comboBox, tooltip, menuBar, group or canvas. Widening the
   closed list needs the owner (`work/todo.md:50`). Several roles read back as `generic` on macOS
   (`work/todo.md:40`).
8. **Native menu bar, file panels, popups (R6).** None exists in `appkit.byn`.
9. **IME (R5 acceptance, LC2).** Composition is not forwarded to Lawh at all (`work/todo.md:18`, `:79`). "Keeps
   the open IME composition" cannot be tested until that lands; it is outside this spec.
10. **Control events on the platform queue (R7a).** `Platform` has no way to post an event and `PlatformEvent` has
    no source tag.
11. **Styled text.** Text colour, font and size from styles do not reach glyph runs (`work/todo.md:70`); native
    present draws radii square (`work/todo.md:74`); headless goldens cannot see font size (`work/todo.md:85`). A
    themed label and a rounded button depend on all three.
12. **Goldens (R17, R18).** Goldens are capped at 256 by 256 (`golden.byn:14`). Control state sheets fit; a golden
    of the whole sample window does not.
13. **R17 against the R13/R14 acceptance.** R17 says goldens in light and dark; the acceptance adds increased
    contrast. This plan does all three.
14. **Context menu in M2, menu (non-native) in M3 (R6, R7).** The context menu is not native (non-goals), so M2
    already needs the kit's menu surface. This plan builds the surface in M2 and leaves submenus, a non-native
    menu bar and the filterable popup to M3.
15. **Constitution `:38`** ("a control lands when an app needs it") against building the M3 set ahead of an app.
16. **The task brief against the spec.** The brief puts the overlay facility and menus in M3; spec R6 puts the
    overlay, native menu bar, context menu, dialog and file panels in M2, and adds R7a and the canvas. This plan
    follows the spec.
17. **Heap note.** The brief cites a `work/todo.md` note that Bayān never frees heap storage. No such line exists;
    the evidence is `tmp/009-rss.out`.
18. **Spec location.** The spec is at `tmp/011/011-spec.md`, not in `docs/specs/011-standard-controls/`.

## Risks & mitigations
| Risk | Mitigation |
|---|---|
| Heap never freed in Bayān 0.5.1: any churn is a leak | No per-frame or per-update rebuild; row pool; setters skip unchanged values; step 1 measures memory over a long scroll and a long typing run so a leak shows as a slope |
| Accent colour and text size have no path into build-time styles | Step 3 probes two options and the owner picks: (a) the compiler emits a small table of named colour slots the styler can overwrite at run time; (b) a fixed set of accents compiled as guards. Text size: scale the root font size through one styler input. Until then tokens use the build-time default |
| No transitions or animations in the style system | M2 state changes are immediate, which also satisfies reduced motion (R16). Motion in M2 is the caret blink (exists, `field.byn:745`) and the indeterminate progress, both driven by `tick` events (`platform.byn:422`). Motion tokens are defined in the design language but applied only when the style system gains transitions; that is a separate spec |
| No shadow, no outline | Elevation is shown with a border and a surface colour step; the focus ring is the control's own border or a ring part. The design language is drafted within what the renderer draws |
| `Platform.post` and `source` change the platform contract | Add fields with defaults so existing events are unchanged; platform tests (`tests/platform.test.byn`) cover order: posted before OS events |
| Image and vector primitives touch law 005 (back end sees only the display list) | Add them to the contract, the raster back end and present in one step with their own goldens before icon and image |
| Canvas needs many rectangles per node; a chunk holds one | Decide in the canvas step: a list of rect prims per chunk, or child chunks. Not guessed here |
| Native menu and panels run AppKit's own modal loops | Results come back as control events; the panel call is a blocking platform call. A Bayān panic must not unwind through AppKit frames (`work/todo.md`, Midad board note on the callback backend) |
| Posted mouse presses to a pid are dropped by `mouseEvent` (`docs/architecture/007-ui-driver.md`) | Driver tests press through the channel `press` request (`platform.byn:678–697`), as 007 does |
| `List<TextField>` and other behaviour lists hold structs that hold lists (BYN2780 cases) | Store with `move` (p16); checked in step 4 before any control depends on it |
| The owner's approval of the look is slow | The design step is early and controls are built behaviour-first; a control's default look and goldens land only after approval, the behaviour and headless tests do not wait |
| Budgets unknown until measured (Q1) | No step enforces a budget before the owner sets numbers (step 24) |
| Role list is closed | Step 2 asks the owner once for all new roles of M2 and M3 |

## Coverage check
| Item | Where | Step |
|---|---|---|
| R1 | Control behaviour struct; `ui.attach` | 4, 5, 22 |
| R2 | Parts and state style hooks | 2 |
| R3 | Builder (composition); Low-level custom control; Internal-hooks register | 4, 14, 22 |
| R4 | Builder API; register test | 4, 22, 23 |
| R5 | Q2 state model; list contract | 4, 13 (IME part uncovered, contradiction 9) |
| R6 | Steps 4–21 | 4–21 |
| R7 | M3 steps | 26–32 |
| R7a | Builder app loop; focus key routing; `Platform.post` | 4, 5 |
| R8 | Virtualized list contract | 13, 31, 32 |
| R9 | Command registry | 16 |
| R10 | Focus model | 5, 19 |
| R11 | Accessibility capabilities | 6 |
| R12 | Driver matchers; AX walk; VoiceOver record | 6, every control step, 23 |
| R13 | Tokens; OS settings; contrast guard | 2, 3 (accent and text size open) |
| R14 | Design language | 3 |
| R15 | Budget run | 1, 24 |
| R16 | Risks (motion) | 3, 12 (styled transitions uncovered, contradiction 4) |
| R17 | Tests named in every control step | 4–21, 26–32 |
| R18 | Sample app | 23 |
| LC1 | `tests/laws-control.test.byn`, law 020 | 22 |
| LC2 | law 021 | 13 (IME part uncovered) |
| LC3 | law 022 | 13 |
| LC4 | law 023 | 19 |

Uncovered or partly covered, and why:
- R5 and LC2, IME state: blocked on IME forwarding, which no spec owns yet.
- R13, accent colour and text size: design missing; step 3 produces the options, the owner decides.
- R13 and R16, styled motion and shadow elevation: the style system cannot express them; needs its own spec.
- R12, speech: checked by hand per control and recorded in the design language document with the commit; the
  driver's accessibility walk is the automated gate (`docs/constitution.md:49`).

## Steps
Each control step ships three kinds of test: headless (`tests/control-<name>.test.byn` on `UiTest`,
`src/kit/ui/testkit/ui.byn:117`), goldens (one state sheet per theme: light, dark, high contrast, in
`tests/golden/control/`, generated by `scripts/gen-goldens.sh`), and a driver test on a real window (a case in
`scripts/ui-check-macos.sh` plus a driver run in the pattern of `scripts/driver-accept-macos.sh`: keyboard,
pointer, focus, accessibility walk). "Tests" in the table means all three unless it says otherwise. Goldens of the
default look wait for the step 3 approval.

| Step | What | R# | Done when |
|---|---|---|---|
| 1 | Probes (done, recorded above). Budget measurement run: `tools/budget/` and `scripts/budget-macos.sh` measure, on what exists today, input to updated frame for the text field, `Pipeline.frame` time and memory for 100 and 1,000 styled nodes, first frame of the window demo, memory slope over 10,000 scroll and typing events. Results stored under `budget/` with machine and commit | R15 | The run completes on the reference Mac; the numbers are sent to the owner; nothing is enforced |
| 2 | Style and node prerequisites: part name column and `::part(name)`; contrast guard and `Pipeline.contrast`; text colour and size reach glyph runs; new roles (owner confirms the list) | R2, R13 | Headless tests: a `::part` rule styles only that part; a contrast rule applies only with contrast on; a styled label's run colour follows dark mode. Laws 011 and 012 still pass |
| 3 | Design language: Claude drafts `011-design-language.md`, `tokens.css`, `controls.css` and a golden state sheet for every M2 control in light, dark and high contrast, drawn from static nodes with flags set by hand. Neon critiques. Includes the probe for accent colour and text size, and `PlatformSettings` plus the AppKit read of dark, contrast and reduced motion | R13, R14, R16 | The owner approves the document and the sheets; the accent and text-size option is chosen; a windowed check shows the demo following the OS dark and contrast settings |
| 4 | `kit.ui.control` core: `Ui`, parent-explicit builder, containers (row, column), `EventKind.control`, `Platform.post`, `ui.handle`/`ui.frame`, hover and the pointer default (todo `:106`). Controls: label, separator | R1, R3, R4, R5, R6, R7a | Tests for label and separator. Headless: moving over content sets arrow, over a text field sets text, leaving restores arrow (asserted on recorded `setPointer` calls); an unused chord returns false; a posted control event comes out of `nextEvent` with its source |
| 5 | Focus model; button (press behaviour) | R1, R6, R7a, R10 | Tests for button. Headless: Tab and shift-Tab visit focusables in order and skip disabled; Space and Return press; a press on a disabled button posts nothing; pointer focus does not set focusVisible. Driver: click and key press both produce one `press` |
| 6 | Accessibility capabilities end to end (AxNode, bridge, publisher, driver matchers); checkbox (toggle behaviour) | R6, R11, R12 | Tests for checkbox. Law 019 extended and passing. Driver: `toBeChecked` flips on click and on Space; the AX walk shows the toggle capability. `.textInput` no longer special-cased in `axTree` |
| 7 | Text field as a control (wraps `TextField`, bound to a node); text area | R6 | Tests for both. The existing edit tests (`tests/edit-*.test.byn`) pass unchanged. Driver: type, select, value and selection through `toHaveValue`/`toHaveSelection` |
| 8 | Scroll view with scroll bars; scroll bar on its own against an app-owned model | R6 | Tests for both. Headless: wheel, drag of the thumb, page click, keyboard; the standalone bar reports the asked offset and takes an app-adjusted offset back with one frame and no intermediate position; range capability published |
| 9 | Split view (drag, keyboard resize, resize pointer shapes) | R6 | Tests. Headless: drag and arrow keys move the divider within limits; the pointer shape over the divider is the resize shape |
| 10 | Display list: image primitive and vector path primitive, in the contract, raster back end and present; rounded-rect fill in present | R6, R13 | Render goldens for both primitives; laws 001 to 005 pass; a native check shows rounded corners |
| 11 | Icon (vector) and image controls | R6 | Tests for both. Goldens at scale 1 and 2. AX: an image has role and name; a decorative icon is absent from the tree |
| 12 | Progress, determinate and indeterminate (tick-driven; static with reduced motion) | R6, R16 | Tests. Headless: range capability; with reduced motion no tick is requested (`wantTicks` off) and the idle law 003 holds; a determinate bar at rest requests no ticks |
| 13 | Virtualized list (row pool, `IRows`, selection, keyboard, position capability) | R5, R6, R8, LC2, LC3 | Tests. Laws 021 (LC2, without IME) and 022 (LC3) as property tests. Headless: node count and per-frame work equal for 1,000 and 1,000,000 rows; a focused field in a row keeps focus and caret across inserts and removes. Driver: scroll, select, `toHaveCount` on visible rows |
| 14 | Canvas (low-level control surface: `setSize`, `setPaint`, raw events, `setAccess`, focus) | R3, R6 | Tests. Headless: raw key, text, pointer and scroll events arrive tagged and in node coordinates; the canvas takes its place in tab order; an unused chord passes on |
| 15 | Status bar (composite of container, labels, controls, built with public calls only) | R3, R6 | Tests. The file imports nothing outside the public builder (checked by the register test) |
| 16 | Command registry; bind button and checkbox to commands; chord lookup | R9 | Headless: disabling a command disables every bound control in one frame; a chord posts one `command` event; ticked state shared |
| 17 | Overlay facility (layer, placement, dismissal, modal scope) | R6, R10 | Headless: placement flips at window edges; Escape and outside press dismiss; a modal overlay blocks hits below. Goldens of an overlay over content |
| 18 | Context menu (kit menu surface, one level, from command ids) | R6, R9, R10 | Tests. Headless: secondary press (`button` 1, `platform.byn:57` doc) and the `menu` key open it; arrows move; Return activates; state comes from the registry |
| 19 | Dialog and alert (modal overlay, focus trap and restore) | R6, R10, LC4 | Tests. Law 023 (LC4) as a property test over open and close sequences. Driver: Tab stays inside; closing returns focus |
| 20 | Native macOS menu bar from the command registry (internal hook) | R6, R9 | Windowed check: the menu bar shows the commands; a shortcut and a menu pick both post the same `command` event; enabled and ticked follow the registry. Register entry written |
| 21 | Native open and save panels (internal hook) | R6 | Windowed check: the result arrives as one control event; cancel arrives as `dismiss`. Register entry written. A driven run stubs the panel through the fake platform (`Platform.fake`, `platform.byn:195`) |
| 22 | Look replacement and custom-control proofs: a button with a replaced look, a composed control, a low-level control, each built in a test; internal-hooks register and its test | R1, R3, R4, LC1 | Law 020 (LC1): for every built-in and a replaced look, the key, focus and accessibility traces are equal. The three test-built controls pass the same driver checks as a built-in |
| 23 | Sample app `src/demos/controls/`: a form, a list of 10,000 rows, a status bar, M2 controls only; driver suite; accessibility walk; VoiceOver record | R4, R12, R18 | The demo runs; the driver suite passes; the walk shows role, name and capabilities for every control; the hand check is recorded with the commit |
| 24 | Budget run over the M2 set (per control: input to frame, frame time animating, memory; first frame of the sample window; memory per visible row). Owner sets the numbers; then the run enforces them | R15 | Numbers approved and stored; the run fails with a deliberately slowed control and passes without it |
| 25 | Close M2: every M2 control has its three test kinds and an approved golden set; LC1 to LC4 are in `docs/laws/` and pointed at from the constitution | R14, R17 | `scripts/check-law.sh` passes for 020 to 023; no M2 control lacks a golden set |
| 26 (M3) | Radio (group arrow keys) and toggle | R7, R10 | Tests |
| 27 (M3) | Slider (range behaviour, track and thumb parts) and link | R7 | Tests. Link underline needs `text-decoration` (contradiction 4) or a border part |
| 28 (M3) | Tooltip and dropdown/combo (overlay `.tip` and `.menu`) | R7 | Tests |
| 29 (M3) | Tabs and toolbar (groups; toolbar from command ids) | R7, R9, R10 | Tests |
| 30 (M3) | Menu (non-native): submenus, a non-native menu bar; filterable list popup | R7, R9 | Tests |
| 31 (M3) | Virtualized tree (list pool, level and expanded) | R7, R8 | Tests; law 022 extended |
| 32 (M3) | Virtualized table (list pool, column parts, header) | R7, R8 | Tests; law 022 extended |
| 33 (M3) | Revisit reactive bindings against the Bayān version then current; rerun p10, p12, p13b | R5 | A note with the probe results and a decision |

## Edits needed outside this worker's paths
- Move the spec to `docs/specs/011-standard-controls/011-spec.md`.
- `work/todo.md`: add the Bayān heap note (evidence `tmp/009-rss.out`); it is cited by the brief but absent.
- `work/milestones.md`: Neon noted it says Windows first (not re-read here); this plan is macOS first, as the brief says.
- Keep the probe sources somewhere tracked if the owner wants them; `tmp/` is ignored.
