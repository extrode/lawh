# 019 — The app API (L1)
Status: approved to build (2026-12-24); the shape may still change with the owner's notes. Code: `examples/api-l1`.
Reviewed by Neon the same day, twice: 13 findings on the text, all taken in, and 9 on the shape of the code, taken in but for the stored row action (R16a).
The owner agreed to the plan on 2026-12-24.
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
- A nested part's action is wrapped as it is made: `buildPanel(ref v, for: p, by: x => Act.panel(x))` calls
  `wrap(.save)` for each control. The function is only called while building, so nothing is stored. Bayān has no generic
  methods yet (BYN2022), so a part's builder is a free function.
- Allocations can be counted exactly on macOS (`malloc_logger`): 1,000 of 1,000 in a C trial. Bayān has no counter.
- Not there: a parameter labelled by its own name (Q1312, decided, not built), a literal that turns into `Text`.

## Requirements

### Units (decision 013, D4)
- R1 L1 takes and gives lengths as units: `Extent`, 1/64 point in an `i32`, and `Points`, written `24pt`. A fraction is
  written `12pt + 32ptu`. Layout and painting keep `f64`; the conversion is exact both ways for any 1/64.
  Any other `f64` goes to the nearest 1/64, ties to even; past the range it stops at the end; NaN is 0. Places may be
  negative; a negative size or gap is taken as 0.
- R2 An `Extent` is for sizes, gaps and places in a window. A place in a document or a grid's content never is one: an
  `i32` of 1/64 points ends at about 33 million points, which 1.4 million rows of 24 points pass. Those keep row and
  line anchors, as the grid and text view have.
- R3 `Ui`'s own calls keep `f64`. A second set of labels there would break both apps for no gain yet.

### View and handles
- R4 `Controls` holds a `Ui` (public, so an app may use it directly) and does everything that reads or changes a control.
  `View<A>` holds the `Controls` (`v.controls`) and the actions, and makes controls. Only making one needs the action
  type, so a part's `act` and `refresh` take `ref Controls` and work the same at any depth of nesting.
- R4a Every handle has an empty value (`Field {}`), which behaves as a stale one (R6). A part is made first and its
  handles are filled in as the controls are (`p.find = v.field(…)`), so none is written three times. A window holds its
  parts always, not as nullables (Bayān doesn't change an optional in place, BYN2211); closing one puts an empty one back.
- R4b `beginRow`, `beginColumn` and `beginDialog` return a handle (`Box`, `Dialog`), and `end` takes it: closing another
  one than the innermost panics and names both. A `Box` can be shown and hidden, so a field goes with its label.
  `beginDialog` takes the action of Esc as its `for:`, so leaving
  it out is a compile error (Bayān allows no required `dismiss:`), and is closed by `endDialog`.
- R5 Each control's call returns a handle of its own type (`Field`, `Check`, `Button`, `Label`, `Choice`, `Rows`,
  `Grid`; a text area is a `Field` too). Operations are on `Controls` with the handle as object: `c.text(name)`,
  `c.setText(greeting, to: x)`. Every setter is `set` and what it sets: `setText`, `setShown`, `setEnabled`, `setSelected`,
  `setClass`.
  A call a control doesn't have is a compile error. All shown or spoken text is `Text`, never `string` (L027).
- R6 What a handle reads is optional (`string?`, `bool?`): a handle into something dropped answers null, or does nothing
  when set. It never reaches another node, even one reusing the slot. (`Ui.text` answers "" there; `View` checks first.)
- R7 A control with no visible text (icon button, field, slider) has a `name` parameter with no default: leaving it out
  is a compile error.
- R7b What `View` makes: labels, buttons, checkboxes, fields, lists, grids, icons, images, canvases, progress bars,
  spinners, the status bar; rows, columns, scroll views and splits that hold others (`Box`, `Split`); dialogs, menus and
  tips over the window (`Dialog`, `Popup`). `c.close` closes any of the last three. The rest is on `c.ui`.
- R7c Made in one call (the ports needed two or three): `class:` on every control and box; `label(cut:)`,
  `field(hint:)`, `button(focusable: false)` for one the pointer alone reaches; `beginButton` … `endButton` for a button
  that holds an icon and more than one text; `commandButton(id)` for a command's button; `beginDialog(at:, closesOutside:)`;
  `beginTip(from:, for:)` for one that tells when the user closed it. A `begin…` never ended panics at the next event.
  `Controls` names (`setName`), styles parts of a label (`setSpans`), selects a field's text (`selectAll`) and says whether
  a dialog is open (`isOpen`). Setting what is already so asks for no memory (R14).
