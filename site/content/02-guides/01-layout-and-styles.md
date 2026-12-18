# Layout and styles

A Lawh window is a tree of nodes. Builder calls add nodes; a stylesheet, written in CSS, decides how they look and where they go.

## Rows and columns

`ui.column(to: parent)` stacks its children top to bottom; `ui.row(to: parent)` lays them out along the reading direction, left to right in English and right to left in Arabic. Nest them to build a page:

```swift
let page = ui.column(to: ui.root)
let header = ui.row(to: page)
let _ = ui.label(Text.verbatim("Every control"), to: header)
let _ = ui.button(Text.verbatim("English"), to: header)
let _ = ui.separator(to: page)
let _ = ui.textField(Text.verbatim("Name"), to: page)
```

In the default look, a column directly under the window fills it with padding, and a list, scroll view or group inside a column takes the space left over. A button in a column keeps its own width at the start edge, as macOS push buttons do.

## The default look

`Ui.makeDefault` uses Lawh's own stylesheet. It follows the system: light and dark, increased contrast, and the user's accent color. With "Reduce motion" on, progress bars and spinners stop moving.

Labels take a few ready-made classes:

| Class | Looks like |
|---|---|
| `title`, `heading` | Larger, heavier text for a window or section heading |
| `strong` | Body text, heavier |
| `secondary` | Body text, quieter color |
| `caption`, `small` | Smaller text |
| `mono` | Monospaced text |

```swift
let heading = ui.label(Msg.heading(), to: page)
ui.table.addClass(heading, to: "heading") catch {}
```

## Your own stylesheet

Lawh compiles CSS ahead of time into Bayān code, so a stylesheet is checked when you build, not when a user opens the window. Write a `.css` file, compile it with Lawh's style compiler, and pass the result to `Ui.make`:

```sh
# from the Lawh checkout
bash scripts/style-compile.sh ../myapp/src/app/app.css ../myapp/src/app/app-style.byn
```

```swift
var ui = Ui.make(styleSheet(), by: GlyphSource.synthetic())
```

The compiled file has one function, `styleSheet()`. Lawh's own look is [src/kit/ui/control/look/](../../../src/kit/ui/control/look/): `tokens.css` holds the colors and sizes, `controls.css` the controls. Read it before writing your own; it shows every selector the controls answer to.

Selectors match a control's role (`button`, `list`, `scrollView`), its classes (`.row`), its parts (a checkbox's `box` and `mark`) and its state:

```css
.toolbar {
  display: flex;
  flex-direction: row;
  gap: var(--space-4);
  padding-inline: var(--space-5);
}
.toolbar > button { flex-grow: 1; }
```

## What the CSS supports

A strict subset of CSS, and strict about it:

- **Layout:** block flow, flexbox, and absolute and relative positioning.
- **Values:** `var()`, `calc()` and percentages.
- **Selectors:** type, class and id, `:is`, `:not`, `:first-child`, `:last-child` and `:nth-child`, and nesting.
- **At-rules:** `@import`, and `@media` on window size, color scheme, contrast and reduced motion.
- **Logical properties only.** Write `padding-inline-start`, not `padding-left`; `inset-inline-start`, not `left`. A physical property is a build error that names the logical one to use. This is what lets every layout mirror in a right-to-left language with no extra work. `width` and `height` compile with a warning, as `inline-size` and `block-size`.
- **Nothing is ignored silently.** A property Lawh does not support, a typo, or a value it cannot use fails the build with the file, line and column, and often a suggestion. A rule that compiles is a rule that applies.

## Sizes and parts

Some controls are built from parts you can reach: `ui.part(view, as: "content")` is a scroll view's content, `ui.part(split, as: "first")` a split view's first pane. Each control's page lists its parts.

`ui.box(node)` gives a node's laid-out border box after a frame, and `ui.onScreen(node)` whether it is visible in the window.
