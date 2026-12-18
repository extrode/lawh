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

## Revision 2 (2026-12-18): instant sort, streaming load, rename
Spec R44–R58, study `docs/architecture/020-flat-and-file-pilot.md`. Flat, the in-house bar, copies its whole
DuckDB table per sort and draws nothing until its import ends; this revision makes sorting a permutation swap and
drawing start with the first batch. It replaces "Sort and filter" above where they differ.

### Keys (`grid-keys.byn`, R45)
- `GridKeyChunk`: up to 65,536 rows of one key column; text chunks hold a byte arena, `i32` offsets and a `u64`
  prefix lane. The app fills its open chunk and calls `freeze()`; `GridOrder` gets the frozen, shared chunk. A
  block table (one entry per 4,096 rows) finds a row's chunk; tick-frozen small chunks are coalesced per full block
  on the pool.
- `GridTextKeys.add(s)`: UTF-8 → UTF-16 into one reused buffer, `ucol_getSortKey` into the arena (the collator opened
  once per grid order: locale from the system, `UCOL_NUMERIC_COLLATION` on, strength secondary), then `0x01` and
  the NFC bytes. A reused buffer and a returned length only: no string per row. ICU is reached through Bayān FFI
  declarations to `libicucore` (spec 002's extern pattern).
- Number keys: `i64` as is, `f64` flipped to an order-preserving `u64`; codes `u16` with a rank table.

### Orders (`grid-order.byn`, R46–R49, R58)
```
ColumnOrder { Slab asc; Bits runs; Slab? desc; Pending pending; bool stale }   // slabs from the pool, never dropped
GridOrder   { ColumnOrder?[] cols; Chunks? group; i32 tieCol; List<i32> tieRank;
              shown, next, scratch: List<i32>; List<u64> work; SlabPool pool; u64 generation }
```
- **Build** (fixed after review point 2: the first draft partitioned by group, then radix-sorted by key, which
  undid the grouping; fixed again after the third review, points 1 and 2: the group no longer shares the `u64`,
  and equal-prefix runs no longer grow the scratch). The group is the outermost partition and the (key, rank)
  value is unique, so no pass can undo another:
  1. Read the key's minimum and maximum (kept per chunk at freeze time, so no pass; for text also the chunk's
     common key prefix length) and count rows per group (one pass over the `u8` group codes, 1 B a row). Choose
     **narrow** if `keyBits + rankBits ≤ 64` (rankBits = ⌈log2 n⌉: 20 at 1M, 24 at 10M), else **wide** (text,
     and numbers whose range needs more than 64 − rankBits bits). The group needs no bits: a `u8` group beside a
     full 64-bit key or an 8-byte prefix would be 72 bits.
  2. **Pack, sequential over rows** (chunk by chunk, no gather), each row to its group's next slot `p` (≤ 256 write
     streams; 2 under "folders first"): narrow `work[p] = (key − min) << b | tieRank[r]`; wide `work[p]` = the key
     (or, for text, the 8 arena bytes after the column's common prefix length `L`, read from the arena in row
     order, so a prefix every name shares costs one sequential arena read; `L = 0` reads the prefix lane) and the
     rank lane `rank[p] = tieRank[r]`. The rank lane is the destination slab's `asc` array (4 B a row, already
     there), so the wide path costs no memory and does not touch R19's `scratch`. The tie rank makes every (key,
     rank) unique, so stability is not needed and in-place sorting is allowed.
  3. **Per group segment, MSD in place** on the top active byte (American flag: one histogram pass, one permuting
     pass; on the wide path `work` and the rank lane are swapped together): 256 buckets, about n/256 rows each (4k
     at 1M, 40k at 10M), which fit in L2.
  4. **Each bucket: LSD** on the remaining active bytes, lowest first, the rank bytes included (on the wide path
     the rank lane's bytes are the lowest), skipping any byte with one value; ping-pong in a 1 MB bucket scratch
     (12 B a row: `u64` + `i32`, so ≤ 64k rows); a bucket over 64k rows recurses into MSD on its next byte.
  5. **Text: runs of equal 8-byte values.** A run of ≤ 64k rows is ordered by comparing arena bytes, then rank
     (insertion sort under 16, merge above, inside the bucket scratch: ≤ 768 KB). A run over 64k rows (more than
     64k names sharing a prefix past `L`, such as `IMG_2026_12_18_…`) is never merged whole: `work` is reloaded
     for the run with its next 8 arena bytes (the row is `tieOrder[rank]`; for the tie column itself the rank is
     the row id) and the run is sorted again from step 3, in place, skipping bytes the whole run shares, until
     every run is ≤ 64k rows. A run whose keys all ended (equal names: identical keys, `0x01` and NFC suffix
     included) is ordered by rank alone, by MSD-then-LSD on the rank lane. No scratch grows with a run.
  6. **One gather:** `asc[i] = tieOrder[rank]`, `rank` being `work[i]`'s low `b` bits (narrow) or `asc[i]`
     itself (wide: the gather is in place), and `runs` from neighbouring values and group boundaries (sequential).
  Wherever a composite value is compared later (R48 merges, R49's binary search), it is the tuple (group, key,
  rank), with text keys compared by prefix, then arena bytes.
  Random access happens twice in all: the MSD permute (256 write streams) and the final gather; at 10M that is
  about 20M scattered 4–8-byte accesses, the term that sets the 10M budget. Scratch: `work` (8 B a row, part of the
  fixed 24 B), the wide path's rank lane in the destination slab, the 1 MB bucket scratch. Arithmetic for R44
  (C-speed, then ×2 for Bayān): at 1M a number key ≈ 2 + 5 + 10 + 10 ms ≈ 30 ms → 60 ms; at 10M ≈ 30 + 60 + 120 +
  150 ms ≈ 360 ms → 720 ms; text adds the prefix-run fix-up, up to ×2 (≈ 120 ms at 1M, ≈ 1.44 s at 10M).
  **Worst cases** (third review, point 2; T8b measures both with a fixture):
  - every name shares a 20-byte prefix: the column's common prefix `L` (≈ 24 key bytes) is skipped in the pack,
    one sequential read of the arena (≈ 60 MB at 1M: ≈ 6 ms, ≈ 15 ms in Bayān); fresh text ≈ 135 ms at 1M (R44:
    ≤ 150 ms) and ≈ 1.6 s at 10M (≤ 2 s). **Holds**, with 10% headroom at 1M.
  - all but a few names share ~24 key bytes past `L` (one odd name keeps `L` small): step 5 reloads the run three
    times, one random arena read per row each (≈ 10 ns with overlapping misses, ×2 in Bayān): + ≈ 60 ms at 1M and
    + ≈ 0.6 s at 10M, so ≈ 180 ms and ≈ 2.1 s, **over R44's text row by 20% and 5%**. Stated in R46, not budgeted:
    the owner accepts it or widens the text row (spec Open questions). **Answered:** accepted with visible-first
    sorting (below, decision 009): a full build is a background finish, and the click shows the first screen.
- **Pool** (review point 4): `SlabPool` makes `orderCacheMb / (4.125 B × capacity)` slabs once; columns take and
  return slabs; LRU picks the column to evict; the shown column's slab is pinned. Capacity doubles while streaming;
  each doubling re-makes the pool and abandons the old slabs (bounded: a geometric sum), avoided by `expect:`.
- **Tie rank**: `tieRank[asc_tie[i]] = i` after every build or merge of the tie column (one scattered write pass).
- **Arrange** (R49): the fast path sets `shown` to the slab (plus a direction) and binary-searches each of ≤ 4,096
  selected model rows by their composite value; else one pass into `next` (filter bits, run reversal, group header
  rows, selection bitset in, view selection out), then `shown` and `next` swap. Both produce a `GridReorder` with the
  anchor, active, edit, hover and top rows mapped from model ids (`viewOf` on the fast path, noted in the pass
  otherwise).
- **Merge** (R48): pending rows are packed and sorted like a build of k rows; the merge walks `asc` and the pending
  run comparing composite values (existing rows' values are recomputed from their keys and the current `tieRank`);
  the result goes to a free slab, and the old slab returns to the pool. The tie column merges first, then `tieRank`
  is rewritten, then the shown column.
- **Reorder application** (R58; third review point 4): a pool result carries the selection generation it read and
  the new order's `viewOf` (fast path: binary search in the slab; a pass: the model-to-view inverse it writes into
  R19's `scratch` as it fills `next`, one scattered `i32` write a row, ≈ 2–3 ms at 1M on the pool, no new memory).
  On the UI thread, if the grid's selection generation is unchanged, the result's selection is used; else the
  selection remap alone re-runs inline on the new order with the current selection, through the same inverse
  (≤ 3 ms at 1M). Either way, `ui.gridReorder` then maps the **current** anchor, active row, editor row and top
  row (with its offset) from their model ids through `viewOf`, O(log n) each at most, and hit-tests the pointer
  for hover: the snapshot's values for these are never applied, so a scroll or an editor opened, committed or
  cancelled during the pass is kept. Scroll and edit do not bump the generation: at 10M a re-run is a pool job,
  so a bumped generation would discard every merge while the user scrolls. `next` and `scratch` are written only
  by the one pass in flight (inline up to 1M, on the pool above), never by builds (step 2). The window cache keys
  by `rowId`, so after a reorder it refills only ids new to the window.
- **Key change**: compaction drops the changed rows (a bitset), the k rows are sorted alone and merged; other
  columns are marked stale (slabs kept, rebuilt in place in the background).

### Rename (R51–R53)
- R51 is key routing in `grid-edit.byn` (F2; the second-click timer keyed to the hit row and the double-click
  interval; Tab and ⇧Tab posting `editNext` instead of moving right in `.rows` mode) and `:invalid` on the editor
  probe.
- R52 is three small additions: `rowLook` read with the window's row fill (one call per entering row), the
  `row-<look>` style probes (as R24's cell looks), and a `cellsChanged` fast path that, for a full row range,
  intersects with the window first.
- R53 lives in Dalil, safety rules included (Lawh's library has no file system access). The grid demo gets a
  reference batch rename over the fixture's in-memory `name` column (find and replace, counter, the whole-column
  conflict check on the pool) to measure `rename_preview_ms`, `rename_check_ms` and `rename_apply_ms` without Dalil
  or a disk. Nothing of rules 1–9 is a Lawh helper: name identity (NFC, full case folding) and exclusive renames are
  Bayān std asks, posted on the board by T27a.
- A key change writes the new keys into a copy of each affected chunk, frozen and swapped in (chunks are immutable,
  R45); the old chunk is abandoned on Bayān 0.5.6 (one chunk per changed chunk per change; see Risks).

### Decorations, growing column, density, arrows (R54–R57)
- `grid-paint` reads `marks` with `text` for entering cells and caches them in the window slot; the icon is one
  glyph in the band's run for its font, the bar one rect, dots one rect each with full corner radius (the display
  list has rounded rects). R7's cut leaves the icon's and dots' width.
- `grow`: the prefix sums take the leftover width into the growing column on every width change; a drag on its
  divider clears `grow` and posts `columnResize`.
- Density: on a style pass that changes the row height, the grid keeps `topRow` and sets the offset to
  `topRow × newHeight + (old fraction × newHeight)`; the run cache drops entries of the old font only.
- `arrowsSelect` is one flag in `grid-select`'s key mapping.

### Risks (revision 2)
| Risk | Effect | Mitigation |
|---|---|---|
| Bayān loops slower than the arithmetic says | Cached sort over 16.7 ms | T8b measures first; window-first fallback (spec Open questions) |
| Compute pool single-worker | Column builds serial: 4 × ~60 ms after a load | Built in background after load; shown column first |
| A key change copies its chunk; the old one is never freed on 0.5.6 | ≤ 1 chunk (0.5 MB numbers, ~4.5 MB names: 64k × 63–73 B, R45) per changed chunk per rename batch | Accepted until Bayān 0.5.7; renames are at human rate; measured in T8c |
| ICU not public API on macOS (no SDK headers) | Store review or a future OS break | Own FFI declarations as other apps do; fallback CFString ranks built on the pool after the load (fresh text sort slower, cached unchanged) |
| A frozen list cannot cross to the pool on 0.5.6 (BYN2780) | Chunks can't be shared | T8a checks first; fixed-size shared buffers made once instead |
| Slab pool too small at 10M (1 slab at 64 MB) | Every sort at 10M is fresh except the shown key | Documented in R46; apps raise `orderCacheMb` |
| Provisional order while streaming jumps under the user | Lost place | Anchor rule (R50), hands-on 8 |
| Text keys disagree with the collator, or with Finder | Two orders | L054 against `ucol_strcoll`; Finder differences recorded by T8a's parity tool |
| A pool result lands after the user changed the selection | A click undone | Generation check, remap re-run inline (R58), L056 fuzz |
| A pool result lands after the user scrolled or opened, committed or cancelled the editor | View jumps back; editor lost or reopened | Anchor, active, editor and top row mapped from their current model ids at apply, hover hit-tested (R58), T10c |
| A visible-first sort leaves placeholders under a deep scroll at 10M for 1–2 s (decision 009) | Blank rows while sorting | Final scroll bar and selection at once; hands-on 12; rank-range window job if needed (spec Open questions) |
| Names sharing a long key prefix (`IMG_2026_12_18_…`) | Fresh text sort over R44 | Common prefix skipped in the pack; equal-prefix runs re-sorted in place on later arena bytes; worst case stated in R46 |

### Review of revision 2 (Neon, 2026-12-18): NO-GO; response
Each point was checked against the code and the documents; all seven stand. What changed, and where Neon's
fix was taken in another form:
1. **Streaming and selection drift — agreed.** The first draft sent merges as `rowsChanged` (this plan, the old
   "Throttle while streaming" bullet), which is only right for an arrival-order view. Now: R58 (`gridReorder`,
   identity by model id through the pass, `ICells.rowId` for the window cache, generation check), the test in R58
   and T10c, and L056. One refinement: R41's `rowsChanged` stays, limited to arrival-order views, where it is correct.
2. **Radix order — agreed** (old Build bullet). Instead of three stages (tie order, key passes, group partition
   last), the group, key and tie rank are packed into one unique value, so no pass can undo another, and the pack
   reads rows sequentially, so there is no gather at the start either; MSD then in-cache LSD as Neon suggested. The
   10M budgets are kept with the arithmetic above (number key ≈ 0.7 s against ≤ 1 s) and text widened to ≤ 2 s
   (the research prototype's 1.8 s).
3. **APFS-safe rename — agreed** (`dalil/src/ops/real-disk.byn:35-40` checks then calls `Fs.rename`, which replaces;
   `dalil/src/rename/plan.byn:39-41` folds ASCII only). R53 rules 1–9; all Dalil's. Nuance: a case-only rename
   needs a temporary name because of the exclusive flag, not because APFS can't rename case in place.
4. **Leaks, memory math, fast path, tie rank — agreed.** R46's slab pool; 8.125 B a row with `desc` (81 MB per
   column at 10M, so the 64 MB default caches only the shown column at 10M, stated); R49's fast path; `tieRank`.
5. **Keys shared while streaming — agreed.** Chunks frozen when full **or at each 100 ms tick**: fixed 64k chunks
   alone would hold back a slow stream's rows for seconds, so small tick chunks are allowed and coalesced per block.
6. **Collation — agreed.** ICU keys chosen (R45), with the reasons, the memory (estimated 1.5–2× the name at
   secondary strength, not Neon's 2–3×, which fits tertiary strength; T8a measures), and the known Finder gaps.
7. **Group header ids — agreed.** `GridOrderView.rowKind`, matching `ICells.rowKind` (`grid.byn:25-26`).
Law numbers moved to L054–L056 (spec 018 uses L044–L053).

### Third review (Gemini Neon, 2026-12-18): NO-GO, four points; response
Each point was checked against this plan and the spec as they stood (plan lines 241–260 and 273–276, spec R46,
R45, R37 and R58 before this change). Chunk freezing (R45) and rename safety (R53) were called correct and are
unchanged.

| # | Point | Verdict | Fix (where) | Where the review is wrong |
|---|---|---|---|---|
| 1 | u8 group + 64-bit key or 8-byte prefix = 72 bits; step 6 only works narrow | **Valid** (High). Step 2's wide value was "the group-tagged key or text prefix", which can't fit; step 6's `rank(work[i])` reads a rank the wide `work` doesn't hold; the MSD and LSD steps never said they move the rank lane | Group is a partition made in the pack (counting pass, ≤ 256 write streams), never packed; narrow is `keyBits + rankBits ≤ 64`; the wide rank lane is the destination slab's `asc`, moved in lockstep and gathered in place. Memory: none (the slab exists; a 1 B-a-row counting read). Build steps 1–6, R46 "Build" | The wide path already had a rank lane (`scratch[r] = tieRank[r]`, old step 2), so "read the rank from scratch" was half there; but R19's `scratch` holds the pass's inverse until a reorder applies (point 4), so the lane moved to the slab. Capping prefixes at 7 bytes would not fix 64-bit numbers |
| 2 | Shared prefixes (> 64k `IMG_2026_12_18_…`) overflow the 1 MB merge scratch | **Valid** (High). Old step 4's recursion splits on the `u64`'s next byte, which an equal prefix has used up, so a run is unbounded and step 5's merge needs 12 B × run | The pack skips the column's common key prefix (length kept per chunk at freeze); a run over 64k rows is re-sorted in place on its next 8 arena bytes until runs are ≤ 64k (≤ 768 KB of scratch); equal names sort by rank alone. Worst cases: all names sharing 20 bytes ≈ 135 ms at 1M, ≈ 1.6 s at 10M (inside R44); all but a few sharing ~24 key bytes past the common prefix ≈ 180 ms, ≈ 2.1 s (over R44's text row; stated in R46, owner's decision in spec Open questions). Step 5, R46, T8b | Nothing; one addition: 100k *identical* names (`index.js` across folders) hit the same overflow with no key byte left at all; they now sort by rank alone |
| 3 | ICU key memory omits the `0x01` + NFC suffix | **Valid** (Low) | 51–61 B for a 20-byte name (2.5–3×), 63–73 B a row with offset and prefix: ≈ 63–73 MB at 1M, ≈ 0.63–0.73 GB at 10M. R45, R37, Risks (a copied name chunk ≈ 4.5 MB, was ~3 MB) | Its 2.1× / 45 MB low end is under the spec's own ICU estimate (1.5× of 20 B + 21 B = 51 B); the range is 2.5–3× until T8a measures |
| 4 | R58's generation guards only the selection; scroll and editor changes in flight are clobbered by the snapshot's topRow and editRow | **Valid** (Medium). Old R58 applied the result's `GridReorder` whole, its anchor, edit, hover and top rows from the snapshot | Remap at apply: anchor, active, editor and top row are mapped from their *current* model ids through the result's `viewOf` (slab binary search, or the inverse the pool pass leaves in `scratch`), hover is hit-tested from the pointer; the generation stays selection-only. R58 (rule and test), "Reorder application", Risks, T10c | Its first option, bumping the generation on scroll, would at 10M (where the re-run is a pool job) discard every merge while the user scrolls, so the view would not update during a scrolled streaming load; hover is better re-hit-tested than remapped by id, since the pointer has not moved |

No requirement, task or law was renumbered; no law was added (L057 stays free). Tasks: T1c added (done), T8b's
and T10c's tests extended.

## Visible-first sort (decision 009, 2026-12-18): NO-GO answered, pending re-review
The owner's answer to the third review's worst case: sort what is visible first and let the rest come later.
`docs/decisions/2026-12-18-009-visible-first-sort.md` has the reasons, the choices and the comparison with Finder and
Flat; spec R44 (budget and behavior), R46 (cancellation, streaming), R48 and R58 (provisional reorders). Neon
returned NO-GO on five points; each is answered in the decision's "Review" table and fixed below. **The fixes
are pending re-review.** It changes the click path and the build's end; keys and pool are unchanged.

### Click path (`grid-order.byn`, `grid.byn`)
```
click on a header
├─ cached key (slab present)          → R49 fast path or pass, as before (≤ 16.7 ms)
├─ n ≤ gridSyncSortRows (50,000), or
│  T8b's rate puts the build < 6 ms   → full build inline, one reorder (no provisional view)
└─ else visible-first
   1. sortGeneration += 1 (the shared Arc<Atomic<i64>>): any running build stops within ~1 ms
   2. firstScreen: inline if n × the key type's measured worst rate ≤ 6 ms (numbers ≈ 1.2M, text ≈ 250k
      by the estimates), else the first pool job
   3. provisional gridReorder: known rows [v0, v0 + k), others RowKind.pending
   4. full build on the pool (R46) over the n₀ rows frozen at the click, progress through TaskProgress;
      ticks don't cancel it or reorder its column; the tie slab it packed against stays pinned;
      no tie merge runs during a first-screen pass or the pack, and neither starts during one
   5. catch-up: one R48 merge of the chunks frozen since n₀ and the queued key changes
   6. final gridReorder (R58 mapping; view rows for rows reached on placeholders); announcement if the
      busy mark showed or AX focus touched a pending row
```
- **`firstScreen(by:, descending:, keep:, from: snapshot, rows: k)`** → `GridFirstScreen { ids, start, before,
  count }` in buffers made once: `ids` the k model ids in view order from view row `start`; `before` the anchor
  row's exact view row (rows before it, plus group headers); `count` the view's row count (kept rows plus
  headers). The anchor row is the editor's row when the editor is open, else the active row, else none. One pass
  over **every** row: per row one compare against the heap's worst by (group ascending, key in the direction,
  tie rank ascending), R47's order; text compares the prefix lane and reads arena bytes only on a tie with the
  worst; kept rows and group codes counted. Chunks are visited best bound first (min ascending, max descending;
  ≤ 2,500 entries), which only fills the heap early; a chunk is skipped only with no filter, no grouping and no
  anchor (then `count` = n). With an anchor: two heaps (a rows before it, b after) and a counter of rows before
  it; without one: one heap of the k first rows. k = visible rows + 2 × 4 overscan, ≤ 128.
- **`sortState(col:)`** → `.idle`, `.firstScreen`, `.building(rowsPlaced)`, `.done`: the grid's busy mark (after
  300 ms) and the AX announcement read it.
- **Provisional view.** `GridOrderView` gains a known range: `rowKind(v)` is `.pending` outside it, `modelAt(v)`
  null there; `viewOf(id)` answers for known rows and returns null for the rest. R58's mapping at either landing:
  a top row (with its offset), active row or anchor with a model id maps through `viewOf`; one on a pending row
  has no id and is kept by view row (the final order fills it). A row selected before the sort but not in the
  first screen is held as a **hidden id** (not at its old view row) and shown at the final landing.
- **Grid side.** `grid-window` never asks `ICells` for a pending row; `grid-paint` draws its row fill and grid
  lines, and one "Sorting…" run centred on the visible pending area of the body band (the text node's runs
  change only when that area does). `grid-select` holds moves and selections onto pending rows as view rows
  (they are final positions) and resolves them to model ids at the final landing. Hidden ids count as selected
  for R12: a plain click, ⌘A, Esc or a plain arrow replaces the selection and drops them; ⌘-click toggles one row
  and keeps them; ⇧-click and ⇧-arrows extend from the anchor and keep rows outside the range. Type-select keeps its prefix
  and posts `find` at the landing; copy and drag of rows queue until it. The scroll range is `count × rowHeight`
  from the first reorder, and the offset puts `before` where the active row was (or a third from the top), or 0.
- **AX.** Pending rows stay in the table (the row count is unchanged); a pending row's primary cell (first in
  display order) has the value "Sorting" (catalog), its other cells none. The publisher gains an announcement
  note (`AXAnnouncementRequested`, the localized "Sorted by <column>"), posted at the final landing only if the
  busy mark showed (over 300 ms) or the AX focus or VoiceOver cursor was on a pending row.
