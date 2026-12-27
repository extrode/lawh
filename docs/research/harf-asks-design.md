# Design for Harf's asks L4, L2, L8 and L27

A proposal; nothing here is built. The asks are in `harf-asks-2026-12-27.md`. L25 is built: it added
`ui.setControlMetrics(ControlMetrics { … })`, on which L4 below rests.

Rules every part keeps:

- Defaults are today's behavior, so desktop goldens do not change and a host that implements nothing new still builds.
- One renderer and one display list for all hosts. Lawh says what a thing *is*; the host picks characters and attributes.
- New host calls are functions of `IPlatformHost` with a default body, as `drawImage`'s neighbours for images are.

## Order

| Step | Ask | Why here | Size |
|---|---|---|---|
| 1 | L4 metrics | Independent; continues L25; no change to paint | medium, many small call sites |
| 2 | L2a boxes | L8 needs its role field | medium |
| 3 | L8 focus and caret | One role and one switch on top of L2a | small |
| 4 | L27 marks | Same pattern as L2a, for paths | small to medium |
| 5 | L2b text attributes | Independent of 2–4, and the widest change to the display list | medium |

Each step can ship alone. If only one host-side step ships, take 2 with 3: they remove both guesses in Harf's `fill`.

## L4: the other sizes in points

More fields on `ControlMetrics`, defaults the constants they replace. A bad value (negative, not finite) gives the default,
as in L25.

```
public f64 line = 40.0            // uiScrollLine: an arrow key on a scroll bar
public f64 ringInset = 2.0        // uiRingInset
public f64 fieldInset = 4.0       // uiFieldMargin
public f64 splitStep = 10.0       // uiSplitStep
public f64 splitMin = 40.0        // uiSplitMin
public f64 splitLine = 1.0        // uiSplitLine
public f64 splitHit = 7.0         // uiSplitHit; uiSplitReach is (splitHit - splitLine) / 2
public f64 splitGrip = 5.0        // uiSplitGrip
public f64 splitGripLength = 24.0 // uiSplitGripLength
public f64 gridLead = 10.0        // uiGridLead
public f64 gridEditInset = 4.0    // gridEditInset
public f64 gridDividerSlop = 4.0  // gridDividerSlop
public f64 pressSlop = 4.0        // pressSlop
public f64 tipDrop = 20.0         // uiTipDrop
public f64 swipeLeast = 60.0      // uiSwipeLeast
```

- **Not in it:** grid drag distance (`setGridDragDistance` has it) and times (tooltip delay); both work in cells now.
- **Preset:** add `ControlMetrics.cells()`, every size for a host whose point is a cell. Without it each terminal host
  repeats some twenty numbers and misses the ones added later.
- **Cost:** the constants are read in `scroll`, `focus`, `field`, `split`, `grid*`, `tooltip` and `swipe`. Those that are
  free functions need the value passed in, as `uiThumbLength` does now. No cost per frame.
- **Tests:** in a five-row list an arrow on its bar moves one row; a split drags and steps in a pane of 12 cells; a grid
  cell editor, a tooltip and a focus ring stay inside a 20 by 5 window; one test that `ControlMetrics {}` holds the
  constants of today.
- **Risk:** changing metrics while a grid is laid out must relayout it. Say "set before the first frame" or mark all
  layout stale; the second is one line and safer.

## L2a: boxes

Today `Presenter.drawBox` (`src/kit/ui/present/present.byn`) sends one `fillRounded` only for a rounded box wholly inside
its clip. Any other bordered box becomes four fills and an inside, and the host cannot tell them from backgrounds.

```
public struct PlatformBox {
    public PlatformRect rect       // the whole box, before the clip
    public PlatformRect clip       // what of it shows
    public f64 radius
    public f64 border
    public u32 fill
    public u32 ring
    public PlatformBoxRole role = .plain
}
public enum PlatformBoxRole { plain, focus }

// IPlatformHost
bool drawBox(ref this, PlatformBox box) uses alloc => false
```

- `Presenter.drawBox` offers every box with a border to the host first. `false` (the default) draws as today.
- `rect` and `clip` together say which edges show: an edge is drawn when it lies inside `clip`. That covers the "logical
  edges" of the ask, since all four borders of a `RectPrim` have one width. A start or end edge alone, for tabs, needs
  per-side borders in CSS; that is a separate feature.
- **Overdraw:** the opaque-fill culling in `Presenter.fill` cuts hidden parts. A box the host takes skips it, so a host
  must paint in call order. A character grid does.
- **Damage:** a host that takes boxes should return false from `repaint`, as Harf does, or honor `clip` for the damage
  too. State this in the doc comment.
- **Cost:** one call per bordered box and one struct on the stack; nothing for hosts that keep the default beyond the call.
- **Tests:** on a one-cell sheet, a square button, a square field and a rounded box cut by a scroll view each arrive once,
  with their full `rect` and right `clip`; the default host's drawing lines are the same as before.

## L8: focus decoration and caret

