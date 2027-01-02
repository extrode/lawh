# Changelog — Lawh

What shipped, newest first. One entry per release, not per commit: the git log already records
every commit, and a changelog that repeats it is read by nobody.

An entry is added when `dev` merges to `main` and gets its semver tag. Work that is merged into
`dev` but not yet released belongs in `status/previous.md`, not here.

Format is [Keep a Changelog](https://keepachangelog.com/), versions are semver. Use only the
sections that apply; drop the empty ones rather than leaving them blank.

## [Unreleased]

Draft for v0.9.0.

### Added
- **UI accessibility test matrix**: research on contrast, accessibility and usability checks (`docs/research/2027-01-02-ui-a11y-usability-test-matrix.md`).
- **Headless contrast, accessibility and usability test gates**: `tests/ui-contrast-matrix.test.byn` and `tests/usability-matrix.test.byn`.
- **Coverage & fault-injection tests**: `kit.io` save tests, driver fault-path tests (`tests/driver-faults.test.byn`), and CSS value / XLIFF error-path tests (`tests/css-values-errors.test.byn`, `tests/l10n-xliff-errors.test.byn`).
- **v0.9.0 codebase audit**: three reports, 47 new findings (`docs/audits/2027-01-02-v090-audit/`).

### Changed
- **Contrast check**: `scripts/contrast-check.mjs` also audits see-through focus rings and live accents.
- **Release pipeline**: faster `build-check.sh`, `demo-check.sh` reuses its binaries, and `release-check.sh` links every program (`PDS-01`).
- **Critical jobs** (`API-02`, `CIR-02`): a `.replace` start waits for a running critical job instead of canceling it.
- **Flex overflow** (`LTB-20`): overflowing `space-around` and `space-evenly` start at the start edge.

### Fixed
- **UI contrast**: control colour tokens, focus rings and high-contrast accents across light, dark and high-contrast themes.
- **Accent contrast** (`SCL-002`, `N-01`): text on hovered and pressed accent fills keeps WCAG AA contrast; the default macOS blue keeps black text.
- **Saving on Windows** (`CIR-01`): a failed replace that lost the target keeps the temp file, which may be the only copy.
- **Cut and quit** (`CIR-03`, `CIR-04`): cut keeps the text when the clipboard refuses it, and a quit asked after a close is answered.
- **Date fields and locale** (`N-02`, `N-03`, `N-06`): assistive apps read the segment being edited, arguments cannot break out of their BiDi isolate, and decimals take the plural form of the digits shown.
- **Windows menus** (`PDS-02`): a menu bar set again with only enabled or ticked states changed is rebuilt, so its shortcuts follow.

## [0.8.0] — 2027-01-02

### Added
- **Command Palette** (`feat/command-palette`): searchable command palette control with keyboard navigation and shortcut display.
- **BiDi Input Phase 1** (spec 015): per-paragraph base direction and alignment foundations for text fields and areas.
- **CSS `transition` property** (`feat/css-transition`): style transition parsing, compilation, and runtime interpolation.
- **Per-corner `border-radius` tokens** (`feat/dalil-p3-tokens`): individual corner radius support for sheets, palettes, and custom surfaces.
- **Spell checking** (`NSSpellChecker`): macOS EN+AR spell-check bridge and fake platform backend for headless testing.
- **`GridColumn` `headerInset`**: leading header inset for Finder-aligned column headers.
- **Audit & coverage baseline**: full v0.8.0 codebase audit reports with regression tests (`docs/audits/2027-01-02-v080-audit/`) and dynamic 100% coverage baseline & 12-chunk roadmap (`docs/plans/2027-01-02-coverage-baseline-roadmap.md`).

### Fixed
- **Codebase audit fixes & guards**: API/render/text, style/controls, and laws/platform audit fixes with regression tests (`tests/audit-*.test.byn`).
- **Windows UIA & spike-shell**: fixed `uia-tree.ps1` window wait and `spike-shell` timeout handling.
- **Native perf leak metric**: subtracted startup baseline from `native.gallery-leaked-bytes-per-event`.

## [0.7.0] — 2027-01-02

### Added
- **Windows native window** (spec 022): Win32 window host, Direct2D/DirectWrite text shaping and rendering, WIC image decoding, per-monitor DPI scaling, native title bar with Mica on Windows 11 22H2+ (Windows 10 untested), dark native menus, IME composition, file open/save/folder dialogs, clipboard/drag-and-drop, and UI Automation (UIA) action and text pattern providers.
- **Windows UI and headless test coverage**: cross-compiled Windows gallery checks (`scripts/windows-ui-check.sh`), Arabic RTL switching, Windows UI coverage suite, and headless platform parity tests.
- **Modal/palette scrim and glass tokens**: lighter macOS modal/palette scrim token and reduced-transparency glass fallback for overlays and sheets.
- **Context menu parity**: applied/checked state on tag dots (`ui.menuTags`) in native `NSMenu` and overlay menus, hover-only initial state for pointer-opened overlay menus (`byPointer: true`), and app icons on native `NSMenu` submenu items.
- **Release pipeline speedups**: 8 GiB Bayān cache default, `@serial` annotations with `--jobs 4` test execution, parallel `linux`/`windows` checks, `--static` fast pre-check, and no-op `stamp-build.sh` cache preservation.

### Fixed
- **Codebase audit P0/P1/P2 fixes**: drag/edit state handling, tab-bar and UI control edge cases (label clicks in scrollers, Windows grid Ctrl selection, pointer cancel, Tab in menus), Windows title-bar hit testing, IME focus loss, locale formats, and teardown.
- **Native perf leak**: `platformFields` now slices scripted-event lines instead of allocating per-field strings (`native.gallery-leaked-bytes-per-event`: 226 vs 250 ceiling).
- **Version sync**: `src/kit/version/version.byn` stays in sync with `package.byn` and `README.md`.

## [0.6.0] — 2026-12-31

### Added
- **Accessibility and VoiceOver** (spec 023): full accessibility tree coverage across roles, names, descriptions, states, headings, landmarks/regions, labeled-by relationships, validation errors, and busy indicators (`ui.walk()`, `addAction`, `axActive` on first query, and VoiceOver-verified controls gallery).
- **Live announcements and job speech** (spec 023): `Platform.announce` with urgency levels (`.quiet`, `.next`, `.now`), live labels, status bar announcements, and progress/job speech.
- **Focus management and keyboard completeness** (spec 023 R20–R22, T13): dialogs and overlays focus their first control on open (`focusFirst`), focus is restored on close and never lost (Law L064), grid headers expose keyboard actions, and document tabs support keyboard reorder.
- **Dynamic text scaling and touch/pointer targets** (spec 023 T11, R29): `setTextScale` with 2.0× gallery goldens and expanded 24 pt pointer hit targets.
- **High-contrast and reduced-transparency rules** (spec 023 T9, R25–R27): opaque fallbacks under reduced transparency and increased contrast, high-contrast grid/code look tokens, and an automated contrast gate in `release-check.sh`.
- **Accessibility audit rules in the test kit** (spec 023 T1, Law L063): `AxRules` checks every published tree in fake/scripted tests with tracked `AxExcuse` opt-outs and `L063`/`L064` laws.
- **IME-backed text fields**: `UiField` backed by `StringTextSource` and `TextIme`, with search IME tests and the Dalil rename gallery example.
- **macOS 26 sidebar material**: sidebar material backed by `NSGlassEffectView` on macOS 26.

### Fixed
- **Per-frame accessibility custom-action string leak**: `PlatformAxCustom.join` uses `StrBuf` and `Ui` caches formatted grid-header and tab custom-action strings across frames, keeping headless and native leak budgets green on Bayān 0.5.8.

## [0.5.0] — 2026-12-29

### Added
- A text view's looks (`ui.textLook`, `StyleSpan`) can change the font: a `token-<name>` part takes `font-weight` (a real
  bold now, not a double strike), `font-style`, `font-family` and `font-size`, and `text-decoration-line` for an underline
  or a strike. Carets, clicks, selections and wrapping follow the letters. A size over the row's height is drawn at that
  height, and a line over 64 KB takes no looks (asked by Midad).
- The CSS properties `font-style` (`normal`, `italic`) and `text-decoration-line` (`none`, `underline`, `line-through`),
  for labels too; grid rows take `font-style`. An `ITextShaper` gets italic in its family, before the weight:
  `italic 600 Menlo` (`Native.fontItalic`).
- Standard controls, the first part (spec 020), with the keys and roles of the user's system, in Arabic too:
  `v.toggle(name, for:)` is a switch, `v.choice(name, from: items, as: .segments, for:)` one of several, also as `.radios`
  and `.tabs`, and `v.choices(name, from: items, for:)` joined buttons that each stay down. `c.picked`, `c.setPicked`,
  `c.isPicked`, `c.setItems` and `c.setItemEnabled` read and change them; `Ui` has the same calls.
- **Number fields** (spec 020 R49): `v.number(name, for:, from:, to:, by:, value:, places:)` is a field for a number in the
  format locale's digits and signs, with the system's own arrows. What is typed counts at Return, Tab or when the focus
  leaves, and Esc drops it; a held arrow repeats; numbers in Arabic-Indic and Persian digits are read in every locale.
  `c.number`, `c.setNumber` and `c.setRange` read and set it.
