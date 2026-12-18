# 017 plan — Data grid
Spec `017-spec.md`, tasks `017-tasks.md`. Research `docs/architecture/015-data-grid-research.md`.

## Shape
The grid is a control like `list` and `canvas` (spec 011): one node with role `.table`, a behaviour kind `grid`, its
parts as child nodes (two `scrollBar`s, the header, an optional editor `textInput`), and a state struct `UiGrid` kept
by the kit. Cells are not nodes. The prototype's design (research technique 3): each frame draws the visible rows ×
columns straight into the display list as rects and glyph runs.

## Where the code goes (`src/kit/ui/control/`)
`ui.byn` is 3,300 lines; the grid does not grow it beyond the hooks every control has (build call, `handle` routing,
record, AX). Everything else is in new files:

| File | Holds | Pure? |
|---|---|---|
| `grid.byn` | `ICells`, `CellStyle`, `GridColumn`, `RowKind`, `UiGrid`, `uiFrame` overload, the `Ui` build and setter calls | no |
| `grid-geometry.byn` | Row range (`uiListVisible`, `uiListStart` reused), column prefix sums, binary search, frozen bands, RTL mirror, hit test (point → row, col, divider, header) | yes |
| `grid-select.byn` | `GridSelection` (active, anchor, ranges), click, ⇧, ⌘, drag, keys → new selection, clamp after changes | yes |
| `grid-window.byn` | The window cache: per visible cell its text id and shaped-run slot; shift on scroll, refill only new cells | yes, over a fake shaper |
| `grid-paint.byn` | Window → `RectPrim`s and `GlyphRun`s in node coordinates, per band (header, frozen corner, frozen rows, frozen columns, body), clip per band | yes |
| `grid-edit.byn` | The overlaid field: place, begin, commit, cancel, follow scroll | no |
| `grid-tsv.byn` | `GridTsv.encode` / `parse` (R16, R17) | yes |
| `grid-order.byn` | `GridOrder`: index-array sort, filter, remap; `ITaskWork` types for `serveCompute` | yes (+ task) |
| `grid-access.byn` | The AX table from the window (R31, R32) | yes |
| `look/controls.css` | `table` and its parts (R24) | — |

Pure files are tested headless with fakes (spec 014), as `uiListStart` and `uiListKey` are today.

## Rendering path
1. **Frame entry.** `uiFrame(ref ui, to:, through: ref cells)` (overload for `ICells`, like `IRows`) asks each grid
   its `rowCount` and `columnCount`, then `ui.beginFrame`. Layout sizes the grid node like any box; the grid's own
   geometry is computed after layout from its content box, row height (CSS `block-size` of `::part(row)`), columns and
   scroll offsets. No layout node per row.
2. **Window.** Visible rows `[r0, r1)` from `uiListStart` and `uiListVisible` with 4 rows overscan; visible columns
   `[c0, c1)` by binary search on the prefix sums plus 1 column overscan; the frozen bands added. The window cache
   (below) is shifted by the scroll delta in rows and columns; only cells that entered are filled, each with one
   `cells.text` and `cells.style` call (R5). This is the only app code per frame, timed as a `bind` handler span as
   lists are.
3. **Paint.** `grid-paint` emits, per band, background rects (row, alt row, selection, active-cell ring, group rows),
   grid lines, and one `GlyphRun` per cell positioned from the cached run's advance and the column's alignment
   (start, end; mirrored in RTL). The node records them as one chunk per band, each with its band's clip, so the
   renderer and back ends need nothing new (L005: the back end sees only the display list).
4. **Damage.** The grid compares the new window with the last recorded one:
   - vertical scroll damages the body and frozen-column bands, not the header;
   - horizontal scroll damages the header and body, not the frozen columns;
   - selection damages the union of old and new selected rows within the window (cells mode: rects);
   - `cellsChanged` damages those cells; column resize or move damages from the changed column's x to the end edge.
   `LAWH_DAMAGE_CHECK=1` verifies every damage-only frame (lessons 2026-12-18).
5. **No tiles yet.** Research technique 6: a full-body redraw at 1M fits the budget in the prototype. Blitting the
   scrolled part (copy the kept rows, draw only the new strip) is the first optimization if `drag_work_p99_ms` misses
   R35; it needs a `scroll` primitive in the display-list contract and its own law, so it is not in this plan's
   first pass.

