# 2. Controls, handles and actions

The app now has a field to type a title in, two buttons and a line of text. This chapter gives it the shape every later one
keeps: **build** once, then for each thing the user does, **act** and **refresh**.

```text
event ──▶ handle ──▶ action ──▶ act (changes what the app knows) ──▶ refresh (shows it) ──▶ frame
```

## What the user can do

<!-- quote: samples/02-controls/src/reading/reading.byn -->
```bayan
/// Everything a user can do.
union Act {
    typed
    add
    finish
}
```

An action is a value, named for what the user wants (`add`), not for the control they used (`addButtonPressed`): the button
and Return in the field both ask for `.add`.

## What the app keeps

<!-- quote: samples/02-controls/src/reading/reading.byn -->
```bayan
/// What the app knows, then the controls it reads or changes later.
struct Reading {
    List<string> books = []

    Box    form    = {}
    Field  title   = {}
    Label  summary = {}
```

The first group is the app's own state, in plain fields. The second holds *handles*. A handle is a small value that stands for a
control in the window: `Field`, `Label`, `Button`, `Check`, and `Box` for a row or column. `{}` is an empty handle, for before
the control is made.

Keep a handle only if you will read or change the control again. The two buttons here never change, so their handles are
dropped with `let _ =`.

## Build

<!-- quote: samples/02-controls/src/reading/reading.byn -->
```bayan
/// Makes the controls, top to bottom.
static Reading build(ref View<Act> v) uses alloc {
    var r = Reading {}
    let page = v.beginColumn()
    r.form = v.beginRow()
    r.title = v.field(Text.verbatim("Title"), for: .typed, submit: .add)
    let _ = v.button(Text.verbatim("Add"), for: .add)
    let _ = v.button(Text.verbatim("Finish"), for: .finish)
    v.end(r.form)
    r.summary = v.label(Text.verbatim(""))
    v.end(page)
    return r
}
```

- What is made between `beginRow` and `end` goes in the row. `end` takes the box it closes, and stops the program with a message
  when that isn't the innermost open one.
- A field shows no words of its own, so it must have a name (`"Title"`), which a screen reader says.
- `for: .typed` comes after every change of the text, `submit: .add` after Return.

A second kind of thing has appeared: `View` makes controls, and `v.controls`, a `Controls`, reads and changes them. Making one
needs your action type, reading one doesn't, so most functions can take `ref Controls` alone.

## Act

<!-- quote: samples/02-controls/src/reading/reading.byn -->
```bayan
/// Does what the user asked for.
void act(ref this, ref Controls c, for Act a) uses alloc {
    switch a {
        case .typed: return
        case .add:
            let words = c.text(title) ?? return
            return if words == ""
            books.append(words.copy())
            c.fill(title, with: "")
            c.focus(title)
        case .finish: c.remove(form)
    }
}
```

`act` changes what the app knows. A `switch` over a union must handle every case, so when you add an action the compiler shows
you where it is missing.

`words.copy()` is there because `c.text` lends you the field's own text. What you keep, you copy.

## Refresh

<!-- quote: samples/02-controls/src/reading/reading.byn -->
```bayan
/// Shows what the app knows.
void refresh(ref this, ref Controls c) uses alloc {
    let typed = c.text(title) ?? "(no field)"
    c.setText(summary, to: Text.verbatim($"Books: {books.length}. Typing: {typed}"))
}
```

`refresh` sets everything that depends on the state, whatever just happened. You never have to work out which labels an action
touched, so none is forgotten. Chapter 3 says why this is cheap.

The loop calls the two in turn, and `refresh` once before the first frame:

<!-- quote: samples/02-controls/src/reading/reading.byn -->
```bayan
var r = Reading.build(ref v)
r.refresh(ref v.controls)
while true {
    v.controls.ui.frame(to: ref p)
    let e = p.nextEvent()
    break if e.kind == .quit
    let _ = v.controls.ui.handle(e, to: ref p)
    if let a = v.action(from: e) {
        r.act(ref v.controls, for: a.value)
        r.refresh(ref v.controls)
    }
}
```

<!-- run: 02-controls -->
```console
$ bayan run -- --fake-host "tab,text:4b616c696c61,text:0a,text:41"
Books: 1. Typing: A
```

That is: Tab to the field, type “Kalila”, Return, type “A”.

## When the control is gone

*Finish* removes the form, with the field in it. `title` is now a *stale* handle, and `refresh` goes on using it:

<!-- run: 02-controls -->
```console
$ bayan run -- --fake-host "tab,text:41,text:0a,tab,tab,text:20"
Books: 1. Typing: (no field)
```

Nothing breaks. A stale or empty handle answers null when read and does nothing when set, and it never reaches another control
that was made in its place. That is why `c.text` gives a `string?` and you write `??`: the compiler makes you say what happens
without the field. The actions of a removed control go with it.

## The word `act`

Bayān checks that names read as English, and warns about a verb it doesn't know. `act` is one, so `package.byn` teaches it:

<!-- quote: samples/02-controls/package.byn -->
```bayan
    grammar: Grammar { verbs: ["act"] },
```

Next: [Showing state](03-showing-state.md)
