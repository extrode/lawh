# 003 — Renderer: display list, damage, software back end, golden images
Status: draft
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
  subtree). Coordinates are whole device pixels; colours are 8-bit RGBA, straight alpha in the list. (Q5, Q7)
- R3 A glyph run holds a font id, a size, a colour, and a sequence of (glyph id, origin) pairs in visual order. It
  never holds code points or text. Turning text into glyph runs (shaping, BiDi reordering) happens before recording.
- R4 Each node's paint input (rectangle, background, border, radius, clip flag, glyph runs) is a record the caller
  supplies. Until layout and style exist, tests fill it directly; specs 004 and 005 fill it later through the same
  record.
- R5 Recording visits only nodes whose paint is pending, learned from the node table's marks (spec 001 R5–R7). A clean
  node's chunk is reused unchanged. A frame records a node's chunk at most once. (Q6)

### Damage

- R6 For every node whose chunk is re-recorded, the frame's damage includes its previous bounds and its new bounds
  (bounds include every pixel its primitives can touch, clipped by its ancestors' clips and the window). A removed
  node damages its previous bounds. A new window or a resize damages the whole window.
- R7 Damage is a list of non-overlapping rectangles inside the window with a fixed maximum count; when the exact set
  exceeds it, rectangles are merged until it fits. Merging only grows the area, never drops a damaged pixel. (Q4)
- R8 A frame with no pending paint has empty damage, records no chunk and calls no back-end drawing. (Constitution:
  zero work when idle.)

### Back-end contract

- R9 A back end receives a frame as: the window size in device pixels, the damage list, and the full display list. It
  draws every primitive that intersects a damage rectangle, clipped to the damage, onto a background cleared to the
  window colour inside the damage. A back end does not read the node table, layout or style.
- R10 A back end changes no pixel outside the damage.
- R11 Inside the damage, the pixels a back end leaves equal the pixels of a full redraw of the same display list.
- R12 A back end gets glyph coverage from a glyph source: given font id, glyph id and size, it returns an 8-bit
  coverage mask, the mask's offset from the glyph origin, and the advance. Glyph caches key on font id, glyph id and
  size, never on a code point (constitution), and hold at most a stated number of bytes, evicting when full.

### Software back end

- R13 The software back end rasterizes into a caller-owned pixel buffer (width, height, stride, 4 bytes per pixel,
  premultiplied alpha, one fixed channel order). (Q3)
- R14 It uses integer and fixed-point arithmetic only: blending is source-over in premultiplied 8-bit with one written
  rounding rule; corner and glyph coverage are 8-bit. The same display list and damage give the same buffer bytes on
  every platform and compiler.
- R15 It is pure Bayān (`core`, `std`, the display-list types), with no FFI, so it builds and runs headless.
- R16 Its cost follows the damage: pixels written in a frame are at most the damaged area times (1 + the number of
  primitives intersecting that area), counted by the back end itself.

### Glyphs before FFI

- R17 A built-in test glyph source, needing no font file, gives every glyph id a deterministic coverage mask, offset
  and advance at every size, including partial coverage, so goldens exercise glyph blending, clipping and damage. (Q1)
- R18 A stand-in shaper for tests turns UTF-8 text into a glyph run for the test glyph source: one glyph per grapheme
  cluster (spec 002 R1), runs in visual order (spec 002 R4), advances scaled by the cluster's column width (spec 002
  R5). It is test support, not the shaper; HarfBuzz replaces it without changing R3.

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
- R16: A frame with a 10×10 damage rectangle in a 1920×1080 window writes at most 100 × (1 + primitives) pixels.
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

## Open questions

Each needs the owner's choice. Recommendations are proposals, not decisions.

