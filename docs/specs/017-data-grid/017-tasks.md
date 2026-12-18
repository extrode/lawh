# 017 tasks — Data grid
Spec `017-spec.md`, plan `017-plan.md`. One worker per task; each ends with its tests green, the tasklist ticked and
the window rolled (AGENTS.md "Finishing a task"). "Proves" names the spec requirements and laws a task's tests cover.
Tasks marked **screen** need an awake screen through `scripts/with-screen.sh` and the owner's go-ahead.

## Phase 0 — Documents
- [x] T1 Spec, plan, tasks.
- [ ] T2 Laws L034–L042 as `docs/laws/<NNN>-<slug>.md`, `status: proposed`, statements from the spec's table, scope
  `src/kit/ui/control/grid*.byn`. The owner enacts them; `/prove` writes the proofs in the tasks below.

## Phase 1 — Headless core
- [ ] T3 Bench fixture: port `grids/common/Data.swift`'s `cell(r, c)` (1M and 10M × 30, ints, floats, dates, bools,
  Latin, Arabic, `notes_ar`) to `tests/fixtures/grid-data.byn`, plus columnar key arrays for `amount` and `city_ar`.
  Check: 20 sampled cells equal the Swift output byte for byte.
- [ ] T4 `grid.byn` types only: `ICells`, `CellStyle`, `GridColumn`, `ColumnKind`, `SortMark`, `RowKind`,
  `GridSelection`, `UiGrid`; a counting fake `ICells` in `tests/`. No behavior.
- [ ] T5 `grid-geometry.byn`: row range (reusing `uiListVisible`, `uiListStart`), column prefix sums, binary search,
  frozen bands, RTL mirror, hit test (cell, header, divider, gutter). Proves R2, R3, R4, R30 (geometry), L036 (rects).
- [ ] T6 `grid-select.byn`: click, ⇧, ⌘ (both modes), drag, ⌘A, keys of R13 (reusing `uiListKey`, `uiListPage`,
  `uiListReveal`), RTL arrow swap, clamp after `rowsChanged` / `gridReset` / column changes, type-select prefix.
  Proves R11–R15, L038 (fuzz).
- [ ] T7 `grid-tsv.byn`: encode and parse. Proves R16 (format, bounding box, `copyTooLarge` threshold), R17, L037.
- [ ] T8 `grid-order.byn` inline: stable radix sort on numeric keys, merge sort on collation keys, filter by data
  predicate, `remap`. Proves L041, R20. Records `sort_ms` and `filter_ms` at 1M and 10M headless (not yet the gate).
- [ ] T9 `GridOrder` on the compute pool: `ITaskWork` types, `serveCompute`, 100k inline threshold, stale result
  dropped. Proves R19 (≤ 200 ms sort, ≤ 20 ms filter at 1M; UI handler ≤ 12 ms meanwhile), L032 for grid tasks.
- [ ] T10 `grid-window.byn` and `GridRunCache` over a fake shaper: window shift, fill only new cells, LRU bound,
  collision check. Proves R5, L040, L034 (text calls and shapes equal at 1k and 1M).

## Phase 2 — Native draw
- [ ] T11 `grid-paint.byn`: bands, background rects, grid lines, selection and active ring, one run per cell,
  alignment (start, end, RTL), ellipsis, clip per band. Golden display-list dumps LTR and RTL. Proves R7, R26 (align),
  R30.
- [ ] T12 The node: `ui.grid(...)`, scroll bars, `uiFrame` overload for `ICells`, record, damage per plan step 4,
  wheel and trackpad scroll, setters (`setColumns`, `setFrozen`, `cellsChanged`, `rowsChanged`, `gridReset`).
  Proves R1, R4, R6, L034 (nodes), L035, L002 with `LAWH_DAMAGE_CHECK=1`.
- [ ] T13 Theming: `look/controls.css` section 5.12, style probe nodes (excluded from layout, record and AX),
  `GridLook` table; part lists in `css/selectors.byn` (`::part(cell negative)`) or the `cell-negative` fallback;
  `ui.cellLook`. Proves R24, R25, L012 for grid parts, L011 (idle does no style work).
