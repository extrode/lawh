# 023 tasks — Accessible everywhere
Spec `023-spec.md`, plan `023-plan.md`. Each task lands alone with its tests, named by requirement. **screen** needs
`scripts/with-screen.sh` and the owner's go-ahead. "Before listening" are the tasks the VoiceOver session waits for.

## Done with the audit
- [x] T0 A1 to A9 — `tests/control-access.test.byn`, `control-grid-access`, `view-controls`; `scripts/contrast-check.mjs`

## Before step 1
- [x] T0a The owner answers the spec's questions 1 to 5 (answered 2026-12-30)
- [x] T0b 020 T5 (acts — done in 0.5.0), and 018 T24, T25 (fields on the text view), here or before

## The net
- [x] T1 `ax-rules.byn`: X1 to X7, X9, X10, X12 as data; the fake host's `ax-fault`; `UiTest.frames`, live sessions and
  `uiFuzzRules` on it; excuses — R32, R33, R37 — `tests/platform-ax-rules.test.byn`: for each rule one tree that breaks it
  and one that keeps it; an unused excuse fails
- [x] T2 `ui.walk()` and the publisher's golden, control by state — R34, R35 — `tests/control-access-walk.test.byn`

## Before listening
- [x] T3 Roles and names: menu items (probe first), tabs' value as AppKit's, static text, sort buttons, row subroles, disclosing,
  columns, list as a table, canvas roles, divider's name, `macRole` gone — R5 to R7, R13
- [ ] T4 Notes: kinds, one per change, `gone`, menus and dialogs; `axActive` by first question — R14 to R16 — the recording
  sink; a scripted fling with the tree on, before and after, in `benchmarks/runs/` (**screen**)
- [x] T5 Acts of tabs, rows, headers, dividers, scroll views, fields; `addAction`; X8 on — R1 to R4 — law LE in `UiFuzz`
- [x] T6 Focus: dialogs and menus take it, whatever moves it shows it, never nowhere — R20 to R22 — laws L026 and LB
- [x] T7 `c.announce`, urgency, live labels, status bar, jobs — R17 to R19 — held clock; Arabic messages; `l10n-check.sh`
- [ ] T8 `v.heading`, list headings, `beginRegion` (by listening, to find what makes a landmark, **screen**),
  `setLabel`, `setError`, busy — R6, R9 to R12

## Seeing and reaching
- [x] T9 Tokens and rules of R25, increased contrast for grids and code; goldens apart; `known` shrinks — R24, R25, R27
- [x] T10 Reduced transparency — R28
- [x] T11 `setTextScale` — R26 — the gallery at 1.0, 1.5, 2.0: nothing cut (`textFit`), nothing overlapping; goldens at 2.0
- [x] T12 Hit areas; X11 on — R29
- [ ] T13 The grid header by keyboard; tabs moved by keys — R23, R30

## The proof
- [ ] T14 **screen** The rules over the driver on the gallery, in `release-check.sh`; `contrast-check.mjs --check` beside it — R36
- [ ] T15 **screen** The owner's session on a named build; notes in `docs/handoffs/`; fixes; again. Then one by a daily VoiceOver
  user
- [ ] T16 Dalil and Midad: rules on in their suites, excuses written, their part of the session
- [ ] T17 Laws LA and LB written to `docs/laws/` as proposed, enacted by the owner, proven