- **Focus:** the kit makes the ring node itself (`Ui.makeRing`, class `focus-ring`). Give `PaintInput` and `RectPrim` a
  role, `.plain` by default, set `.focus` on that node, and pass it on as `PlatformBox.role`. A role must count in the
  display list's comparison, or a box whose role alone changes would not be redrawn. Focus drawn by an app's sheet as a
  plain `:focus` border stays `.plain`: Lawh cannot know that it means focus. Harf's sheet must use the ring for the role
  to help.
- **Caret:** a host getter, `bool drawsCaret() => false`. When true, fields and text views leave out the main caret's
  rect; `setTextCaret` is still sent. Secondary carets of a multi-cursor text view are still painted, because a terminal
  has one cursor.
- **Blink:** such a host also needs no blink wakes for the main caret, so it saves work while idle. With secondary carets
  the blink stays.
- **Cost:** one byte per box in the display list, compared per frame. The caret part is a condition at the places that
  build caret paint (field, text area, text view).
- **Tests:** a focused button and an unfocused box with the same cyan border arrive with different roles; with
  `drawsCaret` no caret rect arrives and `setTextCaret` does, and a one-cell selection in the caret's place is still filled.

## L27: marks

Marks reach the host as filled paths (`IPlatformHost.fillPath`), and the spinner as three boxes of class `dot`.

```
public enum PlatformMarkKind { check, mixed, disclosure, submenu, spinner }
public struct PlatformMark {
    public PlatformMarkKind kind
    public PlatformRect rect
    public PlatformRect clip
    public u32 color
    public bool isOpen = false    // disclosure
    public bool rtl = false       // which way a closed disclosure or a submenu mark points
    public i64 step = 0           // spinner: the lit dot
}

// IPlatformHost
bool drawMark(ref this, PlatformMark mark) uses alloc => false
```

- `PathPrim` gets an optional mark, set where the kit makes the path: the tick, the grid and fold chevrons, and the submenu
  chevron. The presenter asks `drawMark` first and falls back to the path.
- **App icons** set with `setDisclosureIcons` keep the `disclosure` kind: what they mean is unchanged. Other app paths
  carry no mark and still arrive in `fillPath`, which a cell host may then ignore.
- **Spinner:** it has no path. Its node carries the mark, and a host that takes it must not also get the dots. So the
  presenter needs to know the dots belong to it. The simplest way is for the control to ask the platform once
  (`bool drawsMarks()`) and then paint one mark instead of lighting dots. That getter can also replace the return value of
  `drawMark`. Choose when building; I lean to the getter, because the display list then holds exactly what is drawn.
- **No arbitrary vectors in cells**, as the ask says.
- **Cost:** an optional small struct on `PathPrim`, which is rare in a frame; a mark's state must count in the comparison.
- **Tests:** at one cell, a tree with an LTR and an RTL grid, a checkbox and a spinner arrive as four distinguishable
  marks with color ignored; opening a row changes `isOpen`; with the default host the paths are byte for byte as before.

## L2b: text attributes

`draw` gives glyph ids and a color. The weight reaches the host only in the font string given to `shape` ("600 Menlo",
`Native.fontWeight`), and a bold `LabelSpan` is drawn as a second strike of each glyph, which in cells is lost or doubled.

```
public struct TextTraits { public bool bold = false; italic, underline, strike, dim likewise }

// IPlatformHost
bool drawsTraits() => false
void drawText(ref this, List<u32> glyphs, from i64 font, at List<PlatformPoint> points, as u32 color, for TextTraits traits)
    uses alloc => draw(glyphs, from: font, at: points, as: color)
```

- With `drawsTraits()` false, nothing changes. With it true, label spans are not struck twice and send no underline or
  strike rects; their runs carry the traits. `font-weight` of 600 or more also sets `bold`.
- **First version:** bold and underline. `strike` comes nearly free, since `LabelSpan` has it. `italic` and `dim` have no
  source in Lawh today; leave them out until a style asks for them. Reverse needs none: a host can swap colors itself.
- **Run splitting:** a `GlyphRun` holds one font, size and color; traits become a fourth key. The text view's marks
  (`TextMarkSpan`) and the grid's `strong` span need the same change, or bold will work in labels and not there.
- **Cost:** the largest of the five steps: the shaper, the display list and three text painters. Pixel hosts pay one
  byte per run.
- **Tests:** a bold button label arrives as one run marked bold, not two; a bold word inside Arabic text keeps its trait
  on the right glyphs after reordering; the default host's goldens do not change.

## To decide before building

1. Host answers by return value (`drawBox`) or by getter (`drawsCaret`, `drawsMarks`, `drawsTraits`)? A return value is
   simplest where a fallback can be drawn at once; a getter is needed where the kit must paint something else.
2. Whether `ControlMetrics.cells()` belongs in Lawh, or each terminal host keeps its own numbers.
3. Whether focus drawn by a sheet's `:focus` border should get a role too, for example through a CSS property.
