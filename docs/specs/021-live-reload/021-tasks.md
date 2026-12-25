# 021 tasks — Live reload of styles
Spec `021-spec.md`, plan `021-plan.md`. Each task ends with its tests green. **screen** marks what needs an awake screen
through `scripts/with-screen.sh` (off-screen) and the owner's go-ahead.

- [x] T1 Spec, plan, tasks.
- [x] T2 `src/kit/live/wire.byn` and its generated table of what properties take: write, read, refuse; the whole look
  equal, damaged bytes. Proves R5 to R9.
- [x] T3 The style compiler works out custom properties once per set of active guards: 2.5 s to 0.18 s on the look, the
  same bytes.
- [ ] T4 The compiler's side.
  - `CompiledPart` in `emit.byn` and `src/kit/css/lower.byn` from `feat/theme-css` (plan, "Lowering"), numbers rounded
    as emitted.
  - `Sheet.source`, written by `Emitter.write`; regenerate with `check-look.sh --update` and `check-style.sh --update`.
  - `LiveWatch` in `src/kit/css/watch.byn`: given identities, says which texts to read; given texts, compiles the sheets
    whose files changed and gives `sent` (bytes), `same` or `failed` (the report). The settling of R27 is in it.
  Tests: lowered look and fixture equal the generated ones bit for bit; a token change compiles both sheets, an app
  change one; an error, then the same error, then a fix; a missing import that appears; a half-written file. Proves R10,
  R14 (names), R19, R20, R26, R27.
- [ ] T5 `src/kit/live/parts.byn`. Tests: order kept when the save has another; an unnamed sheet between two named ones;
  a name watched and absent; `setSheet` to another watched theme; widths added and removed; pixels of a live window
  against a built one, LTR and RTL, light and dark, over a seeded list of saves and calls. Proves R14 to R18, R20, R22,
  L059.
- [ ] T6 `src/kit/live/inbox.byn` and `watch-macos.byn`. Tests on real files (plan, "Tests"); the wake by a sibling test
  that runs the run loop for a moment with no window, as in the plan's trial. Proves R11, R13, R24, R27a.
- [ ] T7 The link: `UiLive` empty in `src/kit/ui/control/live.byn` and its calls in `ui.byn`;
  `tools/style/live-link.byn`. The whole suite, goldens unchanged; `alloc-count.sh` unchanged for an idle frame. Proves
  R22, R23, R31.
- [ ] T8 `tools/style/live.byn`, `scripts/style-live.sh`, `scripts/live-check.sh` (R32's symbols and texts, then the
  example with `--fake-host`: a save, an error, a save, by its printed lines). Add it to `scripts/release-check.sh`,
  `scripts/INDEX.md` and "Generated-file checks" in `docs/conventions.md`. Proves R1 to R3, R12, R21, R25, R31 to R33,
  L058.
- [ ] T9 **screen** `scripts/live-latency.sh`: 30 saves of the look and 30 of a small sheet, an idle minute after;
  numbers to `benchmarks/runs/`. Proves R28 to R30 and R13's idle.
- [ ] T10 The guide: a page on `site/` and one in the README, with the command and what the errors look like. One line
  in Dalil's and Midad's boards: how to opt in, and what Dalil's look gets (spec, "Out of scope").

Order: T4 and T5 can go side by side; T6 after T2; T7 after T5 and T6; T8 after T4 and T7. T9 needs T8.
