# Changelog — Lawh

What shipped, newest first. One entry per release, not per commit: the git log already records
every commit, and a changelog that repeats it is read by nobody.

An entry is added when `dev` merges to `main` and gets its semver tag. Work that is merged into
`dev` but not yet released belongs in `status/previous.md`, not here.

Format is [Keep a Changelog](https://keepachangelog.com/), versions are semver. Use only the
sections that apply; drop the empty ones rather than leaving them blank.

## [Unreleased]

### Added
- AX text attributes for a text area the app draws itself (asked by Midad): `AxLines` given with `Table.setAccess`
  (`AxCaps.lines`: UTF-16 length, line-start table `AxLines.table(starts)`, caret line, visible range, line top and
  height) publishes AXNumberOfCharacters, AXInsertionPointLineNumber and AXVisibleCharacterRange, and the element
  (an `NSAccessibilityElement` subclass, `LawhAxTextElement`) answers AXLineForIndex, AXRangeForLine,
  AXStringForRange and AXBoundsForRange from the published table alone (`PlatformAxLines`). `Platform.axActive()`
  says whether VoiceOver, Switch Control or an accessibility client is on (the fake: `fakeAxActive`).
- Grid rows and cells for VoiceOver (spec 017 T23b, asked by Dalil): the grid publishes AXTable (AXOutline as a
  tree) with AXRowCount for all rows, an AXRow per row in the window and its overscan (virtualized: never N records)
  with AXSelected and its disclosure level, an AXCell per cell with its text, column and row index, the column titles
  under a header group, the table's AXSelectedRows, and the active row (or cell in `.cells` mode) as the focused
  element. A cell's AXHelp is its `ICells.tooltip`, asked per cell in the window only while `Platform.axActive()`;
  the grid no longer takes the hovered cell's tip as its own AXHelp.
- Compute tasks may run programs (asks-audit row 6, asked by Dalil): `ITaskWork.run` and `serveCompute` now `use
  process`, so `Io.run("/usr/bin/open", …)` or `trash` runs on the compute pool and blocks a compute worker, never the
  UI thread. A caller that declares its effects and spawns `serveCompute` adds `process` (the `local/lawh` package does
  not take the capability; the app does). Avoid `Io.run`'s `timeout:` there (Bayān 0.5.7 keeps timed children in a
  table with no lock). Headless check: `scripts/task-process-check.sh`.
- `gridKeyCells` (asks-audit row 7, asked by Dalil): one call keys a `GridOrder` from an app's `ICells` as a composite
  key: `ICells.sortGroup` (new, default 0; folders first under either direction), the column's text under
  `GridCollator.open(locale, natural:, caseless:)` (new options, both on: "file2" < "file10", Arabic-Indic digits by
  value, case ignored), then the name and row as ties; `ICells.includes` (new, default true) gives the `keep` bit
  for hidden files and a filter. `arrange` then keeps identity as before (L056).
- The grid's AX table is complete (spec 017 T23a/T23b, R31–R33): the table publishes AXRows and AXVisibleRows (the
  window), AXColumns and AXColumnCount (an AXColumn per shown column), AXColumnHeaderUIElements (the titles, now
  AXCells), AXHeader and AXSelectedCells in `.cells` mode, derived by the publisher (`AxField.table`). VoiceOver's
  way back: setting AXSelected or AXFocused on a row or cell, or AXScrollToVisible, arrives as the new `EventKind.ax`
  event (line `ax select|focus|show <key>`); the grid selects and focuses that row or cell as a click does (posting
  `select`) and scrolls to it, so VoiceOver moving down past the window reaches the last row. Natively, grid elements
  are a `LawhAxGridElement` subclass whose setters only queue the request for the next poll. Law L039 (the AX table
  matches the window) is enacted.
- A single-line field scrolls horizontally to its caret (spec 011 R6, asked by Dalil), as NSTextField: the caret stays
  in view, 4 points from the edge, when typing, arrowing, after `ui.selectRange`/`ui.selectAll` and dragging a
  selection past the edge; a field without focus shows its start (the right edge of right-to-left text). Clicks map
  through the scroll. Look goldens `field-scroll-ltr`/`field-scroll-ar`.
- Label truncation follow-ups (spec 011 R6b): `white-space: nowrap` alone keeps a label on one line, its overflow
  clipped at its box (no `text-overflow` needed); `Truncation.auto` (`ui.setTruncate(label, to: .auto)`) follows the
  sheet again (a grid column cuts it at the end); look goldens `label-cut-ltr`/`label-cut-ar` (end and middle cuts).
- Drops on `ui.list` rows (spec 017 R60, asked by Dalil): `ui.setListDrops(list, to: true)`; the list posts
  `dragOver`/`dragExit`/`drop` with `x` the row (-1 off the rows), `ui.acceptDrop(list, at: row, …)` gives the row (or the
  whole list, -1) the `drop-target` class the look rings, `ui.dropOperation` answers it. Native and headless drops
  (`drag-over:`, `drop:`) reach the list under the pointer.
- A registered command's chord wins over a focused list's built-in key, as a grid's (Return, also the native host's
  text "\n"). A focused field keeps its keys.
- More than one chord per command: `ui.commands.addChord(id, by: chord)` (`Command.alternates`, `Command.shortcuts()`;
  the menu shows the shortcut), `setGroup(id, to:)` and `ui.commands.all()` for a command list.
- `EventKind.swipe` (`key` `left`/`right`): a trackpad swipe (`NSEventTypeSwipe`), headless step `swipe:left|right`.
- Label truncation (spec 011 R6b, asked by Dalil): CSS `text-overflow: clip|ellipsis` (was unsupported) with
  `white-space: nowrap` keeps a label on one line cut with "…" at its end; `ui.setTruncate(label, to:
  .end|.middle|.none)` (`Truncation` gains `none`) cuts in the middle Finder-style, keeping the extension;
  `ui.shownText(label)`.
- Grid geometry for apps (spec 017, asked by Dalil): `ui.gridInset(grid)`, `ui.cellAt(grid, at: x, by: y)` (view
  row, model column) and `ui.cellTextRect(grid, at: row, for: col)` (the painted text's box after ellipsis);
  `GridDragZone.decideByDirection(column)` (off the name in that column, a sideways first move drags, a vertical one
  sweeps); `ui.anyOverlayOpen()`.
- `MenuBar.addHelpMenu(for: command)` / `openHelpMenu()`: the Help menu, `NSApp.helpMenu` on macOS (AppKit's search
  field), titled in the user's language.
- `\,` in a `--keys` or UI script is a comma inside a step (`cmd-\,` sends ⌘,).
- Keypad keys are named apart (Enter with ⌃⌥⌘ stays `cmd-return`): `kp-0`…`kp-9`, `kp-plus`, `kp-minus`, `kp-star`, `kp-slash`, `kp-dot`, `kp-equals`,
  `kp-enter`, `kp-clear`. Plain, a keypad key types its character with `key` its name (a command bound to the name takes
  it where no field does); with ⌘ or ⌃ it is the chord `cmd-kp-plus`.
- `ui.setRowSkips(list, at: row, to: true)`: a list row (a section heading) the arrows, Home, End, Page keys and clicks
  skip; it moves with `rowsChanged`.
- Label class `danger`; a label has the class `empty` while its text is "", and `.collapse.empty` takes no room.
- File context-menu actions on `Platform` (spec 011 R23–R26, asked by Dalil): `appsToOpen(path)` (`AppRef`: name,
  path, bundle id, `isDefault`; default first) and `openWith(paths, as: app)`; `share(paths, at: rect)`
  (`NSSharingServicePicker`); `services()` and `performService(name, for: paths)`; Finder tags `tags(path)` /
  `setTags(path, as: tags)`. `ui.menuTags(to: menu)` adds Finder's row of seven tag colour dots to a drawn menu,
  posting `menuTag` (`x` the index). Fake backends record `apps-to-open`, `open-with`, `share`, `services`,
  `perform-service`, `tags`, `set-tags` and answer from `setFileAnswers`; Windows and GTK give empty lists for now.
- `scripts/bundle-dev.sh` wraps a built binary in an ad-hoc signed `.app` with a bundle id (so user notifications work
  from a dev build), and `demo/notify` posts one through `Platform.notify`.
- Menus lay out in their titles' direction (decision 015, 6e): mostly right-to-left titles (first strong character
  per title, majority by count, a tie as the UI locale; `Bidi.menuRtl`) give a fully right-to-left menu, mostly
  left-to-right ones a left-to-right menu under an Arabic UI too, its Arabic titles starting at the left.
  `Ui.setMenuDirection(menu, to: .auto|.ltr|.rtl)` forces it per drawn menu; each native NSMenu sets its
  `userInterfaceLayoutDirection` by the same rule.