- Q1 Glyphs before FFI: where do glyph masks come from until FreeType or the OS rasterizer can be called?
  (a) A synthetic test glyph source in Bayān: each glyph id draws a distinct pattern (a box with a notch and a
  partial-coverage edge), no font file. Goldens show shapes, not readable letters.
  (b) Our own TrueType outline rasterizer in Bayān reading a vendored font (rhun's route). Readable goldens and real
  anti-aliasing, but thousands of lines that the OS rasterizer replaces in phase 1.
  (c) A vendored public-domain bitmap font (e.g. an 8×16 one). Readable Latin, no anti-aliasing, Arabic only as
  isolated forms.
  **Recommendation: (a).** It tests everything the renderer owns (coverage blending, clipping, damage, glyph cache
  keys) with no throwaway work; readable text comes with the real shaper.
- Q2 Golden storage format and size bound.
  (a) PNG with uncompressed (stored) deflate blocks: opens in any viewer and in GitHub's diff view, decoder and
  encoder are about a hundred lines of Bayān, files are about 4 bytes per pixel. Cap each golden at 128×128 pixels
  (~64 KB) and the whole folder at 4 MB.
  (b) PNG with real deflate written in Bayān: much smaller files, but a compressor and a full inflater to write and
  keep right.
  (c) A raw format (PAM `P7` RGBA, or bytes generated into a `tests/*.test.byn` constant as the Unicode cases are):
  no codec at all, but not viewable on GitHub and (for constants) large source files.
  **Recommendation: (a) with the 128×128 cap.** Read as files from `tests/golden/render/`; the package already holds
  `.fs` for the node goldens, so this adds no capability.
- Q3 Pixel format of the software buffer.
  (a) Premultiplied BGRA8: the byte order of a Windows DIB, macOS IOSurface `BGRA` and Wayland `ARGB8888` on
  little-endian machines, so shells copy without swizzling. Goldens are written as RGBA, converted on write.
  (b) Premultiplied RGBA8: matches PNG and most GPU textures; shells swizzle on present.
  (c) Linear-light blending in 16 bits per channel: more correct text anti-aliasing, twice the memory and slower.
  **Recommendation: (a)**, blending in sRGB-encoded values as browsers do.
- Q4 Damage rectangle cap.
  (a) One bounding rectangle per frame: simplest; a caret blink plus a clock in the corner repaints everything between.
  (b) Up to 8 rectangles, merging the pair whose union wastes the least area when over the cap.
  (c) No cap: exact damage; cost of the list grows with scattered changes.
  **Recommendation: (b), with 8.**
- Q5 Coordinate precision and anti-aliasing of rectangles.
  (a) Whole device pixels; anti-aliasing only on rounded corners and glyph masks. Layout rounds to pixels.
  (b) Subpixel positions (1/64 pixel fixed point) with coverage anti-aliasing on every edge: smoother animation, blurry
  1-pixel borders unless layout snaps anyway.
  **Recommendation: (a)** for v1; (b) when an animation needs it.
- Q6 How the renderer learns which nodes owe paint. Spec 001's `service` walk clears every mark and returns only
  counts.
  (a) `service` returns the ids whose paint mark it cleared, in pre-order; the renderer records those. Small change to
  spec 001's API.
  (b) The renderer runs its own walk over paint marks before `service` and clears them itself; two walks per frame.
  (c) The node table keeps a paint queue filled when a paint mark is set.
  **Recommendation: (a).** One walk, and the table stays the only owner of marks.
- Q7 Primitive set for v1.
  (a) Filled and rounded rectangles with border, glyph runs, clips (R2). Enough for Midad's text view, caret,
  selection and gutter.
  (b) Also images, linear gradients and box shadows, which the CSS subset keeps.
  **Recommendation: (a)**; add primitives when an app needs one (constitution: grown under a real app).
- Q8 Module layout.
  (a) One module `kit.ui.render` holding the display list, damage, the contract and the software back end.
  (b) `kit.ui.render` (display list, recording, damage, contract) and a separate `kit.ui.raster` (software back end)
  that imports only the contract types, so L-e is checkable by an import check, as spec 002 R8 is.
  **Recommendation: (b).**