- [ ] T14 Bidi and fonts in cells through `kit.ui.shape`: base direction, Arabic joining, `notes_ar` visual order,
  fallback fonts, `shapeChunk` on long cells. Goldens LTR and RTL with the research dataset. Proves R26, R28, R29.
- [ ] T15 Grid demo `src/demos/grid` on the fixture (`--rows N`, `--rtl`, `--bench fling|drag|sort|filter|edit|
  resize|move`, `live` frame lines as the gallery prints). Headless snapshot only in this task.
- [ ] T16 **screen** `scripts/grid-bench-macos.sh`: the research fling and drag scripts against the demo, frame times,
  dropped vsyncs, drag work per frame, first paint, peak and grid memory, idle CPU; appends `benchmarks/runs/
  <date>-grid.jsonl` (`app: lawh-grid`). Gate: R34, R35, R36 (first paint), R37, R38. If R35 misses: profile
  (`sample`), then decide on the scroll blit in a new plan.

## Phase 3 — Columns, copy, editing
- [ ] T17 Column resize by header drag and divider double-click (fit to window), `minWidth`, `columnResize` event.
  Proves R8; records `resize_ms`.
- [ ] T18 Column reorder by header drag, frozen boundary, `columnMove` event; hidden columns. Proves R9, R10; records
  `move_ms`.
- [ ] T19 Header click: `sort` event (`.rows`) or column select (`.cells`), sort mark drawn from `GridColumn.sort`.
  Proves R11, R18.
- [ ] T20 Keys and mouse wired from `grid-select` into `Ui.handle`; events `select`, `activate`, `find`; reveal on
  move; held-arrow repeat drawn every repeat. UiTest scripts for R13 in both modes and in RTL.
- [ ] T21 ⌘C and ⌘V through the platform clipboard (`copyTooLarge` over 1M cells, `paste` event). Proves R16, R17
  natively; records `copy_100k_ms`.
- [ ] T22 `grid-edit.byn`: overlaid `textField`, begin rules per mode, `editBegin` / `editCommit` / `editCancel`,
  Return, Tab, Esc, click away, follow on scroll, refuse by `beginEdit`. Proves R21–R23, L042; records `edit_ms`.

## Phase 4 — Accessibility
- [ ] T23 `grid-access.byn`: AXTable, AXRow, AXCell records for the window, column headers, counts and index ranges in
  the macOS publisher; selection and focus notifications. Decide with the owner: amend L019 or L039 alone. Proves
  R31, R32, L039 (AX dump vs the counting fake).
- [ ] T24 **screen** VoiceOver hands-on (person): R33 script from the spec's "Hands-on" item 5, notes in
  `benchmarks/reports/`.

## Phase 5 — Parity and Dalil
- [ ] T25 AppKit twin `native-twins/macos/appkit-grid/` (view-based NSTableView, plus the frame-based variant behind a
  flag), fair settings of the spec's "Parity" table in its README, twin flags of 016 R3 plus `--rows`, `--rtl`,
  `--bench`.
- [ ] T26 **screen** `scripts/parity-check-macos.sh grid`: Lawh grid, AppKit twin, CoreText prototype and Glide
  (`web-bench.mjs`) in one run; AX diff against the twin; behavior scripts (keys, selection, copy, edit) end states.
  Appends rows; writes `benchmarks/reports/<date>-grid-1.md` with settings and the hands-on notes (spec "Hands-on").
- [ ] T27 Handoff to Dalil on the board: the API, a details-list example over `folder.arranged`, how to keep the
  selection across a sort with `GridOrder.remap`, inline rename with `editBegin`. Dalil wires it in its own repo.

## Phase 6 — Groups and other OSes
- [ ] T28 Group rows (`RowKind.group`): spanning paint, skipped by navigation and copy, AX as a row with one cell.
  Proves R27.
- [ ] T29 Linux: the same paint path through Lawh's Linux text backend; goldens; GTK 4 `GtkColumnView` and Qt 6
  `QTableView` twins (spec 016 phase 3).
- [ ] T30 Windows: Win32 ListView (`LVS_OWNERDATA`) twin and UIA Grid and Table patterns (spec 016 phase 4).
