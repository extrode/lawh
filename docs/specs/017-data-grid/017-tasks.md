# 017 tasks — Data grid
Spec `017-spec.md`, plan `017-plan.md`. One worker per task; each ends with its tests green, the tasklist ticked and
the window rolled (AGENTS.md "Finishing a task"). "Proves" names the spec requirements and laws a task's tests cover.
Tasks marked **screen** need an awake screen through `scripts/with-screen.sh` and the owner's go-ahead. Tasks added
in review keep their neighbors' numbers with a letter (T10a, T12a, …).

## Phase 0 — Documents
- [x] T1 Spec, plan, tasks; revised after review.
- [x] T2 Laws L034–L043 as `docs/laws/<NNN>-<slug>.md`, `status: proposed`, statements from the spec's table, scope
  `src/kit/ui/control/grid*.byn` (L043: `src/kit/ui/render/`). The owner enacts them; `/prove` writes the proofs in
  the tasks below.

## Phase 1 — Headless core
- [x] T3 Bench fixture: port `grids/common/Data.swift`'s `cell(r, c)` (1M and 10M × 30, ints, floats, dates, bools,
  Latin, Arabic, `notes_ar`) to `tests/fixtures/grid-data.byn`, plus columnar key arrays for `amount` and `city_ar`.
  Check: 20 sampled cells equal the Swift output byte for byte.
  Built as `src/kit/ui/testkit/grid-data.byn` (`GridData`): only `tests/*.test.byn` join the test build, and bench
  apps need it too; checked by `tests/control-grid-data.test.byn` (23 cells).
- [x] T4 `grid.byn` types only: `ICells`, `CellStyle`, `GridColumn`, `ColumnKind`, `SortMark`, `RowKind`,
  `GridSelection`, `UiGrid`; a counting fake `ICells` in `tests/`. No behavior.
- [x] T5 `grid-geometry.byn`: row range (reusing `uiListVisible`, `uiListStart`), column prefix sums, binary search,
  the five band rects, RTL mirror, hit test (band, cell, header, divider, gutter), RTL-mirrored drag directions for
  resize and reorder. Proves R2, R3, R4, R30 (geometry and drags), L036 (rects).
