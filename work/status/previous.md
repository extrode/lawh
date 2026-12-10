# Previous

The task that just finished: merged into `dev`, not necessarily released. One task, a few bullets.
`/status roll` moves `current` here, `next` into `current`, and pulls a fresh task from
`../tasklist.md` into `next`. When a release is tagged, the same work is summarised in
`../../CHANGELOG.md`.

- T8 spec 005 style compiler built on `feat/005-style-compiler` (T1–T15): `kit.css` (tokens, parse with nesting,
  `@import` and `@media`, selectors with `:is`/`:not`/structural, values with `calc`/`var()`/colours, diagnostics
  with near misses, emit), `kit.ui.style` (sheet, groups, generated property code, resolver with sensitivity marks,
  dump), `scripts/style-compile.sh`, `check-style*.sh`; 424 tests, goldens fresh, A8 fixture passes, laws hold
  (8 enacted, L011–L013 proposed). Branch review: 3 rounds, 17 fixed, 1 refuted, 11 notes to `work/todo.md`.
