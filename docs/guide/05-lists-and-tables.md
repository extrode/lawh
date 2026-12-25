# 5. Lists and tables

Three ways to show many things. The app now searches ten thousand books, keeps the ones you pick in a list you can tick,
and shows them in a table too.

| | Use it for | Who makes the rows |
|---|---|---|
| `Keyed` | Tens of rows with buttons, fields or checkboxes in them | You, once each; they are kept by key |
| `Rows` | Hundreds to millions of simple rows | You, only those in view; they are used again |
| `Grid` | Columns, a header, a selection of cells | The kit; you give it text |

## A short list: `Keyed`

A row has its own controls, so it gets a struct for their handles. The window keeps a `Keyed` of them:

<!-- quote: samples/05-lists/src/reading/reading.byn -->
```bayan
/// The controls of one book in the reading list.
struct BookRow {
    Check  read   = {}
    Button remove = {}
}
```

In `build`, give it an empty column that holds nothing else:

<!-- quote: samples/05-lists/src/reading/reading.byn -->
```bayan
let list = v.beginColumn()
v.end(list)
r.rows = Keyed<BookRow>.make(list)
```

In `refresh`, go through your data and name each row's key:

<!-- quote: samples/05-lists/src/reading/reading.byn -->
```bayan
rows.begin()
for book in books {
    if rows.place(ref v.controls, for: $"{book.id}") {
        v.reopen(rows.box)
        rows.add(BookRow {
            read: v.check(Text.verbatim(book.title), for: .tick(book.id)),
            remove: v.button(Text.verbatim("Remove"), for: .remove(book.id)),
        })
        v.end(rows.box)
    }
    v.controls.setTicked(rows.rows[rows.at].read, to: book.isRead)
}
rows.end(ref v.controls)
```

- `place` says “the row of this book comes next”. It is true when there is no such row yet: make its controls in
  `rows.box` and give their handles to `add`.
- After the `if`, `rows.rows[rows.at]` is the row, new or old. Set there whatever can change.
- `end` removes the rows you didn't name and moves the others into your order. A row that moves keeps its focus and what
  is typed in it. When a row with the focus goes, the focus moves to the same control of the next row.

The key says which row is whose, so use something that stays with the item. With its place in the list as key, removing
the first book would take the *last* row away, and every other row would show another book.

The same goes for actions: they carry the book's id, `.remove(book.id)`, as the row was made once and the book may have
moved since.

<!-- quote: samples/05-lists/src/reading/reading.byn -->
```bayan
case .remove(let id):
    let i = place(id) ?? return
    books.remove(at: i)
```

## A long list: `Rows`

<!-- quote: samples/05-lists/src/reading/reading.byn -->
```bayan
r.results = v.rows(Text.verbatim("Results"), by: 24pt, for: .choose)
```

This list makes only the rows in view, all 24 points tall. It asks your data for them, through `IRows`: how many there
are, and what goes in one.

<!-- quote: samples/05-lists/src/reading/reading.byn -->
```bayan
public i64 count(NodeId list) => found.length

/// Fills `row`, new or used before for another index, with row `index`.
public void bind(ref Ui ui, for NodeId row, at i64 index) uses alloc {
    let title = Text.verbatim(titles[found[index]])
    if let label = ui.table.firstChild(row) catch null {
        ui.setText(label, to: title)
    } else {
        let _ = ui.label(title, to: row)
    }
}
```

`bind` works on the layer below `View`, with `Ui` and `NodeId`: a row scrolled out of view comes back for another index,
so it may have its label already.

The list has to meet your data in every frame, so the loop draws with `control.uiFrame` in place of `ui.frame`.
`through:` takes the rows, `for:` the table's cells:

<!-- quote: samples/05-lists/src/reading/reading.byn -->
```bayan
control.uiFrame(ref v.controls.ui, to: ref p, through: ref library, for: ref shelf)
```

One action, `.choose`, serves the whole list. It comes with Return or a double click, and `opened` says which row:

<!-- quote: samples/05-lists/src/reading/reading.byn -->
```bayan
case .choose:
    let row = v.controls.opened(results) ?? return
    let id = library.found[row]
```

### When the data changes

A row is filled when its *index* comes in view. After a search row 0 is another book, but it is still row 0, so the list
would go on showing the old title. Tell it that its rows are others now, and how many:

<!-- quote: samples/05-lists/src/reading/reading.byn -->
```bayan
case .search:
    library.search(v.controls.text(find) ?? "")
    // Every row is another book now.
    v.controls.renew(results, to: library.found.length)
    v.controls.setRow(results, to: 0)
```

Forget this and the list looks right until someone searches. If one row was added or removed, say just that: `from:` its
index, `by: 1` or `by: -1`.

### A field that leads the list

<!-- quote: samples/05-lists/src/reading/reading.byn -->
```bayan
v.controls.setLead(r.results, by: r.find)
```

Now you type in the search field, and Down, Up, Page Down and Return go to the list while the caret stays where it is.

`v.controls.setHeading(list, at: 0, to: true)` turns a row into a heading that can't be chosen and that the arrows pass
over.

## A table: `Grid`

<!-- quote: samples/05-lists/src/reading/reading.byn -->
```bayan
let List<GridColumn> columns = [
    GridColumn { title: Text.verbatim("Title"), width: 240.0 },
    GridColumn { title: Text.verbatim("State"), width: 100.0 },
]
r.table = v.grid(Text.verbatim("My books"), from: move columns, by: 24pt, as: .rows)
```

Column widths are plain numbers, in points. `as: .rows` selects whole rows, `.cells` single cells, `.icons` shows a grid
of icons. The kit draws the cells and asks for their text through `ICells`:

<!-- quote: samples/05-lists/src/reading/reading.byn -->
```bayan
/// The table's cells, asked for as they come in view.
struct Shelf : ICells {
    List<Book> books = []

    public i64 rowCount(NodeId grid) => books.length

    public i64 columnCount(NodeId grid) => 2

    public string text(ref this, NodeId grid, at i64 row, for i64 col) uses alloc {
        return books[row].title if col == 0
        return books[row].isRead ? "Read" : "To read"
    }
}
```

It asks once for each cell in view, so tell it too when the data changed:

<!-- quote: samples/05-lists/src/reading/reading.byn -->
```bayan
// The table asks for its cells again.
v.controls.ui.gridReset(table.node)
```

For a few cells of a big table, `ui.cellsChanged` names just those.

<!-- run: 05-lists -->
```console
$ bayan run -- --fake-host "tab,text:426f6f6b20373737,text:0a"
Book 777
```

In an `.icons` grid the first column is the name under the picture. `ui.setIconSize`, `ui.setIconSpacing` and
`ui.setIconLabelHeight` size it, and `ui.setIconLabelLines(grid, to: 2, by: 112.0)` lets a name wrap onto a second line, here
112 points wide and so wider than a smaller picture. A name still too long is cut in the middle of the second line. The
label height is for both lines.

Next: [Dialogs, menus and parts](06-dialogs-and-parts.md)
