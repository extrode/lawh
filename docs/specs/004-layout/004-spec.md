# 004 — Layout: flex subset, measure/arrange, logical → physical per node
Status: done 2026-12-10 (approved and amended the same day; A1–A9 met, A1's goldens 1–18 printed by the engine and
checked by hand line by line, flex-limits written first; laws L007–L010 enacted and proven 2026-12-10)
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

- Every node with a box gets a physical rectangle (x, y, width, height in the window's coordinates, whole device
  pixels) each frame it is laid out, from its layout style, its children and its content.
- Logical properties (inline/block, start/end) resolve to physical ones per node from its direction, before layout,
  so RTL is correct whatever the layout algorithm does.
- Layout cost follows the change: a node whose layout mark is clean, with clean descendants and an unchanged
  available size, is not measured or arranged.
- Same input, same output on every machine: golden tests compare exact numbers.
- Text enters layout only through a measurer the caller injects, so layout runs against the fake platform in tests
  and against CoreText (later HarfBuzz) in the app.

## Non-goals

- Grid (decided as in scope for kit.ui, but not in this spec; a later spec once an app needs it).
- Inline formatting (text flowing across several nodes); only inside a future `RichText` (decided). A text node
  is one paragraph measured as a whole.
- Style resolution and the cascade (spec 005). This spec reads a computed layout style, however it was made.
- Painting and damage (spec 003). Layout reports which boxes changed; the renderer turns that into damage.
- `position: sticky`: it needs the scroll offset, which layout does not own; it moves to the scrolling spec (owner).
- Animation of layout properties (decided: never animated).
- Scrolling physics and virtualization policy. This spec gives a scroll view its content size and lays out only the
  children a virtualized list asks for; which children those are is the list's decision. Scroll offsets are inputs
  to hit-testing (R18), owned by the scrolling spec.

## User stories

- As the renderer, I want every node's rectangle for this frame and the list of nodes whose box changed, so that I
  record and damage only those.
- As event routing, I want to hit-test against this frame's rectangles, never the previous frame's, honouring clips,
  scroll offsets and paint order.
- As Midad, I want a text view whose height follows its line count and a sidebar of fixed width beside it, mirrored
  as a whole when the window's direction is RTL, in a document taller than 33 million pixels.
- As a control author, I want `margin-inline-start` to be the right margin in an RTL container and the left one in an
  LTR container, without writing both.
- As a test author, I want to build a table by calls, give each node a layout style and a fixed text width, and
  compare the dump of rectangles with a golden file.

## Requirements

### Units

- R0 Layout computes in `f64` device pixels and snaps to whole device pixels only at output (R16a), so a document
  taller than `i32` 26.6 can hold (about 33.5 million pixels, a real Midad scroll height) stays exact. The same
  inputs give the same bits on every machine: no operation whose result depends on the compiler's choice to fuse a
  multiply and add. If the C back end cannot guarantee that, layout uses `i64` 26.6 fixed point instead and the plan
  says so (owner).

### Inputs

- R1 Layout reads, per node: its computed layout style (R3), its direction (LTR or RTL, inherited unless set), its
  children in order, and for a text node a paragraph handle (R2).
- R2 Text is measured through a measurer the caller injects as an interface handle (`Owned<dyn I>`, the Bayān
  callbacks decision; no closures), so `kit.ui.text` stays pure. A text node holds a paragraph handle the measurer
  made once from the text and its text style (family, weight, size, line height, direction); shaping and BiDi
  happen when the handle is made or its text or style changes, never per probe. Given a handle and a probe
  (available inline size with mode definite or at-most, or min-content, or max-content), the measurer returns the
  inline and block size of the paragraph laid out in lines no wider than the available size. Line breaking and BiDi
  belong to the measurer (spec 002); layout never looks inside text.
- R3 The layout style is a closed set of fields with engine initial values (decided layer 1): `display` (flex, block,
  none), `position` (static, relative, absolute), box sizes (`inline-size`, `block-size`, their min and max, each a
  length, a percentage or auto), `margin`, `padding` and `border` widths per logical side, flex container fields
  (`flex-direction` row/column and their reverses, `flex-wrap`, `justify-content`, `align-items`, `align-content`,
  `gap`), flex item fields (`flex-grow`, `flex-shrink`, `flex-basis`, `align-self`, `order`), and inset per logical
  side for positioned nodes. A percentage resolved against an indefinite size is treated as `auto` (the CSS rule).

### Logical to physical

- R4 Before layout, each node's logical sides and sizes map to physical ones from the node's own direction:
  inline-start is left in LTR and right in RTL; block-start is top (horizontal writing only, decided). Flex `row`
  runs along the inline axis, so a row in an RTL container starts at the right.
- R5 The mapping is per node: a child whose direction differs from its parent's resolves its own sides by its own
  direction, and its position in the parent by the parent's. The insets of an absolutely positioned node
  (`inset-inline-start`/`-end`) resolve by its containing block's direction, not its own.