## Caching shaped cell text
Two levels, both bounded:
- **Window cache** (`grid-window.byn`): a ring over visible rows × a ring over visible columns, each slot holding the
  cell's text handle, style look and shaped-run index. Size is the window (about 50 rows × 30 columns at
  1400 × 900), independent of n. A still frame touches nothing (L040). On resize of the viewport it grows to the new
  window; it never shrinks below the largest seen in the session (no churn while resizing).
- **Run cache** (`GridRunCache`): an LRU keyed by (text bytes hash, font, size, style look) → a shaped single-line
  run (glyphs in visual order, advances, total width) and, per column width, its ellipsis cut. 4,096 entries, bounded
  at 8 MB; data columns repeat values (cities, kinds, extensions), so a fling reshapes only new strings. Shaping goes
  through `kit.ui.shape` with `TextOptions.ellipsis` and one line, so bidi, fallback fonts and the `shapeChunk` limit
  come for free (R26, R28, R29). A collision compares bytes before use.

Cell text reaches the kit as a `string` from `ICells.text`. On Bayān 0.5.6 each string leaks; the window cache keeps
the number of calls to cells entering the window (about 1,500 per drag frame) so a 2.5 s drag leaks a bounded,
measured amount. R37's "flat" is checked from Bayān 0.5.7 on.

## Columns and scroll
- Horizontal and vertical offsets are kept by the grid and shown on its two `scrollBar` parts (`setScrollRange`,
  `setScrollOffset`). Content height is `rowCount × rowHeight`; at 10M × 20 pt that is 2 × 10^8 pt, exact in `f64`.
- Header drag: a press within 4 pt of a divider starts a resize, elsewhere on a header cell a move after 4 pt of
  travel, else a click (sort or select per mode). The dragged column draws at the pointer over the others, which
  shift by a running prefix sum: each step is a geometry update and one damage rect, no relayout (R8, R9 ≤ 10 ms).
- Double-click on a divider fits to the widest cached run in the window and the header (R8).

## Selection, keys and events
`grid-select.byn` is a pure state machine over `GridSelection` with `UiList`'s active/anchor model generalized to
cells and ranges; `uiListKey` and `uiListPage` are reused for the row axis. RTL swaps ← and → at the key mapping, not
in the state. Events go out through `Platform.post` as other controls' do; the selection is posted once per change.
Type-select keeps the prefix and its 1 s timer in `UiGrid` and posts `find`.

## Editing
`grid-edit.byn` creates one `textField` part on first use and keeps it, hidden, afterwards (Bayān 0.5.x never frees a
dropped list; nothing is rebuilt). Begin places it over the cell's rect (band-aware, RTL-mirrored), copies the
cell's text, style and alignment, and moves focus into it; the field's existing `TextField` handles keys, IME and bidi
(specs 009, 015). The grid intercepts Return, Tab, Esc and focus loss before the field. While editing, the field
follows its cell on scroll and is clipped to the body band; if the cell scrolls out it stays live, off screen, as
NSTableView's editor does.

## Sort and filter
The app owns the order (spec R18). `GridOrder` is a convenience over the app's columnar keys:
- `sortKeys(f64[] / i64[] / collation keys, descending, base: index array)`: a stable LSD radix sort on the 64-bit
  key's order-preserving bit pattern (numbers) or a merge sort on collation keys (strings), into a fresh `List<i32>`
  (4 MB at 1M). Radix is O(n) and the step that keeps 10M under 2 s.
- `filter(predicate over a key column)`: one pass, written to a preallocated buffer.
- `remap(selection, old, new)`: inverse of `new` (one pass), then each selected old row looked up.
- Each is an `ITaskWork` for `serveCompute` (spec 013 tasks, compute pool), so the UI thread only receives the
  result (L032: a stale result is dropped; L033: the tree changes on the UI thread). Below 100k rows it runs inline.
  Bayān's compute pool cannot capture closures (BYN6017), so predicates are data (column, op, value), not lambdas.