- **Sliders** (spec 020 R40): `v.slider(name, for:, from:, to:, by:, value:, marks:, settled:)`, with the keys of each
  system and turned right to left. `settled` comes once, after a drag or when the keys rest. `c.value`, `c.setValue`,
  `c.setRange`, and `c.setSpoken` for what assistive apps say in place of the number.
- **Level indicators** (spec 020 R80): `v.level(name, whole:)` shows how full something is; `c.setLevelMarks` says where its
  color warns, and with the critical mark below the warning one, little is bad, as in a battery.
- **The Umm al-Qura calendar** (spec 020 R64, R85a): `Calendars` in `kit.locale` has day numbers, weekdays and month lengths,
  and turns a Gregorian day into a Hijri one and back for 1300 to 1600 AH, the same on every system. The month lengths are
  ICU 79.1's (Unicode License V3).
- **What day it is** (spec 020 R85b). `Platform.today()` gives the day in the user's time zone, read from the system each
  time it is asked. Without a window it is the day `Platform.setToday` gave, 1970-01-01 if none.
- **Calendars** (spec 020 R67 to R69): `v.calendar(name, for:, at:, from:, to:, as:)` shows a month to pick a day in, in the
  calendar, first weekday and digits of the user's region, with the keys of each system and turned right to left. The title
  gives way to a choice of the month and a field for the year. `c.day`, `c.setDay` and `c.setDays` read and set it, always
  as Gregorian dates.
- **Date and time fields.** `v.date` is a field with a day in it, whose calendar opens under it, and `v.time` one with
  hours and minutes on the 12- or 24-hour clock of the region. Both are typed and stepped part by part, in the order,
  digits and calendar of the format locale; `Controls` reads and sets the day or `ClockTime`. The gallery shows them and
  the calendar beside the system's own (spec 020 T29 to T31).
- **The first style of a window is about three times faster**: rules for other states and parts of a control are turned
  away before they are read, so the controls gallery's first frame spends 3.5 ms on style instead of 11.