- **Streaming (R46, R48).** The build's input is the chunk-handle snapshot at the click; it is cancelled only by
  the sort generation. Meanwhile ticks still merge the tie column (a new slab and `tieRank`), so the build pins
  the old tie slab and releases it after its gather; the shown column's pending run grows and key changes are
  queued; the build's job then chains one R48 merge (O(n + k)) before the final reorder. **`tieRank` readers and
  writers never overlap** (second re-review): `GridOrder` starts every job, so it starts no tie merge (tick or
  rename) while a first-screen pass or a pack runs (`sortState` `.firstScreen` or `.building` before its pack
  ends), and starts neither while a tie merge is in flight; n₀ is the tie column's row count when the pack starts.
  No memory (a double-buffered `tieRank` was rejected: 4 B a row, 40 MB at 10M); while streaming, at most one tie
  merge's wait or one tick's delay (≈ 10 ms at 1M, ≈ 0.1 s at 10M).
- **Reversal mid-build.** The first screen is recomputed for the new direction; every view-row hold (top, active
  or anchor row on a placeholder, selections and moves on pending rows) is dropped, model-id and hidden-id
  selections stay, and the viewport comes from the anchor row, else the top. The provisional view
  stays at n₀ rows until then (≤ R44's full-order time).
- **Cost.** One extra pass (≈ 4–5 ms at 1M, ≈ 25 ms at 10M in Bayān; ≈ 25 ms and ≈ 0.15 s for text whose prefix
  lane ties), two reorders instead of one, ≈ 25 KB of reused buffers; nothing per row.

### What T8 (in progress, lead-api-if08) needs
Nothing to ship T8: `sort`, `filter` and `remap` keep their API and their buffers. T8d then adds, beside them:
`firstScreen` over the same key access T8 sorts by (numbers through the index, text through collation keys), the
two heaps as buffers made in the constructor, and the sort generation and `sortState`. Over T8's flat key arrays
the pass is one plain scan; the chunk visit order and skipping come with T8a's chunks.
`RowKind.pending` is added to `grid.byn` by T10d, not T8.
