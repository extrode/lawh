# 003 — Renderer: display list, damage, software back end, golden images
Status: done 2026-12-10 (approved and amended the same day; every acceptance criterion met, R14 on Linux x64 by
`docs/handoffs/2026-12-10-1001-ccc-linux-goldens-result.md`; laws L001, L002, L003, L005 enacted and proven, L004 and L006 retired)
Created: 2026-12-09

## Problem

Lawh has a node table (spec 001) that knows which nodes owe paint, and a text layer (spec 002) that knows grapheme
boundaries, run order and widths. Nothing turns either into pixels. Loom designed damage-only redraw and never built
it: its back-end call took no damage, so every frame repainted the whole window (`docs/design/2026-12-09-loom-what-to-borrow.md`).
The constitution fixes the shape: one renderer emits a display list of quads and glyph runs, back ends consume the
same list, damage rectangles are in the back-end contract from the first version, and the renderer is tested
headless with pixel-exact golden images from a software back end.

Bayān cannot call C until spec 023 phase 4 (FFI). Until then there is no window, no GPU, no font loading and no
HarfBuzz. This spec is the renderer that can be built and proven before FFI: the display list, damage, a software
rasterizer into a pixel buffer, a glyph source that needs no font file, and the golden-image harness. A platform shell
plugs in later by consuming the same list and damage.

## Goals

- One display list, recorded per node, that every back end consumes unchanged.
- Damage rectangles computed by the renderer and honoured by every back end; nothing outside them is redrawn.
- A software back end that rasterizes the list into a pixel buffer with integer math, so the same input gives the
  same bytes on every machine.
- Zero work on an idle frame: no node recorded, no pixel written.
- A golden-image harness that runs under `bayan test`, needs no GPU, window or font file, and fails with a useful
  message.
- A back-end contract small enough that a platform shell (DIB, IOSurface, wl_shm) or a GPU back end can be added
  without changing the renderer or app code.

## Non-goals

- Shaping, font loading and outline rasterization from font files: HarfBuzz and the OS rasterizer arrive through FFI
  (phase 1). This spec only fixes how glyphs enter the display list and how a back end gets their coverage.
- Platform presentation (window, swap chain, vsync, copying damage to the screen): the platform layer, after FFI.
- GPU back ends (D3D11, Metal, Vulkan/GL): later specs; they must meet this contract.
- Layout (spec 004) and style resolution (spec 005). Until they exist, test code supplies each node's paint input
  directly.
- Images, gradients, shadows, 2D transforms, group opacity (offscreen layers), text decoration, LCD subpixel
  anti-aliasing, colour emoji, fractional scale factors, scroll-by-copy.
- Hit-testing (event routing spec); it reads layout, not the display list.
- Threads: recording and rasterizing run on the thread that owns the node table.

## User stories

- As Midad, I want typing one character to repaint only that line's rectangle and the caret, so that editing costs
  the same in a 4K window as in a small one.
- As a platform shell, I want a list of damaged rectangles and a buffer whose pixels inside them are final, so that I
  copy only those rectangles to the screen.
- As a GPU back-end author, I want the same display list the software back end draws, and its output as the
  reference image, so that I can prove my back end matches.
- As a control author, I want to see my control's pixels in a golden image under `bayan test`, so that a visual
  regression fails CI without anyone opening a window.
- As the owner reviewing a change, I want golden images I can open in any image viewer, and a failure that names the
  first wrong pixel, so that I can judge a diff without running anything.

## Requirements

### Display list

- R1 The renderer records one display-list chunk per node with paint input. A chunk holds that node's primitives in
  draw order. The frame's display list is the chunks in tree pre-order (a child draws over its parent, later siblings
  over earlier ones).
- R2 Primitives in v1: a filled rectangle with an optional corner radius and an optional border (width and colour);
  a glyph run; and a clip that limits a node's descendants to its rectangle (push at the node, pop after its
  subtree). Rectangle coordinates are whole device pixels; colours are 8-bit RGBA, straight alpha in the list. (Q5, Q7)
  A rectangle with a border draws as two shapes that never overlap: the border is the ring between the outer
  (rounded) edge and the inner edge, inset by the border width, with inner radius `max(0, radius − border width)`;
  the fill covers only the area inside the inner edge. No pixel is blended twice, so a translucent fill under a
  translucent border shows no darker seam.