- **A dialog's default button** (spec 020 R73): `c.setDefault(dialog, to: button)`, or `ui.setDefault(overlay, to: button)`,
  gives it the primary look, and Return presses it from every control that has no use of its own for Return. Return in a field
  without a `submit` action presses it too; `ui.setSubmits(field, to: false)` says so on `Ui`. Esc goes first to what the
  focused control holds (an input method's text, a cell being edited), then closes the dialog; on macOS ⌘. does as Esc.
- **Popovers** (spec 020 R14): `v.beginPopover(anchor, for:)`, or `ui.overlay(for: anchor, as: .popover)` on `Ui`, holds any
  controls at another. Its first control gets the focus, Tab goes round in it, and Esc, a press outside or the window losing
  focus closes it and posts `dismiss`. Return in it never presses the default button of a dialog or sheet below.
- **Disclosures** (spec 020 R76, R77): `v.beginDisclosure(title, for:, shown:)` and `v.endDisclosure(part)` hide what is
  seldom needed under a title. A click on it, Space and the arrows open and shut it (Return too on Windows). Shut, what is
  inside keeps its state. `c.isOpen` and `c.setOpen` read and set it; on `Ui`, `ui.disclosure`, `ui.isOpen`, `ui.setOpen`.
- **Combo boxes** (spec 020 R59 to R61): `v.combo(name, from: items, for:, submit:)` is a text field with a list of likely
  answers, which ↓ (F4 too on Windows) and its button open. Its value is the text, `c.text(combo.field)`; the list shows the
  items as given, at most ten high, and highlights the first that starts with the text. `c.setItems` gives others and
  `c.openItems` shows them, to suggest as the user types; on `Ui`, `ui.comboBox`, `ui.setItems` and `ui.openItems`. Assistive
  apps get `menu` and `confirm` (`AxActs.confirm`), as AXShowMenu and AXConfirm.
- **Document tabs** (spec 020 R78, R79): `v.tabs(name, moved:)` and `v.addTab(title, to:, for:, closing:)` are a bar of tabs
  for documents the user opens and closes; without `closing:` a tab has no ×. `c.setTab`, `c.isShown`, `c.setEdited`,
  `c.index` and `c.remove` work on them. The bar, `ui.tabBar` too, now has keys: it is one Tab stop, ← → pick the tab on
  their side (Home and End on Linux), and the menu key posts `contextMenu` from the tab. A drag that ends elsewhere posts
  `tabMoved` once. The × is named in the user's language and is a custom action of the tab (`AxActs.custom`), and closing
  the focused tab gives the focus to the next.
- **Sheets** (spec 020 R70 to R75): `v.beginSheet(name, for:)` and `v.endSheet(sheet, by: words, for:)` make a dialog for a
  short task of the window, below its title bar, with Cancel and the default button in the order of the user's system. It
  opens with the first field focused and its text selected, and in a low window its middle scrolls while the buttons stay. On
  `Ui`: the placement `.sheet`, `ui.cancelButton` and `ui.focusFirst`. A sheet that destroys something, its default button
  taken away with `c.setDefault(sheet, to: Button {})`, opens at Cancel.
- **A search field** (spec 020 R55 to R58): `v.search(name, for:)` has a magnifier, a × that empties it, and Esc, which
  empties it before it closes the dialog around it. It is a `Field`, so it leads a list as any other. `c.setHint(field, to:)`
  changes the words an empty field shows. `ui.searchField` is the same on `Ui`.
- `c.setTip(control, to:)` gives a control its tooltip (spec 020 R81). Tips now follow a change of language, even while
  open; on Windows one also shows when the focus comes by keyboard; and a label or item cut with … has its whole text as its
  tip unless the app gave one.
- **The new controls look as the kit's sheet says** (spec 020 R7 to R9): an app's sheet (`Ui.addSheet`) places and sizes a
  switch, a choice or a menu button, within the kit's heights and smallest width. Anything else it asks for is dropped and
  said once on stderr. `c.setCustom(control, to: true)`, or `ui.setCustom`, leaves the look to the app; keys, focus, value
  and what assistive apps read stay. Buttons, checkboxes and fields, search fields among them, take any rule as before.
- A menu button (spec 020 R30): `v.menuButton(words, for:)` asks for its menu at the press, so one press, a drag and letting
  go over an item runs it; Space, Return, ↓ and ⌥↓ do the same, and assistive apps get AXShowMenu. The action opens the menu
  with `v.beginMenu(from:)`.
- A popup button (spec 020 R20 to R29): `v.choice(name, from: items, as: .popup, for:)` shows the picked item and opens a list
  of them all, for 4 to about 15 items or little room. A press, a drag and letting go over an item picks it in one move; the
  keys are those of each system. Its list makes rows only for what is in view.
- **Assistive apps can press things** on macOS (spec 020 R17): buttons, checkboxes, menu items, switches,
  segments, radio buttons and tabs take AXPress and do what a click does. A control the app draws says what it takes with
  `setAccess(node, to: AxCaps { acts: AxActs { step: true, value: true }, spoken: "50%" })` and gets each act as an `ax`
  event (`press`, `increment`, `decrement`, `menu`, `confirm`, `value` with the text); `spoken` is the value as it is said. `Role`
  gains `popupButton`, `menuButton`, `stepper`, `searchField`, `dateField`, `disclosure`, `level` and `popover`.
- Drawn menus taller than their room scroll (spec 020 R12): by the wheel, by the keys that move the highlight, and while the
  pointer rests on the first or last item in view. An app does nothing for it.
- What a locale settles for numbers and dates (spec 020 R82, R85), from CLDR 49: `Region.of(tag)` has the first weekday, the
  weekend, the 12- or 24-hour clock and the calendar (Umm al-Qura in Saudi Arabia); `Digits.write` and `Digits.read` turn ASCII
  digits into the locale's, "١٢" in `ar-SA`, and back.
- **On macOS, numbers in an app's texts are written by the system** (spec 020 R84, R85), in any locale and with the digits,
  week, clock and calendar the user chose in System Settings; they are read again when the language or region changes. `Ui.formats`
  holds them, `ui.setFormats` gives others, and `Platform.formats()` now returns `LocaleFormats`, never null. Headless and
  driven runs, and other systems, keep the CLDR tables. `Catalogs.resolve` takes the formats as an optional `by:`.
- `ICalendarWords` takes a locale's dates and times apart (spec 020 R83): the order and marks of a numeric date and of a time,
  month and weekday names, the long date, day halves, decimal and group marks. `FakeFormats` answers it, and `IFormats`, from
  CLDR 49 for `en`, `en-GB`, `de`, `ar`, `ar-SA`, `ar-EG` and `he`; `ar-SA` and `ar-EG` text now has their own digits.
- `MarkKind.hidden` hides bytes of a text view's line, such as Markdown's `**`: they take no room and turn no Arabic line,
  while copying, edits and VoiceOver keep them. `.ghost` and `.inlay` marks are now drawn, on wrapped lines too; a click
  on an inlay posts `inlayClick`, with the mark's `id` in `y`. Backspace and Delete beside hidden bytes delete the visible
  text next to them and leave the bytes; out of view, the view asks for the line's marks first and deletes after the next
  frame (say so with `ITextDecorations.hidesText`; the view also knows once it was given a hidden mark) (asked by Midad).
- `ui.setTextBlocks(view, to: blocks)` puts app nodes in blocks between a text view's lines, such as an image under the
  Markdown line that names it (`TextBlock`: the line, the node and a height in points). Each moves with its line through
  scrolling, edits and folds, and stays in place when long lines scroll sideways; Tab reaches the controls in blocks out
  of view and scrolls them in (asked by Midad).
- `ITextViewSource.isolates` (none by default) lays parts of a text view's line out by themselves (`BidiIsolate`: a byte range and a direction): code, links or table cells in Arabic text, with no character added to the source (asked by Midad). `Bidi.resolveIsolated` does the same for a plain text.
- `ui.setControlMetrics(ControlMetrics { … })` fits scroll bars to a coarse host such as a terminal: the shortest thumb, a
  whole step for thumb and drag, a text view bar's width under the pointer, and room for a text area's bar beside its text
  while it scrolls. The defaults change nothing (asked by Harf).
- `ui.setGridDragDistance(grid, to: points)` changes how far a row or header must move before dragging (asked by Dalil).
- `--snapshot-scale 1|2|3` and `NativePlatform.snapshot(…, scale: …)` set offscreen PNG density (asked by Dalil).
- `Platform.fake(events, recordDraws: false)` skips building and recording drawing lines in tests (asked by Midad).
- `v.toggle` adds a settings switch. On macOS it has a compact track, a white oval knob, and the system accent.
  Click, drag, Space, or the horizontal arrow keys work in either reading direction (asked by Dalil).
- `ui.setDisclosureIcons(grid, to: DisclosureIcons { collapsed: …, expanded: … })` draws your own icons for a tree's
  disclosure. They take the arrow's color: right in dark, high contrast and on a selected row; clicks and keys stay as
  they are. `null` brings the arrow back (asked by Dalil).
- `ui.setPathField(field, to: true)`: a text field holding a file path keeps its parts in order. Before, two Arabic names
  next to each other changed places across the `/`. The caret, clicks and arrows follow, and nothing is added to the
  text (asked by Midad).
- `platform.userFormats()` writes dates, times, numbers, amounts, lists and "3 days ago" as the user's Mac does: their
  region, calendar and 12- or 24-hour clock, in your app's language. It follows System Settings while the app runs
  (asked by Midad).
- Images from the clipboard, as PNG: `platform.clipboardHasImage()`, `platform.pastedImage()` and `platform.copyImage(png)`.
  A screenshot copied as TIFF is converted; past 64 MB or 64 megapixels nothing is given (asked by Midad).
- Images dragged from other apps: after `platform.wantImageDrops(on: true)` drag events say `image`, and
  `platform.droppedImage()` gives the dropped PNG. Script step: `drag-enter:XxY@image:<hex PNG>` (asked by Midad).
- `ui.cancelPointer()` ends a press or drag without its action, for a host whose mouse release was lost: no click, no moved
  text, and later moves drag nothing (asked by Harf).
- **Turned text (90°)**: `label` and `button` take `turn: .clockwise | .counterclockwise` for vertical sidebar tabs and
  strip labels (asked by Midad).
- **Responsive grid columns**: `GridColumn.hidePriority` drops lower-priority columns first when a grid narrows (asked by Dalil).
- **Per-row heights in `ui.textView`**: rows with larger fonts or blocks can vary in height without clipping (asked by Midad).
- **Searchable native `popUpMenu`** and off-screen native-menu driver operations (asked by Dalil).
- **Borderless child `NSWindow` popovers** (spec 024 S3): popovers on macOS open in a real borderless child window so they
  extend past the parent window's bounds.

### Changed
- **Live macOS accent colour and demand-driven animations** (spec 024 S1, S2): `PlatformSettings` reads the live
  `NSColor.controlAccentColor` RGB and derives a hue-preserving WCAG AA `AccentPalette`; `AnimClock` drives switch knob
  slides, segmented pill slides, sheet presentation, and overlay scrollbar hold/fade with hover reveal, respecting
  `prefers-reduced-motion` and burning 0% CPU when idle.
- **macOS 26 chrome polish and AppKit parity** (spec 024 S4, S5): flat macOS 26 fills, `:window-inactive` dimming,
  AA destructive red (`#C42B2B` text/icons, `#FF383C` fills), opt-in translucent sidebar material, and an automated
  AppKit parity twin covering every control state and popup size.
- **Faster style resolution**: `RuleIndex` gates `@media` queries with a bitmask and deduplicates consecutive identical
  selector matchers (-85% matcher evaluations on the controls gallery).
- **Shadows and glass** (decision 022): style sheets take `box-shadow` (several, with spread) and `backdrop-filter`
  (`blur()`, `saturate()`). On macOS menus, popup lists, popovers, dialogs, sheets and tips are see-through over a blur of
  the window, with a hairline and a shadow. Under Reduce Transparency they turn solid; under Increase Contrast they are
  opaque with an edge. `--bg-menu`, `--glass-menu`, `--shadow-menu` and the like (`-popover`, `-sheet`) restyle them.
- **More system materials**: `ui.setMaterial(node, to:)` also takes `.window`, `.underWindow`, `.content`, `.header`,
  `.titleBar`, `.menu`, `.popover`, `.sheet` and `.hud`.
- **Split views that collapse** (decision 022): `ui.setSplitLimits(split, to: SplitLimits { … })` gives the panes' least and
  most lengths, which of them collapse when dragged past half their least length or by a double click on the line, and which
  one keeps its length when the window is resized.
- **Control sizes are AppKit's on macOS**: buttons, fields and rows are 24 points high, large ones 28, compact ones 20.
  `--size-control` and the other size tokens change them in a look of your own.
- **Grids on macOS look like the system's tables**: a 28 point header in small type with short dividers, rounded stripes
  set in from the sides. `table::part(row)` and `table::part(header)` take a `block-size`; `ui.setHeaderHeight` sets one
  grid's, and 0 keeps it as tall as a row.
- **The default look on macOS is drawn as AppKit draws it**: its accent colors (all eight), gray borderless buttons,
  popups, segments, check boxes and radios, no change under the pointer, a soft 3-point focus ring outside the control
  or field, pane tabs as centered segments, `selectedContentBackgroundColor` for a focused list's row. An app's own CSS
  still overrides all of it. Measured in `docs/research/mac-look-audit-2026-12-27.md`.
- A style sheet can tell the macOS look with `@media (-lawh-platform: macos)`.
- The calendar's arrow to the month before was drawn garbled; on macOS, scroll bars are a neutral gray and a level has the
  system's green, yellow and red.
- On macOS, buttons, segments and popup buttons write their text in the regular weight, as AppKit does, not medium.
- Grid and table column headers show hover and pressed states in light, dark and high contrast (asked by Dalil).
- The arrows of trees, folded text and submenus are one drawing now: a smooth 1.5-point stroke with round ends, the size of
  the Mac's own. A tree's were made of small squares (asked by Midad and Dalil).

### Fixed
- On macOS, a focused text field keeps a complete 3-point ring when it touches a scroll edge. Disabled search fields
  dim their placeholder and magnifier.
- Text view lines with a look in another font: scrolling away and back no longer shapes them twice, a page or arrow move to a
  line out of view puts the caret by that line's own fonts, and the sideways range follows a font change of the widest line
  out of view. A label's underline or strike goes on under its ellipsis and hyphen.
- A wrapped text view's line over 64 KB: `ui.scrollTo` and cmd-down now show the target's own row; before, it could
  stay off screen.
- The same line no longer jumps under you after an edit, or when rows above the view's top are first laid.
- A text view told of several changes before a frame (`ui.textChanged` called more than once) keeps its cached lines
  and lays only the ones the changes touch, as for one change; before, it dropped them all (asked by Midad).
- Grid icon view with drags on: a plain press on an item's picture or name, then a drag, posts `dragStart`; before, it
  only swept (reported by Dalil).
- An idle window on macOS no longer keeps a little more memory with each wake: about 27 KB a minute at ten wakes a second
  (reported by Midad).
- A hidden or minimized window on macOS keeps one drawing surface, not two: 22 MB less for a 1512 by 945 point window on a
  Retina screen (asked by Midad).
- A visible window on macOS that draws nothing for a tenth of a second counts one drawing surface as its memory, not two:
  59 to 37 MB for a 1512 by 945 point window on a Retina screen. The other is left to macOS, which may take it when memory is
  short; the next frame then draws it whole again (asked by Midad).
- A label's shaped text is freed when the label goes (`Ui.remove`, `Ui.closeOverlay`). Before, about 7 KB
  stayed for each label of 44 letters, so a menu or list opened again and again made the app grow. An app that shapes with
  its own `PlatformMeasurer` gives a paragraph back with `measurer.release(handle)` (asked by Midad).
- `serveCompute`: a job replaced or cancelled while its work runs always reports back, so `Task.isRunning` ends. Before, its
  report could be lost and the app waited for it for good (reported by Dalil).
- A host of your own compiles again: `IPlatformHost` methods beyond the core, such as `formats`, files, menus and window
  state, now have defaults that do nothing (asked by Harf).
- A label wraps, or ends in "…", at the width it was measured at. Before, text up to a pixel too wide stayed on the
  line, and in a terminal, where a pixel is a cell, lost its last letter (asked by Harf).
- Text on the last row is drawn when a row is one pixel high, as in a terminal (asked by Harf).
- `textArea` scrolls to its caret when it takes the focus, not only at the first key (asked by Harf).

## [0.4.1] — 2026-12-26

What Midad and Dalil asked for since 0.4.0, and less memory on macOS. Nothing in the API breaks.

### Added
- `ui.setIconLabelLines(grid, to: 2, by: width)` puts icon-view names on two lines, wider than the picture if you like. A
  name too long for both is cut in the middle of the second, so its ending still shows (asked by Dalil).
- **⇧Return can be told apart from Return.** It is still the text "\n", so a field and a text view start a line as before, but its
  event has `key` "shift-return" and `shift` set, and a command can be bound to it (reported by Midad).
- **A text view's lines can be given their direction, starting side and insets:** `ITextViewSource.shape` answers a `LineShape` for
  a line, so `- [x]` before Arabic text runs right to left, a paragraph has one direction, and wrapped rows hang under
  their item's text (reported by Midad).

### Fixed
- A scrolled list, text area or scroll view whose content gets shorter goes back to what is left. Before, it stayed scrolled
  past the end and looked empty (reported by Dalil).
- A window lets go of its third drawing surface a second after scrolling stops: about 6 MB less at rest for a 720 by 520
  point window on a Retina screen, more for a larger one (asked by Midad).
- A window with a text area no longer keeps a little more memory with each frame on macOS (about 250 bytes per
  scroll event).
- Typing ASCII text on macOS keeps about half as much memory per key: 24 bytes, was 56.
- `ui.textView`: a wrapped right-to-left row that fits only without the space at its end no longer loses its first letters
  at the right edge (reported by Midad).
- The disclosure arrows of trees and grouped lists are visible in dark mode: they follow the appearance and high contrast, as
  other secondary text does. A sheet can color them, `table::part(disclosure) { color: … }` (reported by Midad).
- A blinking caret or a spinner no longer stops when a tick comes a little early, as after an app's own `Platform.wakeIn`
  (reported by Midad).

## [0.4.0] — 2026-12-25

A second way to write an app (`kit.ui.view`), theme changes while running, a first-app guide, faster drawing and many fixes.

### Added
- A guide to writing a first app, `docs/guide/`, its samples checked by `scripts/guide-check.sh`.
- **Changing theme while the app runs:** `ui.setSheet(sheet)` swaps the whole look for another one built into the app.
  Typed text, focus and scroll places stay (decision 020).
- `kit.ui.view`, the first part of the new way to write an app (spec 019): `View<A>` makes controls that say what they do
  (`v.button(text, for: .send)`), `v.action(from: event)` returns what the user asked for, and `Controls` reads and changes
  them through typed handles (`Field`, `Check`, `Button`, `Label`, `Box`, `Dialog`). Beside `Ui`, which stays.
  See `examples/api-l1/`. `Cell<T>` keeps a value shown in several places. Setting what is already so asks for no memory.
  `Keyed<R>` keeps short lists by key, so a row that moves keeps its focus and caret, and `v.rows(…)` is a list that makes
  only the rows in view.
  `v.command("save", as: title, for: .save, by: "mod+s")` gives a shortcut, its menu item and its buttons one action.
  Also scroll views, splits, menus, tips, grids, icons, images, canvases, progress bars, spinners and the status bar.
  The gallery is written with it.
- `Ui.setLead(list, by: field)`: a search field that keeps the focus while the arrows and Return act on its results.
  `Ui.setPlace(node, at:)` moves a control among its neighbours, `Ui.holdsFocus(node)`, `Ui.passFocus(old, to: node)`.
- What porting two real screens to the new API asked for (spec 019 R7c, R16b): `class:` on every `View` control and box,
  `v.beginButton`, `v.commandButton(id)`, dialogs at the top that close on a click outside, lists that open on one click,
  `rows(select:)` for a pane that follows the list, `c.rowsChanged`, tips that say when they close, a leading field that wraps
  and takes Ctrl-N and Ctrl-P, `c.renew(list, to:)`, `c.reveal(list, at:)`, `c.selectAll`,
  `c.setName`, `c.setSpans`, `c.isOpen`. On `Ui`: `setOpensOnClick`, `renewRows`, `revealRow`, `buttonBox`,
  `setClosesOutside`, `setLead(…, wraps:)`. `setName`, `setTruncate` and `setSpans` do nothing when nothing changes.
- `Ui.setShown(node, to:)` and `Ui.shown(node)`, `Ui.remove(node)` (focus inside goes on, and the kit lets go of everything
  in it), `Ui.setTitle(node, to:)` for a label's, button's or checkbox's words, `Ui.setName(node, to:)`, and `Text.same`.
- Tests: `el.role(.button).saying("save")` finds a control by its catalog message, in any language, and
  `ui.expectWindow(to: .tree("testdata/…/window.txt"))` compares the accessibility tree with a text golden.
- Work off the window's thread for the new app API (spec 019 R17): `Jobs<I, O, A>` runs it and hands each result over as an
  action. A job ends with the dialog or box it was started for; a critical one goes on and its result goes to the nearest
  parent left (`orElse`). `ui.settle()` in a live test waits until no job is left.
- Shortcuts can be written `mod+s`, `mod+shift+p`: ⌘ on a Mac, Ctrl elsewhere. `cmd-s` still works. `Chord.of` gives the
  name events use.
- Grids copy and paste: ⌘C puts the selection on the clipboard as rows and tabs, ⌘V posts `paste` with the text;
  `copyTooLarge` comes instead for more than a million cells.
- Live tests check that each frame redraws all it changed (`UiStart.damage`), and `UiFuzz` checks the focus and names after
  every step. Both fail as the new `UiFailure.broken`.

### Changed
- One rule for who gets a key (spec 019 R21, R22): a ⌘ chord or F-key bound to a command is the command's, except a field's
  own editing. A menu item with the chord of a field's editing (⌘⌫, ⌘←, ⌘C) now lets the focused field have it; apps that
  sent such chords back to the field themselves can stop. In a text view a bound ⌘ chord is now the command's, but for
  cut, copy, paste and select all. A `menu` event's `text` tells the chord, "" for a pick with the pointer.
- Text views redraw only what changed: a caret move the lines it left and reached, a typed letter its line. Before, each
  redrew the whole view, 17 to 24 ms in a 2400 by 1700 window (reported by Midad). `Renderer.setCompared` does it for any
  node, by comparing its paint with the last frame's.
- The caret blinks on macOS as in native fields (0.65 s shown, 0.35 s hidden, steady while typing), and in text views, where
  it did not blink on any system. The user's own rate and "Prefer non-blinking cursor" count. Asked by Dalil. A driven
  window keeps it steady, so pictures stay the same.
- Layout takes as long per box however deep boxes sit in one another. Before, each level
  multiplied it: ten rows inside one another measured each box 39,000 times, now 4.
- An opaque fill under a later opaque one is no longer sent to the window, or only its visible part.
- Split panes meet at the divider's 1 point line, as in native apps, and the pointer takes the divider 3 points to each
  side. Before, the divider kept 8 points of empty room between them; the panes share 7 of those now.
- The bars of changed lines in a text view's gutter stand at its outer edge, before the line numbers.
- `AxNode.message` and `PlatformAxNode.message` hold the message id alone, without the package; `Table.messageOf` is gone.

### Fixed
- Memory: an app leaked about 110 bytes for every frame drawn while a control named by the kit's own catalog was on screen,
  a turning spinner's frames too (new since 0.3.1); and a one-line field leaked a little each time it was laid out again.
- A selected grid row's text past the selection's inset kept its old color when the grid gained or lost focus.
- The app layer, from a hostile review: focus never stays on a disabled or hidden control; a click on a control showing its
  tooltip is no longer lost; closing a tip no longer closes a dialog above it; a button disabled while held down doesn't
  fire; what is kept of removed lists, grids, splits and scroll views is let go of.
- Grids, from a hostile review: a rename, a held press, a sweep and a drag stay with their rows when rows come or go; ⌘C
  copies what was selected when pressed; the arrows pass over hidden columns; rows removed at the end leave no text behind
  and the scroll place stays inside what is left.
- Text views, from a hostile review: Page Up and Down move by the rows shown; a click on a very long line lands on the letter
  clicked; a double click on a word's last letter takes the word; ⌘⌫ on a wrapped line stops at its row; keys and clicks that
  come between an edit and its frame meet the new text; wrap turned on or off shows at once; a log goes on showing its last
  line when a scroll bar comes in under it.
- Assistive apps are told a menu item's tick, the active tab, a field's placeholder, that a spinner is busy and that rows of a
  disabled grid or list are disabled; separator lines and spinner dots are no longer read out. Tab scrolls the control it
  goes to into view.
- A label run that is only struck through has its line (found by Midad).
- A number column's title in a grid stands over its numbers, on the end edge (patch from Dalil).
- macOS: a frame that redraws the whole window takes about 1.4 ms of drawing instead of 6 at 1512 × 945 points on a Retina
  screen: windows are drawn into surfaces that take turns, for the memory of one more bitmap.
- A split view inside another one followed a window resize a frame late, so its divider stood in the wrong place until the
  next event. The grip a divider shows on keyboard focus is centered on it.
- A wrapped text view scrolled to its end jumped to the top for one frame at window heights that whole rows fill exactly.
- `ui.setSplitPosition(split, to:)` gives back the position asked for, to 1/64 point.

## [0.3.1] — 2026-12-24

Text input the way the system does it, macOS window features and an editable grid, asked for by Midad and Dalil, and fixes for
bugs in 0.3.0. If you use `ui.textView` in a native window, take this one: 0.3.0 can lose ⌘C, ⌘X and ⌘V there.
Lawh now builds with Bayān 0.5.8.

### Fixed
- Press-and-hold accents in a text view: picking é after holding E left "eé"; it replaces the e now, at every caret, as
  fields already did. In 0.3.0 too.
- Growing or shrinking a grid's selection by a row left the old end's rounded corners drawn in the middle of it. In 0.3.0 too.
- macOS: a drag that leaves the window goes on, and its release outside is told. Before, a selection dragged past the
  window's edge stopped there, and a button released outside stayed pressed for the program. In 0.3.0 too.
- Text views in a native window (`uiHandle(ref ui, from:, to:, through:, as:)`): ⌘C, ⌘X, ⌘V and the Edit menu's items
  now reach the clipboard, a selection held past the edge keeps scrolling, and pointer shapes asked meanwhile are set.
  They went to an empty stand-in while the native shaper held the platform. Also in 0.3.0; there, call
  `uiTextClipboard` for these commands.
- Gutter numbers and marks stood a row off below a line with composed text that had wrapped to more rows.
- A grid's marquee shows over the rows it selects: it had their colour, and seemed to run under them (patch by Dalil).
- The first overlay a window opened took room from the root's other children for part of a frame: a grid beside it
  could get a scroll bar it didn't need, and keep it (found by Midad).
- A drag that went on after the text changed under the held button could stop the program, in text fields (found by
  Midad's fuzz) and in a text view's column drags. The press now moves with its text.
- Publishing the accessibility tree took time with the square of the elements shown; it now grows with their number
  (macOS; patch by Dalil, whose window with a long list used less than half the CPU per pointer move).
- A list, grid, text view or scroll view in a modal takes the room the window leaves and scrolls; it ran past the
  modal's end in a column and squashed the field above it elsewhere. Such a modal stops 8 points from the window's
  edges, and one placed at the top keeps its place (asked by Dalil).
- A grid, text view, list, scroll view or column alone in a split view's pane fills it, and a grid in a column takes a
  share of the room left; they were 2 to 8 points high unless the app's sheet sized them. A grid you give a
  `block-size` in a `.column` needs `flex-grow: 0` to keep it.
- With content under the title bar, dragging a button or a tab up there moved the window too.
- An animated frame change that made a window smaller (zooming back) left it 1 point short of its size.
- Typing in a large window does about 10% less work: matching style rules are merged, not sorted, for each node, and the
  accessibility tree is filtered in place.
- Native menu: ⌘Return ran a ⇧⌘Return item that came first; Return, Esc, arrows and function keys now go to the item with
  the exact chord. Items on such a key without ⌘ or ⌃ (F5, ⌥Esc) get it in a real window too, as in snapshots (macOS).
- Split view: a divider hidden by the sheet (`display: none`) takes no room; before, the kit showed it anyway.
- UI tests failed with `over budget` when the Mac was busy: a handler is now charged its cycles at full speed, not the time
  they took at a lowered clock (macOS). The limit stays 12 ms. `HandlerBudget.spin(ms)` makes a slow handler for a test.
- Entering full screen showed the old, small frame in a corner until the animation ended, and leaving showed the wrong
  lines. The program now draws at the new size first, and the animation uses that frame (macOS).
- Arabic text: the first letter of a label or line could be cut off, and carets, selections and widths drifted from the letters along a run, by about 3 points in 35 letters (macOS).
- `Ui.addSheet`: an app breakpoint that sorted before the kit's switched rules at the wrong width, and rules that react to
  hover or a class on a parent could stop updating.
- Text view: a caret at a fractional place was a point too wide and covered the next letter; ↑ and ↓ along a wrapped line
  shaped the whole line at every key; a selection joined to a caret took the caret's direction.
- A label with an underlined or filled run (`ui.setSpans`) kept old letters on screen when its text changed.
- An app with a task running took 250 turns a second though nothing happened. It now takes one when something happens, or
  every 50 ms (`UiLoop.busyTurnMs`) with a `tick`; `busyCapMs` only runs the waiting fibers.
- A label or a checkbox's inner part made in a removed control's place was still a Tab stop.
- A node made in a removed canvas's place still counted as a canvas, and a canvas's new size reached the scroll range a
  frame late.

### Added
- Grids edit cells in place: `ui.setEditColumn` for renaming as Finder does (Return, F2, a second click, Tab to the next),
  `ui.setCellEditing` for a sheet of cells. `ui.beginEdits` renames several rows at once, each at its own caret. The app
  gets `editBegin`, `editChange`, `editCommit`, `editCancel` and `editNext`, reads `ui.editTexts` and refuses a name with
  `ui.refuseEdit`. Off by default. Spec 017 R21 to R23, R51, R51a (asked by Dalil).
- Scripts and tests: a drag may end outside the window (`drag:60x80--20x-10`, `mouse-move:` and `mouse-up:` too), `fling:DXxDY@XxY`
  scrolls on after the fingers lift, `pan:` keeps its phases in a driven window, and a standard menu item's chord (⌘Q, ⌘H,
  ⌘M) does headless what it does in a window: Quit gives `quitRequest` or `quit`, the others a `menu-role` call line, no `key`.
- Text views tell an assistive app how text is drawn: the colours and underlines of the app's styles and marks on screen
  are in the attributed string and the style ranges (macOS). Spec 018 R19c (asked by Midad).
- `ui.popUpMenu`: the system's own context menu on macOS, from a `MenuBar`'s entries, with submenus, ticks, disabled items
  and pictures; a pick comes as `control command <id>`. `MenuBar.addItem` adds items no command stands behind. It gives
  false where the system has no menus. Spec 011 R31 (asked by Dalil).
- `ui.textLog`: a read-only text view that keeps its own text, for command and build output. `appendLog` and
  `appendLogLine` add at the end, coloured if asked; the oldest lines go past a limit; the last line stays in view until
  the user scrolls up. A window whose text views are all logs passes `NoTextSource {}`. `ui.setFollowEnd` does the
  following alone, for any text view. Spec 018 R4a (asked by Dalil).
- Blank rows between a text view's lines, or above the first: `ui.setGaps(view, to: [TextGap { after:, rows: }])`, so two
  texts side by side stay level. No numbers, no carets, and the text is untouched (asked by Midad).
- Folds in `ui.textView`: `ui.setFolding(view, on: true)`, the app's ranges from `ITextDecorations.folds`, a chevron in
  the gutter and a `…` box on a folded line, both posting `foldToggle`, and `ui.foldsChanged`. Hidden lines take no room
  and carets pass them; line numbers, marks, events and accessibility keep the text's own lines (asked by Midad).
- `MarkKind.line` in `ui.textView`: a mark whose look's background fills every row of the lines it touches, empty ones
  too (asked by Midad).
- `ui.setMaterial(node, to: .sidebar)` shows macOS's frosted sidebar behind a node, in place of its background. Where the
  window can't show it (snapshots, other systems) the sheet's background stays (asked by Dalil).
- **A spinner in a grid cell**: `CellStyle.busy` draws the three dots in the cell, in place of an empty text or at the
  end beside one. Only the dots are drawn again at each step, and a cell out of view asks for nothing.
- `uiFrame(ref ui, to:, as: ref app)` draws lists and grids in one frame when one struct gives both rows and cells; two
  frames a turn drew, presented and published the accessibility tree twice (reported by Dalil).
- An ⌥⇧-drag in `ui.textView` selects a rectangle: one selection per display row, and the earlier ones go. An ⌥-drag,
  which adds columns to them, now goes by display row too on wrapped lines (asked by Midad).
- `font-family` applies to labels, fields and grids, not only text views: a label with the class `mono` now draws in the
  system monospaced font, `table.code { font-family: ui-monospace }` sets a whole grid, and a changed family shapes
  the text again (asked by Dalil, who wrote the label part).
- `font-weight` is drawn: the default look's buttons (500), strong labels, titles and headings (600) were in the regular
  weight until now, so their texts are slightly wider. A `font-family` list takes its first installed font, and the
  system font when none is. `Platform.shapeRun`'s `family` takes both, as in "600 Menlo, monospace"; `ITextShaper` gets
  the same string.
- Text view: changed-line bars. `ITextDecorations.gutter` is now asked, for the lines in view, and each `GutterMark` is
  a bar between the line numbers and the text, or with `isAbove` a wedge where lines were removed; looks `added`,
  `changed` and `removed` (asked by Midad). It needs the gutter shown (`ui.setLineNumbers`).
- `LabelSpan.strike`: a line through a run of a label's text (`ui.setSpans`), for an old name (asked by Dalil).
- `ui.setImageScale(image, to: scale, at: x, by: y)` and `ui.imageScale(image)`: image zoom. At 1 one picture pixel is
  one screen pixel; in a scroll view the point given, or the view's middle, stays in place; null gives the image back
  to the sheet (asked by Dalil).
- **Two-finger swipe between pages** (asked by Dalil): `EventKind.swipe` now also comes for macOS's default "Swipe
  between pages: scroll with two fingers", when nothing under the pointer scrolled sideways by it; it comes from
  `Ui.handle` or `uiHandle` as the fingers lift, and only while the user has the setting on. **Changed:** its `x`, `y` are
  now the pointer (`x` was -1 or 1): read the direction from `key`, `left` for Back. A `scroll` event says where in the
  gesture it is (`PlatformEvent.phase`). Headless step `pan:DXxDY@XxY`.
- `ui.setSplitPosition(split, to:)` puts a split view's divider at a position in points, also before the first frame.
- Content under the title bar (macOS): `PlatformOptions.contentUnderTitle`; `Platform.titleBar()` gives the height covered and
  the box of the window's buttons, all 0 in full screen; `ui.setWindowDrag(node)` moves the window from a node, and a double
  click does what the user set for title bars. Controls in it keep their presses. Demo: `demo/title-bar/`.
- `table::part(cursor)` sets how a row grid marks its active row while it is not selected: a fill, a width per side
  (`border-inline-start-width: 3px` alone makes a bar), a color and corners. The default is a frame 1 point wide, as Retina
  screens showed before, and now light enough to see in dark mode.
- Input methods show the text they compose, underlined at every caret, in text fields and text views, and open their
  candidates at the caret; so do dead keys, press-and-hold accents and the emoji picker (macOS). An app that draws its own
  text tells the place with `Platform.setTextCaret`, gets `marked` events, and drops marked text with `Platform.endComposing`.
- `textInput.textview::part(gutter) { padding-inline: … }` sets the space around line numbers, and the current line's tint
  now covers the gutter and the margin after the text.
- One `uiFrame(ref ui, to:, from: source, as: decorations, through: rows, for: cells)` draws text views, lists and grids in
  the same window; `NoTextDecorations`, `NoRows` and `NoCells` stand in for a kind it has none of.
- `uiTextCommand(ref ui, as: .moveToBeginningOfLine, for: view, to: ref p, through: ref source)` runs any `EditCommand` in
  a text view, for an app's own keys, menu or palette.
- `ui.textBox(view, at: offset)`: where a place in a text view is on screen, and its row's direction, for completions or a
  hover card.
- `ui.textOffset(view, at: x, by: y)`: the other way round, the place of the letter under a point; null off the text.
- macOS: changing the window's title, its unsaved mark or a menu item's state no longer keeps memory each time, and a menu
  bar set again builds only the menu that changed, or none.
- `ui.setTabWidth(view, to: 2)` sets a text view's tab width, 1 to 16 spaces.
- `ui.setPointer(node, to: .hand)` shows a pointer shape over a node; `PointerShape.hand` is new.
- `Platform.chooseFile(save: false, folders: true)` lets the open panel take folders too.
- Windows: the whole headless suite builds and passes, and runs before every release (`scripts/windows-check.sh`). Safe
  saving (`kit.io.save`) works there: links are followed, and a replaced file keeps its attributes, access list and
  creation date. `Files.sameVolume` compares real volumes.
- `ui.setTabEdited(tab, to: true)` marks a tab with unsaved changes: a dot where the × is, until the pointer is on the tab,
  and "edited" for VoiceOver. `ui.tabEdited(tab)` reads it.
- Submenus in drawn menus: `ui.submenuItem(text, to: menu)` posts `submenu` when its menu is wanted, and
  `ui.openSubmenu(for: item)` opens it beside the item for the app to fill. Hover, →, ← and Return work as in macOS menus,
  mirrored right to left.
- `Platform.typeOf(path)` gives a file's type and all it conforms to (macOS). `Platform.services()` now also lists services
  that take file names, such as Send File To Bluetooth Device, and `PlatformService.takes(type)` says which to offer.
- `PdfFiles.join(paths, to: path)` joins images and PDFs into one PDF, as Finder's Create PDF does (macOS).
- Docs: a task's big result, returned in an `Arc`, reaches the UI thread without a copy (`TaskDone`).

### Changed
- **Breaking:** Lawh builds with Bayān 0.5.8. The driver's `IHost` is now `IDriverHost`: 0.5.8 has a built-in `IHost`.
- Text view: two selections that only touch stay two, so replacing every `ab` in `abab` replaces each. A caret touching a
  selection still joins it.
- Text view: with wrap on, Home, End, ⌘← and ⌘→ go to the ends of the row on screen, not of the whole line.
- In a drawn menu the pointer moves the highlight, so only one item is ever lit (it was one for the pointer and one for the
  keyboard).
- `ITextDecorations` methods may read the disk (`uses fs`), so an editor can mark find matches in a file it does not hold
  in memory, in the same frame.

## [0.3.0] — 2026-12-23

0.3.0 is about the text view and daily use. An editor can now highlight, scroll, copy huge selections and show find
marks in `ui.textView`; the grid gets icon view, group headers and VoiceOver; apps receive the files Finder opens and
keep a file's metadata when they save. Assistive apps can read `ui.textView` on macOS; nobody has worked a day in it with
VoiceOver yet. Still a macOS developer preview: the API can change in any 0.x release. Needs Bayān v0.5.7.

### Breaking and behavior changes
- **BREAKING:** `ITextViewSource` methods may now `uses fs` (a rope that reads files by reference, Midad A8), so `uiFrame`/`uiHandle` and the text-view calls through them `uses fs`: apps with a text view declare `uses fs` on their frame and handle functions.
- **BREAKING:** a shifted chord is named by its base key: `shift-cmd-]`, before `shift-cmd-}`. Apps that match the old
  names must change them. Under Arabic-AZERTY ⇧⌘D and the U.S. ⇧⌘] now share a name; `PlatformEvent.code` tells them apart.