## Accessibility
`grid-access.byn` adds to `Ui.axTree` (spec 011 access) an `AXTable` record for the node and, for the window only,
`AXRow` and `AXCell` records with stable keys `(grid, row, col)` as `Access.key` derivatives, plus the header's
`AXColumn` / column-header elements. Counts and indices use the existing place capability (`AXIndex`, `AXRowCount`
in `kit/platform/ax.byn`), extended with AXColumnCount, AXRowIndexRange and AXColumnIndexRange in the macOS
publisher. Records are rebuilt only when the window, selection or a visible cell changes. L019's scope is amended to
cover these records (or L039 stands for them; the owner decides).

## Theming
`look/controls.css` gets a `5.12 grid` section with the parts of R24, using the existing tokens (`--bg-surface`,
`--select-inactive`, `--accent-subtle`, `--border-subtle`). Today a `::part(name)` subject matches a node with that
part name (`css/selectors.byn:390`), and cells are not nodes. So the grid keeps one **style probe** node per (part,
state set, look name) actually used: a part node that is never laid out or drawn, so the existing pipeline resolves
it (and L012 diagnoses it) unchanged. Their number depends on the sheet and the app's looks, not on n (L034). After
each style pass, the probes' computed styles are copied into a `GridLook` table; `grid-paint` reads only that table.
The selector parser takes one part name today (`SelParser.part` is a string): `::part(cell negative)` needs a part
list (task T13); the fallback is `::part(cell-negative)`.

## Phases
1. **Headless core**: geometry, selection, TSV, order, window cache, paint to a display list, with the bench fixture
   (`cell(r, c)` port). Gate: laws L034, L037, L038, L040, L041 proven; R2 counts equal at 1k and 1M.
2. **Native draw**: the node, scroll, damage, CSS. Gate: R34–R36 scroll and first-paint numbers in a driven window,
   goldens LTR and RTL (L035, L036).
3. **Columns, keys, copy and paste, editing.** Gate: R8–R17, R21–R23; resize, move, edit numbers.
4. **Accessibility.** Gate: AX dump (L039), hands-on VoiceOver.
5. **Parity and Dalil**: AppKit twin, Glide and the prototype in one run; Dalil's details list on the grid.
6. **Groups** (R27), then Linux through the same paint path; GTK 4 and Qt twins; Windows later.

## Risks
| Risk | Effect | Mitigation |
|---|---|---|
| Bayān 0.5.6 string leak: one leaked string per new cell | Memory grows on long flings; R37 unmeasurable | Window cache bounds calls; measure leak per frame; R37 checked on 0.5.7 (Lawh 0.2.0 pin) |
| Bayān's string path slower than Swift's | Drag frame over 8 ms | Run cache (repeated values); measure `drag_work_p99_ms` in phase 2 before adding blit |
| Full-body redraw per scroll frame on the CPU rasterizer | R35 missed at 1400 × 900 | Phase 2 measures; scroll blit (display-list `scroll` primitive + law) as the planned fallback |
| Compute pool: no closures, unique values can't cross (BYN2780, BYN6017) | `GridOrder` API awkward | Keys passed as shareable columnar arrays; predicates as data |
| One thread runs every fiber on 0.5.x (lessons, spec 014) | "Off the UI thread" only holds on the compute pool | `serveCompute` only; inline sort is limited to < 100k rows |
| AX tree publisher built for one record per node | Virtual rows and cells need new keys and an L019 change | Keys derived from `(grid, row, col)`; law change decided with the owner before phase 4 |
| CSS part lists (`::part(cell negative)`) not parsed today (one name per selector) | R24 app looks blocked | Add part lists in T13, or fall back to `::part(cell-negative)` |
| Style probe nodes must not lay out, draw or reach AX | Stray boxes, AX diff noise | A behaviour flag excludes them from layout, record and `axTree`; tested in T13 |
| Native gates need the screen, and the owner uses the machine | Numbers noisy or blocked | `with-screen.sh` lock, `caffeinate`; screen runs only when the owner allows (lessons) |
| Group rows tempting variable heights | O(1) row math lost | Group rows keep the uniform height; Fenwick heights only with a new spec |
| `UiList` and the grid diverge on keys and selection | Two behaviors for one user | Reuse `uiListKey`, `uiListPage`, `uiListReveal`; one key table test for both |
