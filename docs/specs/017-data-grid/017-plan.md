# 017 plan — Data grid
Spec `017-spec.md`, tasks `017-tasks.md`. Research `docs/architecture/015-data-grid-research.md`. Revised after
review (2026-12-18): bands as nodes, damage rects, batched glyph runs, the AX publisher, reused order buffers.

## Shape
The grid is a control like `list` and `canvas` (spec 011): a `.table` node with a behaviour kind `grid`, a state
struct `UiGrid` kept by the kit, and a fixed set of part nodes. Cells are not nodes. Each frame the visible rows ×
columns are drawn as rects and glyph runs into those few parts (research technique 3).

### Parts (fixed, O(1))
```
table (role .table)
├─ band × 5: header, frozen corner, frozen rows, frozen columns, body    clips = true; paints row fills,
│  └─ text                                                               selection, hover, grid lines (rects)
│                                                                         one per band: the cells' glyph runs
├─ scrollBar (block), scrollBar (inline)
├─ textInput (the editor, made on first edit, then kept hidden)
└─ style probes (R24; never laid out, recorded or published)
```
Why bands are nodes: the recorder keeps one `Chunk` per node slot, with one clip (`recorder.byn:4-12`), and a
clipping node's clip applies to its descendants (`childClips`, `recorder.byn:233-256`), not to its own chunk. So each
band clips, and its glyphs live in a child, which the band's clip cuts. Why text is a separate child: a hover or
selection change edits only the band's rects; the text child's runs are unchanged, so `setRuns` returns early on
`sameRuns` (`recorder.byn:136`) and the 15k glyphs are not re-recorded or re-copied.

## Where the code goes (`src/kit/ui/control/`)
`ui.byn` is 3,300 lines; the grid adds only the hooks every control has (build call, `handle` routing, record, AX).

| File | Holds | Pure? |
|---|---|---|
| `grid.byn` | `ICells`, `CellStyle`, `GridColumn`, `RowKind`, `UiGrid`, `uiFrame` overload, the `Ui` build and setter calls | no |
| `grid-geometry.byn` | Row range (`uiListVisible`, `uiListStart` reused), column prefix sums, binary search, the five band rects, RTL mirror, hit test (point → band, row, col, divider, header) | yes |
| `grid-select.byn` | `GridSelection` (active, anchor, normalized ranges or a row bitset), click, ⇧, ⌘, drag, right click, keys, clamp | yes |
| `grid-window.byn` | The window cache: per visible cell its text, look and run slot; shift on scroll and append, refill only new cells | yes, over a fake shaper |
| `grid-paint.byn` | Window → per band: `RectPrim`s for the band node, batched `GlyphRun`s for its text node, and damage rects | yes |
| `grid-edit.byn` | The overlaid `UiField`: place, begin, commit, cancel, follow, cancel on row removal | no |
| `grid-tsv.byn` | `GridTsv.encode` / `parse` (R16, R17) | yes |
| `grid-order.byn` | `GridOrder`: buffers, sort, filter, remap; `ITaskWork` types for `serveCompute` | yes (+ task) |
| `grid-access.byn` | The AX table records from the window (R31–R33) | yes |
| `look/controls.css` | `table` and its parts (R24) | — |

Outside the control directory: `render/paint.byn` and `render/recorder.byn` (damage rects, contained fast path),
`present/present.byn` (one call per batched run, unchanged otherwise), `platform/ax.byn`, `access/access.byn` and
`platform/macos/ax.byn` (the publisher, R43).

## Rendering path
1. **Frame entry.** `uiFrame(ref ui, to:, through: ref cells)` (an overload for `ICells`, as for `IRows`) asks each
   grid its counts, then `ui.beginFrame`. Layout sizes the `table` node; after layout the grid computes its band
   rects from its content box, the row height (CSS `block-size` of `::part(row)`), the frozen counts and the column
   model, and sets the band nodes' rects (a geometry change only when the box, frozen counts or widths change).
2. **Window.** Visible rows `[r0, r1)` from `uiListStart` / `uiListVisible` with 4 rows overscan; visible columns by
   binary search on the prefix sums plus 1 column. The window cache shifts by the scroll delta; only entered cells
   are filled, with one `text` and one `style` call each (R5), timed as a `bind` handler span as lists are.
3. **Paint.** For each band whose content changed, `grid-paint` gives:
   - the band node: row fills, alt rows, group rows, selection, hover, active ring, grid lines, as `rects`;
   - the text node: the cells' glyphs **batched into one `GlyphRun` per (font, size, color)** in the band. A body
     band of 50 rows × 30 columns is about 1,500 cells and 15k glyphs, but 1–6 runs, not 1,500. Placement comes from
     the cached shaped run, the column's x and alignment (start or end; mirrored in RTL). R7's ellipsis keeps each
     cell's glyphs inside its cell, so no per-cell clip is needed.
