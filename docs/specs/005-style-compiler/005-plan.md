# 005 — Plan
Spec: ./005-spec.md

## Approach

Two halves joined by generated Bayān data, mirroring how layout (spec 004) owns its own walk over the node table.

**Build time.** A Bayān tool, `tools/style/compile.byn`, reads a stylesheet set (an entry `.css` and its `@import`s),
tokenizes it per CSS Syntax Level 3 (the subset R1 needs), flattens nesting, resolves `:root` custom properties under
their `@media` guards, folds `calc()`/`min()`/`max()`/`clamp()`, compiles each selector to a matcher (subject compound
plus ancestor steps), checks every declaration against the property table, and either prints every diagnostic of the
set (R11) and exits 1, or writes one generated `.byn` file holding the stylesheet as constant data (R12, R12a). A
script regenerates into `tmp/` and compares bytes, as `scripts/check-unicode-tables.sh` does for the Unicode tables.

**Run time.** A new module `kit.ui.style` holds the computed groups, the resolver and the run-time half of the
property table. `Styler.run(ref table, through: sheet, as: conditions)` is a frame step before `Layout.run`: it walks
the nodes carrying the style mark (and the descendant mark to reach them), matches the compiled rules, cascades,
inherits, compares each group with the previous one and invalidates layout or paint through the table (R15–R16). It
then clears the style marks with a `settleStyle`, as layout does with `settleLayout`. Layout and paint read the
groups: the layout group *is* `LayoutStyle` (passed to `Layout.setStyle` by the resolver when it changed), the paint
group fills `PaintInput` fields the caller does not own (background, border colour and width, radius, clips).

**The one property table (R6).** Bayān 0.4 cannot store function values in a table (BYN2822), so "driven by the
table" is done by generation: `tools/style/properties.byn` is the table (a constant array of entries: CSS name, value
grammar kind, inherited, group, field name, mark override). `tools/style/gen-properties.byn` emits
`src/kit/ui/style/properties-gen.byn`: the `PropId` enum, the per-property parse dispatch the compiler uses, the
`apply(ref groups, PropId, Value)` switch the cascade uses, the paint and text group structs, and the dump lines.
Layout-group entries name a `LayoutStyle` field, which already exists. Adding a property is one entry plus a
regeneration (A8); the freshness script fails a stale generated file, so a half-added property cannot build.

**Rejected:** parsing CSS at run time (constitution); a hand-written cascade switch beside a parser switch (Loom's
two-edits failure, the spec's Problem); one cross-product variant per `@media` combination (Q4 decided booleans);
resolving inside `Table.service` (kit.ui.node would import kit.ui.style, reversing the dependency direction).

## Tech / dependencies

- Bayān 0.4.4 (pinned, `scripts/install-bayan.sh`). `Symbol` (interned id, SPEC §3) for class names and `#id`
  comparisons; `List`, `StrBuf`; `uses fs` in the tool only.
- No new dependencies. No CSS library: the subset is small and a dependency would bring a run-time parser's habits.

## Changes by area

- `src/kit/ui/node/node.byn` — spec 001 addendum (R3, R17): per-node class list (`List<Symbol>`), `setClasses`,
  `addClass`, `removeClass`, `hasClass`, `classes`; a class change marks style on the node, as a flag change does.
  `settleStyle(id)` clears the style mark. `#id` matches the existing name. Tests in `tests/node.test.byn` or the
  module's own test file.
- `tools/style/properties.byn` — the property table (R6, R10): every v1 property with group, field, inherited flag
  (R5 list), grammar kind (length, length-percentage, colour, keyword set, number, integer), and mark override
  (`overflow` ↔ `scroll` marks layout and paint). Also the not-supported-yet list (R14), the cut list with
  alternatives (R9), physical → logical map (R7), and the `width`/`height` rewrite with a warning.
- `tools/style/gen-properties.byn` → `src/kit/ui/style/properties-gen.byn` (R6, A8), with `scripts/check-style.sh`
  failing on stale output (and on a stale compiled sheet, R12a, R13).
- `tools/style/` compiler, split by stage so each file stays reviewable:
  - `tokens.byn` — CSS tokenizer with line/column on every token (R1, R11).
  - `parse.byn` — rules, nesting flattened to full selectors, at-rules `@import` (relative paths, cycle error),
    `@media` (size, `prefers-color-scheme`, `prefers-reduced-motion`; anything else an error), declarations;
    `!important` an error (R9).
  - `selectors.byn` — compile to matchers: compound = role (type selector, R3; unknown role error R4), classes,
    `#id`, flags required/forbidden, structural (`:first-child`, `:last-child`, `:nth-child(an+b)`), `:not()`/`:is()`
    as compound alternatives; ancestor steps with descendant/child relation; `::placeholder`/`::selection` as a
    target sub-group; contradiction checks (R4). Specificity per selector.
  - `values.byn` — values and `calc()` folding (R2): constants fold; `%` mixed with `px` gives a (percent, offset)
    pair. `var()` substitution from `:root` declarations, per `@media` guard (R1a, R12).
  - `diagnostics.byn` — file, line, column, message, fix; collect all, sort by position, print (R11). Edit-distance-2
    near miss for unknown properties (R8).
  - `emit.byn` — the generated `.byn`: interned names, conditions, matchers, rule list in cascade order with typed
    deltas, the R17 sensitivity index (per flag and per class: the ancestor-step compounds that test it), and a
    flag for "uses structural pseudo-classes". Output sorted and formatted deterministically (R13).
  - `compile.byn` — entry: `bayan run tools/style/compile.byn <entry.css> <out.byn>`.
- `src/kit/ui/style/` (new module `kit.ui.style`, imports `kit.ui.node`, `kit.ui.layout`, `kit.ui.render`):
  - `sheet.byn` — the run-time shape of a compiled sheet: `Sheet`, `Rule`, `Matcher`, `Step`, `Compound`, `Delta`,
    `Conditions` (the booleans) (R12).
  - `groups.byn` — `Computed { layout: LayoutStyle, paint: PaintGroup, text: TextGroup }` with the `::placeholder`
    and `::selection` sub-groups (R3a); initial values (layer 1, R5).
  - `resolver.byn` — `Styler`: per-slot computed groups, previous groups, variant-sensitivity mask (R15), last seen
    state word and classes; `run` walks style marks, matches in cascade order, inherits from the parent's text group,
    compares groups and marks (R16); R17 subtree restyle when a changed flag/class appears in the sensitivity index
    and the node matches that compound with it present; structural edits mark siblings when the sheet uses
    structural pseudo-classes; condition flips mark only nodes whose mask holds a flipped condition (R18); idle frame
    returns at once (R19). Counters `resolved`, `marked` for A3–A6.
  - `dump.byn` — computed groups as text per node in table order (R20).
- `testdata/style/` — stylesheet sets and golden dumps (A1), bad sheets with expected diagnostics (A2), written by
  hand before the run.
- `tests/style-*.test.byn` — compiler units, resolver units, goldens, counters (A3–A6), determinism (A7), and the
  fixture property for A8 (a test table entry in `tests/` fixtures generated into `tmp/` and compiled there, so the
  real table is untouched).
- `docs/laws/` — three law candidates drafted as proposed: idle does no style work, no silent CSS, logical only.

**Amended 2026-12-10 at build time.** Tests import only `src/kit/**`, and tests read no files, so compiler stages
under `tools/style/` could not be unit-tested. The stages (property table, tokens, diagnostics, parse, selectors,
values, emit) are the pure library module `kit.css` in `src/kit/css/`, taking `@import` contents through an
interface; `tools/style/compile.byn` and `tools/style/gen-properties.byn` are the `#!` programs that read and write
files, as `tools/golden/gen-goldens.byn` does. Compiler tests are `tests/css-*.test.byn`.

## Data / interfaces

```
// kit.ui.node (addendum)
public void setClasses(ref this, NodeId node, to List<Symbol> classes) uses alloc fails NodeError
public bool hasClass(NodeId node, for Symbol c) fails NodeError
public void settleStyle(ref this, NodeId node) fails NodeError

// kit.ui.style
public struct Conditions { public bool dark; public bool reducedMotion; public List<bool> breakpoints }
public Conditions Sheet.conditionsFor(f64 inlineSize, by bool dark, as bool reducedMotion)
public struct Styler
public static Styler Styler.make()
public StylePass run(ref this, ref Table table, ref Layout layout, through Sheet sheet, as Conditions c) uses alloc
public Computed computed(NodeId id)
public string dump(ref this, ref Table table) uses alloc
public struct StylePass { public i64 resolved; public List<NodeId> paintChanged }
```

Frame order for a host: `styler.run` → `layout.run` → `layout.place` → `renderer.render`. Paint-group changes are
written into the renderer's paint input by the caller from `StylePass.paintChanged` (the renderer stays unaware of
styles, as it is unaware of layout).

