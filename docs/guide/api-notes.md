# Notes on the app API, from writing the guide

2026-12-24, Bayān 0.5.8, Lawh at `972ede63`. Each entry is a place where the guide had to explain more than it should,
or where the first version of a sample was wrong. For the people who work on Lawh, not for readers of the guide.

## Faults a newcomer will ship

1. **Disabling the control with the focus leaves the focus on it.** `Ui.setEnabled` (`src/kit/ui/control/ui.byn:2664`)
   sets a flag and no more; `setShown` moves the focus on. Three samples had this fault, and chapter 10's random test
   found it: type, click *Add*, the field is emptied, *Add* is disabled. *Proposal:* pass the focus on as `setShown`
   does, for a bound command too (`syncCommands`).
2. **A list shows old rows after the data changed.** `Rows` binds a row when its index comes in view, so a new search
   result keeps the old titles until one scrolls. The way out is two calls on the layer below,
   `ui.rowsChanged(list.node, from: 0, by: -old)` and `by: new`; Dalil does the same (`src/window/places.byn:697`).
   *Proposal:* `c.reload(list)`, and `c.rowsChanged(list, from:, by:)`. Better still, `IRows` with a `revision` the
   frame compares.
3. **A table shows old cells**, the same way. *Proposal:* `c.reload(grid)` in place of `ui.gridReset(grid.node)`.
4. **A tip closes without telling.** Esc, a press outside and the window losing focus close it, and `beginTip` has no
   action for that. A flag “is open” in the app is wrong from then on; the first version of chapter 6 had one.
   *Proposal:* the same `for:` as `beginMenu`, or `c.isOpen(popup)`.
5. **A menu stays open after a choice.** Each item's action has to close it. *Proposal:* a press on an item closes its
   menu, then gives the action. No case is known where it should stay.
6. **A field straight in a column with a list is squeezed** to 14 points of its 28 (chapter 5, 480 by 480 window, seen
   in the tree). *Proposal:* `flex-shrink: 0` for `textInput` in a `.column` in `controls.css`.

## Things in the way

7. **Lawh's warnings bury the app's errors.** `bayan check` on chapter 1 gives 435 warnings, all in `src/kit/`.
   *Proposal:* ask Bayān not to lint dependencies. Until then clean the kit, most by adding words to `grammar`.
8. **The generators write imports for Lawh itself.** `tools/style/compile.byn` and `tools/l10n/compile.byn` write
   `import kit.…`; an app needs `lawh.kit.…` (BYN2004) and the guide has a `sed` line for it, twice. *Proposal:*
   `--package lawh`.
9. **An app can't import the kit's `look.css`.** `Ui.setSheet`'s comment says to (`ui.byn:406`), but the compiler
   refuses an import that leaves the entry's folder (`src/kit/css/parse.byn:259`), so one copies or links the folder.
   *Proposal:* a fixed name, `@import "lawh:look.css"`.
10. **Setters take `dyn ref`**, so a handle in a `let` can't be used (BYN2104), and one in a field can't be passed
    beside `ref` to its neighbor (BYN3005). A handle isn't changed by any of them. Bayān has no `dyn IHandle` by value
    yet (BYN2809). *Proposal:* ask for it; `setSelected` and `setTicked`, which take the handle's own type, show how it
    should feel.
11. **`run` is the kit's module and every app's function** (BYN3222), and renaming the import makes `UiLoop` need the
    new name too. *Proposal:* rename the module, to `kit.ui.work` for example.
12. **The loop is copied into every app**, up to 25 lines with jobs, and with the choice among nine `control.uiFrame`s
    and `ui.frame`. *Proposal:* one function in `kit.ui.view` that does a turn (`handle`, `action`, `frame`) and leaves
    `act` and `refresh` to the app.
13. **Debug builds go over budget in tests.** Chapter 5's first frame takes 33 ms of layout with `--mode debug` and
    passes in the normal build, which takes some two minutes to compile here. *Proposal:* a higher limit in debug
    builds.