4. **Record, contained fast path.** `Renderer.record` computes a chunk's extent by asking `source.mask` for every
   glyph (`recorder.byn:301-307`): 15k lookups per band per scroll frame. A new `PaintInput.contained` flag says "every
   primitive lies inside `rect`"; for such a node the extent is `rect ∩ clip` and the mask loop is skipped. The grid
   sets it on its text nodes, whose glyphs R7 keeps inside the band. The chunk's clip is also cut to `rect`, so a
   broken promise cannot paint outside. `copiedRuns` remains one copy per run, now a few runs per band.
5. **Present.** `drawChunk` makes two lists and one `drawGlyphs` FFI call per run (`present.byn:160-181`); batching
   turns about 1,500 calls a band into a handful, with the same glyph-level culling against the clip.
6. **Damage.** See below. `LAWH_DAMAGE_CHECK=1` verifies every damage-only frame (lessons 2026-12-18).
7. **No tiles yet.** Research technique 6: measure first. Blitting the scrolled part is the fallback if
   `drag_work_p99_ms` misses R35; it needs a `scroll` primitive in the display-list contract and its own law.

### Damage: per-node damage rects (chosen over band-level)
Today a re-recorded chunk damages its whole old and new extent (`recorder.byn:244-250`). With band-level damage, a
hover move or an arrow key redraws the whole body band: about 1,500 cells, every frame the pointer moves, which costs
power and leaves no headroom for a busy app. The presenter can already redraw just the damage: in the damage-only
path it clips each damage rect and draws each chunk cut to it (`present.byn:71-82`). The missing piece is in the
recorder, so the plan adds it:
- `PaintInput.damage: List<Rect>?` (null by default). When a node's paint changes but its geometry (rect, clip,
  opacity) does not, and `damage` is set, the recorder appends those rects, cut by the node's clip, to `pending`
  instead of the old and new extents. A geometry change, a first record or a removal still damages the extents.
- The grid sets `damage` on its band nodes: the old and new hovered row, the rows whose selection look changed, the
  changed cells, the appended rows that entered the window. Scroll changes the text node's runs and still damages
  whole bands, as it must.
- `Damage.normalized` already caps a frame at 8 rects (`damage.byn:3-7`), so a large set collapses to its bounding
  rect: correct, only less fine.
- Proof: L043 (declared damage covers the change), checked headless by drawing whole and damage-only and comparing,
  and natively with `LAWH_DAMAGE_CHECK=1`. The field is general: a text field could use it later.

## Caching shaped cell text
- **Window cache** (`grid-window.byn`): a ring over visible rows × a ring over visible columns; each slot holds the
  cell's text, look and run-cache index. Its size is the window (about 50 × 30 at 1400 × 900), not n. A still frame
  touches nothing (L040). It grows with the viewport and never shrinks in a session.
- **Run cache** (`GridRunCache`): an LRU keyed by (text bytes hash, font, size, look) → a shaped one-line run (glyphs
  in visual order, advances, width) and, per column width, its ellipsis cut. 4,096 entries, at most 8 MB. Shaping goes
  through `kit.ui.shape` with `TextOptions.ellipsis`, so bidi, fallback fonts and `shapeChunk` come for free (R26,
  R28, R29). A hash collision compares bytes.
- On Bayān 0.5.6 each `text` string leaks; the window cache limits calls to entering cells (about 1,500 per drag
  frame). R37's "flat" is checked from Bayān 0.5.7 on.

## Columns and scroll
- Offsets are the grid's own, shown on its two `scrollBar` parts (`setScrollRange`, `setScrollOffset`). Content height
  is `rowCount × rowHeight`: 2 × 10^8 pt at 10M × 20 pt, exact in `f64`.
- Header drag: a press within 4 pt of a divider resizes, elsewhere on a header cell a move after 4 pt of travel, else
  a click (sort or select). In RTL the divider is a column's left edge and drag directions are mirrored in
  `grid-geometry`, so `grid-select` and the resize and move code see logical directions only. The dragged column
  draws at the pointer; the others shift by a running prefix sum: geometry and damage only, no relayout (R8, R9).
- **Appends** (R41): `rowsChanged(from: rowCount, by: k)` grows the scroll range; when the window's last row was below
  the old count, the entered rows are filled and damaged; nothing else changes. The app pins to the bottom.

## Selection, keys, hover and events
- `grid-select.byn` generalizes `UiList`'s active/anchor model to cells and ranges, reusing `uiListKey`,
  `uiListPage` and `uiListReveal` for the row axis. RTL swaps ← and → at the key mapping.
