# 004 — Layout: flex subset, measure/arrange, logical → physical per node
Status: draft
Created: 2026-12-10

## Problem

The node table (spec 001) knows which nodes owe layout, the text layer (spec 002) knows how wide a run of text is
once shaped, and the renderer (spec 003) needs a rectangle for every node it records. Nothing computes those
rectangles. Loom delegated layout to Taffy and still recomputed the whole tree each frame; it also routed events
against the previous frame's rectangles (`docs/design/2026-12-09-loom-what-to-borrow.md`). The owner's decisions fix
the shape (`docs/design/2026-12-09-kit-ui-decisions-so-far.md`): flex, block and none, border-box always, margins
add, logical properties only, two-pass measure/arrange bounded to one pass per dirty subtree, and a per-frame arena.

This spec is that layout engine, headless: given the table, each node's computed layout style and a text measurer,
it gives every node a physical rectangle, redoing only what changed.

## Goals

- Every node with a box gets a physical rectangle (x, y, width, height in the window's coordinates) each frame it
  is laid out, from its layout style, its children and its content.
- Logical properties (inline/block, start/end) resolve to physical ones per node from its direction, before layout,
  so RTL is correct whatever the layout algorithm does.
- Layout cost follows the change: a node whose layout mark is clean, with clean descendants and an unchanged
  available size, is not visited past its root.
- Same input, same output on every machine: golden tests compare exact numbers.
- Text enters layout only through a measure function, so layout runs against the fake platform in tests and
  against CoreText (later HarfBuzz) in the app.

## Non-goals

- Grid (decided as in scope for kit.ui, but not in this spec; a later spec once an app needs it).
- Inline formatting (text flowing across several nodes); only inside a future `RichText` (decided). A text node
  is one paragraph measured as a whole.
- Style resolution and the cascade (spec 005). This spec reads a computed layout style, however it was made.
- Painting and damage (spec 003). Layout reports which rectangles changed; the renderer turns that into damage.
- Animation of layout properties (decided: never animated).
- Scrolling physics and virtualization policy. This spec gives a scroll view its content size and lays out only the
  children a virtualized list asks for; which children those are is the list's decision.

## User stories

- As the renderer, I want every node's rectangle for this frame and the list of nodes whose rectangle changed, so
  that I record and damage only those.
- As event routing, I want to hit-test against this frame's rectangles, never the previous frame's.
- As Midad, I want a text view whose height follows its line count and a sidebar of fixed width beside it, mirrored
  as a whole when the window's direction is RTL.
- As a control author, I want `margin-inline-start` to be the right margin in an RTL container and the left one in an
  LTR container, without writing both.
- As a test author, I want to build a table by calls, give each node a layout style and a fixed text width, and
  compare the dump of rectangles with a golden file.

## Requirements

### Inputs

- R1 Layout reads, per node: its computed layout style (R3), its direction (LTR or RTL, inherited unless set), its
  children in order, and for a text node its text and font size.
- R2 Text is measured through one function: given text, font size and an available inline size (or none), it returns
  the inline and block size of the text laid out in lines no wider than the available size. Line breaking and BiDi
  belong to that function (spec 002); layout never looks inside text.
- R3 The layout style is a closed set of fields with engine initial values (decided layer 1): `display` (flex, block,
  none), `position` (static, relative, absolute), box sizes (`inline-size`, `block-size`, their min and max, each a
  length, a percentage or auto), `margin`, `padding` and `border` widths per logical side, flex container fields
  (`flex-direction` row/column and their reverses, `flex-wrap`, `justify-content`, `align-items`, `align-content`,
  `gap`), flex item fields (`flex-grow`, `flex-shrink`, `flex-basis`, `align-self`, `order`), and inset per logical
  side for positioned nodes.

### Logical to physical

- R4 Before layout, each node's logical sides and sizes map to physical ones from the node's own direction:
  inline-start is left in LTR and right in RTL; block-start is top (horizontal writing only, decided). Flex `row`
  runs along the inline axis, so a row in an RTL container starts at the right.
- R5 The mapping is per node: a child whose direction differs from its parent's resolves its own sides by its own
  direction, and its position in the parent by the parent's.

### Measure and arrange

- R6 Layout has two passes: measure (a node's size for a given available size) and arrange (its position inside its
  parent). A node is measured at most once per distinct available size per frame; the result is cached for the
  frame.
- R7 Box sizing is border-box always: `inline-size` includes padding and border. Margins of neighbours add; they never
  collapse.
- R8 `display: block` stacks children along the block axis, each as wide as the container's content box minus its
  margins unless its own size says otherwise.
- R9 `display: flex` follows the CSS Flexible Box Layout algorithm for the fields in R3, single line and wrapping,
  with these cuts: no `baseline` alignment, no `visibility: collapse`, no `flex-direction` that is not along the
  inline or block axis.
- R10 `display: none` gives the node and its subtree no rectangle and no space; they are not hit-testable.
- R11 `position: relative` shifts a node by its insets after arrange without moving its siblings; `position:
  absolute` takes it out of flow and places it by its insets against the nearest positioned ancestor's padding box.
- R12 A size that cannot be met (min larger than max, content larger than a fixed size) resolves as CSS does: min wins
  over max, content overflows and the overflow is reported (R16), never clipped by layout.

### Incremental layout

- R13 A layout pass visits only nodes with the layout mark, nodes with the descendant mark on the way to them, and
  nodes whose available size changed because an ancestor's did. A clean subtree with an unchanged available size
  keeps last frame's rectangles and is not entered (spec 001 R6).
- R14 After the pass no node carries the layout mark, and every node whose rectangle (position or size) changed
  carries the paint mark, with the descendant mark on its ancestors (spec 001 R5).
- R15 A frame with no layout marks and an unchanged window size does no layout work past the root.

### Outputs

- R16 Per node: its border-box rectangle in window coordinates, its content-box rectangle, and its overflow (how far
  its children extend past its padding box, per physical side). A scroll view's content size is its overflow plus
  its padding box.
- R17 The pass returns the ids of nodes whose rectangle changed this frame, in table order.
- R18 Hit-testing (a point → the topmost node containing it, by paint order) reads this frame's rectangles, after this
  frame's layout pass.
- R19 The rectangles can be dumped as text (id, role, border box, content box, overflow) in table order, for golden
  tests.
- R20 Scratch memory for a pass comes from a per-frame arena released in one step at the end of the frame; rectangles
  that outlive the frame live in the table.

## Acceptance criteria

- A1 Golden tests: block and flex containers (row and column, both directions, wrap, each `justify-content` and
  `align-items` value, grow and shrink with min and max) give the dumped rectangles in `testdata/layout/`. Expected
  values are written by hand from the CSS algorithm for each case, not generated by the engine under test.
- A2 Each golden case runs LTR and RTL; the RTL dump equals the LTR dump mirrored about the container's vertical axis
  (x → width − x − w), case by case.
- A3 A mixed-direction case: an RTL child in an LTR row resolves its own `margin-inline-start` to its right and sits
  where an LTR sibling would.
- A4 Incremental: after a full pass, changing one leaf's text width marks and re-lays out only that leaf, its
  ancestors and the siblings whose position depends on it; a counter of measured nodes proves it, and a frame with no
  change measures 0 nodes.
- A5 After every pass no node has the layout mark, and exactly the nodes in R17's list have gained the paint mark.
- A6 Hit-testing after a layout change returns the node at the new position, not the old one.
- A7 Text measurement in all tests goes through the fake platform's measurer (fixed advance per character), so the
  suite runs on every OS with no font.

## Law candidates

- RTL mirrors LTR: for every golden layout case without a mixed-direction child, the RTL rectangles are the LTR ones
  mirrored (A2).
- Idle does no layout: a frame with no marks and an unchanged window size measures zero nodes (R15, A4).
- Hit-testing never sees a stale rectangle (R18, A6).

## Open questions

- Units: `f64` points, or fixed point (for example 1/64 px in `i32`) so golden numbers are exact and summing many
  children cannot drift? The renderer (spec 003) rasterizes with integer math. (plan; owner if it changes the style
  compiler's length type)
- Percentages against an indefinite size (a percentage height inside an auto-height parent): CSS treats them as auto.
  Take that rule as is? (plan)
- Is `sticky` in this spec (decided as in scope for kit.ui) or with scrolling? It needs the scroll offset, which
  layout does not own. (owner)
- Is `order` worth keeping? It reorders visual position away from accessibility order, which the node table keeps.
  (owner)
- The measure cache key: available size alone, or also the min-content/max-content probe? Flex needs both
  intrinsic sizes of text. (plan)
- Where the text measurer lives: in `kit.ui.text` (which may import only core/std, decision 001), so the measurer is a
  function value handed to layout by `kit.platform`'s user? (plan)