- Drawn menus line up their icons (decision 015, 6e): `ui.menuItem(…, icon: id)` (a picture from `addImage`;
  `Ui.setMenuItemIcon(item, to: id?)` later) and a ticked item (`setTicked`, or its bound command's ticked state)
  show an icon or a check in one column at the start edge (left, right in a right-to-left menu). When any item has
  one, every item makes room, so all titles line up; a menu with neither has no column, as NSMenu.
- Arabic menu names match macOS's own (6f): Edit is تعديل, Hide Others إخفاء الأخرى
  (docs/research/macos-arabic-menu-names-2026-12-20.md).
- macOS: AppKit's automatic window tabbing is off (`NSWindow.allowsAutomaticWindowTabbing` NO, set by
  `NativePlatform.open`), so the Window menu has no Show Tab Bar, Show All Tabs or Merge All Windows;
  `PlatformOptions.windowTabbing = true` keeps them (asked by Dalil).
- Window calls (asked by Dalil): `Platform.windowFrame()` / `setWindowFrame(rect)` (content area, top-left screen
  points, kept on a visible screen) and `PlatformOptions.origin` to reopen a window where it was;
  `setAppearance(.system|.light|.dark)` (a change comes as `settings`); `notify(title, as: body)`,
  `requestAttention()`, `setBadge(label)`; `setFloating(on:, allSpaces:)` and `setOpacity(a)`. Fake backends record
  `window-frame`, `appearance`, `notify <title>|<body>`, `attention`, `badge`, `floating`, `opacity`.
