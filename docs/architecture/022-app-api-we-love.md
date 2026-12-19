# 022 — An app API we'll love (draft, 2026-12-19)

Status: **draft for review** by the owner, Bayān and Dalil. It builds on doc 019 (needs) and doc 021 (shapes
compared; option (a) built in `examples/api-a/`).

## Why (a) isn't enough

The owner asked for an API people love, not one they tolerate. Two reviews point the same way. One read Dalil's real
UI code as its author would; the other critiqued (a) as SwiftUI/Compose/Flutter/Slint users would.

**Dalil today, in its own code:**
1. **Four calls per widget, each swallowing errors.** `ui.button`, `setTestId … catch {}`, `addClass`, `setName`
   (`batch-rename.byn:102-135`).
2. **`NodeId` fields with sentinels, cleared by hand.** It polls `overlayOpen` to notice Esc (`go-to.byn:26-28,175-181`;
   `batch-rename.byn:62`).
3. **Strings for events and commands.** `e.source == Access.key(list) && e.key == "select"`, `e.text == "view.sortName"`
   (`side.byn:439-490`, `window.byn:86-101`).
4. **Changing a label means walking the tree** (`firstChild`/`nextSibling`), plus setting text, name and class by
   hand (`side.byn:91-94,585-596`).
5. **One global `IRows` dispatches by parent.** Reordering is `rowsChanged(-before)` then `rowsChanged(+after)`
   (`window.byn:283-303`).
6. **Hand-written hit tests, and a fake ⌘A to select all on focus** (`places.byn:89-105`, `side.byn:556`).
7. **Async work is one god `Job`/`Done` struct.** Fibers are spawned by hand, results are polled, and stale paths are
   guarded by hand (`tasks.byn:15-59`).
8. **A borrow error (BYN3004/3005)** stops a struct that owns a `List` from lending cells to the grid
   (`columns.byn:19-23`).

**Option (a) fixes 1, 3 and part of 2. It leaves:**
- **Unchecked string ids:** a typo returns the root silently. A stale-id bug was caught only by pixel snapshots.
- **One flat `Action` enum** for the whole app, so a reusable panel can't own its events.
- **State duplicated in the app and the widgets,** with every dependent widget poked by hand.
- **No incremental lists.**
- **Async outside the API.**

## Proposal (d): typed handles, cells, keyed lists, tasks

All of this sits on today's retained `Ui`/`NodeId` tree, which stays the low-level layer: no rebuild, no diff of
the whole tree, no GC, and the editor and the 100k-row grid unchanged.

| Piece | What the author writes | What it removes |
|---|---|---|
| Typed handles | `let name = v.textField("Name", for: .greet)` returns a `Field`; `name.text(in: v)` | String ids, tree walks, calling a field method on a label |
| `Cell<T>` | `Cell<string> greeting`; `v.label(from: greeting)`; `greeting.set(…)` | Poking widgets by hand. Once per frame, only changed cells patch their nodes |
| Keyed lists | `v.each(from: items, key: it.id, by: (ref r, item) => …)` | Rebuilds that lose focus and scroll. Inserts, removes and moves keep each row's node |
| Scoped actions | Each panel has its own `Action` type, mapped into the app's | One global enum |
| Tasks | `v.task(key: "read-left", policy: .replace, work: readDir, then: .loaded)`, with progress cells | The god struct, hand polling and stale guards |
| One-call widgets | `id:`, `cls:`, `name:` and `on…:` as arguments; `focus(f, selectAll: true)` | The four calls and the fake ⌘A |

```
c.button("Load", for: .load, enabled: !loading)
c.progress(from: progress, visible: loading)
c.each(from: items, key: it.id, by: (ref r, item) => {
    r.label(item.title)
    r.button("Delete", for: .remove(item.id))
})
```

The full side-by-side (greet window, editable list, async load with progress) is in the review notes, and is
`examples/api-d/` once built.

## What we ask Bayān

Ranked. Each ask has a fallback that works today.

1. **Capturing `ref` app state in a scoped builder lambda** (BYN3002/2821).
   - *Enables:* `nameField = c.textField(…)` inside `v.column(by: …)`.
   - *Fallback:* `into: ref nameField`, or `begin`/`end`.
2. **Generic structs constrained to enums or unions** (`View<Action>`, `Cell<T>` in the kit; BYN1003 today).
   - *Fallback:* an ordinal plus `fromOrdinal`, and monomorphic cells.
3. **Generic methods with more than one instance per binary.**
   - *Enables:* `task<T>`, and per-panel actions.
   - *Fallback:* one task type per app.
4. **Field-level borrows,** so a struct can lend a `List` beside `ref Ui` (BYN3004/3005 in Dalil).
5. **`@discardable` returns.**
   - *Enables:* `c.button("Greet", for: .greet)` without `let _ =`.
   - *Fallback:* `let _ =`.
6. **A string literal converts to `Text`,** while a `string` variable doesn't (L027).
   - *Fallback:* `Text.literal(…)`.

To confirm: unions with payloads already exist (spec §3.12, "a payload-free union is the enum form"). If so,
`.remove(item.id)` works now and isn't an ask. Particles, `dyn (A -> B)` lambdas and `scope`/`spawn` are built in
0.5.8-dev.

## What we ask Dalil

- Would you write the "after" code for batch rename, Places and the main window (in the review notes)?
- What's missing? So far: grid headers, sort marks and resize; per-row context menus; rename in place; drag and drop;
  type to select; settings bound to panes, split and column widths.

## Plan

1. Build `examples/api-d/` on Bayān 0.5.6, with the fallbacks: the same apps as `api-today` and `api-a`. Count
   lines, and record the bugs the API catches at compile time.
2. Fold in Bayān's and Dalil's answers.
3. The owner picks (d), (a) or a mix. Adoption stays additive: today's calls keep working, and (d) moves into
   `src/kit/ui/view/` in phases (handles, then cells, then keyed lists, then tasks).
