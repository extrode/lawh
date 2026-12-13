# Previous

The task that just finished: merged into `dev`, not necessarily released. One task, a few bullets.
`/status roll` moves `current` here, `next` into `current`, and pulls a fresh task from
`../tasklist.md` into `next`. When a release is tagged, the same work is summarised in
`../../CHANGELOG.md`.

- P5e controls gallery demo (`docs/plans/2026-12-13-008-controls-gallery.md`), branch `feat/p5e-gallery`: one window
  with every 011 control, live en/ar/pseudo switch (`Ui.chooseLocale`), `tests/ui-gallery.test.byn` (T1–T8), headless
  golden `gallery-en`, native case `gallery-switch`. Run it with `scripts/gallery-macos.sh`.
- Phase 0 headless core (archived tasklist `../archive/2026-12-10-phase-0-headless-core.md`): specs 001–005,
  renderer (003), layout (004), style compiler (005) built; laws L001–L013 enacted and proven; first styled window
  through the Swift host; Bayān pin v0.5.1. Summary in `../../CHANGELOG.md` under Unreleased.

Phase 0 log:

- 2026-12-10 07:39 merged to dev: D1–D5 demo (caret stops, demo program, macOS host, `scripts/demo-macos.sh`); 106
  tests, demo-check 42/42; screenshot sent. Blocking the demo: nothing. Open: `docs/stale-facts` (ccc) to collect.
  FFI is Bayān's (`feat/023-ffi`); Lawh waits for its emission run.
- 2026-12-10 08:04 merged to dev: review fix of 43e3f68..3aa24a2 (`fix/review-2026-12-10-1`), `docs/stale-facts`,
  `feat/thin-host` (user's host conditions: `kit.platform` boundary, Lawh lays out and the Swift host only shapes,
  draws and sends events; contract `docs/architecture/001-platform-boundary.md`); 115 tests, demo-check 44 keys.
  Blocking the demo: nothing. Next when bayan posts FFI (1)–(6) on the board: replace the Swift host.
- 2026-12-10 10:00 merged to dev: `feat/host-editing-input` (midad ask: editing keys, `text <hex>` events, program
  args), `fix/host-rtl-space-order` (pen starts at the leftmost glyph; `scripts/host-check.sh`),
  `docs/architecture/002-ffi-extern-declarations.md` (FFI run 2 acceptance, items 7–12 on the board),
  `feat/platform-utf16-map`; 117 tests, demo-check 44 keys. T1–T3 specs await owner approval (relayed by bayan).
- 2026-12-10 specs 001 and 002 marked approved (owner, relayed by the Bayān session); T1, T2 ticked; status rolled
  to T3 (waiting on Q1–Q8 answers) and T4.
- 2026-12-10 spec 003 approved (owner after Neon, relayed by bayan) and amended for Neon's five problems; T3 ticked,
  status rolled to T4 (waiting on its six questions) and T5.
- 2026-12-10 spec 004 approved (owner after Neon, relayed by bayan) and amended for Neon's five problems; T4 ticked,
  status rolled to T5. Spec 003 R1 reads as 004 R18's paint order.
- 2026-12-10 spec 003 plan merged (`docs/specs/003-renderer/003-plan.md`); spec 005 draft written, Q1–Q7 open.
- 2026-12-10 building spec 003 (`feat/003-renderer`, `docs/specs/003-renderer/003-tasks.md`), approved by the user.
- 2026-12-10 spec 003 T1–T10 built on `feat/003-renderer` (167 tests, goldens ok, laws L001–L006 proposed); T11 waits
  for the user's yes (ccc Linux run), laws for the owner's enactment. Spec 005 amendments (owner Q1–Q7, Neon's five)
  queued next on a docs branch.
- 2026-12-10 merged to dev: `feat/003-renderer` (T1–T10, full review: 2 bugs fixed — oversized glyph mask kept past
  the cache limit, clear-colour change gave no damage; 5 findings to `work/todo.md`), `feat/host-row-keys` (midad
  ask: ⌘←/⌘→ send `row-left`/`row-right`). Spec 005 approved and amended (owner Q1–Q7, Neon's five); T5 ticked.
- 2026-12-10 merged to dev: `feat/005-style-compiler` (T1–T15, 424 tests, 3 review rounds); L011–L013 proposed.
- 2026-12-10 `feat/style-frame-wiring` (plan 2026-12-10-002): `Pipeline.frame` wires style into the frame loop; 431 tests, low review: 6 findings, 5 fixed, 1 to todo.
- 2026-12-10 `fix/emit-let`: emitter writes `let` for lists that stay empty; 116 of 118 BYN2311 warnings gone; 432 tests.
- 2026-12-10 `perf/style-rule-index`: resolver buckets rules by subject id, first class, role; `Styler.tested` counts rules tried; 434 tests.
- 2026-12-10 `fix/rule-index-negative-test`: negative-key test checks `opacity` (non-inherited); 435 tests.
- 2026-12-10 `perf/style-sibling-positions`: `run` records sibling places per slot; structural tests read them, markers outside a run walk; 437 tests.
- 2026-12-10 `perf/style-candidates-scratch`: candidate rules fill one reused list; `Table.classCount`/`classAt` read classes without a copy; 437 tests.
- 2026-12-10 owner: L011–L013 enacted, 005 R4 role/state example dropped; proofs `tests/laws-style.test.byn` (L011), `tests/laws-css.test.byn` (L012, L013); all 11 laws hold. Review 89a3ce4..c356046 fixed on `fix/review-2026-12-10-3`. ccc started 15:09: `fix/caret-empty-line`, `fix/css-min-percent-flush`, `fix/column-flex-base`.
