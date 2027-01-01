# 4. Layout, styles and themes

The window gets a bar on top, a list of titles that scrolls, and a pane with the chosen book. How things nest is said in
Bayān; how they look and what room they take is said in CSS.

## Boxes in boxes

<!-- quote: samples/04-layout/src/reading/reading.byn -->
```bayan
var page = v.beginColumn()
v.controls.setClass(page, as: "page", to: true)

var bar = v.beginRow()
v.controls.setClass(bar, as: "bar", to: true)
r.paper = v.check(Text.verbatim("Paper"), for: .paper)
v.end(bar)

let split = v.split()
v.reopen(split.first)
let scroll = v.beginScroll()
for i in 0..r.books.length {
    r.titles.append(v.button(Text.verbatim(r.books[i].title), for: .choose(i)))
}
v.end(scroll)
v.end(split.first)

v.reopen(split.second)
var details = v.beginColumn()
```

| Call | Makes |
|---|---|
| `beginRow` | Things side by side, in reading order: from the left in English, from the right in Arabic |
| `beginColumn` | Things from top to bottom |
| `beginScroll` | A part that scrolls when it holds more than fits |
| `split()` | Two panes and a divider the user can move; `split(stacked: true)` puts one above the other |

A split is made with both its panes, so you fill each with `reopen` and `end`. `reopen` works for any box you closed
before, which is also how you add to one later.

In the kit's own look, a column straight under the window fills it, with some padding. A list, a table or a scroll view
in a column takes the room that is left. A text field in a column beside such a list gets squeezed: put it in a row of
its own.

An action can carry data. Each title has its own number, `.choose(i)`:

<!-- quote: samples/04-layout/src/reading/reading.byn -->
```bayan
union Act {
    choose(i64 index)
    paper
}
```

## Sizes in code: `24pt`

A few calls take a size: the height of a list's rows, the size of a canvas.

<!-- quote: samples/04-layout/src/reading/reading.byn -->
```bayan
let cover = v.canvas(Text.verbatim("Cover"))
v.controls.setSize(cover, to: 60pt, by: 90pt)
v.controls.setPaint(cover, to: coverPaint())
```

`pt` is a point, the same length on every screen, whatever its pixels. A bare `60` doesn't compile. The unit comes with
`import lawh.kit.ui.units`. Sizes of ordinary controls belong in the style sheet.

A canvas is a place you draw in, here one filled rectangle:

<!-- quote: samples/04-layout/src/reading/reading.byn -->
```bayan
/// One filled rectangle, 60 by 90 points.
CanvasPaint coverPaint() uses alloc {
    let cover = Rect { x: 0, y: 0, w: 60, h: 90 }
    let brown = Rgba { r: 122, g: 62, b: 18, a: 255 }
    return CanvasPaint { rects: [RectPrim { rect: cover, fill: brown, radius: 4, borderWidth: 0, border: brown }] }
}
```

## Classes the kit has

`v.controls.setClass(r.title, as: "title", to: true)` gives a control a class. The kit's look knows these for text:
`title`, `heading`, `strong`, `secondary`, `caption`, `small`, `mono`, `danger`; and for buttons: `primary`,
`destructive`, `quiet`, `large`. They follow the system's light and dark mode.

A misspelled class is not an error: nothing happens. Look there first when a style doesn't show.

## Your own sheet

`src/look/app.css`:

<!-- quote: samples/04-layout/src/look/app.css -->
```css
/* The app's own sheet, added after the kit's. `inline` runs with the text and `block` across it, so the window
   mirrors by itself in Arabic. */
window > .page { padding-inline: 0px; padding-block: 0px; gap: 0px; }

.bar {
  min-block-size: 40px;
  padding-inline: 12px;
  background-color: #ECECF0;
}

.details { padding-inline: 16px; padding-block: 16px; gap: 12px; }

@media (prefers-color-scheme: dark) {
  .bar { background-color: #2A2B31; }
}
```

It is CSS, a part of it: flex layout, colors, fonts, borders, `var()`, `@media`. Two differences to know:

- Write `padding-inline-start`, not `padding-left`, and `inline-size`, not `width`. The window then mirrors in Arabic
  with no more work.
- The more exact rule wins, as in a browser. The kit pads `window > .column`, so `.page` alone would lose to it.

The sheet is compiled into your program, never read while it runs. The compiler refuses a property it doesn't know. Run
this again after each change of the CSS, in your project's folder:

```console
$ bash ../lawh/scripts/style-compile.sh src/look/app.css src/look/sheet-gen.byn look
$ sed -i '' 's/^import kit/import lawh.kit/' src/look/sheet-gen.byn
```

The second line is needed for now: the tool writes the module names Lawh itself uses, and in your project they start
with `lawh`. Without it you get BYN2004, “no module `kit.ui.layout`”.

The folder `src/look/` is a module, `look`, with one function in it, `styleSheet()`.

## Switching themes

A theme here is one more small sheet, `src/paper/paper.css`, compiled the same way:

<!-- quote: samples/04-layout/src/paper/paper.css -->
```css
/* The paper theme: added after app.css, so its rules win. */
window { background-color: #F6EEDC; color: #43351F; }
.bar { background-color: #E9DDC2; }
.title { color: #7A3E12; }
```

`setSheet` replaces every rule the window has, and `addSheet` adds rules after them:

<!-- quote: samples/04-layout/src/reading/reading.byn -->
```bayan
/// The kit's look, then the app's rules, then the theme's.
void applyTheme(ref Ui ui, for bool isPaper) uses alloc {
    ui.setSheet(kitLook.defaultLook())
    ui.addSheet(look.styleSheet())
    ui.addSheet(paper.styleSheet()) if isPaper
}
```

<!-- quote: samples/04-layout/src/reading/reading.byn -->
```bayan
case .paper:
    isPaper = !isPaper
    applyTheme(ref c.ui, for: isPaper)
```

It takes effect at once. What is typed, the focus and scroll places stay. `kitLook` is a name given at the import:

<!-- quote: samples/04-layout/src/reading/reading.byn -->
```bayan
import lawh.kit.ui.control.look as kitLook
```

A theme that changes the kit's own colors everywhere (its accent, its buttons) is made another way. The kit's colors are
`--accent`, `--bg-window` and others in `src/kit/ui/control/look/tokens.css`, and they are resolved when a sheet is
compiled, so a sheet added later can't change them. Compile a whole look instead: a CSS file that imports the kit's and
overrides the colors, given to `setSheet`. The import can't leave the CSS file's folder, so copy the kit's `look` folder
beside it or link to it (`ln -s ../../../lawh/src/kit/ui/control/look src/night/kit`):

```text
@import "kit/look.css";
:root { --accent: #7A3E12; --bg-window: #F6EEDC; }
```

The sizes and the see-through surfaces are such names too: `--size-control` (24px on macOS), `--size-row`,
`--size-menu-item`, `--size-grid-header`, and for menus `--bg-menu`, `--glass-menu` and `--shadow-menu` (the same with
`-popover` and `-sheet`). Flat, opaque menus are `--bg-menu: #FFFFFF; --glass-menu: none; --shadow-menu: none`.
What dims the window is `--scrim` under a dialog and, on macOS, the lighter `--scrim-sheet` under a sheet or a palette.

The file that comes out holds the whole look, over 2 MB of source.

<!-- run: 04-layout -->
```console
$ bayan run -- --fake-host "click:100x166"
The Travels
```

Next: [Lists and tables](05-lists-and-tables.md)
