# examples

Small apps written as an app outside Lawh is (a path dependency in each `package.byn`), to compare app-API designs
side by side (docs/architecture/019-app-api-design.md). Each runs headless with `--fake-host <keys>`;
`scripts/demo-check.sh` diffs them with `testdata/demo/api-today.txt`.

- `api-today/`: the two-screen app on today's API.
- `api-a/`: the same app on option (a), a prototype layer (`plus.byn`) over today's `Ui`. Not part of the kit.
- `api-d/`: the same app in design (d) (doc 022): typed handles, cells, a keyed list and a task, over `plus.byn`.
  `--items` runs a third app, in (d) only: an editable keyed list and a load task with progress.
- `api-l1/`: the shape spec 019 builds in 0.4, on Dalil's rename panel cut to two modes. Its controls are stand-ins, so it
  shows only that the code compiles; the real ones replace them in step 2.
- `settings/`: a settings page laid out as Dalil's settings screen, on `View` and the controls of spec 020: switches,
  segments and a search field. `page.byn` and `options.byn` do what `dalil/src/window/settings-screen.byn` does. In lines
  of code after `bayan format` (`scripts/proof-lines.sh`): the page 92, against 351 for Dalil's screen without its table
  of options; the table 233 against 231. Dalil's also has a picked row that ↑ and ↓ move and Tab through the groups, and
  runs commands; here Tab goes from control to control, and the page holds the values.
- `rename-sheet/`: Dalil's batch rename as a sheet of spec 020, cut to three ways to make a name: segments choose the way,
  a popup the digits, radios the place, a number field the start; each row shows its name before and after, and Rename is on
  only while the plan can be done. It renames nothing on the disk. `plan.byn` is the planner, without regular expressions
  and letter case.
- `proof-batch-rename-today/`, `-l1/`, `-l2/`: the proof gate of spec 019 on Dalil's batch rename: as it is in Dalil, on the
  app API, and in proposed markup on paper (`batch-rename.l2.txt`) with what that would lower to. One key script, one log:
  `scripts/proof-batch-rename.sh`. Result: `benchmarks/2026-12-24-app-api-proof-dalil.md`.
- `proof-bug-classes/`: the gate's two mistakes, on the app API and in markup.
- `proof-find-today/`, `proof-find-l1/`, `proof-find-l2/`, `proof-find-lowered/`: Midad's find in files for the proof gate of
  spec 019: Midad's own code, the port to L1, the paper version in L2 (`.l2.txt`, not compiled) and what that would lower to.
  `proof-find-shared/` is what they share. `scripts/proof-find.sh` compares them; the reading is in
  `benchmarks/2026-12-24-app-api-proof-midad.md`.
