# 011 — Tasks
Plan: ./011-plan.md

Every control task ships the plan's three test kinds (headless `UiTest`, goldens light/dark/high contrast, driver run
on a real window) unless it says otherwise. Goldens of the default look wait for T3's approval. Law numbers: the
plan's "law 020-023" are L023-L026 here, since L020-L022 are the 008 text laws (enacted 2026-12-11).

## M2
- [ ] T1 Budget measurement run — files: `tools/budget/`, `scripts/budget-macos.sh`, `budget/` — covers: R15 — done when: the run completes on the reference Mac and the numbers go to the owner; nothing enforced
- [x] T2 Style and node prerequisites: part column + `::part(name)`, contrast guard + `Pipeline.contrast`, text colour and size reach glyph runs, roles comboBox/tooltip/menuBar/group/canvas (approved 2026-12-11) — files: `src/kit/ui/node/node.byn`, `src/kit/ui/style/` — covers: R2, R13 — done when: headless tests for `::part`, contrast guard, label run colour following dark mode; laws 011 and 012 pass
- [ ] T3 Design language: `011-design-language.md`, `tokens.css`, `controls.css`, golden state sheets per M2 control (light, dark, high contrast); accent/text-size probe; `PlatformSettings` + AppKit read of dark, contrast, reduced motion — files: `docs/specs/011-standard-controls/`, `src/kit/ui/control/look/`, `src/kit/platform/` — covers: R13, R14, R16 — done when: Neon critiqued, owner approves document and sheets, accent/text-size option chosen; demo follows OS dark and contrast in a windowed check
- [ ] T3p Theme playground: a run-time `Sheet` builder in `src/kit/css/` (today the run-time compile yields only the emitted source text), `Styler.replace(sheet)`, a once-per-second content check (Bayān 0.5.1 has no file mtime API) kept alive by `Ui`; `driver/look --theme <file.css>` compiles, swaps the sheet without restart, keeps the last good sheet and shows the first diagnostic in the status bar — files: `src/kit/css/`, `src/kit/ui/style/`, `src/kit/ui/control/ui.byn`, `driver/look/` — covers: R13 — done when: editing the theme file restyles the running driver within ~1 s, a bad file keeps the old look and shows file:line, fake-platform tests for load/change/error
- [x] T3d Outlined destructive buttons per design doc 5.2 (owner decision 2026-12-12) — files: `src/kit/ui/control/look/controls.css`, `look-gen.byn`, `tests/golden/look/button-*`, `accents-*` — covers: R13 — done when: destructive and destructive primary are outlined in all four modes and every accent, goldens regenerated, check-look passes
- [x] T3k Kit parts the look needs (owner decision 2026-12-12): a `focus-ring` node per layer (design 3.8, 4.4), checkbox `box`/`mark` parts and a drawn tick, progress `segment` and the `spinner` (5.13, 5.2 loading), split `grip`, modal `scrim` (5.16), per-side borders (status bar top line, 5.12); controls.css then uses them instead of the closest equivalents listed in `work/todo.md` — files: `src/kit/ui/control/`, `src/kit/ui/render/`, `src/kit/ui/style/`, `src/kit/ui/control/look/` — covers: R13, R14 — done when: each part renders in the look goldens, the closest-equivalent todo lines are closed, idle frame still requests no ticks
- [ ] T3f Look follow-ups left open when T3 look landed ungated (owner, 2026-12-12; gate list in `tmp/011/t3l-report.md`): menu `.shortcut` stays `text-secondary` on a highlighted item (5.15 wants `on-accent`); dialog actions gap 20 px, not `space-6` (5.16); text area grows 2 px on focus (5.4/5.5); list lacks `padding-block: space-2` and rows are 20 px, not `size-row` 28 (5.11); status bar separators unstyled (5.12); golden states missing: button loading/quiet hover-pressed-disabled/destructive pressed/primary disabled, area hover/disabled, list pressed/disabled rows, menu pressed and destructive highlighted, progress indeterminate, label heading; `driver/look` closes its menu during setup so it never shows; `textArea` class `area` has no break-check — files: `src/kit/ui/control/look/`, `tests/look-*`, `tests/golden/look/`, `driver/look/` — covers: R13, R14 — done when: each item fixed or its golden added, gate passes on `tmp/011/t3l-criteria.md`; runs after T3d and T3k
- [x] T4 `kit.ui.control` core: `Ui`, parent-explicit builder, row/column, `EventKind.control`, `Platform.post`, `ui.handle`/`ui.frame`, hover + default arrow pointer (todo :106); label, separator — files: `src/kit/ui/control/`, `src/kit/platform/platform.byn` — covers: R1, R3, R4, R5, R6, R7a — done when: plan step 4 tests pass (pointer shapes on recorded `setPointer`, unused chord returns false, posted event carries its source)
- [ ] T5 Focus model; button — files: `src/kit/ui/control/focus.byn`, `button.byn` — covers: R1, R6, R7a, R10 — done when: plan step 5 tests pass; driver click and key each give one `press`
- [ ] T6 Accessibility capabilities end to end; checkbox — files: `src/kit/ui/node/ax.byn`, `src/kit/platform/ax.byn`, `tools/driver/expect.byn`, `checkbox.byn` — covers: R6, R11, R12 — done when: law 019 extended and passing; `toBeChecked` flips on click and Space; `axTree` no longer special-cases `.textInput`
- [x] T7 Text field and text area controls — files: `src/kit/ui/control/field.byn`, `area.byn` — covers: R6 — done when: tests pass; `tests/edit-*.test.byn` unchanged and passing; driver `toHaveValue`/`toHaveSelection`
- [ ] T8 Scroll view with bars; standalone scroll bar on an app-owned model — files: `scroll.byn` — covers: R6 — done when: plan step 8 tests pass incl. app-adjusted offset taken back in one frame with no intermediate position
- [ ] T9 Split view — files: `split.byn`, `src/kit/platform/appkit.byn` (resize cursors) — covers: R6 — done when: drag and arrow keys move the divider within limits; resize pointer over the divider
- [ ] T10 Display list image + vector path primitives; rounded-rect fill in present — files: `src/kit/ui/render/contract/list.byn`, raster, present — covers: R6, R13 — done when: render goldens for both; laws 001-005 pass; native check shows rounded corners
- [x] T11 Icon and image controls — files: `icon.byn`, `image.byn` — covers: R6 — done when: tests, goldens at scale 1 and 2; decorative icon absent from the AX tree
- [x] T12 Progress (determinate, indeterminate) — files: `progress.byn` — covers: R6, R16 — done when: range capability; reduced motion requests no ticks; law 003 holds; a bar at rest requests no ticks
- [ ] T13 Virtualized list — files: `list.byn` — covers: R5, R6, R8, LC2, LC3 — done when: node count and per-frame work equal for 1,000 and 1,000,000 rows; a focused field in a row keeps focus and caret across inserts and removes; driver scroll/select/`toHaveCount`
- [x] T14 Canvas — files: `canvas.byn` — covers: R3, R6 — done when: raw key/text/pointer/scroll events arrive tagged in node coordinates; canvas in tab order; unused chord passes on; multi-rect paint question settled in the change
- [x] T15 Status bar (composite, public calls only) — files: `status.byn` — covers: R3, R6 — done when: tests pass; register test shows only public builder imports
- [x] T16 Command registry; buttons/checkboxes bound to commands; chord lookup — files: `command.byn` — covers: R9 — done when: disabling a command disables every bound control in one frame; a chord posts one `command` event
- [x] T17 Overlay facility — files: `overlay.byn` — covers: R6, R10 — done when: edge flip, Escape/outside-press dismissal, modal blocks hits below; overlay goldens
- [ ] T18 Context menu (kit surface, from command ids) — files: `menu.byn` — covers: R6, R9, R10 — done when: secondary press and menu key open it; arrows/Return work; state from registry
- [ ] T19 Dialog and alert — files: `dialog.byn` — covers: R6, R10, LC4 — done when: Tab stays inside; closing returns focus
- [ ] T20 Native macOS menu bar from the registry (internal hook) — files: `src/kit/platform/appkit.byn`, `menubar.byn` — covers: R6, R9 — done when: menu pick and shortcut post the same `command` event; enabled/ticked follow the registry; register entry written
- [ ] T21 Native open/save panels (internal hook) — files: `src/kit/platform/appkit.byn`, `panels.byn` — covers: R6 — done when: result is one control event, cancel is `dismiss`; fake platform stub for driven runs; register entry written
- [ ] T22 Look replacement and custom-control proofs; internal-hooks register + test — files: `tests/control-custom.test.byn`, `docs/architecture/` register — covers: R1, R3, R4, LC1 — done when: replaced-look, composed and low-level controls pass the built-in driver checks
- [ ] T23 Sample app `src/demos/controls/` (form, 10,000-row list, status bar) + driver suite + AX walk — covers: R4, R12, R18 — done when: demo runs, suite passes, walk shows role/name/capabilities for every control; VoiceOver hand check recorded
- [ ] T24 Budget run over the M2 set; owner sets numbers; enforcement — covers: R15 — done when: numbers approved and stored; a deliberately slowed control fails the run
- [ ] T25 Close M2: three test kinds and approved goldens for every M2 control — covers: R14, R17 — done when: no M2 control lacks a golden set; L023-L026 hold

