# testdata/style

Goldens for spec 005 (A1, A2). One directory per case; `a1-*` are computed-style cases, `a2-*` diagnostics cases.
`bash scripts/check-style-goldens.sh --update` turns every file here into `tests/style-goldens-cases.test.byn`
(`tests/style-goldens.test.byn` runs it); without `--update` it fails when that file is stale. `fixture/` is the
T11 fixture and `a8/` the A8 fixture (`scripts/check-style-a8.sh`); neither is a case. Goldens are written by hand from the spec, never copied from a run.

## A1 case: `entry.css`, other `.css` files, `tree.txt`, `expected.txt`
`entry.css` is compiled (with its `@import`s, relative to the case directory); the sheet is applied to the tree and
`StyleDump.dump` must equal `expected.txt`.

`tree.txt` describes the table below the root (the root is slot 0, role `window`, no name). One node per line, two
spaces of indent per depth, a node's parent is the nearest line above it with one level less:

    role [#name] [.class]... [:flag]...

`role` is a `Role` case name (`generic`, `button`, `listItem`, `textInput`), `#name` is the node name (what `#id`
matches), `.class` adds a class (in order), `:flag` sets a `StateFlag` case name (`:hover`, `:focusVisible`).
The line `@dark` (alone) turns the colour scheme to dark for the run. Slots count lines in order from 1.

`expected.txt` is the dump (src/kit/ui/style/dump.byn): per node `#<slot> <role> "<name>" [classes=a,b]`, then per
group `layout`, `paint`, `text`, `placeholder`, `selection` that differs from the initial value a `  <group>:` line and
`    <css-name>: <value>` lines in CSS-name order.

## A2 case: `entry.css`, `expected.txt`
`expected.txt` is the exact `Diagnostics.format` text of compiling `<case>/entry.css`; file names in it are
`<case>/entry.css`.