- R7a `context:` on a text tells translators what it is; the same words in two contexts are two catalog entries (D8).

### Actions
- R8 `for: .action` gives a control its action. An event returns at most one action, shared and not copied (`Arc<A>?`), so
  an action owning a string costs nothing to return; an event with none (hover, resize) returns null.
- R8a Dropping a control drops its action. Finding an event's action doesn't get slower with more controls.
- R9 One control may have actions for more than one thing it does (a list's select and open); the kind is named at the
  call, never guessed from the payload.
- R10 Actions are data: no closure is stored. `do: KitAction` (015, 1) is added only if a port needs it.
- R11 A nested part has its own union. Its builder takes a function that wraps each action in the parent's
  (`.panel(inner)`) as the control is made; the parent's `act` hands the inner action back to the part.

### Showing state (D2)
- R12 The app's state is its own struct. One turn is `act` (changes the state), then `refresh` (sets what shows it). Setting an equal value is a compare and nothing
  else: no catalog lookup, no node change, no allocation, no repaint. An event with no action runs none of them.
- R12a `focus` asked for in `act` reaches a control still hidden, which `refresh` then shows.
- R12b A part that ends gives its parent the outcome as a union (`stay`, `cancelled`, `apply(plan)`) from `act`. The parent
  closes the dialog (`c.close(dialog)`); focus goes back to where it was (law L026). No `closed` flag.
- R13 `Cell<T>` is for one value shown in several places. `cell.show(ref c, for: control, by: setter)`
  adds a control; `cell.set(ref c, to: value)` changes those that show it, at once, and forgets one that is gone. It lives in the
  app's state like any field, and the setter is one of `Controls`, so `refresh` and cells speak the same words.
- R14 `refresh` and the cells allocate nothing when nothing changed, and nothing for a changed number or bool. A changed text allocates
  that text only.

### Lists
- R15 A keyed list keeps a row's node, focus, caret and scroll place through inserts, removes and moves, its own moves
  included: a moved row is reordered, never removed and put back. When the focused row is removed, focus goes to the
  next row, else the one before, else the next control in the window.
- R16 A virtual list makes rows for what is in view, over `IRows`, and asks for no row it doesn't show. Large tables stay
  `Ui.grid`, reached through a `Grid` handle.
- R16a Which row: a row the app made carries its own action (`.remove(key)`). A virtual list has one action per kind
  (`.open`), and `act` asks the list (`c.opened(list)`), so scrolling makes no actions. A stored `i => .open(i)` was
  tried: it can't be wrapped by a parent, since the wrapped one captures and Bayān won't store it (BYN3223).
- R16b A virtual list may have rows that can't be selected (headings), which the arrows pass over. A field may lead a list:
  focus stays in the field while the arrows, Page Up/Down and Return act on the list (Midad's search and picker).
  With `setLead(list, by: field, wraps: true)` they go round at the ends, and Ctrl-N and Ctrl-P are arrows. One click opens
  a row with `rows(oneClick: true)`. `c.renew(list, to: count)` fills the rows in view again after a new search, and
  `c.reveal(list, at: row)` scrolls a row into view with its heading above it.
  `rows(select: action)` tells of each move the user makes, for a pane that follows the list; `c.rowsChanged(list, from:, by:)`
  says that rows came or went there, so the chosen row stays the same item.

### Tasks
- R17 Work off the window's thread is a job of a `Jobs<I, O, A>`, one for each kind of work, and its result comes as an
  action. A job belongs to the control it is started for (`jobs.start(input, for: dialog, by: r => .read(r))`), most often
  a dialog or a box, and is cancelled when that is gone; with no control named it belongs to the window. Starting a second
  with the same `key` replaces, waits, is refused or runs beside, as the `Jobs` was made. The app asks `jobs.next` after
  every event.
- R17a A critical job (a save) outlives its control. `jobs.orElse(for: box, by: …)` names each parent and what wraps the
  result for it, the nearest first; the result goes to the first still there, and with none it is dropped and logged.

### Commands and keys
- R20 A shortcut is written `mod+s`: ⌘ on a Mac, Ctrl elsewhere. `cmd-s` still works, as an old name, until the one rename
  (D9).
- R20a A command has one action, named where it is added (`v.command("save", as: title, for: .save, by: "mod+s")`). Its
  shortcut, its menu item and its buttons (`v.commandButton("save")`) all ask for it.
- R21 Keys follow one rule for every control (D10, doc 023 §7.3): a ⌘ chord (Ctrl on Windows and Linux) or an F-key bound
  to a command goes to the command, enabled or not, except AltGr typing a character; any other key goes to the focused
  control, then up through its parents, then to a command. Two exceptions: a command on plain Return or Space comes before
  a focused list or grid (spec 017 R13a), and a focused canvas is given every chord and passes on what it doesn't want.
- R21a A one-line field keeps the ⌘ chords it edits with (⌘⌫, ⌘←, ⌘A), whatever they mean in the rest of the window. A text
  view is the window's content, so there its app's commands win, but for cut, copy, paste and select all.
- R22 Cut, copy, paste, undo and select all act on the focused control. Each control answers them once, for the keyboard and
  the menu alike, also when the item is the app's own; the grid gains ⌘C and ⌘V. When a text view has nothing to copy the
  app's command runs; a delete or a field's copy with nothing to do ends there, so ⌘⌫ in an empty field never moves files
  to the Trash.

### Tests
- R18 A test finds a control by role and name, presses it, and reads the state. The name can be matched by catalog key
  (`el.role(.button).saying("save")`), so one test runs in every language. No match, or two, fails and lists the names there were.
- R19 `View` runs with no window, as `Ui` does; `View.detached()` lets a test call `act` alone.
- R23 A test can hold the clock: `run.advance` moves it, and `ui.settle()` in a live test runs jobs until none is left.
- R24 `expectWindow(to: .tree(path))` compares the accessibility tree (role, name, value, states, place) with a text golden.
- R25 Doc 023 §8.2's rules are checked at every step of `UiFuzz` (one focus, on an enabled control with a size; a name on
  every control) and, for what only the app's side can see (nodes left behind, stale handles, a second `refresh`, jobs of a
  closed dialog), in `tests/view-fuzz.test.byn`. Live tests check hangs and each frame's damage.