### Added
- `MenuBar.addFullScreen()`: Enter Full Screen ⌃⌘F in the View menu, done and titled by macOS (standard role `full-screen`;
  asked by Midad).
- `ui.setRowIcons(grid, to: points)`: a picture before the first column's text in list and tree rows, from
  `ICells.iconImage` (asked by Dalil).
- `TextEditRequest.command`: for a delete, the command that asked (backward, forward, word, line), so an app can group
  undo by it (asked by Midad).
- Highlighting in `ui.textView` (asked by Midad; spec 018 T15, T16): `uiFrame(…, as: ref decorations)` paints the app's
  `ITextDecorations`: `styles` colour the text, `marks` draw highlights (find matches), underlines, squiggles and boxes.
  Each laid line is asked once; `ui.decorationsChanged(view, from:, until:)` asks again for the lines it names, and edits
  shift what is kept until then. `ui.textLook(view, "function.method")` gives a look's id: the sheet's
  `textview::part(token-function-method)`, falling back to `token-function`, then the text. The view's own colours
  (background, text, caret, selection, current line) now come from the sheet too, so it follows the dark theme.
- Copy, cut and paste in `ui.textView` use the system clipboard: ⌘C, ⌘X, ⌘V, the kit's Edit menu items, and
  `uiTextClipboard` for an app's own. Text of any length moves in pieces, with no string per copy
  (`Platform.beginClipboardText`, `openClipboardText`); a source takes a paste over 1 MB in pieces with `editLarge`.
