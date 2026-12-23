# 019 — The app API (L1)
Status: draft (2026-12-24), for the owner's review; nothing built in `src/`
Created: 2026-12-24

The owner's decisions are taken as given: 013 (D1 to D10 of doc 023) and 015 (actions are plain data, no closures, no app
state in the core). This spec says what 0.4 builds from them. Prototype: `examples/api-d`. Design: doc 023.

## Problem

An app on today's `Ui` keeps node ids by hand, compares event sources with `Access.key(node)`, and calls a setter for
every value that may have changed. A stale id, a wrong-kind call or a forgotten setter is found by running the app. The
same two-screen app is 189 lines on `Ui` and 158 in design (d).

## Outcome

An app declares its controls once, gets its own typed actions, keeps its state in its own plain struct, and may drop to
`Ui` for anything the new layer lacks. `Ui` stays as it is: Dalil and Midad can move one screen at a time or not at all.

## Probed on Bayān 0.5.8 (2026-12-24)

- `View<A>` and `Cell<T>` compile as generic structs, so there is one `View` for all apps and no `TextCell`/`BoolCell`.
- An action may own a string (`rename(string to)`). `View` keeps each in an `Arc`; handing one to the app shares it,
  so an event allocates nothing here, and `act` may add or drop controls while it holds the action.
- Bayān has units: `unit Points(pt) = 64 ptu` over an `i32`. `24pt` is a literal, a bare `24` is a compile error, sums
  are exact, and nothing is left of it at run time.
- Not there: a parameter labelled by its own name (Q1312, decided, not built), a literal that turns into `Text`.

## Requirements

### Units (decision 013, D4)
- R1 L1 takes and gives lengths as units: `Extent`, 1/64 point in an `i32`, and `Points`, written `24pt`. A fraction is
  written `12pt + 32ptu`. Layout and painting keep `f64`; the conversion is exact both ways for any 1/64.
- R2 An `Extent` is for sizes, gaps and places in a window. A place in a document or a grid's content never is one: an
  `i32` of 1/64 points ends at about 33 million points, which 1.4 million rows of 24 points pass. Those keep row and
  line anchors, as the grid and text view have.
- R3 `Ui`'s own calls keep `f64`. A second set of labels there would break both apps for no gain yet.

### View and handles
- R4 `View<A>` holds a `Ui` (public, so an app may use it directly) and the actions of its controls.
- R5 Each control's call returns a handle of its own type (`Field`, `Check`, `Button`, `Label`, `Choice`, `Rows`,
  `TextArea`, `Grid`). Operations are on the view with the handle as object: `v.text(name)`, `v.set(greeting, to: x)`.
  A call a control doesn't have is a compile error.
- R6 A handle into something dropped answers null, or does nothing when set; it never reaches another node, even one
  reusing the slot.
- R7 A control with no visible text can't be made without a name for assistive apps.

### Actions
- R8 `for: .action` gives a control its action. An event returns at most one action, by value of the app's union; an
  event with none (hover, resize) returns null.
- R9 One control may have actions for more than one thing it does (a list's select and open); the kind is named at the
  call, never guessed from the payload.
- R10 Actions are data: no closure is stored. `do: KitAction` (015, 1) is added only if a port needs it.
- R11 A nested part with its own union is mapped by its parent (`.panel(inner)`).

### Showing state (D2)
- R12 The app's state is its own struct. After an action, `review` sets what the state says; setting an equal value is a
  compare and nothing else: no node changes, no allocation, no repaint.
- R13 `Cell<T>` is for one value shown in several places. Setting it marks what shows it; `sync` updates those only.
- R14 `sync` allocates nothing when nothing changed, and nothing for a changed number or bool. A changed text allocates
  that text only.

### Lists
- R15 A keyed list keeps a row's node, focus, caret and scroll place through inserts, removes and moves of others.
- R16 A virtual list makes rows for what is in view, over `IRows`, and asks for no row it doesn't show. Large tables stay
  `Ui.grid`, reached through a `Grid` handle.

### Tasks
- R17 A task belongs to the screen that started it and is cancelled when that screen is dropped, unless marked critical.
  Its result comes as an action. Starting a second with the same key replaces, waits or is refused, as asked.

### Tests
- R18 A test finds a control by role and name, presses it, and reads the state. Not found lists the names there were.
- R19 `View` runs with no window, as `Ui` does.

## Not in 0.4

Markup (L2), closures, new labels for `Ui`'s calls (one rename, when Q1312 ships), `mod+s` chords and the key routing of
D10 (with that rename), typed class names from the CSS compiler.

## The proof gate (decisions 013 D1 and 015 2b)

The method is fixed here, before any port, and isn't changed after.

- **Ports:** Dalil's batch rename (`src/window/batch-rename.byn`) and Midad's find bar, each at a commit named before
  work starts, copied into `examples/` as read-only sources. Same behavior: one key script gives the same log and the
  same last picture in the original and the L1 port.
- **Lines:** `bayan format`, then count lines that are neither blank nor only a comment, in the port's own files. The L2
  version is written on paper by the rules of doc 023 §4, formatted by hand to the same style, and counted by the same
  script. L2 needs at least 30% fewer than L1 on **each** port.
- **Bug classes:** for a stale handle into a dropped region, and a binding that allocates, one small wrong program each.
  L2 passes if doc 023's rules make both compile errors.
- **Allocations:** counted by the allocator over 1,000 keystrokes and 1,000 idle frames after a warm-up of 100, in a
  `fast` build. L1 and what L2 would lower to must be equal.
- All three, on both ports, or L1 is the API.

## Done when

1. R1 to R19 have tests, and R12 to R16 are proven by counting allocations and nodes, not by reading the code.
2. The gallery runs on L1 with its goldens unchanged.
3. One Dalil screen and one Midad screen are ported as examples; their own repos change only if they choose.
4. The gate is run and its numbers are in `benchmarks/`.

## Order of work

1. Units (R1 to R3). 2. `View<A>`, handles and actions (R4 to R11). 3. State and cells (R12 to R14). 4. Lists (R15, R16).
5. Tasks (R17). 6. Test queries (R18, R19). 7. The gallery. 8. The two ports and the gate.

## Open for the owner

1. Unit names: `Points` (`24pt`) follows doc 023. The 1/64 needs a name too; `Extent` (`ptu`) is a placeholder.
   `Length` is taken by layout.
2. R3: leave `Ui` on `f64` until the one rename, as proposed, or change both at once.
