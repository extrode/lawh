# Current

What's in flight right now. Keep it SMALL: one focus at a time where possible.

Exactly **one** task, the one being worked on right now. Not a list: the list is `../tasklist.md`,
and this is a window onto one entry of it. If two things are genuinely in flight, that is a fact
worth seeing here rather than hiding, but it is the exception.

- P2 demos import Lawh through a path dep (`../tasklist.md`): waiting for a Bayān release with path deps
  (`feat/path-deps`); P1 smoke test passed 2026-12-10.

Log (one line every 2 hours, newest last):

- 2026-12-10 P1 path-deps smoke test passed (window demo through `local/lawh` matches its golden); grammar-lint
  finding posted to the board for Bayān. Phase 0 tasklist archived.
- 2026-12-10 Bayān dev has neither path deps nor FFI yet (`extern c` → BYN1001 on dev 229fbe69bf); demo package
  layout probed: entry must sit under `src/app/` (BYN1012 otherwise), on the board.
- 2026-12-10 merged to dev while waiting: `test/present-import-guard` (demo-check holds `kit.ui.present` clear of
  `kit.ui.node`), `fix/window-colour-restyle` (colour-only restyle re-places text; `a` toggles accent; 3-frame golden),
  `perf/present-skip-idle` (idle frames at an unchanged size send nothing); 504 tests, demo-check 3/3.
