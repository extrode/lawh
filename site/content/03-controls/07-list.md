# List

A scrolling list of rows, all the same height. Only the rows on screen exist, so 100,000 rows cost what 20 do.

<img src="../../assets/controls/list.png" width="600" alt="A list showing Row 1 to Row 6">

```swift
let results = ui.list(to: page, by: 20.0)   // rows 20 points tall
```

## Rows

You give the rows through a type that implements `IRows`: how many there are, and how to fill row `index`:

```swift
public struct Results : IRows {
    List<string> names

    public i64 count(NodeId list) => names.length

    public void bind(ref Ui ui, for NodeId row, at i64 index) uses alloc {
        let c = ui.table.firstChild(row) catch null
        if c is null {
            let _ = ui.label(Text.verbatim(names[index]), to: row)
            return
        }
        ui.setText(c, to: Text.verbatim(names[index]))
    }
}
```

Draw with `control.uiFrame(ref ui, to: ref p, through: ref results)` in place of `ui.frame(to: ref p)`. `bind` is called only for a row whose index changed, and reuses the row's nodes.

When items are inserted or removed, say so with `ui.rowsChanged(list, from: index, by: delta)`. Rows still on screen keep their nodes, focus and selection.

## Keyboard and events

Up, Down, Home, End and Page Up and Down move the focused row; Shift extends the selection. A click selects; Shift-click extends.

**Posts** `select` when the selection changes (`e.x` the focused row, `e.y` the anchor), and `open` on Return or a double click (`e.x` the row).

## From the app

`ui.focusRow(list, at: 3)` focuses and selects a row and scrolls to it; `ui.scrollRows(list, to: 3)` scrolls only. Read the state with `ui.activeRow(list)`, `ui.topRow(list)` and `ui.rowSelected(list, at: i)`. Call the setters after the first frame has sized the list.