- [x] T6 `grid-select.byn`: click, ⇧, ⌘ (both modes), drag, ⌘A, right click (R39's select-first rule), keys of R13
  (reusing `uiListKey`, `uiListPage`, `uiListReveal`), RTL arrow swap, clamp after `rowsChanged` / `gridReset` /
  column changes, type-select prefix; normalization after every change; the row bitset past `gridRangeMax` and back.
  Tests: ⌘-clicking every row of a block back in gives one range; 70k toggled rows switch to the bitset and back.
  Proves R11–R15, R39 (selection side), L038 (fuzz against a reference set).
  Built as the pure `GridSelect` calls over `GridSelection` and a `GridShape` (mode, counts, RTL, page); active and
  anchor columns are display columns like the ranges. Cell ranges take one form by bands (a column span joins the
  same span in the band above). Tests `tests/control-grid-select.test.byn`; L038 fuzzes 400 seeds with `rangeMax` 4 so the
  bitset path runs. No `Ui` wiring yet (the grid control comes with T5/T9).
- [x] T7 `grid-tsv.byn`: encode and parse. Proves R16 (format, bounding box, `copyTooLarge` threshold), R17, L037.
- [x] T8 `grid-order.byn` inline: the three reused `i32` buffers; stable radix sort on numeric keys over `base`,
  merge sort on collation keys, chained two-key sort; filter by data predicate; `remap` through the bitset.
  Tests:
  - **remap fragmentation:** ⌘A on 1M then a 50% filter (every other row) gives one range; the first half
    selected then a sort by an unrelated key gives a bitset of 500k rows, not ranges; each ≤ 50 ms;
  - **buffers:** 100 sorts and filters in a row grow no buffer (allocation count).
  Proves L041, R19 (stable, chained, buffers), R20. Records `sort_ms`, `filter_ms`, `remap_ms` at 1M and 10M
  headless (not yet the gate).
- [ ] T9 `GridOrder` on the compute pool: `ITaskWork` types, `serveCompute`, 100k inline threshold, stale result
  dropped. Proves R19 (≤ 200 ms sort, ≤ 20 ms filter at 1M; UI handler ≤ 12 ms meanwhile), L032 for grid tasks.
- [x] T10 `grid-window.byn` and `GridRunCache` over a fake shaper: window shift on scroll and on append, fill only new
  cells, LRU bound, collision check. Proves R5, R41 (cache side), L040, L034 (text calls and shapes equal at 1k and
  1M).
  Built as `GridWindow.frame(ref geo, by: order, through: cells, as: shaper)` over `FakeTextShaper`: rings of rows
  (sized by the viewport, so appends never regrow it) and columns; a slot is held while its row key and model column
  match (`rowKey` is the seam for T10c's `ICells.rowId`); `entered` lists the filled cells for T11/T12b damage. The
  run cache never evicts a run used this `epoch` (the cells on screen). The per-width ellipsis cut is left to T11.
  Tests `tests/control-grid-window.test.byn`.
- [x] T10a (with T10b, built once as spec 018 T2b, which also reuses the presenter's run lists and stops
  copying unchanged primitives; tick both specs; T10a's part done, T10b and the rest of 018 T2b open) Renderer damage
  rects: `PaintInput.damage: List<Rect>?` (`render/paint.byn`). On a paint-only change with
  `damage` set, `Renderer.render` appends the rects, cut by the node's clip, instead of the old and new extents
  (`recorder.byn:244-250`); geometry changes, first records and removals keep extents. Tests: a headless
  whole-versus-damage-only compare over random rect edits; a too-small rect is caught. Wire `LAWH_DAMAGE_CHECK=1`
  into the grid tests. Proves L043.
- [x] T10b Record and present fast paths, with micro-benchmarks first:
  - `tools/budget` cases `grid_record_us` (`Renderer.render` of a 1,500-cell band after a scroll) and
    `grid_present_us` (`drawChunk` with a counting platform: calls and µs), recorded before any change;
  - `PaintInput.contained`: extent is `rect ∩ clip`, with no `source.mask` per glyph (`recorder.byn:301-307`), and
    the chunk's clip is cut to `rect`;
  - a `grid-paint` helper that batches glyphs into one `GlyphRun` per (font, size, color) per band;
  - numbers after the change, appended to `benchmarks/runs/<date>-perf.jsonl`.
  Tests: contained and uncontained chunks of in-rect content draw the same pixels; an overflowing glyph is clipped.
- [x] T11 `grid-paint.byn`: per band, the band node's rects (fills, alt rows, selection, hover, active ring, grid
  lines) and the text node's batched runs; alignment (start, end, RTL), ellipsis; the damage rects of R6. Golden
  display-list dumps LTR and RTL, and a golden comparison against an unbatched paint. Proves R6 (rect sets), R7,
  R26 (alignment), R30.
  Done: `GridPaint.paint` (band rects + batched text runs, both `contained`), `damage` (prim diff), `entered` (filled
  cells' rects), `titles`/`ellipsis` (shaped once). Group rows, gutter numbers and sort marks left to T12a/T13. Tests
  `tests/control-grid-paint.test.byn`, dumps `testdata/golden/control/grid-paint-{ltr,rtl}.txt`.

## Phase 2 — Native draw
- [x] T12a The node: `ui.grid(...)`; the `table` node, five clipping band nodes, each with its text child (contained);
  the two scroll bars; the `uiFrame` overload for `ICells`; wheel and trackpad scroll; record. Proves R1, R2, R4,
  L034 (node count and per-frame work equal at 1k and 1M).
  Built in `grid.byn` (`uiFrame(ref ui, to:, for: ref cells)`: Bayān 0.5.6 can't tell it from the `IRows` overload
  by constraint, so the label is `for:`), the builder and `setFrozen` in `ui.byn`. The kit sets the parts' layout
  styles until T13's CSS; cells shape through a stand-in `UiGridShaper` until T14. Tests
  `tests/control-grid-node.test.byn`.
- [x] T12b Setters and damage: `setColumns`, `setFrozen`, `cellsChanged`, `rowsChanged` (insert, remove, append),
  `gridReset`, `scrollToCell`; damage rects per change. Tests:
  - every setter under `LAWH_DAMAGE_CHECK=1`;
  - **hover damage:** a pointer move from row 5 to row 6 damages exactly those two rows' rects, and a move within a
    row damages nothing;
  - **append:** 1,000 rows appended with the window at the top damage nothing but the scroll bar; at the bottom,
    only the entered rows.
  Proves R6, R41, L035, L002 and L043 for the grid.
  Done: `Ui.setColumns`, `cellsChanged(grid, at: GridRange)` (model columns, O(window)), `rowsChanged` (grid
  branch), `gridReset`, `scrollToCell` (applied after the place pass); `uiGridHover` (point → hovered row/cell; T14a
  wires `mouseMove`). Same-geometry paints declare damage = prim diff (a prim that only grew damages its end) ∪
  entered cells; geometry or column changes damage bands whole. Grid content is a `hollow` paint input so growing
  rows damage nothing; removed grids are pruned in `uiFrame`. Tests `tests/control-grid-setters.test.byn`.
- [ ] T13 Theming: `look/controls.css` section 5.12; style probe nodes (excluded from layout, record and AX);
  `GridLook` table; hyphenated look parts (`::part(cell-negative)`) and `ui.cellLook`. Proves R24, R25, L012 for
  grid parts, L011 (idle does no style work).
  Part 1 done (2026-12-20, Dalil's clean/dark file list): colours and lines from probe parts `row`, `row-alt`,
  `cell`, `header`, `selection`, `selection-inactive`, `hover` (spec R24 "Built"), dark mode and class changes live;
  `ui.setRowHeight`, `ui.setGridFont`. Open: `header-cell`, `group`, `gutter`, `sort-mark`, `active`, state
  pseudo-classes on parts, `block-size`/font from the sheet, `ui.cellLook`. Look goldens of a grid (`grid-*.png`),
  the focus ring's room past the last row, cell tooltips (`ICells.tooltip`) and the header's `headerMenu` done
  2026-12-20; a cell's own AXHelp waits for T23b's cell records (the grid's AXHelp is the hovered cell's tip).
- [x] T14 Bidi and fonts in cells through `kit.ui.shape`: base direction, Arabic joining, `notes_ar` visual order,
  fallback fonts, `shapeChunk` on long cells. Goldens LTR and RTL with the research dataset. Proves R26, R28, R29.
  Done: `GridRunCache.shapeLine` makes each cell and title one `kit.ui.text` bidi paragraph (base from
  `Bidi.firstStrong`, else the grid's) and shapes each level run through the grid's `ITextShaper`
  (`PlatformTextShaper` natively, as the text view), so CoreText joins and picks fallback fonts per run. Alignment
  stays the grid's (R26); a cut cell keeps the longest logical prefix of whole graphemes (`GridRun.stops`, `widths`)
  with the ellipsis on its own end edge, and sits on its own start edge. R28: a cell shapes at most
  `GridRunCache.cellLimit()` (4096) bytes and a longer one always ends in the ellipsis. Tests
  `tests/control-grid-bidi.test.byn` (Dalil's `صورة الغلاف.jpeg`, the eight `notes_ar` cases, goldens LTR and RTL,
  native joining and fallback on macOS, cached scrolls shape nothing). Cost: `benchmarks/runs/2026-12-20-grid.jsonl`.
- [ ] T14a Hover: `mouseMove` hit test, hovered row, cell and header column, the resize cursor over a divider, cleared
  on exit; `:hover` through the probes. Proves R40 (≤ 1 ms frame work in a headless count).
- [ ] T15 Grid demo `src/demos/grid` on the fixture (`--rows N`, `--rtl`, `--append N/s`, `--bench fling|drag|sort|
  filter|edit|resize|move|hover|append`, `live` frame lines as the gallery prints). Headless snapshot only here.
- [ ] T16 **screen** `scripts/grid-bench-macos.sh`: the research fling and drag scripts against the demo: frame
  times, dropped vsyncs, drag work per frame, first paint, `grid_mem_mb`, `order_mem_mb`, idle CPU, hover work,
  append drops. Appends `benchmarks/runs/<date>-grid.jsonl` (`app: lawh-grid`). Gate: R34, R35, R36 (first paint),
  R37, R38, R40, R41. If R35 misses: profile (`sample`), then decide on the scroll blit in a new plan.

## Phase 3 — Columns, copy, editing
- [x] T17 Column resize by header drag and divider double-click (fit to window), `minWidth`, `columnResize` event.
  Tests in LTR and **RTL** (the divider on the left edge, dragging left widens). Proves R8, R30 (drag); records
  `resize_ms`.
  Done in `grid-header.byn` (`uiGridDividerPress`, `Move`, `Release`): the width follows the pointer's logical travel
  each move (live repaint), held to `minWidth` and the new `GridColumn.maxWidth` (0 none); `columnResize` (x model
  column, y width in points) at the release; a double click fits to `UiGrid.fitWidth` (title with its sort mark, the
  window's cells, padding, a tree column's indent). `resizeLeftRight` over a divider and while one is held
  (`Ui.overGridDivider`). A `fill` column absorbs. Tests `tests/control-grid-header.test.byn`; `resize_ms` 0.38 median,
  0.62 worst (`tools/gridcols`, `benchmarks/runs/2026-12-20-grid.jsonl`).
- [x] T18 Column reorder by header drag, frozen boundary, `columnMove` event; hidden columns. Tests in LTR and **RTL**
  (dragging left moves later, frozen boundary on the right). Proves R9, R10, R30 (drag); records `move_ms`.
  Done in `grid-header.byn` (`uiGridHeadPress`, `Move`, `Release`, `uiGridSlot`): past 3 points the column takes the
  place between the others nearest its dragged start (half a neighbour's width, no flip-flop), the order changing live;
  its header cell is drawn at the pointer (`GridPaintState.dragCol`, `dragShift`). `columnMove` (x the moved model
  column, y the model column whose slot it took) at the release; a release that never moved sorts (`.rows`). Hidden
  columns (`visible = false`, new `ui.setColumnHidden`) take no place. `ui.columnOrder`, `ui.columnWidth` read back.
  `move_ms` 0.37 median, 0.58 worst. No slide animation: the others jump to their new slots.
- [x] T19 Header click: `sort` event (`.rows`) or column select (`.cells`), sort mark drawn from `GridColumn.sort`.
  Proves R11, R18.
  Done in `grid-input.byn` (`uiGridPress`): `sort` x the model column; `.cells` header and gutter clicks select with
  ⇧ and ⌘. The mark is a triangle of 1-pixel rects on the header cell's end edge (`GridPainter.sortMark`, a fifth of
  the header's height), the title cut short of it; `GridPaintState.marks` refills with the titles on `setColumns`.
  Tests `tests/control-grid-input.test.byn`.
- [x] T20 Keys and mouse wired from `grid-select` into `Ui.handle`; events `select`, `activate`, `find`; reveal on
  move; held-arrow repeat drawn every repeat. UiTest scripts for R13 in both modes and in RTL.
  Done in `grid-input.byn`, hooked from `Ui.keyFor`, `pointerDown`, `pointerUp` and the move route: click, ⇧-click,
  ⌘-click, drag, ⌘A, Esc, arrows, Home/End/Page, ⌘↑↓; `select` (x active row, y anchor row, as a list's),
  `activate` (x row, y model column: Return, plain double click), `find` (text the prefix, `.text` events in `.rows`
  mode, 1 s by `inputNs` else the clock), `contextMenu` for ⇧F10 and the menu key (pointer side is T20a). A move sets
  `UiGrid.reveal` for the next frame. New `Ui` calls: `gridSelection`, `setSelection`, `focusCell`, `toggleRow`;
  `activeRow`, `rowSelected` and `focusRow` (now with `takeFocus = true`) take a grid. The selection draws in the
  focused colour only while focus is in the grid, and is clamped when the row count changes (R14). Held-arrow repeat
  is drawn because each key dirties the bands; no frame-drop test (that is a screen check).
- [x] T20c Dalil's grid asks (2026-12-19): a Space inside a running `find` prefix extends it (R15); a focused `.rows`
  grid rings its active row while that row is not selected (the cursor look, design language 5.11); a reveal brings
  the row whole above the horizontal bar and the rows are cut above it (R13); a registered command's chord beats the
  grid's own binding (R13a); `focusCell`, `scrollToCell`, `setSelection`, `gridSelection` and the new
  `ui.cellSelected` take and give model columns; `uiFrame(ref ui, to:, through: ref rows, for: ref cells)` draws lists
  and grids in one frame. Tests in `tests/control-grid-input.test.byn`, `tests/control-grid-paint.test.byn`,
  `src/kit/ui/control/grid-columns.test.byn`.
- [x] T20a Context menu: right click and ⌃-click, ⇧F10 and the context-menu key; select-first rule; `contextMenu`
  event with row and column (−1 off the cells). UiTest: right click on an unselected row selects it alone, on a
  selected row of three keeps all three. Proves R39.
  Done: `Ui.gridContext` → `uiGridContext` (button 1 or ⌃ with button 0); `select` first when unselected, then
  `contextMenu` (x view row, y model column; −1, −1 off the cells). A drag held past the top or bottom edge extends one
  row per `wakeIn(60)` tick (`uiGridDragStep`), no tick loop.
- [x] T21 ⌘C and ⌘V through the platform clipboard (`copyTooLarge` over 1M cells, `paste` event). Proves R16, R17
  natively. `copy_100k_ms`: 79 ms for 100k rows × 5 cols (`benchmarks/runs/2026-12-24-grid.jsonl`).
- [x] T22 `grid-edit.byn` on `UiField` as it is: overlaid field, begin rules per mode, `editBegin` / `editCommit` /
  `editCancel`, Return, Tab, Esc, click away, refuse by `beginEdit`. Tests:
  - **while scrolling:** the field's rect follows the cell over a scripted scroll each frame, is clipped to the body
    band, and keeps text, caret and marked text after it scrolls out and back;
  - **row deleted:** `rowsChanged` over the edited row cancels (`editCancel`, data unchanged, focus on the grid); an
    insert above shifts the field to the moved row; `gridReset` without the row cancels.
  Proves R21–R23, L042; records `edit_ms`.
  Done: `src/kit/ui/control/grid-edit.byn`, `tests/control-grid-edit.test.byn`, `demo/grid-edit`. Editing is off until
  `ui.setEditColumn` (`.rows`, `.icons`) or `ui.setCellEditing` (`.cells`). Keys only ask; the next frame, which has
  the cells, opens the field, and keys that come before the app answered `editBegin` wait for it. A commit is refused
  with `ui.refuseEdit`, not `beginEdit`: text, caret and undo stay. `edit_ms` 4.1 at worst of 50 (200,000 rows,
  headless, unoptimized). Dead keys and Kotoeri not tried by hand.

## Phase 4 — Accessibility
- [x] T23a Platform publisher (R43):
  - `PlatformAxNode` and `Access.axTree` get the table capability: AXColumnCount, AXColumns,
    AXColumnHeaderUIElements, AXVisibleRows, AXSelectedRows, AXSelectedCells, AXHeader, AXRowIndexRange and
    AXColumnIndexRange;
  - `AxNote` gets AXSelectedRowsChanged, AXSelectedCellsChanged and AXRowCountChanged;
  - the macOS sink sets them;
  - an element subclass (`objc_allocateClassPair`, `class_addMethod`, as in `close.byn`) turns
    AXScrollToVisible, AXFocused and AXSelected sets into platform events.
  Tests: a recording `IAxSink`; one axprobe read and set against a demo.
- [x] T23b `grid-access.byn`: AXTable, AXRow, AXCell records for the window plus overscan, column headers, counts =
  N; the AX events of T23a handled as focus and selection moves that scroll; notes posted after the window moved.
  Decide with the owner: amend L019 or L039 alone. Proves R31, R32, R33 (headless: a scripted VO-↓ from the last
  window row reaches row N−1 of a 1M grid), R42 notes, L039 (AX dump vs the counting fake).
  Note 2026-12-21 (records part done, `grid-access.byn`, `tests/control-grid-access.test.byn`): the grid publishes
  AXTable (AXOutline as a tree) with AXRowCount = N, an AXRow per held row (window plus overscan) with AXIndex,
  AXSelected and AXDisclosureLevel/AXExpanded, an AXCell per held cell with its text, AXRowIndexRange and
  AXColumnIndexRange, the titles under a header AXGroup, and the active row (`.cells`: cell) as the focused element.
  The macOS sink keeps the table's AXSelectedRows from its rows' AXSelected. A cell's AXHelp is `ICells.tooltip`,
  asked per held cell only while `Platform.axActive()`; the grid's own AXHelp (the hovered cell's tip) is gone.
  Records are keyed `(grid slot, row, display column)` with bit 62 set. Still open: T23a's table attributes
  (AXColumns, AXColumnHeaderUIElements, AXVisibleRows, AXSelectedCells) and the way back (VO moves and AXSelected/
  AXFocused sets past the window), so the R31–R33 proof waits; no screen check yet (T24).
  Done 2026-12-21: the publisher fills the table capability from a table's children (`AxPublisher.tableOf`,
  `AxField.table`: AXRows, AXVisibleRows, AXColumns, AXColumnCount, AXColumnHeaderUIElements, AXHeader,
  AXSelectedCells); the grid adds an AXColumn record per shown column (`AxNode.macRole`) and its titles are AXCells.
  The way back is `EventKind.ax` (`select`, `focus`, `show`, the element's key in `source`): `uiGridAx` makes the
  row or cell active and selected as a click (posting `select`), focuses the grid and scrolls to it. Natively the grid
  rows and cells are `LawhAxGridElement`s whose AXSelected and AXFocused setters and AXScrollToVisible only queue on
  the application, drained in `poll`. Tests `tests/control-grid-access.test.byn` (60 VO-down moves past the window
  of a 1M grid, a show of row N−1) and L039's proof there. Not done: `AxNote` AXSelectedCellsChanged and
  AXRowCountChanged; a VoiceOver set of the table's AXSelectedRows (the row's AXSelected is the way); no axprobe
  run against a demo (T24 hands-on). L019 left as is (owner decision): its proof builds no grid.
- [ ] T24 **screen** VoiceOver hands-on (person): the spec's "Hands-on" item 5, notes in `benchmarks/reports/`.

## Phase 5 — Parity and Dalil
- [ ] T25 AppKit twin `native-twins/macos/appkit-grid/` (view-based NSTableView, plus the frame-based variant behind a
  flag), fair settings of the spec's "Parity" table in its README, twin flags of 016 R3 plus `--rows`, `--rtl`,
  `--bench`.
- [ ] T26 **screen** `scripts/parity-check-macos.sh grid`: Lawh grid, AppKit twin, CoreText prototype and Glide
  (`web-bench.mjs`) in one run; AX diff against the twin; behavior scripts (keys, selection, context menu, copy,
  edit) end states. Appends rows; writes `benchmarks/reports/<date>-grid-1.md` with settings and hands-on notes.
- [ ] T27 Handoff to Dalil on the board: the API, a details-list example over `folder.arranged`, keeping the
  selection across a sort with `GridOrder.remap`, inline rename with `editBegin`, the context menu, streaming search
  results with appends. Dalil wires it in its own repo.

## Phase 6 — Groups and other OSes
- [ ] T28 Group rows (`RowKind.group`): spanning paint, skipped by navigation and copy, AX as a row with one cell.
  Proves R27.
- [x] T28a Tree rows (R59, Dalil's ask #2): `ICells.depth` and `treeState`, indent and triangle in the first visible
  column, `expand` / `collapse` on → ← ⌥→ ⌥← and the triangle, parent and first-child moves, `gridRowPlace` /
  `gridRowExpanded` for AX; `tests/control-grid-tree.test.byn` (keys both directions, triangle click, RTL, cut text,
  AX, display-list goldens LTR and RTL).
- [ ] T29 Linux: the same paint path through Lawh's Linux text backend; goldens; GTK 4 `GtkColumnView` and Qt 6
  `QTableView` twins (spec 016 phase 3).
- [ ] T30 Windows: Win32 ListView (`LVS_OWNERDATA`) twin and UIA Grid and Table patterns (spec 016 phase 4).

## Phase 7 — Revision 2: instant sort, streaming load, rename (added 2026-12-18)
Spec R44–R58, plan "Revision 2", study `docs/architecture/020-flat-and-file-pilot.md`. Each task is lettered after
the task it builds on and runs in that task's phase; it is listed here so the tasks above keep their lines.
- [x] T1a Revision 2 of spec, plan and tasks; study 020 (Flat, the File Pilot prototypes, Dalil).
- [x] T1b Revision 2 after Neon's review (NO-GO, seven points): R45–R50 rewritten, R58, R53 safety rules, laws
  L054–L056; response in the plan.
- [x] T1c Third review fixes (NO-GO, four points): R46's build (group as a partition, the wide rank lane in the
  slab, equal-prefix runs), R45 and R37 key memory, R58 current state at apply; response in the plan.
- [x] T1d Visible-first sort: decision 009, R44, R46, R58, plan "Visible-first sort", tasks T8d, T9b, T10d, T23c
  (the owner's direction; **pending review** by Neon).
- [x] T1e Decision 009 after Neon's review (NO-GO, five points): response table in the decision; R44, R46, R48,
  R58, plan, tasks T8d, T9c, T10d, T23c (pending re-review).
- [x] T1f Decision 009 after Neon's second re-review (NO-GO, two points): `tieRank` readers and writers kept apart,
  view-row holds dropped on a mid-build reversal; tests in T9c and T10d (pending re-review).
- [x] T2a Laws L054–L056 as `docs/laws/<NNN>-<slug>.md`, `status: proposed` (scope `src/kit/ui/control/grid-keys.byn`,
  `grid-order.byn`).
- [x] T3a Streaming CSV reader for the demo (RFC 4180, UTF-8, batches of ≥ 1 screen of rows into `rowsChanged`), and
  a fixture writer for the file-browser columns (name, size, kind, modified, 1M and 10M rows; names with digit
  runs, case, Arabic). Check: Flat's 255 MB sample reads to 1,004,894 rows × 28.
  Done: `GridCsvReader` (`src/kit/ui/testkit/grid-csv.byn`, `tests/control-grid-csv.test.byn`) and `GridFiles`
  (`src/kit/ui/testkit/grid-files.byn`, `tests/control-grid-files.test.byn`, `tools/gridbench/main.byn --write-files`).
- [x] T8a `grid-keys.byn`: first check that a frozen list can cross to the compute pool on Bayān 0.5.6 (else fixed
  shared buffers); `GridKeyChunk` (freeze when full and per tick, block table, coalescing), `GridTextKeys` on ICU
  (`libicucore` FFI: `ucol_open`, `ucol_setAttribute`, `ucol_getSortKey`, `ucol_strcoll`), number and code keys,
  f64 mapping. A Swift tool sorts the corpus with `localizedStandardCompare:` and the differences go to
  `benchmarks/reports/`. Proves R45, L054; records key µs and key bytes per name.
  Done: ICU via own `libicucore` declarations (links on 0.5.6); an `Arc` of a frozen chunk crosses to the compute
  pool (test); other OSes use a byte-key fallback (TODO in the file). Not done: the Swift parity tool and its report.
- [x] T8b Orders in `grid-order.byn`: the slab pool (fixed, recycled, never dropped; allocation count flat over 1,000
  sorts with evictions), `tieRank`, the packed build (group partition in the pack, narrow and wide with the rank
  lane in the slab, in-place MSD, in-cache LSD, text run fix-up with the common-prefix skip and in-place recursion
  on later arena bytes; tests that grouping survives every key including a full-range `i64` and `f64` under groups,
  that 1M names sharing a 20-byte prefix, all but ten sharing one, and 100k equal names sort correctly with the
  bucket scratch never over 1 MB, timed against R46's worst cases), runs bitset, free and run-wise reversal, the O(1) fast
  path with binary-searched selection, the one-pass arrange (filter, group headers, selection and identity remap),
  `GridOrderView`. Proves R46, R47, R49, L055 (against a reference sort, and Dalil's `arranged()` on ASCII names);
  records `perm_build_ms`, `sort_cached_ms`, `sort_reverse_ms` headless at 1M and 10M, which re-set R44's numbers.
  Done: one `i32` arena for shown/next/scratch and the slabs, slab pool (at least 2 slabs: the tie column's and the
  shown one's), tieRank, packed build, runs bits by full key equality, reversal, fast path, one-pass arrange, view
  calls on `GridOrder` (no separate `GridOrderView` type). Not done: builds on the compute pool (T9a), 10M numbers.
- [x] T8c Upkeep: pending runs per frozen chunk, tick merges (tie column first, `tieRank` rewritten, then the shown
  column), key change by chunk copy, compaction and merge, stale columns rebuilt in place. Proves R48, L055 under
  random append and rename scripts; records the memory abandoned per rename on 0.5.6.
  Done: `grow` keeps the view and leaves rows `built..<rows` pending per column; `renewNumber`/`renewText`/
  `renewGroup` take chunks frozen since (and chunks a key change replaced) without dropping the order; `change(col,
  at: ids)` queues key changes (a tie-column change re-places the rows in every cached column; past n/8 the column
  is rebuilt in its slab); `GridNumberColumn.set`/`setRows` and `GridTextColumn.set` change keys by chunk copy. The
  merge (in `build`, at the column's next arrange: the tie column first, `tieRank` rewritten) compacts, sorts the k
  rows alone, places them by binary search from the back, and carries the runs bits; a `desc` slab is given back.
  The view is held in `shown` (`holdView`) whenever its slab is dropped, rebuilt or the arena grows, so L056 holds
  across appends and key changes. A tie column set anew now drops every order (stale ranks). Tests: L055 under
  80 random append/rename scripts over three number columns (with evictions) and a text column; L056 with ops 3
  and 4 on. Memory abandoned per rename on 0.5.6: the whole touched chunk (numbers ≤ 512 KB, text ≈ 2.9 MB at
  24-byte keys). Not done: merge time at 1M with k = 10,000 is 22–27 ms headless (`merge_ms`, R48's ≤ 10 ms is for
  the pool, T9a); pending rows are sorted at the merge, not per chunk at freeze; no n/8 eager merge of hidden columns.
- [x] T8d `GridOrder.firstScreen` and `sortState` (decision 009), after T8 (and T8a for chunk
  order): one pass over every row with one or two bounded heaps (≤ 128) compared by (group ASC, key in direction,
  tie rank ASC) and a before-count, filter bits and group counts in the pass, chunks visited by bound and skipped
  only with no filter, no grouping and no anchor; the anchor is the editor's row, else the active row;
  `gridSyncSortRows`; the inline cutoff from measured rates. No change to T8's `sort`, `filter`, `remap`. Tests:
  against a full reference sort, the first screen's ids, `before` and `count` are exact for 1k random scripts
  (ascending, descending, groups, filter, ties, text with shared prefixes, anchor anywhere); **review point 1:** a
  descending size sort with "folders first" where one chunk of tiny sizes holds the only folder puts that folder
  first, with a filter and with an anchor `count` and `before` equal the reference, and a chunk is skipped only in
  the unfiltered, ungrouped, anchorless case (visit count); chunks in arrival order are mostly skipped there; no
  allocation per call. Records `first_screen_ms` and the ns-a-row rates (number, code, text by prefix, text by
  arena) at 1M and 10M, which set the inline cutoff.
  Done: `firstScreen(by: GridScreenAsk, through: keep)` (results in `screenAt`, headers as `-1 - g`), `sortState`,
  `sortsInline`, `screenInline`, the tie-merge gate (`startTieMerge`, `tieMergeLanded`: a pass asked during a merge
  is deferred, never waited for, and runs at the landing before any next merge), text chunk bounds at freeze;
  tests in `tests/control-grid-first-screen.test.byn` against the arranged order. `.building` is set by T9a. Text whose
  prefix lane ties (shared 24 bytes) is over 33 ms at 1M (numbers in `benchmarks/runs/2026-12-18-grid.jsonl`).
- [ ] T9a Pool jobs for builds and merges (one per column, latest generation wins), background build of name,
  modified and size after a load, inline threshold for cached arranges. Proves R44 (UI handler ≤ 12 ms meanwhile).
- [ ] T9b (pending review) Cancellable visible-first builds: the shared sort generation checked every 64k rows and
  per bucket, progress through `TaskProgress`, the first-screen job ahead of the build at 10M, a reversal not
  cancelling. Tests: a newer click stops a running 10M build within 2 ms (pool idle measured); no stale result
  taken (L032); progress monotone to n.
- [ ] T9c (pending re-review) Visible-first builds under a streaming load (decision 009 point 2; R46, R48): the
  build over the n₀ snapshot, ticks neither cancelling it nor reordering its column, the tie slab pinned until the
  gather, queued key changes, the chained R48 merge before the final reorder. Tests: a fresh 10M sort clicked
  while rows stream in 100 ms ticks finishes (no starvation: one build start per click) and its landed order
  equals a reference sort of every row frozen at the landing (L055), none of n₀..n₁ missing; a tie-column merge
  and a rename landing mid-build give the same reference order; the pinned tie slab is never handed out by the
  pool before the gather (pool trace). **Second re-review, point 1:** a job trace over 1,000 random streaming
  scripts (ticks, renames of tie-column rows, clicks, reversals) never shows a tie merge overlapping a
  first-screen pass or a pack; a pack's every `tieRank` read is < n₀; a tie merge due during a pack runs after it
  and its tick's rows still land; a click while a tie merge is in flight takes its first screen after that merge.
- [ ] T10c Reorders and streaming in the grid: `ui.gridReorder`, `ICells.rowId` keying the window cache, the
  generation check with inline re-remap, the top-row anchor, sorting during a stream. Tests: R58's test (1M rows in
  100 shuffled batches into a name-sorted view; selected, anchor, active and editor model ids, editor text and caret
  unchanged after every merge; ⇧-click range equal to a reference sort's); a click landing between a pool pass and
  its application is kept; a scroll, an editor opened and an edit cancelled in that gap are kept, with hover under
  the pointer (R58, third review); the first frame after the first batch. Proves R50, R58, L056 (fuzz); records
  `reorder_ms`.
- [ ] T10d (pending review) The provisional view in the grid: `RowKind.pending`, placeholder paint and the
  "Sorting…" run, the scroll range and offset from the first reorder (the anchor row, the editor's or else the
  active one, kept or a third from the top, else the top), held moves and selections on pending rows, hidden ids,
  queued type-select, copy and drag, the busy mark after 300 ms, the final landing. Tests: no `ICells` call for a
  pending row; no pixel change at the final landing when not scrolled (golden); Page Down onto placeholders then
  landing selects the right model row; a ⇧-click across the boundary resolves to the reference range; sync path
  under 50,000 rows shows no provisional frame. **Review point 3:** scrolled so the top row is pending, the final
  landing keeps the same top view row and offset (no jump); with pre-sort selected rows outside the first screen, a
  plain click leaves exactly the clicked row selected after the landing, and a ⌘-click leaves the hidden rows
  plus the clicked one; with the editor open on row r and a different active row, the first screen shows r at its
  screen position and the editor's text and caret survive both landings. **Second re-review, point 2:** with the
  top row, the active row and a ⇧-range on placeholders, a reversal mid-build drops all three holds (no row
  selected or scrolled to from the old direction after the landing), keeps pre-sort hidden ids and model-id
  selections, and shows the first screen of the new direction at the anchor row, else the top. Proves
  R44's first-screen row (`first_screen_ms`, click to drawn frame); hands-on 12.
- [ ] T23c (pending re-review) After T23a and T23b: a pending row's primary cell reads "Sorting" (catalog), its
  other cells empty, the row count unchanged during a build; `AxNote` gets an announcement
  (`AXAnnouncementRequested`), and the grid posts "Sorted by <column>" at the final landing only if the busy mark
  showed or the AX focus was on a pending row. Tests: recording `IAxSink` (one "Sorting" value per pending row;
  an announcement for a sort over 300 ms or with focus on a pending row, none for a quick unfocused one or a sync
  one); hands-on 12's VoiceOver line.
- [ ] T11a Cell decorations (`marks`: icon, bar, dots) in `grid-paint` and the window cache, LTR and RTL goldens, R7
  cut with decorations. Proves R54.
- [ ] T12c Growing column and density: leftover width, `grow` cleared by a drag, row-height and font changes keeping
  the top row. Proves R55, R56; records `density_ms`.
- [x] T13a Row looks (`rowLook`, `::part(row-<look>)`), `opacity`, `border-radius`, `margin-inline` on rows, the
  kit looks `proposed`, `unchanged`, `conflict`, `cut`, `hidden`, and `::part(editor):invalid`. Proves R24 (rev. 2),
  R52 (looks).
  Done: `ICells.rowLook` (one call per entering row, kept per window slot) with `ui.rowLook(grid, as:)` and
  `ui.setRowLook`; the kit looks in `GridRowLook.kit()` (ids 1–5); a row's opacity fades its text and fill, not its
  selection or grid lines. Added for Dalil: `ICells.spans` (`CellSpan`, `SpanLook` `match`, `strong`, `danger`)
  kept with the cell's text, coloured per glyph by its source bytes, so a span holds through bidi reordering and an
  ellipsis cut; bold is a second strike half a pixel over (no width change). Both are asked only for entering
  cells; `cellsChanged` re-asks them. Tests `tests/control-grid-looks.test.byn` (LTR and RTL goldens).
  Not done, waiting on T13 (style probes, so no grid part reads the sheet yet): the `::part(row-<look>)` and
  `::part(span-<look>)` rules, whose values sit in `GridRowLook.kit()` and `GridLook.accent`/`danger` for now;
  `border-radius` and `margin-inline` on rows (skipped: cost); `::part(editor):invalid` (no inline editor before
  T22). Spans on a label (`ui.setRuns`) are not done: a label is one single-colour paragraph.
- [x] T20b `setArrowsSelect(false)`; Space, ⌫ and ⌘⌫ left to the app. Proves R57.
  Done as `ui.setArrowsSelect(grid, to: false)`; the app maps Space to `ui.toggleRow(grid, at: ui.activeRow(grid),
  to: ref p)` (posts `select`). A lone space is never a type-select key.
- [x] T22a Inline rename keys: F2, the second-click rule, Tab and ⇧Tab posting `editNext`, `setEditColumn`,
  `setEditInvalid`; commit re-sorted by name through `GridOrder.changed` and one reorder (R58). Proves R51; records `rename_commit_ms`.
  Done, with several rows at once (`ui.beginEdits`). `refuseEdit` gives the invalid look in place of `setEditInvalid`.
  Left: `rename_commit_ms` with a re-sort is the app's order and was not measured.
- [ ] T22b Preview column APIs: column-wide `cellsChanged` in O(window), hand edits in the preview column, filter
  to the selection and back; the demo's reference batch rename (find and replace, counter, conflict check on the
  pool, apply with re-sort). Proves R52, R53 (grid side); records `rename_preview_ms`, `rename_check_ms`,
  `rename_apply_ms`.
- [ ] T16a **screen** Sort and load bench against Flat on the reference host (fair settings in the spec's Parity
  table): `sort_cached_ms`, `sort_reverse_ms`, `sort_fresh_ms`, `first_rows_ms`, `full_load_ms`,
  `sort_after_load_ms`, `stream_dropped_frames`, cold and warm; Flat's own load and sort recorded as `app: flat`.
  Gate: R44, R50. Hands-on items 7 and 8.
- [ ] T45a Two sort orders (R45, owner 2026-12-19): ICU on Windows (`icu.dll`) and Linux (`libicuuc`) instead of
  the byte fallback; Lawh order's tie rules (lowercase first, shorter digits first); `GridSortOrder.system` via each
  OS's file-manager compare; L054 proof against the evidence names on each OS.
- [ ] T27a Handoff to Dalil on the board: key chunks beside `entries`, frozen as the listing streams (R45);
  `Arrangement` → `GridOrder` calls (R44's split) and `rowId` = `modelAt`; selection as grid rows instead of a
  `List<string>` of names, kept across reorders by R58; `RenamePlan` asked per visible row for the preview column;
  `editNext` for Tab-to-next rename; names compared with the same ICU collator (its `naturalCompare` is ASCII-only
  and becomes the oracle for ASCII names only); and R53's safety rules 1–9 for the executor, with its tests. Post
  the Bayān std asks (exclusive and swapping rename, NFC and full case folding, volume case sensitivity) on the
  board as blocking for Dalil's batch rename, not for the grid.
