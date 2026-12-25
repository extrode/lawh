# 11. Accessibility checklist

Some people hear your window instead of seeing it, or use it with keys alone. The kit does most of what they need. This
page is what is left to you.

## What you get

- Every control is in the system's accessibility tree with its kind, name and state, in the user's language. VoiceOver
  reads them. (Windows and Linux are not there yet.)
- What a click does to a button, checkbox, switch or choice, an assistive app can do too, and your action comes the same.
- Tab goes through the controls in the order you made them. Space and Return press, arrows move in lists and menus.
- A dialog keeps the focus inside it and gives it back when it closes.
- The kit's look follows dark mode, increased contrast and “Reduce motion”.

## What you do

**Names**

- [ ] Every field, list, table, canvas and progress bar has a real name. The compiler makes you give one, but not a good
  one: “Title”, not “Text field”.
- [ ] The same button in every row says which row. “Remove, Remove, Remove” helps nobody:

<!-- quote: samples/10-tests/src/reading/reading.byn -->
```bayan
let remove = v.button(Msg.remove(), for: .remove(book.id))
v.controls.ui.setName(remove.node, to: Msg.removeBook(book.title))
```

- [ ] Names come from the catalog too, as they are read aloud in the user's language.
- [ ] `setText` on a button also sets its name, so set the name after it.

**Keys**

- [ ] Put the mouse away and use the whole app. Everything can be reached and done.
- [ ] After each action the focus is somewhere useful, never lost (chapter 3).
- [ ] Opening a dialog puts the focus in its first field. Esc leaves it, and loses nothing without asking.
- [ ] Controls are made in reading order, since that is the order of Tab.

**What is shown**

- [ ] Color is never the only sign. A row in red also says what is wrong.
- [ ] Your own colors can be read in light and in dark mode, and in a theme. The kit's classes (`secondary`, `danger`)
  are chosen for this; a color you write yourself is yours to check.
- [ ] What you draw on a canvas is also said: its name, and with `v.controls.ui.setAccess` its value. If it
  takes input, give it `acts` there too, and answer the `ax` events they bring.
- [ ] A hint in a tip says nothing you can't do without.

**What changes**

- [ ] News away from the focus is announced, such as a save that ended: `p.announce("Saved")`, with the words from the
  catalog.
- [ ] A control that can't be used now is disabled, not hidden, so that it can still be found.

## Have a test do it

Tests find controls by the names a screen reader says. A test that clicks `el.button("Save")` proves that this name is
there, and `UiFuzz` (chapter 10) fails on a control without a name or a focus on a disabled one, after every random
step.

Then turn VoiceOver on (⌘F5) and use the app for five minutes. No test hears what is tiresome.

Next: [Compiler errors](12-compiler-errors.md)