- R3 A glyph run holds a font id, a size, a colour, and a sequence of (glyph id, origin) pairs in visual order. Origins
  are 26.6 fixed point (`i32`, 1/64 device pixel, as HarfBuzz gives positions), so kerning and Arabic cursive joins
  keep their fractional offsets; a back end places each glyph by its own origin, never by an accumulated rounded pen.
  A glyph run never holds code points or text. Turning text into glyph runs (shaping, BiDi reordering) happens before recording.
- R4 Each node's paint input (rectangle, background, border, radius, clip flag, glyph runs) is a record the caller
  supplies. Until layout and style exist, tests fill it directly; specs 004 and 005 fill it later through the same
  record.
- R5 Recording visits only nodes whose paint is pending, learned from the node table's marks (spec 001 R5–R7): the
  table's service walk returns the ids whose paint mark it cleared, in pre-order (Q6 (a)). A clean node's chunk is
  reused unchanged. A frame records a node's chunk at most once.
- R5a Chunks hold window coordinates and bounds already clipped by ancestors, so they go stale when anything above
  them moves or clips differently. Therefore a change to a node's position, size or clip, and every structural edit at
  a node (insert, remove, move, replace, reorder among siblings; spec 001 R2), marks paint on the node's whole subtree,
  not only the node. A moved or reordered subtree is re-recorded and damages its previous and new bounds (R6).