### Measure and arrange

- R6 Layout has two passes: measure (a node's size for a given probe) and arrange (its position inside its parent).
  The measure cache key is (available inline, available block, mode), where mode is definite, at-most, min-content
  or max-content; each node keeps 2 to 4 slots (the plan picks the number). A node also keeps its
  min-content and max-content widths until something in it changes, and a key leaves out what can't change the answer. So the
  measures of a layout grow with the number of nodes, not with how deep they sit: at most 8 per node at any depth.
- R7 Box sizing is border-box always: `inline-size` includes padding and border. Margins of neighbours add; they never
  collapse.
- R8 `display: block` stacks children along the block axis, each as wide as the container's content box minus its
  margins unless its own size says otherwise.
- R9 `display: flex` follows the CSS Flexible Box Layout algorithm for the fields in R3, single line and wrapping,
  with these cuts: no `baseline` alignment, no `visibility: collapse`, no `flex-direction` that is not along the
  inline or block axis.
- R9a `order` (kept, owner) sets a flex item's visual order: items are placed and painted in ascending `order`, ties
  in tree order. It changes nothing else: the node table keeps tree order, and focus order and the accessibility
  tree follow tree order, never `order`. Hit-testing follows paint order (R18).
- R10 `display: none` gives the node and its subtree no rectangle and no space; they are not hit-testable.
- R11 `position: relative` shifts a node by its insets after arrange without moving its siblings; `position:
  absolute` takes it out of flow and places it by its insets (R5) against its containing block, the nearest
  positioned ancestor's padding box.
- R11a A change to a containing block's padding box (size or position) lays out every absolutely positioned node
  that uses it, however deep: layout keeps, per containing block, the list of its absolute descendants, rebuilt when
  the subtree's structure changes, and marks each for layout when the containing block's box changes.
- R12 A size that cannot be met (min larger than max, content larger than a fixed size) resolves as CSS does: min wins
  over max, content overflows and the overflow is reported (R16), never clipped by layout.

### Incremental layout

- R13 A node stores its position as an offset from its parent's border box, not in window coordinates. A layout pass
  measures and arranges only nodes with the layout mark, nodes with the descendant mark on the way to them, nodes
  whose available size changed because an ancestor's did, and absolute descendants marked by R11a. A clean subtree
  with an unchanged available size keeps its offsets and sizes and is not measured or arranged (spec 001 R6), even
  when its own origin moves (an earlier sibling grew): its offsets stay valid, and its window rectangles follow
  from its new origin (R16).
- R14 After the pass no node carries the layout mark. A node whose size or offset changed carries the paint mark; when
  its window position changed (its own offset, or an ancestor's), its whole subtree is marked for paint, matching
  spec 003 R5a, with the descendant mark on its ancestors (spec 001 R5).
- R15 A frame with no layout marks and an unchanged window size does no layout work past the root.

### Outputs

- R16 Per node: its border-box rectangle in window coordinates, its content-box rectangle, and its overflow (how far
  its children extend past its padding box, per physical side). Window coordinates are the sum of offsets down from
  the root, computed on output and by hit-testing, so they are never stale. A scroll view's content size is its
  padding box plus what its content, as if not scrolled, extends past its inline and block ends; the part scrolled off
  its start is not counted a second time.
- R16a Pixel snapping, one rule shared with spec 003: each edge is snapped on its own, never a size. An edge's
  position is measured in `f64` from the root's inline-start edge along the inline axis (from the top along the
  block axis), rounded half up to a whole pixel, then mapped to physical x (`x` in LTR, `windowWidth − x` in RTL).
  A box's snapped size is its snapped end edge minus its snapped start edge. So adjacent boxes share an edge with no
  gap or overlap, fractional flex shares sum to the container, and an RTL layout is the LTR one mirrored
  (x → width − x − w) exactly, on odd widths too. Spec 003 receives only these snapped rectangles.
- R17 The pass returns the ids of nodes whose size or offset changed this frame, in table order. Descendants that
  moved only because an ancestor did are covered by R14's subtree paint mark, not listed.
- R18 Hit-testing (a point → the topmost node containing it) reads this frame's rectangles, after this frame's layout
  pass. Topmost means last in paint order: siblings paint in-flow first, then positioned (relative and absolute),
  each group in visual order (R9a), and a node paints before its descendants. A point outside a clipping ancestor's
  padding box (a scroll view or a node that clips overflow) hits nothing inside it. Hit-testing takes each scroll
  view's scroll offset as an input (zero until the scrolling spec) and subtracts it below that view. The same paint
  order is the one spec 003 records chunks in (spec 003 R1, read as this order).
- R19 The rectangles can be dumped as text (id, role, border box, content box, overflow) in table order, for golden
  tests.
- R20 Scratch memory for a pass comes from a per-frame arena released in one step at the end of the frame; offsets,
  sizes and measure caches that outlive the frame live in the table.

## Acceptance criteria

- A1 Golden tests: block and flex containers (row and column, both directions, wrap, each `justify-content` and
  `align-items` value, grow and shrink with min and max, `order`) give the dumped rectangles in `testdata/layout/`.
  Expected values are written by hand from the CSS algorithm for each case, not generated by the engine under test.
- A2 Each golden case runs LTR and RTL; the RTL dump equals the LTR dump mirrored about the container's vertical axis
  (x → width − x − w), case by case, including cases with an odd window width and flex shares of a third.
- A3 A mixed-direction case: an RTL child in an LTR row resolves its own `margin-inline-start` to its right and sits
  where an LTR sibling would. An absolute child with `inset-inline-start` in an RTL containing block, itself LTR,
  sits against the containing block's right edge.
- A4 Incremental: after a full pass, changing one leaf's text width marks and re-lays out only that leaf, its
  ancestors and the siblings whose position depends on it; a counter of measured nodes proves it, and a frame with no
  change measures 0 nodes. A later sibling's subtree that only moved is measured 0 times and its dumped rectangles
  equal a fresh full layout's.
- A5 After every pass no node has the layout mark; exactly the nodes in R17's list, and the subtrees of those whose
  window position changed, have gained the paint mark.
- A6 Hit-testing after a layout change returns the node at the new position, not the old one; a point inside a
  clipped-away child hits the clipping ancestor; of two overlapping siblings the later in paint order wins, with
  `order` and positioning changing the winner.
- A7 Text measurement in all tests goes through the fake platform's measurer (fixed advance per character), so the
  suite runs on every OS with no font. A counter in the fake measurer shows a paragraph handle is shaped once per
  text or style change, however many probes measure it.
- A8 Resizing a positioned ancestor re-lays out an absolute descendant three levels down, and its rectangle follows.
- A9 A block of 40,000 children 1000 px tall lays out with exact rectangles past y = 33,554,432 (where `i32` 26.6
  overflows).

## Law candidates

- RTL mirrors LTR: for every golden layout case without a mixed-direction child, the RTL rectangles are the LTR ones
  mirrored (A2, R16a).
- Idle does no layout: a frame with no marks and an unchanged window size measures zero nodes (R15, A4).
- Hit-testing never sees a stale rectangle (R18, A6).
- Incremental equals full: after any edit sequence, the dumped rectangles equal those of a fresh full layout (R13).

## Decisions (were open questions)

Approved 2026-12-10 by the owner after Neon's review (relayed to Lawh by the Bayān session):

- Units: `f64`, snapped to whole device pixels at output (R0, R16a); `i64` 26.6 if the C back end cannot keep IEEE
  results identical across machines.
- Percentages against an indefinite size: the CSS rule, treated as `auto` (R3).
- `sticky`: moves to the scrolling spec.
- `order`: kept (the owner overrode Neon's "drop"); visual and paint order follow it, focus and accessibility order
  do not (R9a, R18).
- Measure cache key: (available inline, available block, mode), 2 to 4 slots per node (R6).
- Text measurer: injected as an interface handle, `Owned<dyn I>`, no closures; `kit.ui.text` stays pure (R2).

Neon's review, amended into the requirements: parent-relative offsets so a moved clean subtree is never stale
(R13, R14, R16); hit-testing honours clips, scroll offsets and a defined paint order (R18); a paragraph-handle
measurer so shaping is not redone per probe (R2); absolute descendants relaid when their containing block changes and
insets resolved by the containing block's direction (R5, R11a); one edge-snapping rule shared with spec 003 (R16a).

Knock-on to spec 003: its R1 "tree pre-order" reads as R18's paint order (identical when no `order` or positioning
is used). The 003 plan records chunks in that order.

The original open questions are in this file's history (commit before the approval).

## Addendum (spec 005 T2)

Owner decision 2026-12-10, for spec 005 (R2, R2a):

- `Length` carries a percentage and a points `offset` (CSS `calc(50% - 10px)`). `Length.points(x)` and
  `Length.percent(p)` are unchanged; `Length.calc(p, by: x)` is a percentage `p` plus `x` points. `resolved(base)` is
  the one resolve function: `base * p / 100 + offset`, and still `null` (auto) against an indefinite base. Every
  place a percentage resolves (sizes, min/max, flex basis, insets) goes through it.
- Scale: `px` is a device-independent pixel. `Layout.setScale(ref table, to: f64)` (default 1) multiplies every points amount (sizes,
  min/max, flex basis, margins, padding, borders, gap, insets, the offset of a calc pair) before layout; edges are
  then snapped per R16a. Percentages are not scaled. `style(id)` returns the style as set (unscaled). A new scale
  value marks the root for layout and makes the next `run` lay everything out again, even with an unchanged window size and no marks.
