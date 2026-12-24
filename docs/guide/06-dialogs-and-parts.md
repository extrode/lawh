# 6. Dialogs, menus and parts

A window that does more needs dividing. This chapter puts the *Edit book* dialog in a struct and a file of its own,
`src/reading/edit-panel.byn`, with its own actions, so that it knows nothing of the window around it.

## A part has its own union, and answers

<!-- quote: samples/06-parts/src/reading/edit-panel.byn -->
```bayan
/// Everything a user can do in the panel.
union EditAct {
    typed
    cancel
    save
}

/// What the panel tells its window after an action.
union EditEnd {
    stay
    cancelled
    saved(string title)
}
```

The part has the shape of the window from chapter 2, but for one thing: its `act` returns an answer.

<!-- quote: samples/06-parts/src/reading/edit-panel.byn -->
```bayan
EditEnd act(ref this, ref Controls c, for EditAct a) uses alloc {
    switch a {
        case .typed: return .stay
        case .cancel: return .cancelled
        case .save:
            return .stay if !canSave(c)
            return .saved((c.text(title) ?? "").copy())
    }
}
```

The panel doesn't close itself or change the list of books. It says what happened, and the window decides.

## Making it

<!-- quote: samples/06-parts/src/reading/edit-panel.byn -->
```bayan
/// Opens the dialog; `wrap` makes each of its actions one of the window's.
EditPanel openEdit<A>(ref View<A> v, for string book, by (EditAct -> A) wrap) uses alloc {
    var p = EditPanel {}
    p.dialog = v.beginDialog(Text.verbatim("Edit book"), for: wrap(.cancel))
    let form = v.beginRow()
    p.title = v.field(Text.verbatim("Title"), for: wrap(.typed), submit: wrap(.save), text: book)
    v.end(form)
    let buttons = v.beginRow()
    let _ = v.button(Text.verbatim("Cancel"), for: wrap(.cancel))
    p.save = v.button(Text.verbatim("Save"), for: wrap(.save))
    v.end(buttons)
    v.endDialog(p.dialog)
    v.controls.focus(p.title)
    return p
}
```

The window's `View` takes the window's actions, `Act`, and the panel has `EditAct`. So the window has a case that holds
a panel's action:

<!-- quote: samples/06-parts/src/reading/reading.byn -->
```bayan
union Act {
    edit(i64 id)
    panel(EditAct inner)
```

and says how one becomes the other, `x => Act.panel(x)`:

<!-- quote: samples/06-parts/src/reading/reading.byn -->
```bayan
case .edit(let id):
    editing = place(id) ?? return
    panel = openEdit(ref v, for: books[editing].title, by: x => Act.panel(x))
case .panel(let inner):
    switch panel.act(ref v.controls, for: inner) {
        case .stay: return
        case .cancelled: {}
        case .saved(let title): books[editing].title = title.copy()
    }
    v.controls.close(panel.dialog)
    panel = {}
```

`<A>` makes `openEdit` work for a window with any action type. It is a function beside the struct, not in it, as Bayān
has no methods with type parameters.

The window holds its panel always. When it is closed, `panel` is an empty one, whose handles do nothing, so `refresh`
can call `panel.refresh` without asking whether it is open.

## Dialogs

- `beginDialog` must be told what Esc does. The kit has closed the dialog by the time that action comes; closing it
  again does nothing.
- While it is open, the rest of the window can't be clicked or reached with Tab.
- `c.close(dialog)` removes it with everything in it, and the focus goes back to where it was.
- `c.focus` puts the caret in the field, so the user can type at once.

## Menus

<!-- quote: samples/06-parts/src/reading/reading.byn -->
```bayan
case .more:
    menu = v.beginMenu(from: more, for: .closeMenu)
    let _ = v.button(Text.verbatim("Sort by title"), for: .sort)
    let _ = v.button(Text.verbatim("Remove all"), for: .clear)
    v.endPopup(menu)
case .sort:
    books.sort(by: (x, y) => x.title < y.title)
    v.controls.close(menu)
```

A menu hangs from a button. Its items are ordinary buttons, and the arrow keys walk through them. Choosing one doesn't
close the menu: its action has to. `for:` is what Esc, a click elsewhere or a switch to another app asks for, after the
kit has closed it. That click only closes the menu; it doesn't press what is under it.

## Tips

<!-- quote: samples/06-parts/src/reading/reading.byn -->
```bayan
case .help:
    if v.controls.isOpen(tip) {
        v.controls.close(tip)
        return
    }
    tip = v.beginTip(from: help)
    let _ = v.label(Text.verbatim("Press Edit to rename a book."))
    v.endPopup(tip)
```

`beginTip` shows a small note at a button. You can close it, but so can Esc, a click anywhere else, or a switch to
another app. So ask the kit whether it is open: a flag of your own would be wrong after the first Esc. When your app has
to know at once, give `beginTip` an action with `for:`, as `beginMenu` has.

For a hint that comes by itself when the pointer rests on a
control, use `v.controls.ui.setTooltip(help.node, to: …)`.

## Testing a part's logic

`View.detached()` is a view without a window. It is enough to try `act`:

<!-- quote: samples/06-parts/src/reading/reading.byn -->
```bayan
test "saving the panel renames the book" {
    var v = View<Act>.detached()
    var r = Reading.build(ref v)
    r.act(ref v, for: .edit(2))
    v.controls.fill(r.panel.title, with: "Panchatantra")
    r.act(ref v, for: .panel(.save))
    assert r.books[1].title == "Panchatantra"
}
```

<!-- run: 06-parts -->
```console
$ bayan run -- --fake-host "click:190x62,cmd-a,text:41,text:0a"
A
Kalila and Dimna
```

Next: [Commands and keys](07-commands-and-keys.md)