- **Normalized ranges** after every change (sort by row, then column; merge overlapping and adjacent). In `.rows`
  mode, past `gridRangeMax` (65,536) ranges the selection becomes a row bitset (n / 8 bytes) and returns to ranges
  under a quarter of that.
- **Right click** selects the hit row or cell first unless it is selected (R39), then posts `contextMenu`.
- **Hover** (R40): `mouseMove` is hit-tested against `grid-geometry`; a change sets the hovered row or cell, the
  header's hovered column and the cursor, and damages old and new (damage rects). Leaving the grid clears it.
- Events go out through `Platform.post`; `select` once per change. Type-select keeps its prefix and 1 s timer in
  `UiGrid` and posts `find`.

## Editing
`grid-edit.byn` reuses `UiField` as it is (spec 011 R6; `ui.textField`, `ui.byn:452`); it does not wait for a shared
text view. One field is made on first use and kept, hidden, afterwards (Bayān 0.5.x never frees a dropped list).
- Begin places it over the cell's rect (band-aware, RTL-mirrored), copies the cell's text, style and alignment, and
  focuses it; its `TextField` handles keys, IME and bidi (specs 009, 015). The grid takes Return, Tab, Esc and focus
  loss first.
- Every frame it follows its cell, by row and column, on scroll, clipped to the body band; scrolled out it stays live.
- `rowsChanged` before its row shifts it (`uiListShift`); over its row, or a `gridReset` that drops the row, cancels
  the edit (`editCancel`) and returns focus to the grid (R23).

## Sort and filter
The app owns the order (R18). `GridOrder` is a helper over the app's columnar keys:
- **Buffers.** Three `i32` buffers (shown, next, scratch) sized to the source, grown never shrunk, and swapped after
  each result, so sort, filter and remap allocate nothing per call. This matters on Bayān 0.5.x, which never frees a
  dropped list. Cost: 12 bytes a row (`order_mem_mb`, R37).
- **Sort** `sort(by:, descending:, base:)`: stable over `base` (the current order), so a multi-key sort chains one
  call per key, least significant first. Numeric keys use an LSD radix sort (8 passes of 8 bits) on the key's
  order-preserving bit pattern, reading keys through the index (no key copy), ping-ponging `next` and `scratch`.
  String keys use a stable merge sort on collation keys, with `scratch` as the merge buffer.
- **Filter**: one pass over `base` into `next`; predicates are data (column, op, value), because the compute pool
  can't take closures (BYN6017).
- **Remap** (R20): the inverse of the new order is built in `scratch`; each selected old row is looked up and set in
  a row bitset of the new view, which is then normalized into ranges, or kept as a bitset past `gridRangeMax`. So ⌘A
  then a 50% filter gives one range, not one per kept row.
- Each runs as an `ITaskWork` on `serveCompute` above 100k rows; a stale result is dropped (L032), and the tree
  changes on the UI thread (L033).

## Accessibility
Two parts, in this order.
- **Publisher (T23a, R43).** `PlatformAxNode` (`platform/ax.byn`) and `Access.axTree`'s record
  (`access/access.byn:27-35`) carry only role, name, value, frame, place (AXIndex, AXRowCount, AXDisclosureLevel),
  expand, choice and labelled-by. Add a table capability: AXColumnCount, AXColumns, AXColumnHeaderUIElements,
  AXVisibleRows, AXSelectedRows, AXSelectedCells and AXHeader as lists of element keys, and AXRowIndexRange and
  AXColumnIndexRange on cells. Add the notes AXSelectedRowsChanged, AXSelectedCellsChanged and AXRowCountChanged to
  `AxNote`. Add a **way back**: the native elements are plain `NSAccessibilityElement`s set by setters
  (`platform/macos/ax.byn:25-44`), so nothing VoiceOver does reaches the app today. A small element subclass made
  with `objc_allocateClassPair` and `class_addMethod` overrides `accessibilityPerformScrollToVisible` and the
  AXFocused and AXSelected setters. Its `@exportC` functions record the request on the object and post an idle mark,
  and the host turns that into a platform event: the pattern the close delegate already uses
  (`platform/macos/close.byn:66-87`; also `waker.byn:123-124`). This is checked with a recording `IAxSink` and an
  axprobe set call.
- **Grid (T23b, R31–R33, L039).** `grid-access.byn` emits the table record and, for the window plus 4 overscan rows
  each side, `AXRow` and `AXCell` records keyed `(grid, row, col)`, rebuilt only when the window, the selection or a
  visible cell changes. VoiceOver past the window is focus-driven, as in NSTableView: the active cell is the AX focus;
  a VO move onto an overscan row, AXScrollToVisible or an AXFocused or AXSelected set makes that cell active and
  scrolls to it. The window then moves and the next rows exist before AXFocusedUIElementChanged is posted. The owner
  decides whether L019's scope is amended for these records or L039 alone covers them.