## Not in 0.4

- Markup (L2) and closures.
- New labels for `Ui`'s calls, and the end of `cmd-s`: one rename, when Q1312 ships.
- Typed class names from the CSS compiler.
- D7, native controls taking layout only: with the native controls of 0.5.

## The proof gate (decisions 013 D1 and 015 2b)

The method is fixed here, before any port, and isn't changed after.

- **Ports:** Dalil's batch rename (`src/window/batch-rename.byn`) and Midad's find bar, each at a commit named before
  work starts, copied into `examples/` as read-only sources. Same behavior: one key script gives the same log and the
  same last picture in the original and the L1 port.
- **Lines:** `bayan format`, then count lines that are neither blank nor only a comment, in the port's own files. The L2
  version is written on paper by the rules of doc 023 §4. No parser reads it yet, so it is formatted by hand to `bayan
  format`'s style, then counted by the same script; both files are kept, so the count can be checked. L2
  needs at least 30% fewer than L1 on **each** port.
- **Bug classes:** for a stale handle into a dropped region, and a binding that allocates, one small wrong program each.
  L2 passes if doc 023's rules make both compile errors.
- **Allocations:** counted with `malloc_logger` over 1,000 keystrokes and 1,000 idle frames after a warm-up of 100, in a
  `fast` build. L1 updates in the places L2's `sync` would (compare, then set). What L2 would lower to is written by hand
  as a third program, compiled, and run with the same script. The counts must be equal.
- All three, on both ports, or L1 is the API.

## Done when

1. R1 to R25 have tests, and R12 to R16 are proven by counting allocations and nodes, not by reading the code.
2. The gallery runs on L1 with its goldens unchanged.
3. One Dalil screen and one Midad screen are ported as examples; their own repos change only if they choose.
4. The gate is run and its numbers are in `benchmarks/`.

## Order of work

0. The allocation counter, tried on a Bayān program. 1. Units (R1 to R3). 2. `View<A>`, handles and actions (R4 to R11).
3. Test queries, clock and tree goldens (R18, R19, R23, R24), so the rest is tested with them. 4. State and cells (R12 to
R14). 5. Lists (R15, R16). 6. Scopes and tasks (R17). 7. Commands and keys (R20 to R22), the fuzz rules (R25). 8. The
gallery. 9. The two ports and the gate.

## Answered by the owner (2026-12-24)

"Looks about right" to the plan, which proposed both: the 1/64 unit is `Extent` (`ptu`), and `Ui` stays on `f64` until the
one rename (R3).