- R5b Removed nodes are not in the walk's list, so the node table also reports, per service, the ids removed since the
  last service (a change to spec 001's API, like Q6 (a)). The renderer keeps each node's previous bounds and damages a
  removed node's previous bounds (R6) before dropping its chunk.

### Damage

- R6 For every node whose chunk is re-recorded, the frame's damage includes its previous bounds and its new bounds
  (bounds include every pixel its primitives can touch, clipped by its ancestors' clips and the window). A removed
  node damages its previous bounds. A new window or a resize damages the whole window.
- R7 Damage is a list of at most 8 non-overlapping rectangles inside the window, and merging never drops a damaged
  pixel. If a frame collects more than 64 raw rectangles, they collapse immediately to their single bounding
  rectangle; otherwise, overlapping pairs are merged transitively into their bounding rectangle, and while more than 8
  remain, the pair with the least wasted bounding area (ties broken by lowest index pair) is merged followed by another
  transitive overlap pass. (Amended 2026-12-10 by the owner, Neon's text: the 64 cap bounds the O(k³) merge.)
- R8 A frame with no pending paint has empty damage, records no chunk and calls no back-end drawing. (Constitution:
  zero work when idle.)

### Back-end contract

- R9 A back end receives a frame as: the window size in device pixels, the damage list, and the full display list. It
  draws every primitive that intersects a damage rectangle, clipped to the damage, onto a background cleared to the
  window colour inside the damage. A back end does not read the node table, layout or style.
- R10 A back end changes no pixel outside the damage.
- R11 Inside the damage, the pixels a back end leaves equal the pixels of a full redraw of the same display list.
- R12 A back end gets glyph coverage from a glyph source: given font id, glyph id, size and subpixel phase (the
  origin's fraction, reserved now; v1 sources accept phase 0 only and back ends pass 0, placing the mask at the origin
  rounded to the nearest pixel), it returns an 8-bit coverage mask, the mask's offset from the glyph origin, and the
  advance. Anything that caches coverage keys on (font id, glyph id, size, phase), never on a code point
  (constitution). How a back end caches and evicts is its own business, not the contract (a GPU back end uses an
  atlas).

### Software back end

- R13 The software back end rasterizes into a caller-owned pixel buffer (width, height, stride, 4 bytes per pixel,
  premultiplied alpha, one fixed channel order). (Q3)
- R14 It uses integer and fixed-point arithmetic only: blending is source-over in premultiplied 8-bit, in sRGB-encoded
  values (Q3 (a)); corner and glyph coverage are 8-bit. Order: the straight list colour is premultiplied first
  (`c' = mul(c, a)`), then each premultiplied channel is scaled by coverage (`mul(c', cov)`), then blended
  (`dst = src + mul(dst, 255 − src_a)`), where `mul(x, y) = (t + (t >> 8)) >> 8` with `t = x·y + 128` (exact
  rounding of x·y/255). A GPU back end matches the software goldens by doing the same steps in the same order. The same display list and damage give the same buffer bytes on
  every platform and compiler.
- R15 It is pure Bayān (`core`, `std`, the display-list types), with no FFI, so it builds and runs headless.
- R16 Its cost follows the damage: pixels written in a frame are at most the damaged area times (1 + the number of
  drawing elements intersecting that area), where a rectangle counts as 2 (fill and border) and a glyph run counts each
  of its glyphs whose mask intersects the damage (overlapping Arabic marks over one base each count). The count comes
  from a pixel counter that is a software-back-end test hook, not part of the back-end contract.
- R16a Its glyph coverage cache holds at most a stated number of bytes and evicts least recently used masks when full.

### Glyphs before FFI

- R17 A built-in test glyph source, needing no font file, gives every glyph id a deterministic coverage mask, offset
  and advance at every size, including partial coverage, so goldens exercise glyph blending, clipping and damage. (Q1)
- R18 A stand-in shaper for tests turns UTF-8 text into a glyph run for the test glyph source: one glyph per grapheme
  cluster (spec 002 R1), runs in visual order (spec 002 R4), advances scaled by the cluster's column width (spec 002
  R5). It is test support, not the shaper; HarfBuzz replaces it without changing R3.

### Modules

- R25 Two modules (Q8 (b)): `kit.ui.render` (display list, recording, damage) and `kit.ui.raster` (the software back
  end). The back-end contract types live in `kit.ui.render.contract` (split out 2026-12-10), which raster imports
  instead of `kit.ui.render`, so L-e (law L005) is an import-graph check: raster never reaches `kit.ui.node`.

### Golden-image harness

- R19 A golden test builds a scene (a node table plus paint inputs, or a display list directly), renders it with the
  software back end, and compares the buffer to a stored golden image byte for byte. There is no tolerance for the
  software back end. (A GPU back end's tolerance against these goldens is set in its own spec.)
- R20 Goldens are stored as image files any viewer opens, one per test, under `tests/golden/render/`, named after the
  test in kebab-case. Format and size bound are fixed in one place and checked by a test: every golden decodes, its
  size matches its header, and it is within the bound. (Q2)
- R21 Tests never write goldens. A Bayān tool under `tools/golden/` regenerates them on request (all, or by name) and
  prints which files changed; regenerated goldens land in their own `test:` commit for review.
- R22 A failing golden comparison reports the test name, the number of differing pixels, the first differing pixel's
  position, and expected and actual values there.
- R23 Every pixel test also draws twice into the same buffer with content that has partial alpha, and the second
  result equals the first (catches a missing clear; constitution).
- R24 Incremental rendering is checked against full rendering: after a scripted sequence of edits, the buffer built
  frame by frame with damage equals a fresh full render of the final scene.

## Acceptance criteria

- R1/R5: Given a 10,000-node scene after one serviced frame, when one leaf's background changes, then the next frame
  records exactly one chunk, counted by the renderer.
- R3: The glyph-run type has no field that can hold a code point or a string (checked by review of the public type;
  the golden scenes use glyph ids only).
- R6/R7: Given a leaf moved from one rectangle to another, the damage covers both old and new bounds; given more
  separate changes than the cap, the damage has at most the cap's count of rectangles and covers every changed pixel.
- R8: Given a serviced scene, an empty frame reports 0 chunks recorded, empty damage and 0 pixels written.
- R10: With the buffer pre-filled with a sentinel colour and a damage list that covers part of the window, every pixel
  outside the damage still holds the sentinel after the frame.
- R11/R24: For a seeded set of a few hundred random edit sequences on a small scene, the incremental buffer equals the
  full render byte for byte.
- R14: Goldens produced on Linux x64 pass unchanged on macOS arm64 and Windows x64 (when CI runs there).
- R16: A frame with a 10×10 damage rectangle in a 1920×1080 window writes at most 100 × (1 + elements) pixels,
  including a glyph run of one base glyph with three overlapping marks inside the rectangle.
- R5a/R5b: Moving a parent with 3 clean children, changing a clip, reordering two overlapping siblings and removing a
  node each pass the R24 incremental-equals-full check, and the damage covers the subtree's old and new bounds.
- R7: Given 9 rectangles where merging the least-waste pair makes it overlap a third, the result has no overlaps and at
  most 8 rectangles.
- R14: A translucent rounded rect with a translucent border matches a golden in which the fill and border never
  double-blend.
- R17/R18: Goldens exist for: a filled rect, a rounded rect with border, partial-alpha overlap, nested clips, a glyph
  run clipped at a damage edge, and a mixed Arabic/English line from the stand-in shaper with runs in visual order.
- R20: The format test passes for every file under `tests/golden/render/`, and a file over the bound fails it.
- R22: A golden with one pixel flipped fails with a message naming that pixel's coordinates.
- R23: Every golden test runs its draw-twice check.

## Law candidates

- L-a (property): for every scene and edit sequence, rendering frame by frame with damage gives the same buffer as one
  full render of the final scene.
- L-b (property): a back end never changes a pixel outside the frame's damage.
- L-c (property): a frame with no pending paint records no chunk, has empty damage and writes no pixel.
- L-d (property): drawing the same frame twice into one buffer gives the same bytes as drawing it once.
- L-e (invariant): back-end modules import neither `kit.ui.node` nor layout or style modules; they see only the
  display-list contract.
- L-f (invariant): every golden under `tests/golden/render/` decodes and is within the size bound.

## Decisions (were open questions)

Approved 2026-12-10 by the owner after Neon's review (relayed to Lawh by the Bayān session):

- Q1 (a) synthetic test glyph source, no font file.
- Q2 (a) PNG with stored deflate blocks, each golden capped at **256×256** (raised from the proposed 128×128), the
  folder at 4 MB.
- Q3 (a) premultiplied BGRA8, sRGB-encoded blending; goldens written as RGBA.
- Q4 (b) up to 8 damage rectangles, least-waste merging (R7 as amended).
- Q5 (a) whole device pixels for rectangles; anti-aliasing on rounded corners and glyph masks. Glyph origins are 26.6
  fixed point (R3 as amended).
- Q6 (a) the node table's service walk returns the cleared paint ids in pre-order; it also reports removed ids (R5b).
- Q7 (a) rectangles with radius and border, glyph runs, clips.
- Q8 (b) `kit.ui.render` and `kit.ui.raster` (R25).

Neon's review, amended into the requirements: structural edits, moves and clip changes invalidate the subtree and
removals reach the renderer (R5a, R5b); subpixel glyph origins and a reserved phase in the cache key (R3, R12); fill
and border never double-blend, premultiply before coverage (R2, R14); transitive overlap merge before least-waste
merge (R7); cache eviction out of the contract, pixel counter as a test hook, per-glyph counting (R12, R16, R16a).

The original options and recommendations are in this file's history (commit before the approval).

## Addendum (spec 005 T3): opacity

Approved by the owner 2026-12-10 (spec 005 R10).

- `PaintInput.opacity` is an `f64`, default 1, clamped to 0..1. Existing inputs and goldens are unchanged.
- v1 semantics: the recorder multiplies the alpha of every colour and glyph it records for a node (fill, border,
  glyph run colours) by the product of the opacities on the node's ancestor chain, itself included. Nested opacities
  multiply. This is not CSS group opacity: where a node's descendants overlap, each is blended separately, so the
  overlap shows through. The back end is unchanged; it sees ordinary alpha in the display list (L-e).
- Opacity 0 records an empty chunk for the node and its descendants: nothing is drawn.
- A changed opacity invalidates the node by `.geometry` (paint marks on the node's whole subtree, no layout work), so
  the old and new bounds of every descendant are damaged and L-a holds. An equal input does nothing.
- Golden scene `nested-opacity`: three nested nodes at 0.5, 0.5 and 0.