- Text views speak to assistive apps: the node says length, selections, caret line and visible range, and
  the view pushes a mirror of its text, at most 1 MB around the viewport of a larger source, updated by range
  (`Platform.publishText`, `PlatformAxText`). `AxCaps.placeholder` and `AxCaps.search` for any text input. Nothing is
  built while no assistive app is on. On macOS its element answers text, lines, ranges,
  boxes and position in UTF-16 from the mirror (018 T20b), posts value and selection changes with what moved, and lets
  a client set the selection and the focus (`ax range` and `ax focus` events), before a mirror or outside it too.
- Scrolling in `ui.textView` (asked by Midad, spec 018 T13): scroll bars that drag and page (none shown when all fits; on
  the left in a right-to-left view), a sideways wheel and sideways caret reveal with wrap off, and a selection or
  line-number drag held past an edge scrolls on by itself. `Ui.scrollOffset(view, horizontal:)` and
  `Ui.scrollTo(view, at:, by:)` take a text view too. The text now stops with its last line at the bottom.
- Files the OS asks an app to open (asked by Midad): `EventKind.openFiles`, paths from `PlatformEvent.files`. Finder's
  double click and Open With, a drop on the Dock icon, `open -a`; the files that launch the app too. Command-line files
  stay the program's own arguments and never come twice. Headless step `open:<path>`; `demo/open-files`.