Generated sheet file: one `public Sheet <name>Sheet() uses alloc` building the data from constant arrays, plus
`const` name tables. Byte-identical regeneration is the R12a/R13 check.

## Risks & mitigations

- **Input handling (build time).** The compiler reads files named by `@import`: paths resolve relative to the
  importing file and must stay under the entry's directory; a cycle is an error. No network, no environment reads.
- **Scope.** The compiler is the largest piece in Lawh so far. Mitigation: stages in separate files with unit tests
  each; goldens written by hand before the run, as spec 004's A1 required.
- **R6 vs Bayān 0.4.** No stored function values, so the table drives the code by generation, not at run time. The
  freshness check is what makes "one place" hold.
- **Opacity.** R10 lists `opacity` in the paint group, but spec 003's `PaintInput` has no opacity. Owner decided
  2026-12-10: a spec 003 addendum adds `opacity` to `PaintInput` and the renderer draws the node's subtree with that
  alpha; built here as its own task with renderer tests and new goldens.
- **R2 (percent, offset) pairs.** `Length` holds one unit. Owner decided 2026-12-10: a spec 004 addendum extends
  `Length` to carry a percent plus a points offset, resolved by layout; built here as its own task with layout tests.
- **R17 cost.** The sensitivity index makes the check per changed flag O(compounds that test it), not O(rules).
- **Structural pseudo-classes.** Marking all siblings on a structural edit is O(siblings); only when the sheet uses
  them.
- **Determinism.** Map iteration order must not reach the output: emit sorts everything by source position or name.

## Coverage check

| R | Section |
|---|---|
| R1, R1a | parse.byn, values.byn |
| R2, R2a | values.byn; Length calc pair and a layout scale factor (spec 004 addendum, T2; layout had no scale factor) |
| R3, R3a, R4 | node addendum, selectors.byn, groups.byn |
| R5 | properties.byn inherited flags, resolver.byn |
| R6 | properties.byn + gen-properties.byn + freshness script |
| R7, R8, R9, R11, R14 | properties.byn lists, diagnostics.byn |
| R10 | properties.byn, groups.byn |
| R12, R12a, R12b, R13 | emit.byn, compile.byn, sheet.byn, scripts/check-style.sh |
| R15–R19 | resolver.byn |
| R20 | dump.byn |
| A1–A8 | testdata/style/, tests/style-*.test.byn |

Uncovered: none. Drawing `opacity` is the spec 003 addendum task; the `Length` pair is the spec 004 addendum task.
