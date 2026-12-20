# Decisions for the owner, 2026-12-20

**Answered 2026-12-20: decision 015 (`docs/decisions/2026-12-20-015-owner-answers-memo.md`).**

Each item: the question in plain words, an example, the options, and the recommendation (mine, then Neon's).
Answer by number, e.g. "1: A, 3: now, 6b: tint". Code in sections 1, 2 and 5 is proposed syntax, not
compiled; the runnable versions of today's and the planned API are `examples/api-today` and `examples/api-d`.

## 1. How should an app hear from its controls? Actions or closures

Today every control posts an event into one queue, and the app reads the queue in a loop. Decision 013 (D3)
chose to keep that and give each control a typed **action**: `for: .save`. Bayān 0.5.7 can now store
**closures** (small functions with captured values), so a second shape is possible: `onChange: { … }` as in
SwiftUI, React or Flutter. This is the one choice that every app line depends on, so it is worth a second look.

The real-world case below is Midad's find bar: a field, a "match case" checkbox, Next and Done buttons, and a
"3 of 12" label that follows the search.

### A. Actions (decided in D3, the planned API)

```csharp
union Find { typed; toggleCase; next; done }

struct FindBar {
    Field query
    Check matchCase
    TextCell count
}

FindBar findBar(ref View<Find> v) uses alloc {
    let query = v.textField("Find", for: .typed)        // posts .typed on every change
    let matchCase = v.checkbox("Match case", for: .toggleCase)
    let _ = v.button("Next", for: .next)
    let _ = v.button("Done", for: .done)
    let count = v.textCell()
    let _ = v.label(from: count)                        // follows the cell
    return FindBar { query: query, matchCase: matchCase, count: count }
}

// One function handles every action of the bar.
void act(ref this, ref View<Find> v, for Find a) uses alloc, suspend {
    switch a {
        case .typed, .toggleCase:
            hits = editor.search(v.text(bar.query), exact: v.ticked(bar.matchCase))
            v.set(bar.count, to: Msg.hits(at: 0, of: hits.length))
        case .next:
            editor.reveal(hits.next())
        case .done:
            v.close(bar)
    }
}
```

A test says what the user did and checks the result:

```csharp
test "typing updates the count" {
    var app = UiTest.open(Midad.window())
    app.type("needle", into: .field(name: "Find"))
    expect app.label(.near("Find")) == "1 of 3"
}
```

### B. Closures (the alternative)

```csharp
FindBar findBar(ref View v) uses alloc {
    let query = v.textField("Find", onChange: move (ref Midad m, ref View v, string text) => {
        m.hits = m.editor.search(text, exact: m.exact)
        v.set(m.bar.count, to: Msg.hits(at: 0, of: m.hits.length))
    })
    let matchCase = v.checkbox("Match case", onChange: move (ref Midad m, ref View v, bool on) => {
        m.exact = on
        m.hits = m.editor.search(v.text(m.bar.query), exact: on)
        v.set(m.bar.count, to: Msg.hits(at: 0, of: m.hits.length))
    })
    let _ = v.button("Next", onPress: move (ref Midad m, ref View v) => m.editor.reveal(m.hits.next()))
    let _ = v.button("Done", onPress: move (ref Midad m, ref View v) => v.close(m.bar))
    ...
}
```

Note the `ref Midad m` parameter on every closure. In Bayān a stored closure may not capture `this` or a `ref`
(BYN2821), so it cannot reach the app's state the way a Swift or JavaScript closure would. The kit must hand the
state back in as a parameter, and every closure in an app then has the same long signature.

### Pros and cons

| | A. Actions | B. Closures |
|---|---|---|
| Where the code lives | One `switch` per screen; the control says only *what* happened | Next to the control; read top to bottom |
| Familiar to newcomers | Less (Elm, Redux, Win32 messages) | More (SwiftUI, React, Flutter) |
| Compile-time checks | A missing `case` is an error (an action no control posts any more is not flagged) | Same checks as any function |
| Shared logic | Two controls can post the same action (`.typed, .toggleCase` above) | Each closure repeats or calls a helper |
| Tests, replay, logs | An action is data: it can be printed, recorded, replayed, compared (`==`) | A closure has no name and no `==`; tests can only press the control and look |
| Memory | No allocation per control | One box per closure (Bayān allocates it); small on a settings screen. Virtual lists and grids recycle a window of rows, so it stays bounded there too, but each recycled row re-creates its boxes |
| Re-entrancy | Handled after the control finishes, in order | Runs during the control's update unless the kit queues it (then it is actions with extra steps) |
| Bayān today | Works on 0.5.6+ | Needs 0.5.7; cannot capture `this`/`ref` (see above); cannot cross threads or channels |
| Payloads | `for: .rename(row.id)` carries data | Captures carry data |
| Menus, shortcuts, the command palette | The same action can be bound to a menu item and a chord | A closure must be wrapped in a command to be listed or bound |
| Accessibility and UI tests | The action name can name the control's purpose | Nothing to name |
| Naming and size | A union variant per thing the user can do; a big screen grows a long `switch` unless split into parts with their own unions | No names to invent; each handler is where its control is |

**Hybrid C:** actions stay the base; a closure form `on: { … }` is sugar that the kit turns into an action. It
keeps the testing and memory story but gives two ways to do one thing, and still carries the `ref App` parameter.

**My recommendation: A, as decided.** The Bayān rule against capturing `this` takes away the main comfort of
closures, and actions are what make Lawh's tests, menus, shortcuts and the command palette work from one list.
Revisit when Bayān can capture a borrow safely.

**Neon's view:** A too; details at the end of this file.

## 2. The shape of the app API (where 013 left it)

Three layers, decided in 013 except the markup gate:

| Layer | What it is | Status |
|---|---|---|
| L0 | Today's `Ui`/`NodeId` calls; events are matched by string and node | Shipped; Dalil and Midad use it |
| L1 | Typed handles (`Field`, `Check`), cells that controls follow, typed actions, keyed lists, tasks | Prototyped (`examples/api-d`), not shipped |
| L2 | A `markup v { … }` block (Bayān language feature) that lowers to L1 | Only if the proof gate passes: ≥30% fewer lines on Dalil's rename and Midad's find bar, two bug classes become compile errors, no extra allocation |

The same checkbox in each layer:

```csharp
// L0, today
app.wrap = ui.checkbox(Text.verbatim("Word wrap"), to: app.page)
...
if e.key == "change" && e.source == Access.key(app.wrap) { app.draft.wrap = ui.ticked(app.wrap) }

// L1, planned
let wrap = v.checkbox("Word wrap", for: .toggleWrap, isTicked: draft.wrap)
...
case .toggleWrap: draft.wrap = v.ticked(wrap)

// L2, only if the gate passes
markup v {
    Checkbox "Word wrap" isTicked: draft.wrap for: .toggleWrap
}
```

**Question 2a:** start L1 now (a few days; Dalil and Midad move over screen by screen, L0 stays), or keep
building controls on L0 until Dalil's list of asks is done? **Mine:** start L1 after the current Dalil batch: every
new control written on L0 is one more to port.

**Question 2b:** run the D1 proof gate (port Dalil's rename and Midad's find bar to L1, measure) right after L1
lands? **Mine:** yes; it decides whether Bayān needs the markup feature, and Bayān's planning waits on it.

## 3. Release 0.2.0

All checks are green on Bayān 0.5.7. You allowed tagging without asking. **Question:** tag now, or after the
current batch (drag zone, window modes, L032 rework) lands tonight? **Mine:** after the batch, so Dalil's blocking
drag fix is in the release.

## 4. What Dalil gets next (order)

Running now: the drag regression (blocking), double-click on one row, keys after full screen, window tabs off,
smooth maximize, window position, dark title bar, notifications, always-on-top and see-through windows.

Still waiting, my proposed order:

1. **Clean and dark file list**: grid colors from the stylesheet (dark mode follows), lines and stripes on/off,
   live row height and text size (⌘+ / ⌘− zoom), a quieter focus ring for the grid, tooltips on cells, hover color,
   right-click on the header.
2. **Open With, Share, Services, tag colors** in context menus (the Mac's own entries).
3. **Drops on sidebar rows**, a Help menu with search, scrolling menus for long "›" lists.
4. **Group headers** (by date) and an **icon/gallery view**.

**Question:** this order? **Mine:** yes; 1 is what the owner sees every second.

## 5. Grid colors: stylesheet or code?

Dalil asked for either a code setter (`ui.setGridLook(grid, …)`) or stylesheet hooks (`::part(row)`,
`::part(header)`). Example of the stylesheet way:

```css
table.files::part(row)            { border-bottom: none; }
table.files::part(row):nth-child(odd) { background: transparent; }
@media (prefers-color-scheme: dark) {
  table.files::part(header)       { background: transparent; color: var(--secondary-label); }
}
```

| | Stylesheet | Code setter |
|---|---|---|
| Dark mode, high contrast | Free: the sheet already switches | The app must switch colors itself |
| One way to style | Yes, as every other control | A second way, for the grid only |
| Live changes | Change a class (`files.compact`) | Call the setter |
| Work | More (the CSS compiler learns `::part`) | Less |

**Mine:** stylesheet, plus `setRowHeight` and text size in code (they are layout, not looks).

## 6. Small look calls (all visible in `tools/visual-pass/2026-12-20.html`)

| # | Question | Mine |
|---|---|---|
| 6a | Lines between rows in Finder-style lists: off (Finder) or on? | Off |
| 6b | A hovered tab shows only its ×. Also a faint tint? | Faint tint, as Safari |
| 6c | Current line number in the text view: tinted only with focus, or always (dimmer without focus)? | Always, dimmer without focus |
| 6d | Cut files at 30% opacity, hidden at 50%. OK? | OK |
| 6e | Arabic menus: shortcuts at the left edge, read left to right. Matches a real Arabic Mac? | Needs your eye |
| 6f | Arabic menu names (e.g. Zoom "تكبير/تصغير") match macOS's own? | Needs your eye |
| 6g | Arabic app on an English Mac: menus read right to left, but the bar's order follows the Mac. OK? | OK (macOS does the same) |
| 6h | Header click sorts on mouse up (Finder), not mouse down. OK? | OK |

## 7. Drag badges

| # | Question | Mine |
|---|---|---|
| 7a | A drag from another app shows no "+" until the app says it takes it. OK? | OK (safer) |
| 7b | A drag inside the app shows "+" (copy) until the app answers. Finder treats a drag on the same disk as a **move** (no "+"); "+" only with ⌥ or across disks. Change the default to move? | Yes, move (Neon caught this) |

## 8. Notifications need an app bundle

macOS sends notifications only for apps with a bundle id. A bare `bayan run` binary has none. **Question:** fine
that notifications work only in a packaged `.app` (dev runs fall back to a Dock bounce and badge)? **Mine:** yes.

---

## Neon's review (Gemini, independent, 2026-12-20)

Neon read this memo, decision 013, doc 023 and both example apps. Its three corrections (the "unused action"
claim, the memory row, and 7b) are already applied above. In short:

**1. Actions vs closures.** The Bayān rule (a stored closure cannot capture `this` or a `ref`) is described
correctly, and it "strips away the main reason closures feel good in SwiftUI or Flutter". Closures do have real
advantages the first draft underplayed: the handler sits next to its control, and there are no action names to
invent. Actions have real costs: unions grow and one `switch` can get long unless a screen is split into parts.
Other toolkits' shapes were checked: SwiftUI/Flutter/Compose rely on capturing mutable state, which Bayān refuses;
Dear ImGui's `if button("Next") { … }` needs a rebuild every frame, which Lawh's retained tree avoids on purpose;
Java/Android listener interfaces add boilerplate and lose actions-as-data. Hybrid C is "the worst of both worlds".
*Neon recommends: A (actions), as decided in D3.*

**2. L1 timing and the gate.** Agree: every screen written on L0 is code to port later; settle the 1/64 pt units
(D4) before L1 ships. *Neon recommends: start L1 after the current Dalil batch; run the gate right after.*

**3. Release.** Tagging before the batch would ship without Dalil's blocking drag fix and force a 0.2.1.
*Neon recommends: tag after tonight's batch.*

**4. Dalil's order.** *Neon recommends: keep 1 → 2 → 3 → 4.*

**5. Grid colors.** *Neon recommends: stylesheet for colors, stripes and lines; code for row height and text size.*

**6. Look calls.** *Neon recommends: 6a off, 6b faint tint, 6c always (dimmer without focus), 6d OK, 6e–6f your
eye (it believes NSMenu in right-to-left puts shortcuts at the left with the key glyphs left to right), 6g OK,
6h OK.*

**7. Drag badges.** 7a agree. 7b disagree: inside one app and disk, a Mac drag is a move, so "+" by default would
look backwards in Dalil. *Neon recommends: move by default, "+" only when it is really a copy.*

**8. Notifications.** `UNUserNotificationCenter` needs a packaged `.app` with a bundle id; bare binaries fail.
*Neon recommends: yes, real notifications in bundles, Dock bounce and badge in dev runs.*

## Summary of recommendations

| # | Question | Mine | Neon |
|---|---|---|---|
| 1 | Actions or closures | A, actions | A, actions |
| 2a | Start L1 | After this Dalil batch | Same |
| 2b | Proof gate right after L1 | Yes | Yes |
| 3 | Tag 0.2.0 | After tonight's batch | Same |
| 4 | Dalil's order | 1 → 2 → 3 → 4 | Same |
| 5 | Grid colors | Stylesheet; size in code | Same |
| 6a–h | Look calls | as table | Same; 6e–f need your eye |
| 7a | No "+" from other apps until accepted | OK | OK |
| 7b | Inside the app | Move by default | Move by default |
| 8 | Notifications only in `.app` | Yes | Yes |
