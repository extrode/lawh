# 003 — Plan
Spec: ./003-spec.md

## Approach

Three new modules and one change to the node table. `kit.ui.render` owns the display-list types, the recorder, damage
and the glyph-source contract. `kit.ui.raster` is the software back end; it imports `kit.ui.render` and nothing else
from Lawh (L-e). `kit.ui.testkit` holds what only tests and the golden tool use: the stand-in shaper, the PNG codec,
golden comparison, the scenes, and a seeded edit generator. `kit.ui.node` gains the two service outputs spec 003
asked of it (cleared paint ids, removed ids) and one way to mark a whole subtree for paint.

The recorder keeps per-slot state (generation, chunk, bounds, resolved clip, paint input) in lists indexed by node
slot, not a map: slots are dense and the generation check rejects a stale id. A frame services the table, drops the
chunks of removed ids and damages their old bounds, re-records the paint ids in pre-order (parents before children,
so a child reads its parent's fresh clip), normalizes damage (R7), and returns early with empty damage when nothing
was painted (R8). Only a non-empty frame assembles the display list, by walking the table in paint order and
concatenating chunks. The back end then clears the window colour inside the damage and draws every chunk whose
bounds meet it.

Two interpretations, both same-effect as the spec's wording:

- **Clips are resolved per chunk.** R2 describes a clip as push at the node, pop after its subtree. R5a already
  requires chunks to hold bounds clipped by their ancestors, so each chunk carries its resolved clip rectangle (the
  intersection of every clipping ancestor and the window), and the back end clips each chunk's primitives to
  `chunk.clip ∩ damage`. Pixels are identical to push/pop. This saves a clip stack in every back end, and a GPU back
  end gets one scissor per chunk. The spec text is not changed; a reviewer who wants literal push/pop primitives
  says so before T3 below.
- **Order.** R1's "tree pre-order" is read as spec 004 R18's paint order (identical until `order` or positioning
  exists). v1 uses `Table.nodes()` pre-order behind one function, `paintOrder`, which spec 004 replaces.

Rejected alternatives:

- A back-end or glyph-source interface held by value (`Owned<dyn I>`): not in any Bayān release yet (the
  "callbacks" item, two patch releases after FFI, per the Bayān session 2026-12-10). Only borrowed `dyn ref I` exists.
  The contract is data (the `Frame` struct) plus one concrete back end. The glyph source is a struct with a `kind`
  enum switched on, so a CoreText/HarfBuzz kind is one more case once FFI lands. Moving it to `dyn ref GlyphSource`
  later changes no caller-visible data.
- Loading goldens from disk in tests: the package has `capabilities: []`, and Bayān 0.4.4 has no test-only
  capability and no `embed` (`embed` is spec-only in STATUS.md). The same pattern as `tools/node/gen-goldens.byn`
  is used: the PNG files are the reviewed artifacts, and a generated test file carries their bytes.

## Tech / dependencies

- Bayān 0.4.4 (pin in `scripts/install-bayan.sh`): `List`, `Map` (partial in 0.4), `StrBuf`, spans. No FFI, no
  interfaces, no new dependency.
- PNG: written and read by our own code. Each image is RGBA8, colour type 6, bit depth 8, filter 0 per row, with
  zlib stream `78 01` + stored deflate blocks (BTYPE 00, ≤ 65,535 bytes each) + Adler-32, and CRC-32 per chunk
  (IHDR, IDAT, IEND). The reader accepts only that shape, which is the format check (R20).
- Determinism (R14): integer arithmetic only in `kit.ui.render` and `kit.ui.raster`; no `f64` in any pixel path.

## Changes by area

- `src/kit/ui/node/node.byn` (R5, R5a, R5b; spec 001 API addendum):
  - `Walk` gains `List<NodeId> paintIds` (the ids whose paint mark the walk cleared, in pre-order) and
    `List<NodeId> removed` (ids removed since the last service, in removal order). The count fields stay.
  - New mark bit for "paint the whole subtree". `service` descends into every child of such a node and reports
    each one as painted. It is set by `relocate` (move and reorder), by a new `Change.geometry` (position, size or
    clip), and on the root by a resize.
  - `remove`, `replace` and `clearRegion` append each released id to a pending list, which `service` returns and
    empties.
  - `Change.paint` (paint only) joins `styleInputs` and `content`.
  - Tests in `tests/node.test.byn`. Goldens in `testdata/node/` are regenerated (`tools/node/gen-goldens.byn`) only
    if a dump case sets the new mark. Spec 001 already records the addendum.
- `src/kit/ui/render/` (module `kit.ui.render`; R1–R12, R25):
  - `list.byn`: `Rect` (i32 x, y, w, h), `Rgba` (u8 straight), `RectPrim`, `GlyphRun` (font id u16, size u16,
    colour, `List<PlacedGlyph>` where `PlacedGlyph { u32 glyph; i32 x26_6; i32 y26_6 }`; no string or rune field,
    R3), `Chunk` (`extent`, `clip`, an optional `RectPrim` box drawn first, then `List<GlyphRun>`; no payload union, whose
    switch syntax 0.4.4's docs do not show), `Frame` (window
    size, window colour, damage `List<Rect>`, `List<Chunk>` view, `recorded` count).
  - `paint.byn`: `PaintInput` (rect, background, border width and colour, radius, clip flag, glyph runs; R4).
  - `recorder.byn`: `Renderer` with `setPaint(ref table, id, input)`. It compares with the stored input: a rect or
    clip change invalidates by `.geometry`, any other change by `.paint`, and equal input does nothing.
    `render(ref table, at: width, by: height, for: clear) -> Frame` follows the steps in Approach (built as `render`,
    not `frame`: Bayān's BYN5106 lint wants a type named for an act to have that member). Bounds are the outer rect plus each
    glyph's mask box (from the glyph source), intersected with the chunk's clip. A resize damages the whole window
    and marks the root `.geometry`.
  - `damage.byn`: `normalize(List<Rect>, within Rect) -> List<Rect>`, R7 verbatim: clip to the window, drop empties,
    transitive overlap merge to a fixpoint, then a least-waste merge while the count is over 8, re-running the
    overlap step after each, ties by lowest (i, j).
  - `glyph-source.byn`: `GlyphSource { kind }` with `mask(font, glyph, size, phase) -> GlyphMask` (w, h, offset x/y,
    advance 26.6, `List<u8>` coverage). The `.synthetic` kind (R17): a mask whose size and offset come from a 32-bit
    integer hash of (glyph, size). Its coverage is a diagonal ramp with a fully covered core and partial edges, so
    every mask has 0, partial and 255 pixels. Phase ≠ 0 fails (R12).
- `src/kit/ui/raster/` (module `kit.ui.raster`; R9–R16a, R25):
  - `buffer.byn`: `PixelBuffer` (width, height, stride, `List<u8>`), BGRA8 premultiplied (R13, Q3).
  - `blend.byn`: `mul(x, y)` as R14 gives it, `premultiply`, `scale`, `over`.
  - `raster.byn`: `Software { draw(ref buffer, Frame, ref GlyphSource) }`:
    - Per damage rect, clear it to the window colour, then for each chunk meeting it, draw its prims clipped to
      `chunk.clip ∩ damage`.
    - Rect: one pass per pixel. Coverage comes from an 8×8 sample grid in 1/16-px integer units. Each sample is
      tested against the outer rounded rect and the inner one (inset by the border width, radius `max(0, r − bw)`).
      The source is `fill·n_in + border·(n_out − n_in)` (premultiplied, sample-weighted, exact integer division by
      64 with rounding), then one blend. So no pixel blends twice (R2).
    - Glyph: the mask origin is `(o + 32) >> 6`, the coverage is scaled per R14, then blended.
    - `pixelsWritten` counter (R16 test hook). An LRU mask cache with a byte cap set at construction (R16a); its key
      is (font, glyph, size, phase).
- `src/kit/ui/testkit/` (module `kit.ui.testkit`; R17–R24, test support only):
  - `shaper.byn` (R18): clusters by `graphemeEnd`, levels and visual order by `Bidi.resolve(...).line(...)`, and the
    advance per cluster is `width(cluster)` × (size × 64 / 2) in 26.6. Glyph id = hash of the cluster bytes.
  - `png.byn`: encode and decode (the shape above); BGRA premultiplied ↔ RGBA straight for viewers (Q3). The
    un-premultiply is integer and exact for the values the back end can produce. Golden comparison runs on the
    buffer bytes before conversion, so the PNG round trip never affects pass or fail.
  - `golden.byn`: `compare(name, expected bytes, buffer) -> string?` gives the R22 message (count, first differing
    pixel x, y, expected and actual BGRA). `checkFormat(bytes) -> string?` enforces R20: decodes, size matches the
    header, ≤ 256×256.
  - `scenes.byn`: the named scenes from the R17/R18 acceptance line, plus the R16, R14 and R7 scenes. Each scene is
    a function building a table plus paint inputs, so the tool and the tests share one definition.
  - `edits.byn`: a seeded xorshift32 generator of edit scripts (paint change, move, reorder, clip toggle, insert,
    remove) for R24 and L-a.
- `tools/golden/gen-goldens.byn` (R21; `bayan run` has fs):
  - `render [names…]` draws scenes into `tests/golden/render/<name>.png` and prints the changed files.
  - `embed` writes `tests/render-goldens-cases.test.byn` with each PNG as a hex string constant, in name order.
  - Run through `scripts/gen-goldens.sh`: `bayan run` resolves modules only next to the entry file, so the wrapper
    stages the tool in `tmp/golden-tool/` beside a `kit` symlink. `scripts/check-goldens.sh` re-embeds and compares.
- `tests/render.test.byn`, `tests/raster.test.byn`, `tests/damage.test.byn`, `tests/render-goldens.test.byn`:
  - unit tests and every acceptance line;
  - each golden test runs the R23 draw-twice check through one helper, so none can skip it.
- `scripts/check-goldens.sh` (R20, R21, L-e, L-f):
  - a fresh `embed` must equal the committed cases file;
  - total size of `tests/golden/render/` ≤ 4 MB;
  - `src/kit/ui/raster/*.byn` imports nothing but `kit.ui.render` (and core/std).
  - Wired next to `scripts/check-unicode-tables.sh`.

## Data / interfaces

```
// kit.ui.render
public struct Rect { public i32 x; public i32 y; public i32 w; public i32 h }
public struct Rgba { public u8 r; public u8 g; public u8 b; public u8 a }            // straight alpha
public struct PlacedGlyph { public u32 glyph; public i32 x; public i32 y }          // 26.6
public struct GlyphRun { public u16 font; public u16 size; public Rgba colour; public List<PlacedGlyph> glyphs }
public struct RectPrim { public Rect rect; public Rgba fill; public i32 radius; public i32 borderWidth; public Rgba border }
public struct Chunk { public Rect extent; public Rect clip; public RectPrim? box; public List<GlyphRun> runs }
public struct Frame { public i32 width; public i32 height; public Rgba clear; public List<Rect> damage;
                      public List<i32> order; public i64 recorded }   // order: indices into the renderer's chunks
public struct GlyphMask { public i32 w; public i32 h; public i32 left; public i32 top; public i32 advance;
                          public List<u8> coverage }

// kit.ui.node additions
public struct Walk { …counts…; public List<NodeId> paintIds; public List<NodeId> removed }
public enum Change { styleInputs content paint geometry }
```

Exact field syntax follows Bayān 0.4.4 at implementation; the shape above is the contract.

## Risks & mitigations

- **R7 cost.** The overlap fixpoint and the least-waste loop are O(k²) per merge on k raw rectangles, and a frame
  touching thousands of separate nodes is O(k³). Mitigation: the 10,000-node test measures it. If it is too slow,
  pre-merge each removed or re-recorded node's old and new bounds before step (1), which R7 allows because merging
  only grows the area. If that still fails, propose a spec amendment rather than deviating silently.
- **Display-list assembly is O(nodes) per non-idle frame.** R8 (idle) is unaffected. Acceptable for v1, and the
  10k test times it. A cached flat list, rebuilt only when chunks change, is the follow-up if needed (one todo line).
- **Golden size.** The hex in the cases file doubles the PNG bytes. Scenes are ≤ 128×64 except where a test needs
  more, and the 4 MB folder cap bounds the file at ~8 MB. `check-goldens.sh` enforces the folder cap.
- **R14 cross-platform proof.** Only macOS arm64 runs here. Mitigation: Linux x64 through a ccc cloud session
  (`/offload`; asked first). Windows when CI exists (spec text: "when CI runs there").
- **Spec 001 dump goldens.** The new mark can change dump text. Regenerated only through `tools/node/gen-goldens.byn`
  and reviewed in their own `test:` commit.
- **Bayān 0.4.4 gaps.** Composite `Map` keys and union payload syntax are unverified. The cache falls back to a
  packed `i64` key (font 16 bits, size 16 bits, glyph 32 bits; phase is 0 in v1, so a phase ≠ 0 lookup is refused
  before the key is built). Any other gap goes to `docs/lessons/for-ai.md` and the board.
- **New identifiers vs the package grammar.** `package.byn` lists extra verbs, nouns and adjectives (`glyph` is
  there). Names like `raster`, `golden` and `damage` may need adding; added in the commit that first uses them.
- No auth, input handling, network or secrets: headless pixel code and a dev-only tool that writes under `tests/`.

## Coverage check

| R# | Covered by |
|---|---|
| R1 | recorder.byn (chunk per node, `paintOrder`), `Frame.recorded`; 10k-node test |
| R2 | list.byn `RectPrim`, raster.byn single-source ring/fill; clip as resolved per-chunk clip (Approach) |
| R3 | list.byn `GlyphRun`/`PlacedGlyph` (26.6, no text fields); raster places per glyph |
| R4 | paint.byn `PaintInput`, `Renderer.setPaint` |
| R5 | node.byn `Walk.paintIds`; recorder re-records only those |
| R5a | node.byn subtree-paint mark via `relocate` and `Change.geometry`; recorder damages old and new bounds |
| R5b | node.byn `Walk.removed`; recorder keeps previous bounds, damages and drops them |
| R6 | recorder bounds (prims plus glyph masks, clipped); resize damages the window |
| R7 | damage.byn `normalize`; 9-rect test |
| R8 | recorder early return; empty-frame test (0 chunks, empty damage, 0 pixels) |
| R9 | `Frame` contract; raster.byn clears and draws within damage |
| R10 | raster.byn clips to damage; sentinel test |
| R11 | edits.byn plus incremental-vs-full test |
| R12 | glyph-source.byn `mask` with phase; cache keyed on (font, glyph, size, phase) |
| R13 | buffer.byn BGRA8 premultiplied, caller-owned |
| R14 | blend.byn, integer only; translucent ring golden; Linux run via offload (Risks) |
| R15 | raster imports only `kit.ui.render`; check-goldens.sh import check |
| R16 | `pixelsWritten` hook; 10×10-in-1920×1080 test with 1 base plus 3 marks |
| R16a | raster.byn LRU cache with byte cap; eviction test |
| R17 | glyph-source.byn `.synthetic` |
| R18 | testkit shaper.byn; mixed Arabic/English golden |
| R19 | testkit golden.byn `compare`; render-goldens.test.byn |
| R20 | testkit `checkFormat`; oversize test; check-goldens.sh folder cap |
| R21 | tools/golden/gen-goldens.byn `render` and `embed`; tests never write |
| R22 | golden.byn message; one-pixel-flip test |
| R23 | one golden helper runs draw-twice for every golden |
| R24 | edits.byn seeded sequences; incremental equals full |
| R25 | modules `kit.ui.render`, `kit.ui.raster` (testkit is test support, outside the back-end rule) |

No requirement is uncovered. The two readings in Approach (resolved clips, paint order) are the only places where
the plan's form differs from the spec's wording.