- `Files.keepMetadata(old, to: made)`: a save by rename keeps permissions, access list, extended attributes (Finder
  tags) and creation date. `Files.hidesContents(path)`: a file macOS shows as empty while it still holds compressed
  contents (the `install -C` bug). macOS; elsewhere both are false.
- `Ui.addSheet`: add a compiled app `Sheet` after the kit's rules. An app's CSS is compiled at build time (`tools/style/compile.byn`)
  into a `Sheet`; its rules go after every rule the window has, so an app rule wins where the two tie and a later call beats an
  earlier one, and every node is styled again by the next frame.
- Styled label runs (plan 012 item 12, asked by Dalil for search matches and ANSI colours): `Ui.setSpans(label, to: spans)`
  with `LabelSpan` (`kit.ui.shape`): a byte range of the label's text in its own `fg` colour (alpha 0 keeps the label's),
  over a `bg` fill, `bold` (a second strike, as the grid's `strong` span) or `underline`. The style follows each glyph's
  source bytes, so a run survives wrapping, bidi reordering (it may show in pieces) and an ellipsis cut (a middle cut
  remaps it to the shown text). Ranges are clamped to the text, empty and inverted ones are dropped, the first wins
  where two overlap; an empty list clears them, as does new text. Grid cells keep their `ICells.spans` (`CellSpan`).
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

### Fixed
- ⇧→ and ⇧← past the end of a line select the next one letter by letter when it runs the other way; an Arabic line after
  an English one was selected whole, then given back letter by letter. Fields and text views.
- The driver crashed reading some grid rows (`value out of range` in `macWalk`).
- Docs: the headless suite is not run on Windows for a release, and does not build there now; the README said it passes.
- Accessibility publishing makes no strings for a grid that did not change: the native gallery's leak per event fell from
  1,592 to 201 bytes, its peak footprint from 31.9 to 29.1 MB.
- `overflow: hidden` clips at the padding box (inside the border), not the border box; a text field clips its text.
  The fake host's `UiFrame.raster` honours `clip` calls, so look goldens show clipped text (`accents-*` redrawn).
- Grid with drags on: a ⇧- or ⌘-press on a row no longer starts a sweep that undoes its extend or toggle. In the drag
  zone it drags the selection; outside it a press-and-sweep adds the rows crossed (Finder).

## [0.2.0] — 2026-12-20

0.2.0 is the release Lawh's first real apps run on: Dalil, the file browser, and Midad, the editor. Most of it is
what they asked for: a data grid that draws only the visible cells over an app's data, a text view an editor can
sit on, drag and drop with Finder, a native menu bar and menus at a point, tabs, tooltips, window modes (frame,
appearance, floating, notifications), a grid styled from the sheet so it follows dark mode, and tasks that report
progress and cancel cleanly. The UI test kit gets the parts 0.1.0 left for 0.2.0 (steps, replay, hang checks,
fuzz), and memory, idle CPU and live resize are measured against AppKit's own twin of the gallery. Still a macOS
developer preview: the API can change in any 0.x release. Needs Bayān v0.5.7.

### Breaking and behavior changes

- **Tasks:** a cancelled job's report comes only from `Task.takeCancelled()` (all `cancelled == true`); `take()`
  returns only live results (law L032). Calls written for 0.1.0 are unchanged; code written against a 0.2.0-dev
  build that read cancelled reports from `take()` must move to `takeCancelled()`.
- **Custom shapers:** `ITextShaper.shape` and `IPlatformHost.shape` take a font family
  (`shape(text, at: size, for: family, rtl:, to:)`); `Platform.shapeRun` takes an optional `family:`.
- **Grid header sort:** a plain header click sorts at the release, not the press, so a press can start a column drag.
- **In-app drags default to move:** a drag the app has not answered yet is offered move (no "+"), not copy, as Finder.
- **Window tabbing off:** macOS automatic window tabbing is off, so the Window menu has no Show Tab Bar, Show All Tabs
  or Merge All Windows. `PlatformOptions.windowTabbing = true` brings them back.
- **Grid focus ring room:** a focused grid leaves 2 points past its last row, so its ring no longer covers that row.
- **`.rows` grids look like Finder's list view:** no grid lines in the body, an inset rounded selection, and columns
  that start 10 pt in (`GridGeometry.lead`).
- **Command chords win over the grid:** a chord bound in `ui.commands` (enabled or not) goes to the app, not to a
  focused grid's built-in binding (⌘↑, ⌘↓, ⌘A).
- **⌘ and ⌃ chords on non-Latin layouts** are named by the key on the current ASCII-capable layout: ⌘S on Arabic is
  `cmd-s`, not `cmd-س`. Plain typing and ⌥ keys are unchanged.
- **Pseudo-locales** resolve only the source catalog, so `ar-XB` keeps transforming English now that the kit has an
  Arabic catalog.

### Added

#### Data grid (spec 017)

- `ui.grid(to:, from: columns, by: rowHeight, as: .rows | .cells)` over an app's `ICells` source; it draws only the
  visible cells. Sort header, keys, mouse, activate and multiple selection; `ui.cellSelected(grid, at:)`; the grid's
  API takes and gives model columns, as its events do. One `uiFrame(ref ui, to:, through: ref rows, for: ref cells)`
  serves a window holding lists and grids.
- Columns (T17, T18): drag a header divider to resize (`GridColumn.minWidth`, `maxWidth`), double-click it to fit,
  drag a header to reorder (never across the frozen boundary); `columnResize` and `columnMove` events;
  `ui.setColumnHidden`, `ui.columnOrder`, `ui.columnWidth`. `ui.setGridHeader(grid, shown: false)` hides the header
  and `GridColumn.fill` fits the last column to the width, for a headerless palette or source list. All mirrored
  right to left.
- Look from the sheet (T13): row fill and text, stripes, lines, header, selection (focused and not) and hover come from
  `table::part(row | row-alt | cell | header | selection | selection-inactive | hover)`, so dark mode, high contrast
  and an app's own rules apply live. `ui.setRowHeight` and `ui.setGridFont` zoom a grid live; `ui.setClass(node, as:,
  to:)` changes a class live. Lawh CSS takes `border` and its logical side shorthands (`border-block-end: none`).
  Look goldens include a grid in light, dark and high contrast. Row height derives from the font size when `ui.grid(…, by:)` leaves it out
  (20 at 13 points), so `setGridFont` alone rescales rows; a given height wins.
- Row looks and styled spans (T13a): `ICells.rowLook` with the kit looks `proposed`, `unchanged`, `conflict`,
  `hidden` (opacity 0.5) and `cut` (0.42, fainter than hidden), app looks through `ui.setRowLook`, and `ICells.spans` marking `.match`,
  `.strong` or `.danger` byte ranges that stay right through bidi and an ellipsis cut.
- Tree rows (R59): `ICells.depth` and `treeState`, an indent and NSOutlineView's disclosure chevron; → / ← and
  ⌥→ / ⌥← post `expand` / `collapse` or move to child and parent; mirrored in RTL; AX reads level and disclosure.
- Cells in bidi (T14): each cell is its own paragraph, shaped natively run by run, so Arabic joins and mixed text is in
  visual order. Middle truncation (`GridColumn { truncate: .middle }`) keeps a file's start and extension, as Finder.
- Context menu: a right click, ⌃-click, ⇧F10 or the menu key posts `contextMenu`, selecting an unselected row first;
  a right click on the header posts `headerMenu`. `ui.rowRect(grid, at:)` places a menu under the row.
- Cell tooltips (`ICells.tooltip`, also the cell's AXHelp), a cursor ring on an unselected active row, type-select that
  takes a Space within 1 s, and edge autoscroll while a drag selection is held past the top or bottom.

#### Text view (spec 018)

- `ui.textView(to:, as: .document | .area | .singleLine)` over an app's `ITextViewSource`: a line cache over a window
  of lines, selections, editing requests, UAX #14 wrap, long lines in chunks, marked text (IME), and its painted parts.
- Font from the style (R7): `::part(text) { font-family: ui-monospace; font-size: 12px }`, with `ui-monospace`,
  `system-ui` and named families; `ui.setFont(view, family:, size:)` sets it from code.
- Line numbers and gutter (R26): `ui.setLineNumbers(view, on: true)`, `ui.gutterWidth`; a press on a number selects
  the line, a drag selects by lines, and `gutterClick` is posted. `ui.setLineMarks` draws info, warning and error dots
  and breakpoint tags that stay on their lines through edits.

#### Drag and drop (spec 017 R60)

- Grid rows drag out after a 3-point move (`ui.setGridDrags`, `dragStart`, `ui.beginDrag`), native on macOS with file
  URLs for Finder. `ui.setGridDragZone(grid, to: .anywhere | .selected | .selectedOrName(col))` (default
  `.selectedOrName(0)`) says where a press arms a drag; elsewhere it sweeps a Finder-style marquee.
- Drops: the macOS content view takes Finder's files and the app's own drags (`dragEnter`, `dragOver`, `dragExit`,
  `drop`, `dragEnd`), answered with `ui.acceptDrop`, which draws a drop ring and autoscrolls at the edges. Script steps
  `drag-enter:`, `drag-over:`, `drop:`, `drag-exit`, `drag-end:` drive it headless.
- Finder's drag operation: `ui.dropOperation(e, to: dir)` answers a drag with move on the same volume, copy (+) on
  another (`Files.sameVolume`); ⌥ forces copy, ⌘ forces move.

#### Menus, tabs, tooltips, overlays

- Native menu bar (spec 011 R20): `MenuBar` and `ui.setMenuBar`, items from `ui.commands`, the HIG's App, Edit and
  Window menus from the kit in English and Arabic. On macOS an `NSMenu` whose key equivalents run each command once.
  Headless lines `menu-bar`, `menu-state`, `menu <id>` and step `menu:<id>`. Windows and GTK: not yet.
- Menus at a point: `ui.overlayAt(area, as: .menu)` places a menu as AppKit's context menus go, flipped at the edges
  and mirrored in RTL; NSMenu's keys (arrows, Return, Space, type to select, Escape); `ui.menuItem(…, by: chord)`
  shows its shortcut. Lists post `contextMenu` as grids do, and `ui.rowRect(list, at:)` gives a row's rect.
- Tab bar (spec 011 R22): `ui.tabBar`, `addTab`, `setActiveTab`, `removeTab`, `tabs`; close ×, overflow by shrink then
  scroll, drag to reorder; `tabSelect`, `tabClose` (× or middle click), `tabMove`; mirrored right to left.
- Tooltips (spec 011 R21): `ui.setTooltip(node, to:)` after about 1 s at rest, published as AXHelp. Hover clears when
  the pointer leaves the window. `Platform.seconds()` gives the tick clock.
- `ui.setOverlayPlacement(box, to: .top, by: 8.0)` puts a palette a fixed offset below the window's top, as VS Code's
  quick open; `.anchored` is the old placement.
- Menus lay out in their titles' direction: mostly Arabic titles right to left, mostly English left to right with
  Arabic items at the left too, a tie by the UI locale (`Bidi.menuRtl`); `ui.setMenuDirection(menu, to:)` forces it.
  The native menu bar follows the same rule. Arabic menu names match macOS's (Edit تعديل, Hide Others إخفاء الأخرى).
- Menu icons and ticks share one start-edge column, shown when any item has one: `ui.menuItem(…, icon:)` (an
  `addImage` id) and `ui.setMenuItemIcon(item, to:)`.
- A hovered tab gets a faint tint (`--tab-hover`).

#### Window, platform and files

- Window calls (spec 010 R6a): `Platform.windowFrame()` / `setWindowFrame` and `PlatformOptions.origin` to reopen a
  window where it was; `setAppearance(.system | .light | .dark)`; `notify`, `requestAttention`, `setBadge`;
  `setFloating(on:, allSpaces:)` and `setOpacity`. Fake backends record each.
- Split view collapse: `ui.setCollapsed(split, pane:, to:)` and `ui.collapsed`, restored by dragging the divider, as
  NSSplitView.
- Files on the clipboard: `p.copyFiles(paths)`, `p.pastedFiles()`, `p.clipboardHasFiles()`, `p.clipboardChanges()`,
  so Finder's ⌘C and ⌘V work both ways.
- Images off the UI thread (spec 011 R6a, R6b): `ImageFiles.decode` down-samples JPEG, PNG, HEIC, GIF, TIFF and RAW
  through ImageIO (embedded preview first), `ImageLoader` runs it as a cancellable task per node, `ImageFiles.icon` and
  the `FileIcons` LRU cache (512) give NSWorkspace icons. `ui.removeImage(id)` frees a picture; `ui.imageCount`,
  `imageBytes`, `imageOf`. `Platform.backingScale()` turns points into pixels.
- Keys: F1 to F12 as `f1`…`f12` chords; `PlatformEvent.code`, the physical key code; `Chord.display` ("⇧⌘P", or
  "Ctrl+Shift+P" with `mac: false`).
- Fields: `ui.selectRange(field, from:, until:)`, `ui.selectAll(field)` and `ui.setPlaceholder(field, to:)`.
- Kit strings in Arabic under `ar` (`src/kit/locales/ar.ftl`): Edit menu, OK/Cancel, announcements, the progress
  sheet.
- `io.fileSystem(at:)` names the file system holding a directory.
- File context-menu actions (spec 011 R23–R26): `Platform.appsToOpen(path)` and `openWith(paths, app)`,
  `share(paths, at:)` (the share picker), `services()` and `performService(name, paths)`, `tags(path)` and
  `setTags(path, …)` (Finder tags), and `ui.menuTags`, a row of Finder's seven tag colour dots.
- `scripts/bundle-dev.sh` wraps a built binary in an ad-hoc signed `.app` with a bundle id, so notifications work in
  dev runs.

#### Tasks and text

- Tasks (spec 013 R13): `progress.isCancelled` (one atomic load), `Task.deliverCancelled = true` to let a cancelled job
  finish and hand its result to `takeCancelled()`, and `progress.report(done, total: n)` read as `Task.progressTotal`.
- Bidi arrow styles (decision 012): `ArrowStyle.visual` (default on macOS, as NSTextView) and `.logical`, one app-wide
  `ui.setArrowStyle`, followed by fields, areas and text views; a held arrow never loops between paragraphs.
  `CaretWalk` in the test kit checks that one held arrow visits every caret position once.
- Text torture suite (spec 008): UAX #14 line breaking (19,346/19,346 on Unicode 18.0.0), en-US hyphenation,
  `LineFill` with emergency breaks, `TextOptions` (align, hyphenate, ellipsis), a seeded text fuzz and a CoreText
  compare. Laws L020 (text entry points are total), L021 (edits keep the text valid) and L022 (layout is linear time).

#### Testing, versions and gates

- UI test kit (spec 014 T7–T10): `UiStep` values and `UiSteps.script`/`parse`, `ui.run`/`tryRun`/`tape()`; `appHung`
  when an app spins or wakes past `UiStart.hangMs`; `ui.tree()`; `UiFuzz.run` and `shrink` with a replay line for
  `--ui-script`; `ui.middleClick` and the `middle-click:` step. A click on an element scrolled out of the window
  fails with `notFound`, not a panic.
- `Lawh.version()` and `Lawh.buildId()` (`kit.version`); dev builds show the version in the demos' titles and every
  demo takes `--version`.
- `LAWH_DAMAGE_CHECK=1` draws each damage-only frame whole too and reports a difference (`ui-check-macos.sh` sets it).
- Release gates `perf` and `perf-native` (`scripts/perf-check.sh`): peak memory, time and leaked bytes per event under
  the ceilings in `testdata/perf/budgets.txt`.
- Native parity (spec 016): AppKit and SwiftUI twins of the gallery and `scripts/parity-check-macos.sh`, timed per
  event inside each app. Reports only, no gate yet.

### Changed

- Menus look like NSMenu: 22 pt rows, shortcuts in two columns lined up by key (`Chord.parts`), titles at the menu's
  start edge whatever their own direction.
- Zoom, Window ▸ Fill/Center and other animated frame changes relayout every step instead of jumping after ~0.25 s.
- Text view tabs on a soft-wrapped row count from that row's start edge, as NSTextView (decision 014).
- Gallery sections stand 24 pt apart (`.sections`); golden `gallery-en` re-recorded.
- Bayān pin moved to v0.5.7 (C callbacks for native drops).

### Fixed

- **Memory:** a `--ui-script` run no longer leaks the strings its parse built (gallery 334 → 198 bytes per event).
- **Grid:** overlay scroll bars (no track when everything fits); a quick press on another row is not a double click;
  Return activates a focused grid or list on a real Mac; reveal brings a row whole above the horizontal bar; the drop
  ring is inset clear of the bars; press-and-sweep selection works with drags on.
- **Text view:** ⌃⌫ deletes one scalar of the decomposition; ⌃⇥ and ⌃⇧⇥ leave the view; ⌘→ / ⌘← go to the line's end
  and start in memory; ↑/↓ keep the caret's x on RTL and wrapped lines; the caret is at byte 0 from focus; text SF
  Mono lacks (Arabic, CJK) falls back to the system fonts at their own advances; the current line's gutter number is
  always tinted, dimmer without focus.
- **macOS window:** after full screen the window takes keys again without a click; an idle window no longer wakes (5 s
  idle CPU 13.3 ms → 0.4 ms; AppKit 0.5 ms); the accessibility tree matches AppKit's (Lawh-only items 19 → 2); live
  resize reflows during the drag, waits for the program's frame at each size (no undrawn strips) and stops at the
  screen's edge; pasted text keeps a leading U+FEFF; `shapeRun` no longer panics on runs past about 10,000 UTF-16
  units.
- **Speed and memory:** a window redraws only the frame's damage; typing hides the pointer once per burst (3,103-event
  run 2,113 → 1,589 ms); the native back end leaks 179 bytes an event, down from 7.7 KB (peak 43 → 27 MB); headless
  frames no longer leak about 90 KB each (30 gallery runs peak 20 MB, down from 1.39 GB); a clipped chunk stays cheap
  on long scrolled text; the gallery ticks only while its progress bar shows (now-public `Ui.onScreen`), and a text
  area stops caret-blink wakes while its caret line is scrolled out.
- `ui.setPlaceholder` draws inside its field on the text's baseline; a split view in the window root or a column fills
  the room left; `kit.io` save test S11 expects `F_FULLFSYNC` only on APFS or HFS+.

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