## Laws (from LC1-LC4)
- [ ] T26 enact L023 Restyling never changes behaviour (LC1) — done when: owner sets `status: enacted`
- [ ] T27 prove L023 via /prove (after T22) — done when: `laws-check.js --run` holds
- [ ] T28 enact L024 List updates keep item identity, focus and caret (LC2) — done when: owner sets `status: enacted`
- [ ] T29 prove L024 via /prove (after T13) — done when: laws-check holds
- [ ] T30 enact L025 List work bounded by visible rows (LC3) — done when: owner sets `status: enacted`
- [ ] T31 prove L025 via /prove (after T13) — done when: laws-check holds
- [ ] T32 enact L026 Dialogs restore focus (LC4) — done when: owner sets `status: enacted`
- [ ] T33 prove L026 via /prove (after T19) — done when: laws-check holds

## M3
- [ ] T34 Radio and toggle — covers: R7, R10 — done when: tests
- [ ] T35 Slider and link — covers: R7 — done when: tests (link underline via `text-decoration` or a border part)
- [ ] T36 Tooltip and dropdown/combo — covers: R7 — done when: tests
- [ ] T37 Tabs and toolbar — covers: R7, R9, R10 — done when: tests
- [ ] T38 Non-native menu (submenus, menu bar) and filterable list popup — covers: R7, R9 — done when: tests
- [ ] T39 Virtualized tree — covers: R7, R8 — done when: tests; L025 extended
- [ ] T40 Virtualized table — covers: R7, R8 — done when: tests; L025 extended
- [ ] T42 Optional native-looking themes per OS (Aqua-like, Fluent-like, Adwaita-like), after the style compiler gains `box-shadow` and gradients — covers: R1, R13 (owner 2026-12-12, design language 7.2) — done when: each theme passes the built-in driver checks; goldens per theme
- [ ] T41 Revisit reactive bindings on the then-current Bayān (rerun p10, p12, p13b) — covers: R5 — done when: note with results and a decision

## Gaps (from the analyze step)
- R5 / LC2 IME state: blocked on IME forwarding, which no spec owns.
- R13 accent colour and text size: accent decided 2026-12-12, option (b) compiled accent guards; text size still open in T3. Default look approved as the Lawh theme with per-OS tuning (design language 7.2).
- R13 / R16 styled motion and shadow elevation: the style system cannot express them.
