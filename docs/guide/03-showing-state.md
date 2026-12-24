# 3. Showing state

The app now counts what you have read, shows the next book, and can be locked. Nearly all of it is plain fields and
`refresh`.

## Plain fields first

<!-- quote: samples/03-state/src/reading/reading.byn -->
```bayan
struct Reading {
    List<string> books  = []
    /// How many of `books`, from the first, have been read.
    i64          read   = 0
    Cell<bool>   locked = Cell<bool> { now: false }
```

<!-- quote: samples/03-state/src/reading/reading.byn -->
```bayan
void refresh(ref this, ref Controls c) uses alloc {
    c.setEnabled(add, to: canAdd(c))
    c.setEnabled(readNext, to: read < books.length)
    c.setText(summary, to: Text.verbatim($"{read} of {books.length} read"))
    c.setShown(next, to: read < books.length)
    c.setText(next, to: Text.verbatim($"Next: {books[read]}")) if read < books.length
}

bool canAdd(Controls c) => !locked.now && (c.text(title) ?? "") != ""
```

Keep facts in fields (`read`), and work out the rest where you show it (`canAdd`, “2 of 5 read”). A second field that
says the same thing in other words is one that can be wrong.

| Setter | Changes |
|---|---|
| `c.setText(label, to: text)` | The words of a label, button or checkbox |
| `c.fill(field, with: string)` | What is typed in a field |
| `c.setEnabled(button, to: false)` | Whether it can be used |
| `c.setShown(box, to: false)` | Whether it is there; what is hidden takes no room |
| `c.setTicked(check, to: true)` | A checkbox's tick |
| `c.setSelected(button, to: true)` | One button marked among several |
| `c.setClass(label, as: "danger", to: true)` | A style (chapter 4) |

None of them causes an action: only the user does.

## Why refreshing everything is cheap

Setting what a control already has compares two values and stops. Nothing is laid out or drawn for it. So `refresh` may
set fifty things after each action. Two things to avoid in it:

- Heavy work. Sort or search in `act`, once, and keep the result.
- Making controls. `refresh` changes the ones there are; for rows that come and go, chapter 5 has lists.

An event without an action, such as the mouse passing over, runs neither `act` nor `refresh`.

## Disabling the control you are on

Press *Add* with the mouse and the focus is on *Add*. The field is empty now, so `refresh` disables *Add*, and the
kit moves the keyboard's focus to the next control. Here the title field is the better place, so `act` says so:

<!-- quote: samples/03-state/src/reading/reading.byn -->
```bayan
case .add:
    return if !canAdd(c)
    books.append((c.text(title) ?? "").copy())
    c.fill(title, with: "")
    c.focus(title)
case .readNext:
    read += 1
    c.focus(title) if read == books.length
```

Note `return if !canAdd(c)`. *Add* is disabled then, but Return in the field asks for `.add` too.

## When a `Cell` helps

A `Cell` is a value that knows which controls show it. Set it, and they change at once:

<!-- quote: samples/03-state/src/reading/reading.byn -->
```bayan
var title = r.title
var summary = r.summary
r.locked.show(ref v.controls, for: title, by: (ref c, ref s, on) => c.setEnabled(s, to: !on))
r.locked.show(ref v.controls, for: summary, by: (ref c, ref s, on) => c.setClass(s, as: "secondary", to: on))
```

<!-- quote: samples/03-state/src/reading/reading.byn -->
```bayan
            case .lock: locked.set(ref c, to: c.ticked(lock) ?? false)
```

`by:` says how a control shows the value; `s` is that control. The two `var` lines are needed because Bayān won't lend
`r.title` and change `r.locked` in one call.

Use a `Cell` for a value that many controls show, in several parts of the window, where no single `refresh` sees them
all. For anything else a field and a line in `refresh` is less to read. In an app this small, `locked` would be better
off as a plain `bool`.

<!-- run: 03-state -->
```console
$ bayan run -- --fake-host "tab,text:41,text:0a,text:42,text:0a,tab,text:20"
1 of 2 read
```

Next: [Layout, styles and themes](04-layout-and-styles.md)