## Theming
`look/controls.css` gets section 5.12 for the parts of R24, using the existing tokens. A `::part(name)` subject
matches a node with that one part name (`css/selectors.byn:311, 390`), and cells are not nodes. So the grid keeps one
**style probe** node per (part, state set, look) in use. Probes are never laid out, recorded or published, and the
pipeline resolves them (and L012 diagnoses them) unchanged. After each style pass their computed styles are copied
into a `GridLook` table, and `grid-paint` reads only that table. App looks use hyphenated part names in v1
(`::part(cell-negative)`); part-name lists are not added.

## Phases
1. **Headless core**: the fixture; geometry, selection, TSV, order, window cache; the renderer's damage rects and
   contained fast path with their micro-benchmarks; paint to a display list. Gate: L034, L037, L038, L040, L041,
   L043 proven; R2 counts equal at 1k and 1M; `grid_record_us` and `grid_present_us` recorded.
2. **Native draw**: the node and bands, scroll, CSS, hover. Gate: R34–R36 scroll and first-paint numbers in a
   driven window, goldens LTR and RTL (L035, L036).
3. **Columns, keys, copy and paste, context menu, editing, appends.** Gate: R8–R17, R21–R23, R39, R41.
4. **Accessibility**: publisher, then grid. Gate: AX dump (L039), the VoiceOver hands-on.
5. **Parity and Dalil**: AppKit twin, Glide and the prototype in one run; Dalil's details list on the grid.
6. **Groups** (R27), then Linux, then Windows.

## Risks
| Risk | Effect | Mitigation |
|---|---|---|
| Bayān 0.5.6 string leak: one leaked string per new cell | Memory grows on long flings; R37 unmeasurable | Window cache bounds calls; measure leak per frame; R37 checked on 0.5.7 |
| Bayān's string path slower than Swift's | Drag frame over 8 ms | Run cache; batched runs; contained fast path; measure in phase 1 (micro) and phase 2 (driven) before any blit |
| Damage rects wrong (too small) | Stale pixels | L043, `LAWH_DAMAGE_CHECK=1` in ui-check and the grid tests; geometry changes still damage extents |
| Contained flag set on content that overflows | Clipped glyphs | Chunk clip cut to `rect`, so it never paints outside; R7 ellipsis keeps glyphs inside; golden tests |
| Batching changes draw order of overlapping glyphs | None expected: cells don't overlap | Golden compare against an unbatched paint in T11 |
| Compute pool: no closures, unique values can't cross (BYN2780, BYN6017) | `GridOrder` API awkward | Keys as shareable columnar arrays; predicates as data |
| One thread runs every fiber on 0.5.x | "Off the UI thread" only on the compute pool | `serveCompute` only; inline below 100k rows |
| AX actions need an element subclass with exported IMPs | VoiceOver can't move past the window | Same pattern as `close.byn`'s delegate; T23a proves it before T23b; fallback: keyboard-focus moves only |
| Style probes leak into layout, draw or AX | Stray boxes, AX diff noise | A behaviour flag excludes them; tested in T13 |
| 10M rows: `order_mem_mb` 120 MB | Over a naive 64 MB budget | Stated separately in R37; buffers reused, never re-made |
| Group rows tempting variable heights | O(1) row math lost | Uniform height; variable heights are v2 |
| `UiList` and the grid diverge on keys and selection | Two behaviors for one user | Reuse `uiListKey`, `uiListPage`, `uiListReveal`; one key table test for both |

## Second review (Neon, 2026-12-18): go, with three notes

1. **Band rects bleed.** A band node's own chunk is recorded with its parent's clip (`recorder.byn:248-252`), so
   partly visible edge rows and columns drawn as the band's `rects` spill into the next band. Set
   `PaintInput.contained = true` on band nodes as well as their text children (T12a).
2. **Stale declared damage.** `inputs[s]` persists across frames, and `walk.paintIds` doesn't say whether a node
   changed by geometry or paint. In T10a, track per slot whether a node had its first record or a
   geometry, clip or opacity change (then fall back to extents), and clear `inputs[s].damage` once `render` consumes it.
3. **Glyph culling.** `drawChunk` culls glyphs against `c.clip`, not the damage rect (`present.byn:79-80, 171-176`),
   so a hover change still submits all of the body's glyphs. Cull against the damage clip when one is set (T10b).

The accessibility subclass is feasible: `close.byn:82-92` already proves `objc_allocateClassPair`,
`class_addMethod` and associated objects. For T23a, give each element one shared request queue on the view, so the
host drains requests instead of polling every element.