## Gaps in `Controls`

What a first app needs from `c.ui`, the layer the guide would rather not mention:

14. `setName`, for a button whose words don't say enough (chapter 11).
15. Enabling and ticking a command. An unknown id is ignored there, while `v.commandButton` panics on it: one of the two
    is wrong.
16. `setMenuBar` and `setTooltip`.
17. `IRows` and `ICells` speak in `NodeId` and `Ui`. With two lists, `count(NodeId list)` has to be compared with
    `list.node`. *Proposal:* pass the `Rows` or `Grid`, and give `bind` a `ref Controls` and a row to put a label in:
    nine rows in ten are one label.
18. Menu items are buttons (role `button` in the tree, not `menuItem`), without shortcut, tick or separator.
    `Ui.menuItem` has all of them.

## Names

19. `fill(field, with:)` is the one setter not named `set…`. *Proposal:* `setText` for a field too, or say why not where
    `setText` is.
20. `rows.rows[rows.at]` reads badly, and the usual name for a `Keyed` makes it so. *Proposal:* `rows.row`, the one
    placed last.
21. A row's height is `24pt`, a `GridColumn`'s width `240.0`. *Proposal:* `Extent` there too.
22. `act` isn't a verb Bayān knows, so each app begins with a warning (BYN5014) or a line of `grammar`. *Proposal:* ask
    Bayān to add it.
23. A class needs a `var` and a line after the control is made, and a misspelled one is silent. *Proposal:*
    `beginRow(as: "bar")`; checked names are planned already (spec 019, “Not in 0.4”).

## Testing

24. `ui.press("return")` is a bad chord and the hint says `cmd-return`; Return is `ui.type("\n")`. *Proposal:* accept
    `return`, or name `type` in the hint.
25. A message with a value has two invisible characters in it, so `el.label("0 books")` finds nothing and the report
    shows a name that looks the same. *Proposal:* leave them out when names are compared.
26. `--fake-host` takes text as hex only. *Proposal:* `type:Kalila` beside `text:4b61…`.
27. A tree golden of a table holds the kit's own parts: boxes without a size, `AXColumn`, rows called `treeItem`.
    *Proposal:* leave out what has no name and no size.

## For Bayān

28. `by: 24` is answered with “write `24ptu`” (BYN3203), 1/64 of what is meant. The help should offer the units people
    write, `24pt`.
29. BYN3223 advises `move` and a `dyn` function type, which the caller of a library can't act on.

## Where documents, comments and code disagree

The code is right in each. Comments in `src/kit/ui/view/` are fixed in this branch; the rest is listed for its owner.

| Where | Says | Is |
|---|---|---|
| `controls.byn`, `fill` | “as if typed” | The undo steps go and no action comes (`ui.byn`, `refill`). Fixed |
| `controls.byn`, `setEnabled` | “takes no focus” | It keeps a focus it has. Fixed |
| `view.byn`, `beginTip` | “The app closes it” | So do Esc, a press outside and a lost window focus. Fixed |
| `view.byn`, `rows`, `grid` | Nothing on changed data | See 2 and 3. Fixed |
| Spec 019, R15 | Focus of the last removed row goes to the list | To the next control in the window (`keyed.byn`, `end`) |
| Spec 019, R5 | A `Choice` handle | There is none |
| Spec 019, R9 | A list's select and open | `Rows` has an action for open only |
| Spec 019, R5 | Every setter is `set…` | `fill`, `focus`, `close` |
| `examples/README.md`, `api-l1` | “Its controls are stand-ins” | It uses the kit's `View` |
| Doc 008 | `src/kit/locales/` holds only `en.ftl` | `ar.ftl` too |
| Doc 010 | Bayān 0.5.6; the loop on `Ui` | 0.5.8; `View` for new apps |
| `ui.byn:406`, `setSheet` | A theme imports the kit's `look.css` | Refused from another folder, see 9 |
