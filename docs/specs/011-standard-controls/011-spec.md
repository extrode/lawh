# 011 — Standard controls and the control model
Status: draft
Created: 2026-12-11

Inputs: owner decisions 2026-12-11 (built-in controls like HTML's, plus tools to make new ones; Neon-agreed design;
"the default controls look elegant, beautiful, yet sleek and fast"); Neon critiques `tmp/controls/neon-n1.out`,
`tmp/controls/neon-n2.out` (brief `tmp/controls/neon-brief.md`), both reads agreeing on every point below except
where Open questions says otherwise.

## Problem
A developer writing a simple Lawh app today has no button, label, checkbox or list to use: the kit has the layers
under controls (node table with roles and state flags, layout, styles, text, accessibility bridge) and exactly one
control, the text field, which is not yet attached to the node table. Demos draw rectangles and text by hand (the
007 acceptance scene's buttons and status line), so every app re-solves focus, keyboard, accessibility and look, and
none of it is tested once for everyone. Midad and the planned file browser are blocked on the same gap.

## Goals
- A developer builds a form, a list view and an editor window from built-in controls only, with no hand-drawn parts.
- Each built-in control is behaviour (state, keyboard, pointer, focus, accessibility) plus a default look that can be
  restyled or replaced without re-implementing the behaviour.
- A developer can make a control Lawh lacks, at two levels: composing existing controls, or a low-level control with
  its own measuring, painting, input and accessibility.
- One code API for building UI; the future markup is a syntax for the same API, not a second one.
- The default look is elegant and quiet, and fast: measured frame and input budgets hold for every control.
- The first wave (M2) is the set Midad and the file browser need; the rest follows in M3.

## Non-goals
- Pixel copies of each OS's native widgets (no Aqua or WinUI look-alikes).
- Wrapping native OS controls, except where named: the macOS menu bar and the OS open/save file panels are native
  (owner, 2026-12-11).
- A general data-model framework for collections (one count + item builder is enough).
- The markup language itself (Bayān's feature; this spec only requires that markup lowers onto the one API).
- Windows and Linux looks or behaviours beyond what the per-OS behaviour maps already cover (spec 006).

## User stories
- As an app developer, I want a label, text field and button that work and look right with one line each, so that a
  simple app takes minutes.
- As an app developer, I want to restyle a built-in control (colour, radius, spacing, parts) without losing its
  keyboard and screen-reader behaviour.
- As a control author, I want the same building blocks the built-ins use, so that my control is as accessible,
  testable and fast as theirs.
- As a user of a Lawh app, I want controls that look calm and modern, follow my OS's dark mode, accent colour, text
  size, contrast and reduced-motion settings, and respond with no visible lag.
- As a screen-reader user, I want every control announced with its role, name, value and state.
- As a Lawh maintainer, I want every control checked by the UI driver, so that a regression fails a test.

## Requirements
Control model
- R1 Every built-in control has a behaviour part (state, keyboard, pointer, focus, accessibility) that is usable on
  its own, and a default look that can be restyled through styles or replaced as a whole.
- R2 A control's look is described by named parts (for example a slider's track and thumb) that styles can target,
  plus the shared interaction states: hover, pressed, focused, disabled, selected, checked, expanded, loading.
- R3 Custom controls at two levels: (a) composition of existing controls, (b) a low-level control supplying its own
  measuring, painting, input handling and accessibility data. Both use the same API surface the built-ins use, except
  for hooks listed in a register of internal hooks (OS integration such as IME, popups, the macOS menu bar); each
  register entry names why it is internal and the condition for making it public.
- R4 One building API for UI in code. Any future markup lowers onto the same calls; no second API exists.
- R5 App state reaches controls and user input reaches the app without the app rebuilding unrelated parts of the UI;
  updating a list keeps the identity, focus, caret and IME state of the items that remain.

Standard set
- R6 M2 set: label, button, checkbox, text field, text area, scroll view (with scroll bars), split view, separator,
  icon (vector, distinct from raster image), image, virtualized list, status bar (a composite: container plus labels
  and controls), progress (determinate and indeterminate), canvas (a region the app paints itself, receiving the raw
  key, text, pointer and scroll events inside it and taking part in focus order), scroll bars usable on their own
  against an app-owned scroll model (the app sets content size, visible size and offset; the bar reports the offset
  the user asks for and accepts an app-adjusted offset back without visible jitter). Also in M2, with the shared
  overlay/popup facility they need (owner, 2026-12-11, for Midad's single-file editor): menu bar (native on macOS),
  context menu, dialog/alert, native open/save panels.
- R6c Field scrolling (2026-12-21, Dalil's ask): a single-line field scrolls horizontally to keep its caret in its
  content box (4 points from the edge, never past either end of the line) when typing, arrowing, after
  `selectRange`/`selectAll` and on a drag past the edge (the caret follows the pointer; no timed autoscroll); without
  focus it shows its start, the right edge for right-to-left text. Hit testing maps through the scroll; the field
  clips at its padding box (`overflow: hidden`).
- R6b Label truncation (2026-12-21, Dalil's ask): `white-space: nowrap` with `text-overflow: ellipsis` keeps a label
  on one line cut with "…" at its end; `ui.setTruncate(label, to: .end|.middle|.none)` overrides the CSS, `.middle`
  keeping the start and the end, the extension whole when it fits (grid's `Truncation.middle` cut).
  `ui.shownText(label)` gives the text as drawn. `white-space: nowrap` alone keeps one line, uncut, its overflow
  clipped at the label's box; `ui.setTruncate(label, to: .auto)` follows the sheet again.
- R6a Image files (2026-12-20, Dalil's ask): `ImageFiles.decode(path, at: w, by: h)` (kit.platform) gives RGBA8
  premultiplied pixels of a file down-sampled (never up) to fit `w` by `h`, upright by its EXIF orientation, or an
  error (`size`, `open`, `decode`, `unsupported`). macOS decodes with ImageIO's thumbnail call straight at that size
  (JPEG, PNG, HEIC, GIF first frame, TIFF, RAW); no side exceeds `ImageFiles.maxSide()` (4096), so a huge file is
  never decoded whole; a file's embedded preview (RAW) is used when it is at least that size. It is a plain function, safe on the compute pool. Elsewhere, and with `stub`, a stand-in reads a
  PNG's size and gives flat grey. `ImageLoader` (kit.ui.control) runs it as a task (`ImageDecodeWork` on
  `serveCompute`), one load per image node (a new one cancels the old), bound to a view's `TaskScope` (closing it
  drops the loads), and `apply` adds each picture and sets it on its node, freeing the node's previous one. `ui.removeImage(id)`
  frees a picture; its id is never reused and a node still showing it draws nothing.
- R6a+ `Platform.backingScale()` gives device pixels per point (1.0 headless): apps multiply a node's points by it for the sizes they pass
  to `decode` and `icon`.
- R6b File icons: `ImageFiles.icon(pathOrType, at: px, byType:)` is NSWorkspace's `iconForFile:` or
  `iconForContentType:` (a UTI, else a filename extension) drawn at `px` pixels from the best representation; the
  stand-in is a flat square. `FileIcons` (kit.ui.control) stores each (key, size) once in the window's image store,
  at most `limit` (512) of them: the least recently used is freed past that, and `clear` frees all.
  QuickLook thumbnails (PDF, video) are not built: `QLThumbnailGenerator` answers through an ObjC block.
- R7 M3 set: menu (non-native), dropdown/combo, tooltip, radio, toggle, slider, link, tabs, toolbar, virtualized
  tree, virtualized table, filterable list popup.
- R7a Every control passes a key chord it does not use on to the focused owner, and control events reach the app
  through the platform's one event queue, tagged with the control they came from.
- R8 Lists, trees and tables are virtualized: memory and per-frame work grow with the visible rows, not the total.
- R8a (Dalil, 2026-12-20) A list row takes a context menu as a grid row does (017 R39): a right press, ⌃-press, ⇧F10
  or the menu key posts `contextMenu` from the list (x the row, -1 below the rows; y 0, -1 below the rows), a press on
  an unselected row selecting it alone first; `ui.rowRect(list, at: row)` places a menu under the row.
- R9 A command registry shared by menus, toolbars, buttons and key bindings: one place holds a command's enabled
  and checked state and its shortcut label.
- R10 Focus: tab order, arrow-key movement inside groups (toolbars, tabs, menus, radio groups), focus trapped in a
  modal dialog and restored when it closes.
- R10a (Dalil, 2026-12-20) An overlay is placed from its anchor (a modal on the window root in the middle of the
  window) or, with `ui.setOverlayPlacement(box, to: .top, by: points)`, a fixed offset (8 points by default) below
  the window's top edge, centred across it and growing down, the same in RTL: a command palette drops from the top as
  VS Code's quick open does.

Menu bar
- R20 The app's menu bar is built from its commands (R9): menus holding items that name a command (title, chord,
  enabled and ticked state from the command), separators and submenus, plus the kit's App, Edit and Window menus
  (macOS HIG) titled in the user's language. A pick runs its command once; a chord an item owns runs it once and never
  also reaches the window as a key (AppKit's key equivalents come first; a disabled item still owns its chord and does
  nothing). Edit items with no app command run as their chord in the focused control. The menus take the window's
  language direction. Native on macOS (`NSMenu`); headless as call lines and a `menu:<id>` step; Windows and GTK later.

- R21 Hover and tooltips (asked by Dalil, D5): `:hover` follows the pointer to the node under it and its ancestors,
  is cleared when the pointer leaves the content, and a move that changes no hovered node draws nothing.
  `ui.setTooltip(node, to: text)` shows a tip after the pointer rests on the node about 1 s (at once within 0.5 s of
  the last tip closing), below the pointer, flipped and shifted to stay in the window, mirrored right to left; it
  closes on move-out, press, key, scroll and focus loss. The text is the node's AXHelp.
- R22 Tab bar (asked by Dalil, D5): `ui.tabBar(to: parent)`, `addTab(title, to: bar, at:)`, `setActiveTab`,
  `removeTab`, `tabs`. A tab (role tab, AXSelected when active) holds its title and a close × the look shows on the
  active and the hovered tab (Safari, Finder). Tabs share the bar and shrink to a minimum width, then the strip
  scrolls (a scroll over the bar; making a tab active brings it into view). A click selects and posts `tabSelect`,
  the × or a middle click posts `tabClose` (the app removes the tab), a drag moves it and posts `tabMove` (`x` new
  index, `y` old). Order and hit tests are logical, so a right-to-left bar mirrors. ⌘⇧[ and ⌘⇧] are app commands.
  `setTabEdited(tab, to: true)` marks unsaved changes (asked by Midad): a dot in the ×'s place, the × back on hover, and
  "edited" in the tab's accessible name.

File context menus (asked by Dalil, 2026-12-20): native entries an app merges into its own drawn menu for files.
`Platform` gives the data and does the act; the menu, its titles and "Other…"/"Tags…" are the app's. Fake and scripted
backends write each as a call line and answer from `setFileAnswers`; Windows and GTK give empty lists (todo).
- R23 Open With: `appsToOpen(path) -> List<AppRef>` (name: the localized display name, path, bundle id, `isDefault`),
  the default app first, each app once (NSWorkspace `URLForApplicationToOpenURL:`, `URLsForApplicationsToOpenURL:`).
  An app's icon is `ImageFiles.icon(app.path, …)`. `openWith(paths, as: app.path)` opens them with it
  (`openURLs:withApplicationAtURL:configuration:completionHandler:` with no handler: asynchronous, no blocks needed).
- R24 Share: `share(paths, at: rect)` shows `NSSharingServicePicker` below `rect` (window points) in the content view.
- R25 Services: `services() -> List<PlatformService>` (name, file types, send types) lists the Services that take files
  by type or by name, as the
  pasteboard server lists them (`pbs -dump_pboard`); `performService(name, for: paths)` runs one on a private
  pasteboard of file URLs (`NSPerformService`). Limits: names are the English (`default`) titles, a Service turned off
  in Keyboard settings may still be listed. `typeOf(path) -> FileType` (its UTI and all it conforms to) and
  `PlatformService.takes(type)` say which to offer for a file, as Finder does.
- R26 Tags: `tags(path)` and `setTags(path, as: tags)` read and write Finder tags (`NSURLTagNamesKey`); the seven
  colours are `PlatformTags.colors()`. `ui.menuTags(to: menu)` adds Finder's row of seven colour dots to a drawn
  menu (named, keyboard reachable as items); picking one posts `menuTag` from the row, `x` the index. `applied: tags`
  ticks the dots of the tags a file has.
- R27 Create PDF: `PdfFiles.join(paths, to: path)` writes images and PDFs, in any mix, as one PDF (PDFKit, loaded at the
  first call). A plain function for a task's work; it fails with `PdfError`, naming the file at fault, and then leaves
  `path` as it was. macOS only.
- R28 Content under the title bar (asked by Dalil): with `PlatformOptions.contentUnderTitle` the content fills the window
  and of the title bar only its buttons show. `Platform.titleBar()` gives the height covered and the buttons' box in
  window points, all 0 in full screen from the frame drawn for entering it. Nothing up there moves the window but a node
  marked with `Ui.setWindowDrag`: a press moves it, a double click does what the user set for title bars. Controls and
  canvases inside keep their presses. macOS only.
- R29 Image scale (asked by Dalil): `ui.setImageScale(image, to: scale)` sizes an image from its picture, 1 being one
  picture pixel per screen pixel, over the sheet's size; null returns it to the sheet. In a scroll view the point given
  (`at:`, `by:`, window points), or the view's middle, stays in place as far as the scroll range lets it, both ways of
  writing. A label run may be struck through (`LabelSpan.strike`), the line crossing the small letters' middle.
- R30 Window materials (asked by Dalil): `ui.setMaterial(node, to: .sidebar)` shows the system's sidebar material in place
  of the node's background, within its clip, and null takes it away. The node has the class `material` while it shows,
  and grids inside have clear rows and headers. A window that shows no materials keeps the sheet's background. Its
  corners are square. macOS only.
- R31 Native context menus (asked by Dalil): `ui.popUpMenu(menu, at: rect, to: ref p)` pops up a `MenuBar`'s entries as the
  system's own menu under `rect`, with submenus, ticks, disabled items and 16-point pictures, and no shortcuts.
  `MenuBar.addItem(title, as: id)` gives items no command stands behind, `MenuBar.addTags(as: id, applied: tags)` the row
  of tag dots (a pick is `<id>.<index>`). A pick is one `control command <id>`; closing it
  gives nothing. False where the system has no menus, and the app draws one. The program waits while it is open, so
  submenus are filled before. macOS only.

Accessibility
- R11 Accessibility data is modelled as capabilities (toggle, value, range, expand/collapse, selection, position in a
  list or tree, labelled-by), not per-role special cases; every built-in control exposes the ones its role needs.
- R12 Every built-in control has a role, a name and the right capabilities on macOS (VoiceOver) — checked through the
  UI driver's accessibility walk; speech itself checked by hand once per control and recorded.

Look and speed
- R13 One Lawh look, defined by design tokens (colour, type scale, spacing, radius, elevation, motion), that follows
  the OS system font, light/dark mode, accent colour, text size, increased contrast and reduced motion.
- R14 The default look is reviewed before it ships: a design language document with the tokens and each control's
  states, rendered as golden images, approved by the owner. A control without an approved golden set does not ship.
- R15 Speed budgets, measured per control on the reference Mac and stored with machine and commit: input to updated
  frame, frame time while animating, first frame of a window holding the M2 set, memory per control and per visible
  list row. A run past budget fails.
- R16 Motion is short and purposeful; with reduced motion on, state changes are immediate.

Testing
- R17 Every control ships with headless tests of its behaviour, golden images of every state in light and dark, and
  a UI-driver test on a real window (keyboard, pointer, focus, accessibility walk).
- R18 A sample app built only from the M2 set (a form, a list of 10,000 rows, a status bar) runs as a demo and in the
  driver suite.

## Acceptance criteria
- R1/R3: Given the built-in button, when its default look is replaced by a custom one, then keyboard activation,
  focus and its accessibility role and name are unchanged (driver test). A composed control and a low-level control
  built in a test both pass the same driver checks as a built-in.
- R4: The sample app (R18) is written in the one API; the register of internal hooks lists every non-public hook a
  built-in uses.
- R5: Given a focused text field with a caret and an open IME composition inside a list, when another row is added
  or removed, then the field keeps focus, caret and composition.
- R8: Given a list of 1,000,000 rows, memory and frame time match a list of 1,000 rows within the budget tolerance.
- R10: Tab and shift-tab visit every focusable control in order; closing a dialog returns focus to where it was.
- R12: The driver's accessibility walk of the sample app shows role, name and capability values for every control.
- R13/R14: Golden images exist for every M2 control in every state, light and dark, increased contrast; the owner has
  approved the design language document.
- R15: The budget run passes on the reference Mac; a deliberately slowed control fails it.

## Law candidates
- LC1 For every built-in control and every replacement of its look, its keyboard behaviour, focus behaviour and
  accessibility role, name and capabilities are unchanged (R1, R3).
- LC2 After any sequence of list updates, every item that remains keeps its identity, focus, caret and IME state (R5).
- LC3 For every list size, per-frame work and memory are bounded by the visible rows plus a constant (R8).
- LC4 After any sequence of dialog opens and closes, focus returns to the control focused before the first open
  still present (R10).

## Open questions
- Q1 Speed budget numbers (R15): **decided 2026-12-11 (owner): measure first.** A budget run is built and run, the
  measurements go to the owner, and the owner sets the numbers before any control's budget is enforced.
- Q2 Reactive layer timing (R5): the two Neon reads differ. One: ship M2 with retained nodes plus callbacks and add
  fine-grained reactive bindings in M3. The other: reactive bindings from the start. For /plan, after a probe of how
  Bayān expresses closures that capture state.
- Q3 Who designs the look (R14): **decided 2026-12-11 (owner): Claude drafts** the design language and tokens,
  Neon critiques, golden images show every state, the owner approves before a control ships.
- Q4 The builder API's exact form depends on Bayān syntax for trailing blocks and closures (R4); for /plan.