- Grid look from the sheet (spec 017 T13 part 1, asked by Dalil): row fill and text, stripes, row and column lines,
  header fill, titles and dividers, selection (focused and not) and hover come from `table::part(row | row-alt |
  cell | header | selection | selection-inactive | hover)`, so dark mode, high contrast and an app's
  `table.files::part(…)` rules apply, live; a width of 0 or a transparent fill turns a line, stripe or header fill
  off. `ui.setRowHeight(grid, to:)` (keeps the top row) and `ui.setGridFont(grid, size:)` zoom a grid live.
  `ui.grid(…, by:)` may leave the row height out: it then derives from the font size (`uiGridRowHeight`, 20 at 13
  points), so `setGridFont` alone changes it; a given height or `setRowHeight` wins (decision 015 #5).
  `ui.setClass(node, as:, to:)` changes a class live (restyles); a focused grid's focus ring has class `on-grid`.
- Grid cell tooltips (asked by Dalil): `ICells.tooltip(grid, at: row, for: col)` ("" by default) is asked once when
  the pointer comes onto a cell, shown after the rest delay as other tooltips and published as the grid's AXHelp. A
  right click on the header posts `headerMenu` (x the model column). A grid's focus ring no longer covers the last
  row (2 points of room past it). Lawh CSS takes `border` and its logical side shorthands (`border-block-end: none`).
  Look goldens now include a grid in light, dark and high contrast.
- Text view gutter (spec 018 R26, asked by Dalil): a press on a line number selects the line with its break, a drag
  selects by lines, ⇧-click extends by lines, and each press posts `gutterClick` (x the 0-based line, the press's
  modifiers and clicks). `ui.setLineMarks(view, to: List<LineMark>)` draws info, warning and error dots and breakpoint
  tags (or the mark's own colour) beside the numbers and keeps each mark on its line through edits (`ui.lineMarks`
  reads them back); marks without numbers get a 16-point gutter. `ui.setFont(view, family:, size:)` sets the view's
  font from code over the `text` part's style.
- Grid drag zone (spec 017 R60, Dalil): `ui.setGridDragZone(grid, to: .anywhere | .selected | .selectedOrName(col))`,
  default `.selectedOrName(0)`: only a press on a selected row or the first column's name arms a drag out; a press
  elsewhere, below the rows or past the columns sweeps a range with Finder's marquee and edge autoscroll. Fixes the
  press-and-sweep selection lost with `setGridDrags` on.
- Tab bar (spec 011 R22, asked by Dalil): `ui.tabBar(to:)`, `addTab`, `setActiveTab`, `removeTab`, `tabs`; tabs with a
  title and a close × (shown on the active and hovered tab), shrink then scroll on overflow, drag to reorder; posts
  `tabSelect`, `tabClose` (× or middle click) and `tabMove`. Mirrored right to left. Look goldens `tabs-*`, `tooltip-*`.
- Grid: `ui.setGridHeader(grid, shown: false)` hides the header row, and `GridColumn.fill` widens or narrows the last
  shown column (not under its `minWidth`) to fit the grid's width: together a palette's (or source list's) list, headerless and fit to its width, with no
  horizontal bar (visual pass 2026-12-20). A grid, not `ui.list`, since a palette row has match spans and a shortcut
  column.
- Grid columns (spec 017 T17, T18): drag a header divider to resize a column live (the resize pointer over it,
  `GridColumn.minWidth` and the new `maxWidth`), double-click it to fit the column to its widest title or cell in the
  window, `columnResize` (x model column, y width) at the release; drag a header to reorder (its cell follows the
  pointer, the others make room, never across the frozen boundary), `columnMove` (x the moved model column, y the one
  whose slot it took). A plain header click sorts at the release now. `ui.setColumnHidden(grid, at:, hidden:)`,
  `ui.columnOrder(grid)`, `ui.columnWidth(grid, at:)`. Mirrored right to left: the divider on the left edge.
- Testkit: `ui.middleClick(target)` and the `middle-click:` step.
- Tooltips (spec 011 R21, asked by Dalil): `ui.setTooltip(node, to: text)` shows a tip after about 1 s at rest (at
  once within 0.5 s of the last), below the pointer, kept in the window and mirrored right to left; a press, key,
  scroll, move-out or focus loss hides it. The text is published as the node's AXHelp (`Table.help`). `Platform.seconds()`
  gives the tick clock.
- Hover is cleared when the pointer leaves the window's content (macOS sends one `mouse move -1 -1`).
- Native menu bar (spec 011 R20, asked by Dalil and Midad): an app describes it with `MenuBar` (`open(as: title)`,
  `add(for: command)`, `addSeparator()`, `close()`, submenus by nesting) and `ui.setMenuBar(as: move bar)`; items take
  their title, chord and enabled/ticked state from `ui.commands`. The kit gives the HIG's App menu (`addAppMenu(for:
  name, as: settingsCommand)`: About, Settings… ⌘,, Services, Hide ⌘H, Hide Others ⌥⌘H, Show All, Quit ⌘Q), Edit
  items (`addEditMenu`, `addEditItems`: Undo, Redo, Cut, Copy, Paste, Select All, run as their chords in the focused
  control) and Window menu (`addWindowMenu`: Minimize ⌘M, Zoom, Bring All to Front), titled from the kit catalogs
  (English, Arabic). On macOS it is an `NSMenu` whose key equivalents run before the window: a chord an item owns
  comes as one `menu` event, never also as a key, and runs its command once (`control command <id>`).
  `validateMenuItem:` answers the command's state as last synced. Headless: `Platform.setMenuBar`, call lines
  `menu-bar ltr|rtl | <entry> | …` and `menu-state <id> on|off[ ticked]`, event line `menu <id>`, script step
  `menu:<id>` (`ui.pickMenu(id)` in a UI test). Windows and GTK: not yet.
- `Platform.backingScale()`: device pixels per point of the window's display (1.0 headless and on the fake backend), to
  turn a node's points into pixels for `ImageFiles.decode` and `ImageFiles.icon`; documented beside `decode`.
- Freeing window images (spec 011 R6a, asked by Dalil): `ui.removeImage(id)` frees a picture's pixels; its id is never
  reused and a node still showing it draws nothing. `ui.imageCount()`, `ui.imageBytes()` and `ui.imageOf(node)` read the
  store. `ImageLoader` frees a node's previous picture when a new one lands, those of nodes gone from the tree
  (`sweep`, run by `apply`) and all of them on `release(to: ref ui)`. `FileIcons` keeps at most `limit` icons (512),
  evicts the least recently used and frees its picture; `clear(to: ref ui)` and `count()` added.
- Grid drag and drop (spec 017 R60, asked by Dalil): `ui.setGridDrags(grid, to: true)`; rows drag out after a
  3-point move (`dragStart`, answered with `ui.beginDrag(paths, as: payload, for: ops, to: ref p)`, native on macOS
  with file URLs for Finder); drops post `dragOver`, `dragExit` and `drop` with the row, the offered ops and ⌥/⌘,
  answered with `ui.acceptDrop(grid, at: row, as: op, to: ref p)`, which draws the drop ring and autoscrolls at the
  edges. New platform events `dragEnter`, `dragOver`, `dragExit`, `drop`, `dragEnd` and script steps `drag-enter:`,
  `drag-over:`, `drop:`, `drag-exit`, `drag-end:`.
- Native drops on a macOS window (spec 017 R60, Bayān 0.5.7 callbacks): the content view takes Finder's files and
  the app's own drags (`dragEnter`, `dragOver`, `dragExit`, `drop` with the point, ⌥/⌘, the offered ops, the files and
  the in-app payload) and answers AppKit with the op `acceptDrag` last set; a drag the app began ends with `dragEnd`
  and the operation done. The hidden `NSTableView` drag source is gone: the content view is the source.
- Grid middle truncation: `GridColumn { truncate: .middle }` cuts a too-wide cell in the middle, keeping the start and
  the end with the extension whole when it fits (`quarte…al.pdf`, Finder's name column); the ellipsis sits where the
  dropped glyphs did in visual order, so Arabic names cut the same way. The default stays `.end`.
- Grid row looks and styled spans (spec 017 T13a, asked by Dalil): `ICells.rowLook(grid, at: row) -> i32` (default 0)
  takes an id from `ui.rowLook(grid, as: "cut")`. The kit looks are `proposed` (accent text), `unchanged` (dim),
  `conflict` (danger text), `hidden` (opacity 0.5, as Finder's hidden files) and `cut` (0.42, a fainter ghost, so a
  pending move never reads as a hidden file).
  A row's opacity fades its text and fill but not its selection. `ui.setRowLook(grid, at: id, to: GridRowLook { … })`
  styles an app look (text colour, fill, opacity). `ICells.spans(grid, at: row, for: col, to: ref found)` (default
  none) marks byte ranges of a cell's text as `CellSpan { start, end, look: .match | .strong | .danger }`. A match is
  accent and bold, strong is bold, danger takes the danger colour. Spans follow each glyph's source bytes, so they
  stay right through bidi reordering and an ellipsis cut. Both hooks are asked only for cells entering the window,
  as `text` is; tell the grid about a change with `cellsChanged` over the row's columns.
- Grid tree rows (spec 017 R59, asked by Dalil): two `ICells` hooks with defaults, `depth(grid, at: row)` and
  `treeState(grid, at: row)` (`TreeState.leaf`, `collapsed`, `expanded`). The grid indents the first visible column
  16 pt a level (`GridLook.indent`), draws NSOutlineView's grey disclosure chevron (› ⌄, ‹ in RTL; `GridLook.disclosure`) and cuts the text after it. → / ←
  post `expand` / `collapse` (x row, y 0) or move to the first child / parent as NSOutlineView; ⌥→ / ⌥← post them with
  y 1 (all below); RTL swaps the arrows. A click on the triangle posts them without changing the selection. AX reads
  a row's level and disclosing through `ui.gridRowPlace` and `ui.gridRowExpanded`.
- Text view line numbers (spec 018 R26, asked by Midad): `ui.setLineNumbers(view, on: true)`, with
  `ui.hasLineNumbers(view)` and `ui.gutterWidth(view)`. The gutter sits at the start edge (the right in an RTL view)
  and is as wide as the last line number's digits (at least two) plus 8 points each side. Each logical line's
  number goes on its first wrapped row, is drawn only for visible lines, and uses the secondary label colour
  (`::part(gutter) { color }`).
- Text view fonts (spec 018 R7, asked by Midad): a text view takes its font family, size and line height from its
  `::part(text)` style, so `textInput.textview::part(text) { font-family: ui-monospace; font-size: 12px }` works.
  `ui-monospace` (and `monospace`) is the system monospaced font (SF Mono on macOS), `system-ui`/`sans-serif` the
  system UI font, anything else a family by name. The default look keeps 15 px system text on 22 px rows. A font change
  drops the view's line cache. **Breaking for custom shapers:** `ITextShaper.shape` takes the family
  (`shape(text, at: size, for: family, rtl:, to:)`), as does `IPlatformHost.shape`; `Platform.shapeRun` takes an
  optional `family:`. The fake backend logs a non-system family as `shape-in <family> <size> <rtl> <text>`; the
  `shape` line is unchanged.
- Modals at the top (Dalil's ask): `ui.setOverlayPlacement(box, to: .top, by: 8.0)` puts an overlay a fixed offset
  below the window's top edge (8 points by default, as VS Code's quick open), centred across and growing down, the
  same in RTL; `.anchored` is the old placement. A command palette no longer has to sit mid-window.
- List context menus (Dalil's ask): a right press, ⌃-press, ⇧F10 or the menu key on `ui.list` posts `contextMenu`
  as the grid does (x the row, -1 below the rows; y 0, or -1 below the rows); a press on an unselected row selects it
  alone first. `ui.rowRect(list, at: row)` gives a list row's rect in window points, scroll counted.
- Files on the clipboard (Dalil's ask): `p.copyFiles(paths)` puts one `public.file-url` item per path on the
  pasteboard (and the paths, one per line, as text), so Finder pastes them; `p.pastedFiles()` reads the file URLs
  back (Finder's ⌘C included), `p.clipboardHasFiles()` tells cheaply whether there are any (menu enabling), and
  `p.clipboardChanges()` is the pasteboard's `changeCount`. The pasteboard has no cut flag (Finder has none): an app
  that moves on paste keeps its own. Fake, scripted and stdio backends keep the files in memory.
- Image files and file icons (Dalil's ask, spec 011 R6a, R6b): `ImageFiles.decode(path, at: w, by: h)` decodes a
  JPEG, PNG, HEIC, GIF, TIFF or RAW down-sampled to fit, upright by EXIF, through ImageIO's thumbnail call (safe on
  the compute pool, at most 4096 px a side); `ImageLoader` runs it as a task per image node, replaced by a newer load
  and cancelled with its view's `TaskScope`, and sets the picture when `apply` takes it. `ImageFiles.icon` and the
  `FileIcons` cache give NSWorkspace's icon for a path or a type (UTI or extension). Other OSes get a stand-in.
- Split view collapse (asked by Dalil and Midad): `ui.setCollapsed(split, pane: 1, to: true)` collapses pane 0 (first)
  or 1 (second) and `ui.collapsed(split, pane: 1)` reads it. A collapsed pane takes no room and no focus (focus in it
  moves to the divider), the divider sits at that edge, and the pane keeps its share of the room, which restoring
  gives back. Dragging the divider (or its keys) from the collapsed edge restores the pane, as NSSplitView does.
- Menus at a point (Dalil's ask): `ui.overlayAt(area, as: .menu)` places an overlay from a rect in window points
  (a point is 0 by 0) as an AppKit context menu goes, flipped left and above at the window's edges, then shifted,
  mirrored in RTL; `ui.rowRect(grid, at: row)` is a grid view row's rect in window points, for a menu under the
  cursor row. Menu keys in the kit, as NSMenu: ↑/↓ move the highlight over enabled items without wrapping, Return and
  Space activate, typing selects by title prefix (1 s reset), and Escape (or any close while an item has focus) gives
  focus back to where it was. `ui.menuItem(text, to: menu, for: command, by: chord)` shows its shortcut
  (`Chord.display`, else the command's) at the item's end edge.
- Grid cells and header titles in bidi (spec 017 T14): each cell is one paragraph whose direction comes from its first
  strong character (else the grid's), shaped natively run by run, so Arabic joins and mixed text (`صورة الغلاف.jpeg`,
  digits, Latin inside Arabic) is in visual order; Latin and numbers in an RTL grid no longer draw reversed. A cut cell
  keeps its logical start and ends in the ellipsis on its own end edge. A cell shapes at most 4,096 bytes.
- Tasks (spec 013 R13): work reads its job's cancel as `progress.isCancelled` (one atomic load, fiber or compute
  pool); `Task.deliverCancelled = true` lets a cancelled job run to its end instead of dropping its result, and
  holds a bound scope until that is taken; `progress.report(done, total: n)` with the total read as
  `Task.progressTotal`. API change since the first R13 build: a cancelled job's report now comes from
  `Task.takeCancelled()` (all `cancelled == true`), never from `take()`, which returns only live results (law L032).
  Existing calls are unchanged.
- Bidi arrow styles (decision 012): `ArrowStyle.visual` (→ moves right on screen, as macOS's NSTextView) and
  `.logical` (one grapheme in memory order by the text's direction, decision 010). Default per OS, visual on macOS
  (`Conventions.arrowStyle(for:)`); one app-wide preference, `ui.setArrowStyle(to:)` and `ui.arrowStyle`, followed by
  text fields, areas and text views. A held visual arrow sweeps every screen position once and never loops between
  paragraphs of different directions. `CaretWalk.checkVisual` checks such a walk; the editor playground has a
  "Logical arrows" checkbox.
- `uiFrame(ref ui, to:, through: ref rows, for: ref cells)`: one frame for a window holding lists and grids, instead
  of one frame per overload.
- `ui.cellSelected(grid, at: GridCell)`: whether a cell (view row, model column) is selected.
- Grid cursor look: a focused `.rows` grid rings its active row while that row is not selected (nothing selected, or
  the cursor moved off the selection with `setArrowsSelect(false)`).
- Grid type-select: a Space within 1 s of a running `find` prefix extends it ("my file"); a Space with no prefix
  running stays the app's.
- `CaretWalk` in the test kit: the mixed-direction texts and the check that one held arrow visits every caret
  position once and reaches an end (decision 010), for an app's own editor to run on the carets it gives.
- Grid context menu from the pointer: a right click or ⌃-click posts `contextMenu` (x view row, y model column, −1 off
  the cells), first selecting an unselected row or cell alone; a drag held past the top or bottom edge extends the
  selection one row per timed wake.
- macOS: a ⌘ or ⌃ chord whose typed character is not ASCII (Arabic, Russian, Hebrew, Greek layouts) is named by the
  key's character on the current ASCII-capable layout, as AppKit's key equivalents and Chrome do: ⌘S on Arabic is
  `cmd-s`, not `cmd-س`. Plain typing and ⌥ keys are unchanged.
- `PlatformEvent.code`: a key chord's physical key, the platform's virtual key code (macOS `keyCode`), -1 when not
  known; its event line part is `key cmd-s code 1`, written only when known.
- Function keys F1 to F12 on macOS: key events and command chords named `f1`…`f12` (`shift-f2`, `cmd-f5`), by hardware
  code, so they register as `ui.commands` shortcuts and press in UI scripts; one table (`Native.namedCodes`) serves the
  key map, `keyFor`, the driver and the script chord names.
- `ui.selectRange(field, from:, until:)` (UTF-8 byte offsets, clamped to the text and out to grapheme boundaries, caret
  at `until`) and `ui.selectAll(field)` select a text field's or area's text from code, for rename-in-place.
- `ui.setPlaceholder(field, to: Text)`: a hint drawn in the field's `::placeholder` colour while it is empty; it takes
  no room and the AX tree reads it as a child label (no placeholder-value slot yet).
- `Chord.display(chord, mac:)` (`kit.platform`): a chord name as menus show it, "⇧⌘P", "⌘⌫", "⇥", "F2", "⌥←"
  (⌃⌥⇧⌘ order), or "Ctrl+Shift+P" with `mac: false`.
- Version 0.2.0-dev and `Lawh.version()`/`Lawh.buildId()` (`kit.version`, git short SHA, `-dirty`, `unknown` unstamped); dev
  builds suffix the demos' window title, print one stderr line at startup (or with `LAWH_DEBUG`), and every demo takes
  `--version`. `scripts/stamp-build.sh`; a release (`cut.sh`) strips `-dev`.
- Parity scrolling is now timed per event inside each app (`scroll <µs>` with `--log-events`, Lawh and both twins),
  replacing (run − launch) / events.
- `LAWH_DAMAGE_CHECK=1` (macOS): each damage-only frame is also drawn whole and compared; a difference is reported on
  stderr and exits 3 at quit. `scripts/ui-check-macos.sh` runs with it.
- Native parity (spec 016, macOS slice): AppKit and SwiftUI twins of the gallery in `native-twins/macos/`, and
  `scripts/parity-check-macos.sh`, a side-by-side table of perf, look and AX against them. Reports only, no gate yet.
- Text torture suite (spec 008): UAX #14 line breaking (`LineBreaks.find`, LineBreakTest.txt 19,346/19,346 on
  Unicode 18.0.0), en-US hyphenation (`Hyphenation.mark`, soft hyphen, hyphen glyph), `LineFill` with emergency
  breaks, and `PlatformMeasurer` `TextOptions` (align, hyphenate, ellipsis). Failure taxonomy rows B001–B223 each
  have a test or a gap line (`scripts/check-torture.sh`); corpus, geometry goldens, Ahem metrics, a seeded text fuzz
  (`TextFuzz`), the CoreText reference compare (`scripts/coretext-compare.sh`) and `scripts/torture.sh`.
- Laws L020 (text entry points are total), L021 (edits keep the text valid), L022 (layout is linear time), each
  proven by tagged tests.
- UI test kit (spec 014 T7): `UiStep` values, `UiSteps.script`/`parse` step lines, and `ui.run`/`ui.tryRun`/`ui.tape()`.
- UI test kit (spec 014 T8): a live test fails with `appHung` when the app spins on posted events or wakes past
  `UiStart.hangMs` (5 s of CPU time) and is given `quit`; `overBudget`/`hang` tested on real `UiLoop` lines, the tail
  included. `PlatformClock` holds the wall and thread CPU clocks `HandlerBudget` used.
- UI test kit (spec 014 T9): `ui.tree()` gives the whole published tree. The checkbox scene's loop is importable
  (`demos.checkbox`'s `run`), and the gallery T2 and checkbox tests run on `UiTest.live`.
- UI test kit (spec 014 T10): `UiFuzz.run` runs generated steps through a fresh live session with a check after each,
  `UiFuzz.shrink` cuts a failing list down by delta debugging, and the session's replay line goes to `--ui-script`
  (`scripts/ui-fuzz-replay-macos.sh` checks it on a real window). A seeded gallery fuzz runs 3 seeds by default and A6's
  200 under `--nightly`. A click on an element scrolled out of the window now fails with `notFound`, not a panic.
- Release gates `perf` and `perf-native` (`scripts/perf-check.sh`): memory and speed against the ceilings in
  `testdata/perf/budgets.txt`. Headless: 30 gallery runs of 500 typed frames on `UiTest.fake` (peak memory, time),
  `Pipeline.frame` of 1,000 nodes and the input bench. Native: a driven gallery window of 3,103 events (peak
  footprint, wall time, leaked bytes per event). `tools/budget` gains `gallery <runs> <frames> [typing]`.
- Finder's drag operation (decision 015 7b): `ui.dropOperation(e, to: dir)` answers a grid's `dragOver` with move
  when the dragged files are on `dir`'s volume, copy with the "+" when not, ⌥ forcing copy and ⌘ move
  (`PlatformDrag.pick`); `Files.sameVolume(a, as: b)` (kit.platform, `st_dev`). On macOS an in-app drag not yet answered is a
  copy while ⌥ is held.

### Changed
- A text view's current line number is always tinted: the label colour with focus, halfway to the gutter's
  secondary colour without (decision 015 6c).
- A hovered tab gets a faint tint (`--tab-hover`, dark too), as Safari (decision 015 6b).
- Zoom, Window ▸ Fill/Center and other animated frame changes now relayout and present every step, instead of
  showing the old content for ~0.25 s and then jumping (`LawhWindow`, docs/architecture/001-platform-boundary.md).
- A `.rows` grid looks like Finder's list view (visual pass 2026-12-20): no grid lines in the body (alternating rows
  part the rows, the header keeps its dividers) and the selection, and the cursor ring, an inset rounded rect
  (`GridLook.selectionInset` 10 pt, `selectionRadius` 5 pt), one per run of adjacent selected rows. `.cells` grids keep
  their lines. Display-list goldens (grid paint LTR, tree, row looks) updated for it. A `.rows` grid's columns start
  10 pt in and end 10 pt before the content's end (NSTableView's inset style, `GridGeometry.lead`), so the first
  column's text stays on the inset selection; a press in that room takes the first column's row.
- Menus look like NSMenu (visual pass 2026-12-20): rows 22 pt; a `menuItem`'s shortcut is two columns, modifiers
  (class `modifiers`) ending at a fixed-width key column (class `key`), so ⌘O and ⇧⌘R line up by key
  (`Chord.parts` splits a chord); the title sits at the menu's start edge whatever its own direction (an Arabic title
  starts at the left of a left-to-right menu); in a right-to-left menu titles are at the right and shortcuts, read
  left to right, at the left.
- `ImageFiles.decode` on macOS asks ImageIO for the embedded preview first (RAW, some JPEGs) and decodes the image itself
  only when the preview is smaller than the asked size.
- Bayān pin moved to v0.5.7 (same tests, goldens, laws and perf budgets; no source change). Unblocks C callbacks (§18.1) for native drops.
- Text view (decision 014): a tab on a soft-wrapped row reaches the next stop counted from that row's start edge
  (left for LTR, right for RTL), as NSTextView, not from the line's start.
- The grid's public API takes and gives model columns, as its events do: `focusCell`, `scrollToCell`, and a
  `GridSelection`'s active cell and anchor (`gridSelection`, `setSelection`); its ranges stay display columns. The
  display order is identity until column reorder (017 T18) lands, so no caller sees a different number today.
- A key chord bound to a registered command (enabled or not) is the command's, not a focused grid's built-in binding:
  ⌘↑, ⌘↓ or ⌘A bound in `ui.commands` reach the app and the grid does not move (017 R13a).

### Fixed
- `overflow: hidden` clips at the padding box (inside the border), not the border box; a text field clips its text.
  The fake host's `UiFrame.raster` honours `clip` calls, so look goldens show clipped text (`accents-*` redrawn).
- Grid with drags on: a ⇧- or ⌘-press on a row no longer starts a sweep that undoes its extend or toggle. In the drag
  zone it drags the selection; outside it a press-and-sweep adds the rows crossed (Finder).
- macOS: after entering or leaving full screen the window makes its input view first responder again (and itself
  key while the app is active), so a grid or list takes keys without a click first (asked by Dalil).
- Grid scroll bars are overlay bars: no track shows when the rows and columns fit (a palette's list showed both
  bars and cut its last row and shortcut column); the parts demo's palette no longer fills the grid behind it.
- Grid and list: a quick press on another row after a click (or more than 4 points away) is a single click, not a
  double click: no `activate`/`open` on the second row.
- macOS: an in-app drag the app has not answered yet is offered **move** (no "+"), not copy, as Finder.
- Text view in `ui-monospace` on macOS: text SF Mono lacks (Arabic, CJK) falls back as in the system font (SF Arabic,
  PingFang) at its own advances, as Xcode sets it; SF Mono's own fallback (Courier New) spaced Arabic out letter by
  letter. While the view has focus, the caret line's gutter number takes the label colour (visual pass 2026-12-20).
- Grid drop ring (spec 017 R60): inset 2 pt inside the body, clear of the scroll bars and rounded as the selection,
  so the bars and the window edge no longer hide its end side (Finder's).
- A split view in the window root or a column fills the room left (class `split`); it was content-height, its divider
  a short stub.
- macOS: pasting text that starts with U+FEFF kept the BOM: `clipboard()` reads the pasteboard's UTF-8 bytes
  (`dataForType:`), since `stringForType:` drops a leading BOM (Midad). A native test round-trips it through a private
  pasteboard.
- A focused grid or list acts on Return from a real Mac: the native platform sends plain Return (and ⇧Return) as the
  text `"\n"`, which the grid dropped and the list ignored, so `activate` and `open` never fired.
- `ui.setPlaceholder` draws inside its field wherever the field sits: text inputs are their own containing block (no
  `position: relative` needed in the app), and the hint starts at the text's left edge on the text's baseline instead
  of at the field's top-left corner.
- Text view ⌃⌫ deletes only the last scalar of the canonical decomposition (é gives e), as the text field,
  instead of the whole character.
- Grid reveal (`focusCell`, arrows, PageDown, `scrollToCell`) brings the row whole above the horizontal scroll bar,
  and the rows are cut above the bar instead of painting under and below it.
- A focused text view has its caret at byte 0 from focus, so the first arrow moves it instead of only placing it.
- Text view: ⌃⇥ and ⌃⇧⇥ move focus to the next and previous control (as in NSTextView), so the keyboard can leave a view
  whose ⇥ types a tab; `Ui.focusStep(by:)` is the traversal Tab already used.
- Text view ⌘→ and ⌘← go to the line's end and start in memory by its base direction: on `x\tسلام` ⌘→ stayed at the
  Arabic run's start (its visual right end) instead of the line end.
- Text view ↑/↓ on wrapped text use the caret's x in view coordinates, so they land under the caret on right-aligned
  (RTL) lines, both ways, and keep the goal x across several moves.
- macOS typing hides the pointer once per burst instead of a WindowServer call per key, and a plain arrow key no
  longer resets the input view: the 3,103-event run fell from 2,113 to 1,589 ms (A/B, 5 rounds).
- Typing and event handling: a window redraws only the frame's damage over the pixels it kept (the whole window
  before), and the hidden input view keeps one letter instead of up to 256 bytes. Gallery typing per key and the
  3,103-event run, against AppKit's twin, in `benchmarks/runs/2026-12-18-parity.jsonl`.
- macOS: an idle window no longer wakes. CPU over 5 idle seconds fell from 13.3 ms to 0.4 ms (AppKit: 0.5 ms). The accessibility tree now matches AppKit's: one `AXTextArea` for a text area, no title child under a button, labeled scroll bars. Items only Lawh exposed fell from 19 to 2.
- A fast live resize no longer shows the window ahead of its contents: the new frame now waits in one Core Animation
  transaction for the program's frame at that size, as AppKit's own resize does. A fast drag on Midad showed undrawn
  strips up to 149 pt wide in 1–7 frames per drag; now none. A drag past the screen's edge now stops there.
- `shapeRun` on macOS no longer panics `no typesetter` for a very long run (an editor's 860 KB single line): CoreText makes no typesetter past about 10 000 UTF-16 units, so the native host shapes text in pieces of at most 4096 bytes.

- A live resize reflows while dragging: grabbing a window's edge or corner and holding the button no longer shows
  the old frame until release. The macOS back end tracks the resize in its own loop instead of AppKit's nested one,
  so each size comes through `Platform.nextEvent` as a `resize` and is drawn during the drag (gallery: 30 frames
  in a 1 s drag, median 5 ms from the drag event to the frame shown). Apps with their own loop, such as Midad, get
  it with no change. Gate `scripts/driver-resize-macos.sh` drags the gallery's corner with the real pointer.

- A clipped chunk no longer sends glyphs more than two sizes outside its clip, so long scrolled text stays cheap; the output is unchanged.

- The native back end leaks much less per event. The gallery driven through 3,103 events leaked 23.8 MB (7.7 KB an
  event), now 0.56 MB (179 bytes), and peaks at 27 MB, down from 43 MB: the accessibility publisher compares children
  as handles, not a string built per publish; `shapeRun` checks UTF-8 without a decoded copy; a key or `Ui.handle`
  turn builds no name string; window setup drains its autorelease pool (5,000 objects); and the text field's bidi
  and glyph temporaries are bound before use. Midad on the same 6,200-event script leaks 11.2 MB, down from 15.1 MB.

- Headless frames no longer leak about 90 KB each: layout's per-frame scratch arena is freed at the end of the pass,
  and the accessibility tree built for `publish` is freed once published. 30 gallery runs of 500 frames on
  `UiTest.fake` peak at 20 MB, down from 1.39 GB; the nightly gallery fuzz runs 50 seeds a case, up from 20.
- `kit.io` save test S11 expects an `F_FULLFSYNC` flush only on APFS or HFS+, so it passes with tmp/ on another
  file system. New `io.fileSystem(at:)` names the file system holding a directory.
- Kit strings (Edit menu, OK/Cancel, the status bar name, announcements, the progress sheet) are Arabic under `ar`:
  new `src/kit/locales/ar.ftl`, compiled into the kit (`--space` packages now get `Msg.addOverlays`, which
  `Ui.sourceCatalogs()` calls). A pseudo-locale resolves only the source catalog, so `ar-XB` keeps transforming
  English.
- Gallery sections stand 24 pt apart (new `.sections` class in the default look), wider than the 8 pt between
  controls inside one, so a section no longer runs into the next heading. Golden `gallery-en` re-recorded.
- The gallery asks for ticks only while its progress bar shows (now-public `Ui.onScreen`) and motion is allowed, so
  it no longer lays out and paints at the tick rate while idle with the bar out of view.
- A text area asks no caret-blink wakes while its caret line is scrolled out of the area's own view (it tested the
  area's box, not the caret line's row).

## [0.1.0] — 2026-12-18

The first tagged Lawh, a **macOS developer preview** (plan `docs/plans/2026-12-18-010-release-0-1-0.md`): a Bayān
program can open a native macOS window with Lawh's controls, right-to-left text, localization and a responsive UI
thread, and test it headless or through a driven real window. Linux and Windows build and pass the headless suite
but open no window. Built and tested on Bayān v0.5.6. The UI test kit (spec 014, T1–T6) is a preview; its names may
change in 0.2.0.

Licensed under the Islamic Software License, NonCommercial (ISL-NC) 1.2 (`LICENSE.md`): free for personal and
non-profit use; commercial use needs a license from Extrode.

### Added
- UI test kit, preview (spec `docs/specs/014-ui-test-kit/`, T1–T6): `UiTest.live` runs an app on the fake platform
  in the test's thread; `UiSession` finds elements (`el.button("Go")`, `inside`, `nth`), acts (`type click drag
  scroll fill resize press`), checks (`expect(...).named(...)`, `expectWindow(...).golden(path)`) and fails with one
  report per `UiFailure` kind (not found, ambiguous, timeout, bad chord, app exited, over budget, hang, golden
  mismatch), naming the step and the replay line.
- `io.save` on Linux: glibc layouts, `fsync`, and ext2–4/xfs/btrfs/f2fs/zfs/bcachefs/tmpfs count as atomic (decision
  `2026-12-17-006`).
- A `--ui-script` driven window posts `close-request`.
- Responsive UI (spec `docs/specs/013-responsive-ui/`): the UI thread never waits. Handler, layout, draw and commit
  spans are budgeted (`HandlerBudget`, a `budget <name> <ms>ms <phase>` report in development builds); a watchdog
  reports a hang past 2 s with the stuck event and phase (paused while a debugger is attached, `IDebugger`); a busy
  indicator shows after 300 ms. `run.Task` / `serveCompute` run work off the UI thread with drop/queue/replace/
  concurrent policies, view/window/app scopes and critical jobs that hold a closing window behind a progress sheet.
  `io.save` saves atomically (temp beside the target, `F_FULLFSYNC`, rename; symlinks saved through). Lists
  virtualize to 100,000 rows; the text area is a scroll view with a pooled row per visible line and holds 1 MB.
  Input-to-commit latency is traced per input (`PlatformEvent.inputNs`, `latency` trace lines;
  `scripts/driver-latency-macos.sh`). Laws L031–L033 enacted and proven.
- Controls gallery demo (plan `docs/plans/2026-12-13-008-controls-gallery.md`): `scripts/gallery-macos.sh` opens one
  window with every 011 control and an English / العربية / Pseudo switch that changes language live (`Ui.chooseLocale`
  plans from languages the app picks). Strings come from `src/demos/gallery/locales/`; `tests/ui-gallery.test.byn`
  and the native `gallery-switch` case in `scripts/ui-check-macos.sh` check it.
- Localization (spec `docs/specs/012-localization/`, tasks T1–T17, T20–T32): `kit.locale` with BCP 47 tags, CLDR
  plural rules and number formats (generated), fallback chains, a strict Fluent subset parser, run-time catalogs with
  packages and overrides, a message compiler that generates typed accessors (`l10n-gen.byn`, kept fresh by
  `scripts/l10n-check.sh`), XLIFF 2.0 export and import, right-to-left direction and the `en-XA`/`ar-XB`
  pseudo-locales. Controls take `Text` and resolve it late, so a locale change re-resolves every label, name and
  command title. Laws L027–L030 are enacted and proven. T18's real-window check
  (`scripts/driver-locale-macos.sh`) passes. Open: T19 (catalog hot reload, waits on 011 T3p).
- Standard controls, first part (spec `docs/specs/011-standard-controls/`, tasks T2–T9, T11, T12, T14–T17):
  `kit.ui.control` builder with focus, buttons (outlined destructive style), checkbox, text field and area, scroll
  view and standalone scroll bar, split view, icon, image, progress, canvas, status bar, command registry and
  overlays, with the default look, accessibility state (expanded, selected, level, labelled-by) and real-window
  driver checks (`scripts/driver-{button,checkbox,scroll,split}-macos.sh`). The platform split (plan
  `docs/plans/2026-12-12-007-platform-split.md`) moves the AppKit host under `src/kit/platform/macos/`.
- The UI driver's `press` no longer requires a text field: Space on a checkbox or Enter on a button works without
  `force`; `type` and `fill` still do (007 plan actionability table, owner decision 2026-12-12).
- Platform text-editing defaults (spec `docs/specs/006-text-editing-defaults/`): `kit.ui.edit` gives a text field
  every default caret, keyboard, mouse and pointer behaviour of macOS, Windows and GTK from one per-OS binding table
  (174 rows, catalogue in `docs/architecture/005-text-editing-defaults.md`): word, line and paragraph moves by UAX #29
  (`kit.ui.text.Words`, generated from vendored Unicode data), multi-click word/line selection, drag by granularity,
  drag-move, kill/yank, undo, clipboard and PRIMARY, decomposing backspace. `FieldView` draws a field; the caret
  demo now runs on it. Laws L015–L017 (word ops keep clusters, undo restores state, multi-click covers the click)
  are enacted and proven.
- `kit.platform` native backend over Bayān FFI (plan `docs/plans/2026-12-11-004-ffi-platform.md`,
  `src/kit/platform/appkit.byn`): the five boundary calls go to AppKit, CoreText and CoreGraphics directly, so both
  demos open a window with no Swift process. `PlatformOptions` gives the demos one command line (`--size`, `--title`,
  `--snapshot <png> --keys k,…`, `--stdio` for the stand-in host); `scripts/demo-macos.sh` runs without `swiftc`
  (`--stdio-host` for the old path). `scripts/native-check.sh` (with `tools/native/shape.byn` and
  `tools/native/pixel-parity.byn`) checks shaping and snapshot pixels against the Swift host.
- UI test framework (plan `docs/plans/2026-12-11-005-ui-tests.md`, `docs/architecture/004-ui-testing.md`): the
  demos' loops are modules (`src/demos/`); `UiTest` runs one on the fake platform and reads the frames back
  (`tests/ui-caret.test.byn`, `tests/ui-window.test.byn`); headless UI goldens (`tests/golden/ui/`); and
  `scripts/ui-check-macos.sh` drives a real window with posted NSEvents (`--ui-script`, `--log-events`) against
  the snapshot and native goldens (`testdata/native/`)
- The caret demo edits its line (`CaretEditor`, `src/demos/caret/caret.byn`): typing, grapheme Backspace/Delete,
  ⇧-arrow selection drawn across direction changes, ⌘Z/⇧⌘Z undo and redo with typing joined into one step. Tests:
  `tests/demo-caret-editor.test.byn`, `tests/ui-caret.test.byn`, golden `caret-selection`, ui-check `caret-edit`
- Composed typing in the native window (`src/kit/platform/appkit.byn`): keys that type text go to a transparent
  NSTextView, so dead keys (⌥E then E), press-and-hold accents, the emoji picker (⌃⌘Space) and input methods
  work with no callbacks; a `text` event can replace the bytes before the caret (`back`). ui-check drives dead keys
  with raw key presses (`press:<code>+option`) and picker text with `insert:<hex>`; a driven window never activates,
  so the user's typing and pointer cannot reach it
- Fuzzing for the caret demo: `tests/demo-caret-fuzz.test.byn` (seeded random edits with visible and invisible
  characters, editor invariants after every step) and `scripts/ui-fuzz-macos.py` (the same against the real window)
- `HostPresenter` skips a frame with no damage at the size it last sent (the host still shows it); `sent` and
  `skipped` count frames.
- `scripts/check-raster-imports.sh --module <m> --allow <regex>` checks any module's imports the L005 way; `demo-check.sh`
  runs it for `kit.ui.present` (only `kit.platform` added), so the presenter cannot reach `kit.ui.node`.
- First styled window (plan `docs/plans/2026-12-10-003-first-window.md`): `demo/window/` builds a node tree styled by
  `window.css`, runs style, layout and the renderer, and draws through the five platform calls
  (`scripts/demo-macos.sh --demo window`). New `kit.ui.shape` (`PlatformMeasurer`: BiDi-resolved paragraphs shaped once
  by the host, greedy line breaks, glyph runs placed in visual order) and `kit.ui.present` (`HostPresenter`: the
  display list as `fillRect`/`drawGlyphs`/`present`; radii drawn square, glyphs clipped by origin).
  `Pipeline.layoutPass` + `Pipeline.record` split `frame` so text is placed between them (`Pipeline.laidOut`);
  `Renderer.setRuns` replaces only a node's glyph runs. The Swift stand-in host takes `--size WxH` and `--title`.
  `scripts/demo-check.sh` replays the window demo against `testdata/demo/window.txt` and checks its compiled sheet.
- `scripts/check-panics.sh`: builds the programs in `tools/panics/` and checks each caller error panics with its
  message (first: `BidiParagraph.line` with `from > until`), as Bayān 0.4.4 tests cannot assert a panic.
- kit.ui.node tests: `dump`'s walk is held to O(n) by a link-move count (private `dumpCounting`; `depthAt` counts
  into it too), and a slot whose generation reaches `u32` max retires.
- Laws L011 (an idle styler does no style work), L012 (no silent CSS) and L013 (logical properties only), enacted
  and proven by `tests/laws-style.test.byn` and `tests/laws-css.test.byn`.
- Style resolver rule index: a node is matched only against rules keyed by its id, classes or role plus universal
  ones (`Styler.tested` counts them).
- Structural selectors (`:first-child`, `:last-child`, `:nth-child`) read each node's place as recorded by the style
  run instead of walking its siblings per test (`Styler.siblingWalks` counts the walks left).
- `kit.ui.style.Pipeline`: one `frame` call runs style, copies the paint group into the renderer's paint input
  (`Renderer.setDecoration` keeps rect and glyph runs), lays out and records; `Styler.paintChanged`, `Layout.factor`.
- Spec 005 style compiler: `kit.css` compiles a strict CSS subset (logical properties only, nesting, `@import`,
  `@media` for size, colour scheme and reduced motion, `:is`/`:not`/structural selectors, `calc`/`var()`) into
  generated Bayān data, with file:line:column diagnostics, near-miss suggestions and errors for physical, cut and
  not-yet-supported CSS; `kit.ui.style` resolves it at run time with variant-sensitivity marks so state, class and
  condition changes restyle only nodes a selector can see. Tools: `scripts/style-compile.sh`,
  `scripts/check-style.sh`, `scripts/check-style-goldens.sh`, `scripts/check-style-a8.sh`. Laws L011–L013 drafted.
- Node classes (`Table.setClasses`/`addClass`/...), `Length` percent+offset pair and `Layout.setScale`,
  `PaintInput.opacity` (per-node, not group opacity).
- Spec 003 renderer (`kit.ui.render`, `kit.ui.raster`, `kit.ui.testkit`): per-node display list with damage
  (at most 8 disjoint rects), integer software rasterizer over premultiplied BGRA8 with an LRU glyph-mask cache,
  stored-deflate PNG codec, seven golden scenes with a draw-twice check (`scripts/gen-goldens.sh`,
  `scripts/check-goldens.sh`), and an incremental-equals-full test over 300 seeded edit sequences.
- Laws L001–L006 proposed in `docs/laws/` (renderer properties), awaiting enactment.
- Laws L007–L010 (layout: RTL mirrors LTR at any width, idle pass does no work, hit-testing never stale,
  incremental equals full) enacted and proven (`tests/laws-layout.test.byn`, `tests/layout-incremental.test.byn`).
- Spec 004 layout (`kit.ui.layout`): block flow and a CSS flex subset with logical sides resolved per node, a
  3-slot measure cache, incremental passes driven by the node table's marks, absolute and relative positioning,
  paint order and hit testing, `Layout.place` feeding the renderer's rects. Ten golden scenes in both directions
  (`testdata/layout/`), an RTL-mirrors-LTR check, a 40,000-node tall test, and incremental-equals-full over seeded
  edits. Laws L007–L010 proposed, awaiting enactment.
### Changed
- `Ui.handle` and `Ui.passOn` now `uses alloc, console` (budget reports), and `EventKind` gains `wake`,
  `closeRequest`, `quitRequest`; `IPlatformHost` has six new methods. Callers with an exhaustive `switch` on
  `EventKind` or their own host (Midad's kit copy) must add them on re-sync.
- A command that leaves the text unchanged keeps no undo step and leaves redo alone; `setText` carries the text
  revision forward.

- Bayān pin moved from v0.4.4 to v0.5.1 (`scripts/install-bayan.sh`). `kit.platform` reads stdin through 0.5.1's
  `Untrusted` buffer form, and the calls that wait on a host reply (`nextEvent`, `shapeRun`, `PlatformMeasurer.paragraph`
  and `reshape`) now declare `uses suspend`.
- Law L005's Statement now names `kit.ui.render.contract` and forbids any import path from raster to `kit.ui.node` (owner, 2026-12-10). `scripts/check-service-callers.sh` holds `Renderer.render` as the only `Table.service()` caller (decision 2026-12-10-002).
- `Renderer.render` reuses its draw list (`Frame.order`) while the order it is given holds: `Layout.paintOrderStamp`
  moves on each paint order rebuild and `Pipeline.frame` passes it as `orderStamp`; a node gaining or losing input,
  or a chunk turning empty or not, also rebuilds it. 10,000 nodes, one leaf's colour per frame: ~105 µs to ~57 µs.
- Checked, no code change: an idle `Table.service()` / `Renderer.render` frame makes no heap call. Its empty
  lists and the copy of an empty `removedIds` compile to `{NULL,0,0,ctx}` (Bayān 0.4.4 `--emit-c`).
- The display-list and glyph-source types (`Rect`, `Rgba`, `Chunk`, `Frame`, `GlyphSource`, …) moved from
  `kit.ui.render` to `kit.ui.render.contract`, which does not import `kit.ui.node`; `kit.ui.raster` imports only it,
  and the L005 proof (`scripts/check-raster-imports.sh`) now fails on any transitive import path to `kit.ui.node`.
- `Pipeline.frame` re-borders moved boxes with a visited list kept across frames (an epoch per slot), so a frame
  allocates only when the table grew instead of a list of every slot.
- Layout outputs (`borderBox`, `contentBox`, `paddingBox`, `place`, `hitTest`) find each node's window origin and
  hidden-ancestor check once per pass, not per call, so `place` and a missed hit are O(n) (`Layout.anchorWalks`
  counts them; new `Table.shape` tells a tree edit).
- `Renderer.render` takes an optional paint order (`ReadOnlySpan<NodeId>`); without one it draws in tree order.
- `Styler.childrenChanged` re-resolves the subtree of a child only when that child can match an ancestor step with a
  structural pseudo-class, instead of every child subtree whenever the sheet has one.
- `kit.ui.node.Table`: a node with no classes holds no class list (an index into a shared pool, taken on the first
  class, reused after the node is removed); creating 100,000 nodes is about 17% faster.
### Fixed
- A spinner or a field's caret scrolled out of view no longer asks for a wake 4 times a second (`Ui.onScreen`).
- Driven windows: a scripted `resize:` now settles (content at the asked size, program told) before the next line,
  and a late size change no longer jumps ahead of a posted mouse event; a lost scripted event's panic names why it was
  rejected. Behind `caret-tiny-window`'s "lost script line 2" and Midad's out-of-order ui-fuzz flake.
- A driven window waited for a frame that a no-change tick never presents, so a script could end 10–800 s late
  (gallery 40-down/40-up scroll: 797 s → 1 s). `Platform.keepFrame()` tells the host a skipped frame is not owed.
- macOS: a text starting with U+FEFF kept its BOM through CFString (CoreFoundation drops one leading BOM); Midad's
  ui-fuzz seed 111 pasted 13 bytes instead of 16.
- Accessibility: a focused list published two focused nodes; the active row is now the one focused node (the list
  itself when it has no active row).
- Caret demo: deleting an invisible character between two clusters that then merge (🇦 U+FEFF U+0301) left the
  caret inside the merged cluster; it moves to the cluster's start
- `kit.platform`: U+F750–U+F8FF are typed text again (⌥⇧K types U+F8FF); only U+F700–U+F74F, the function keys'
  range, is dropped. A driven window typed any text longer than one UTF-16 unit as `a`; it posts text as a CGEvent
- Window demo: a restyle that changes only text colour (typing `a` toggles the first card's `.accent`) re-places
  that text in the new colour; before, glyph runs were re-placed only for nodes layout moved.
- A `Renderer` handed a second table with the same shape and node count rebuilds its cached paint order: the cache
  key now includes `table.tag`.
- A `Layout` handed a table of another tag (`setStyle`, `setText`, `run`) drops every slot's state and lays that table
  out as a fresh layout would, instead of carrying the first table's styles, caches and boxes into it and stamping
  stale tags; boxes asked for ids of the table it left are empty.
- `0%` and other percent-only zeros (`calc(50% - 50%)`) stay percentages, so against an indefinite size they act as `auto`/`none` as in CSS, not as `0px`; px-only properties (margins, `line-height` lengths) refuse `0%` instead of reading it as `0px` (owner decision 2026-12-10, law L012).
- A `calc()` with a percentage term that cancels (`calc(50% - 50% + 10px)`, `calc(0% + 0px)`) stays percentage-based, emitted as a calc with a 0 percent part, not as points; px-only properties refuse it, and `min()`/`max()`/`clamp()` treat it as mixed units.
- A CSS number over 1e9 in magnitude (`inline-size: 1e300px`, a breakpoint, a `flex` factor) is an error at its
  declaration, not saturated to ~9.2e12 on emission (law L012).
- A CSS rule under `@media` conditions that can never hold together (dark inside light) is an error on each declaration, not dropped silently (law L012).
- Flex: an auto-height column container is as tall as its items' hypothetical main sizes, not their targets (0 before
  §9.7), so its items no longer shrink to their minimum (CSS Flexbox §9.2 step 5).
- Flex: a column item's automatic minimum is its content height capped by its own block size, not that size
  (CSS Flexbox §4.5).
- The caret on an empty line sits at the line's start byte, not at the paragraph start (`CaretStops.lineStart`).
- `min()`, `max()` and `clamp()` of percentages that fold to 0 give `0%`, not `0px` (`min(0%, 10%)`).
- The style compiler de-duplicates diagnostics with a map lookup, not a scan of every earlier one (was O(n²)).
- Custom properties set under nested breakpoints (`min-width: 600px` and `min-width: 900px`) compile, the inner one
  winning where both hold, instead of being reported as overlapping.
- Flex: a column item's content-based flex base size is no longer clamped by its min/max block size (CSS Flexbox
  §9.2), and the scaled flex shrink factor uses the inner flex base size (§9.7 step 4c).
- `Pipeline`: the drawn border width is the gap between layout's snapped border and padding box edges, not the
  width rounded alone, so the ring meets the content inset at fractional scales and origins.
- Renderer: when no paint order is passed (testkit scenes; `Pipeline.frame` always passes one), the tree pre-order is cached and rebuilt only when the table's shape changes; and `Software.draw` finds the
  chunks meeting each damage rectangle through a 32 px grid in one pass; 10,000 nodes, 100 frames: render 13.9 ms -> 5.6
  ms, draw with 8 damaged leaves 57.5 ms -> 13.5 ms (spec 003 R5, R9, R16).
- kit.ui.node: an id from another table is `gone` at every `Table` call instead of naming whichever node holds its slot
  there; `NodeId` carries its table's `tag` (`Table.make(tag:)`), 8 to 12 bytes.
