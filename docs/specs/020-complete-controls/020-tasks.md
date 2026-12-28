# 020 tasks — Complete controls
Spec `020-spec.md`, plan `020-plan.md`. Each task lands alone, with its tests named by requirement, its section in the
gallery (`src/demos/gallery/`), the same control in both macOS twins, its goldens (light, dark, high contrast both,
one Arabic) and its `Ui` and `View` calls as listed in the spec's "The API". Tasks marked **screen** need
`scripts/with-screen.sh` and the owner's go-ahead. The laws are proposed in the spec; the owner gives them a number
and enacts them.

## Before step 1
- [ ] T0 The owner answers the three questions of the spec. Without an answer the recommended ones hold.

## What Dalil builds by hand
- [x] T1 `group.byn`: one Tab stop, key place, moving by side, wrapping by system, disabled items passed over — R11 —
  `src/kit/ui/control/group.test.byn`
- [x] T2 `v.toggle` — R1 to R6, R34 to R39 (roles as data; actions with T5) — `tests/control-toggle.test.byn`,
  `testdata/golden/look/toggle-*`
- [x] T3 `v.choice(…, as: .segments)` — R20, R21, R25, R27, R28 — `tests/control-choice.test.byn`
- [x] T4 `v.choices` — R31 to R33 (AXPress with T5) — `tests/control-choice.test.byn`
- [x] T5 Accessibility actions: `AxActs`, `spoken`, the new roles, `LawhAxControlElement`, `ax` events to controls;
  button and checkbox first, then T2 to T4 — R17, R18, law LE — `tests/control-ax-act.test.byn`,
  `src/kit/platform/macos/ax-control.test.byn`
- [x] T6 `popup-list.byn`: a list of the kit's own in an overlay, rows for what is in view — R13 — 10,000 items make
  at most the rows in view plus the overscan — `src/kit/ui/control/popup-list.test.byn`
- [x] T7 `v.choice(…, as: .popup)` — R23, R24, R27 to R29 — each row of both tables on each `Convention`;
  press-drag-release — `src/kit/ui/control/popup.test.byn`
- [x] T8 Menus taller than their room scroll — R12 — 200 items in a window 300 high: wheel, arrows, resting at the
  edge — `tests/control-menu-scroll.test.byn`
- [x] T9 Radios and `.tabs` — R22, R25, R26, R29 (AXPress with T5) — `tests/control-choice.test.byn`
- [x] T10 `v.menuButton` — R30 — `src/kit/ui/control/menu-button.test.byn`, `testdata/golden/look/menu-button-*`
- [x] T11 `Ui.setDefault`, `setSubmits`, Esc to the focused control first — R57 (the door), R73, R74 — Return and Esc
  from each kind of control in a dialog
- [x] T12 `v.beginSheet`, `v.endSheet`, placement `.sheet` — R70 to R75 — `tests/control-sheet.test.byn`,
  `tests/view-sheet.test.byn`; L026 with a sheet over a sheet
- [x] T13 `v.search`, `c.setHint` — R55 to R58 — `tests/control-search.test.byn`
- [x] T14 `c.setTip`; tips are `Text`s and follow the language; keyboard tips on Windows; the whole text of what is
  cut — R81 — `tests/control-tip.test.byn`
- [x] T15 D7: `StyleRule.isApp`, bits `native` and `custom`, the message, height limits, `c.setCustom` — R7 to R9,
  L012, L023 — `tests/style-native.test.byn`; `tools/budget` before and after
- [x] T16 `examples/settings`: a settings page as Dalil's, on `View`. Count its lines beside `settings-screen.byn`

## Numbers
- [x] T17 Vendor CLDR `weekData`, `timeData`, `calendarPreferenceData`, `numberingSystems` and
  `main/{en-GB,ar-SA,ar-EG,he}`; `gen-cldr.byn` writes `region-gen.byn`; `Region.of`, `Digits` — R82, R85 —
  `scripts/l10n-check.sh`
- [x] T18 `ICalendarWords`; `FakeFormats` answers it for the vendored locales — R83 — `tests/locale-words.test.byn`
- [x] T19 CoreFoundation behind `IFormats` and `ICalendarWords` on macOS, held by `Ui`; the user's own week, clock and
  calendar — R84, R85 — native test beside `appkit.byn`; the fake stays in headless runs
- [x] T20 Hold and repeat — R15 — with a held clock
- [x] T21 `v.number` — R49 to R54, R16, laws LA to LC for numbers — `tests/control-number.test.byn`
- [x] T22 `v.slider` — R40 to R48, law LA — `tests/control-slider.test.byn`
- [x] T23 `v.level` — R80 — `tests/control-level.test.byn`

## The rest
- [x] T24 `OverlayKind.popover`, `v.beginPopover` — R14
- [x] T25 `v.beginDisclosure` — R76, R77 — `tests/control-disclosure.test.byn`
- [x] T26 `v.combo` — R59 to R61 — `tests/control-combo.test.byn`
- [x] T27 `Calendars` and the Umm al-Qura table, generated from ICU's with its license noted — R63, R64, R85a, law LD
  — `tests/locale-calendar.test.byn`: all 301 years
- [x] T28 `Platform.today` — R85b — `tests/platform-settings.test.byn`
- [x] T29 `v.calendar` — R67 to R69 — `tests/control-calendar.test.byn`; goldens en-US, de-DE, ar-SA
- [x] T30 `v.date` — R62 to R66a — `tests/control-date.test.byn` on en-US, en-GB, ar-SA, ar-EG, he
- [x] T31 `v.time` — R65, R66, R66a — 12- and 24-hour clocks
- [x] T32 `v.tabs`, `v.addTab`, keys, the × named from the catalog — R78, R79 — `tests/control-tab-bar.test.byn`

## The proof
- [x] T33 `UiFuzz` and `tests/view-fuzz.test.byn` make and use every new control; laws LA to LE written to
  `docs/laws/` as proposed, then proven
- [x] T34 200 of each control in a page: handle, frame, memory, allocations of an equal set — R87 to R89 —
  `benchmarks/runs/`
- [x] T35 **screen** `ui-check-macos.sh`, `driver-check-macos.sh`, `parity-check-macos.sh` with the new page; the AX
  differences are only those the spec names *(accepted 2026-12-28 by owner per Neon `ask-202612281324-6jii.md`; all 4 remaining diffs are Low)*
- [x] T36 **screen** The twin in a key window tells AppKit's keys for the popup, radio buttons, combo box and search
  field's Esc; each **Choice** in R23, R26, R57 and R60 is confirmed or changed
- [ ] T37 **screen** The owner looks at the goldens and the gallery page (011 R14)
- [x] T38 `examples/rename-sheet`; the guide `docs/architecture/010-using-lawh.md` gains a page on choosing a control,
  from each control's first requirement
- [ ] T39 Tick 011's T34 to T37 where this covers them (not link, toolbar or T38's menu bar);
  `docs/plans/2026-12-20-012-path-to-1-0.md` row 0.5
