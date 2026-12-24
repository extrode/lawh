# 7. Commands and keys

A command is an action with a name: one title, one shortcut, one on or off state, for its key, its menu item and its
buttons.

## Adding one

<!-- quote: samples/07-commands/src/reading/reading.byn -->
```bayan
v.command("add", as: Text.verbatim("Add"), for: .add, by: "mod+n")
v.command("read", as: Text.verbatim("Mark as Read"), for: .readNext, by: "mod+r")
v.command("titles", as: Text.verbatim("Show Titles"), for: .sayTitles, by: "mod+shift+t")
v.command("clear", as: Text.verbatim("Remove All"), for: .clear, by: "mod+backspace")
v.controls.ui.setMenuBar(as: menus())
```

`"add"` is the command's id, which the menu and the buttons use. `mod` is ⌘ on a Mac and Ctrl elsewhere. The others are
`shift`, `alt` and `ctrl`. The keys have the names of chapter 1: `f2`, `backspace`, `left`.

A button for a command takes its title and state from it. Add the command first: a button for an id that isn't there
stops the program.

<!-- quote: samples/07-commands/src/reading/reading.byn -->
```bayan
let _ = v.commandButton("add")
let _ = v.commandButton("read")
```

`act` doesn't change: the action is the same however it was asked for.

## On, off and ticked

Set the state on the command, in `refresh`. Its key, its menu item and its buttons follow:

<!-- quote: samples/07-commands/src/reading/reading.byn -->
```bayan
c.ui.commands.setEnabled("add", to: (c.text(title) ?? "") != "")
c.ui.commands.setEnabled("read", to: read < books.length)
c.ui.commands.setEnabled("clear", to: books.length > 0)
c.ui.commands.setTicked("titles", to: isShowing)
```

An id that doesn't exist is ignored here, so check the spelling when a command stays on.

## The menu bar

<!-- quote: samples/07-commands/src/reading/reading.byn -->
```bayan
/// The app's menu bar. Each item takes its title, shortcut and state from its command.
MenuBar menus() uses alloc {
    var bar = MenuBar {}
    bar.addAppMenu(for: "Reading List")
    bar.open(as: Text.verbatim("Book"))
    bar.add(for: "add")
    bar.add(for: "read")
    bar.addSeparator()
    bar.add(for: "clear")
    bar.close()
    bar.addEditMenu()
    bar.open(as: Text.verbatim("View"))
    bar.add(for: "titles")
    bar.close()
    bar.addWindowMenu()
    return bar
}
```

The app menu (with Quit), Edit and Window come ready, in the user's language. Always add the Edit menu: Copy, Paste and
Undo in it work on the control with the focus, and you write nothing for them. A menu opened inside another is a
submenu.

## Who gets a key

The first of these that has a use for it:

1. A menu or dialog that is open.
2. Tab and ⇧Tab, which move the focus.
3. A text field with the focus: typing, Return, and the keys it edits with, such as ⌘A, ⌘C, ⌘← and ⌘⌫.
4. A command with that key, if the key has ⌘ in it (Ctrl elsewhere) or is an F-key. A disabled command takes the key too
   and does nothing with it. On a list or a table, a command wins with any key, Return included.
5. The control with the focus, then the boxes around it: Space presses a button, the arrows move in a list.
6. A command with any other key.

So ⌘N adds a book even while you type, as a field has no use for it. ⌘⌫ removes all books, but in a field it deletes to
the start of the line, even when there is nothing to delete. The test has both:

<!-- quote: samples/07-commands/tests/reading.test.byn -->
```bayan
ui.fill(el.textField("Title"), to: "Kalila")
ui.press("cmd-backspace")
ui.expect(el.textField("Title"), to: .value(""))
ui.expect(el.label("0 of 1 read"), to: .count(1))
ui.press("cmd-backspace")
ui.expect(el.label("0 of 1 read"), to: .count(1))
ui.press("tab")
ui.press("cmd-backspace")
ui.expect(el.label("0 of 0 read"), to: .count(1))
```

Avoid a plain letter as a shortcut. It would work until the focus is in a field.

<!-- run: 07-commands -->
```console
$ bayan run -- --fake-host "tab,text:41,cmd-n,cmd-r"
1 of 1 read
```

Note `cmd-n` with a hyphen: scripts and tests say which keys are pressed, `mod+n` says which shortcut you mean.

Next: [Background work](08-background-work.md)
