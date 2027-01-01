# 005 — Style compiler: CSS subset, selectors, build-time cascade into typed groups
Status: done 2026-12-10 (approved and amended the same day for Neon's review, before planning; R4 role/state example dropped by the owner; laws L011–L013 enacted and proven)
Created: 2026-12-10

## Problem

Layout (spec 004) reads a computed layout style and the renderer (spec 003) reads a paint input per node, but nothing
turns a stylesheet into either. The owner decided on "a Bayān profile of CSS" (`docs/design/2026-12-09-kit-ui-
decisions-so-far.md`, Styling): plain `.css` files, everything resolved at build time, no unbounded recomputation,
logical-first. The constitution forbids a runtime CSS parser and requires the compiler to reject unknown properties
and selectors that can match nothing. Loom parsed CSS at run time and needed two edits per property (parser arm and
cascade arm), where one alone silently did nothing (`docs/design/2026-12-09-loom-what-to-borrow.md`).

This spec is the compiler that reads the CSS subset at build time and the small run-time resolver that applies its
output to nodes, restyling only what changed.

## Goals

- `.css` files compile at build time into typed Bayān data; the app holds no CSS text and no CSS parser.
- One place per property: adding a property is one table entry that drives the parser, the cascade and the output
  group, so a half-added property cannot compile.
- Unknown properties and selectors that can match nothing fail the build with a diagnostic naming file, line, column
  and the supported alternative.
- Per node, a computed style in groups (layout, paint, text) whose layout group is spec 004's layout style and whose
  paint group fills spec 003's paint input.
- Restyle cost follows the change: a node is restyled only when its style mark is set or an inherited value it reads
  changed, and a group that did not change marks no layout or paint.
- Same stylesheet, same output on every machine, byte for byte.

## Non-goals

- Markup (a separate spec). Until it exists, tests build nodes by calls and attach classes directly.
- Properties outside v1 (R10): grid, sticky, gradients, shadows, transforms, outline, z-index, cursor,
  `pointer-events`, `user-select`, text decoration, ellipsis, `@font-face`, `@keyframes` and animation. They are
  known to the compiler and give "not supported yet" (R14), so adding one later is one table entry plus its consumer.
- Everything the owner cut (`!important`, `@layer`, `@supports`, `@property`, `env()`, `attr()`, `:has()`, sibling
  combinators, attribute selectors, `::before/::after`, `@container`, `color-mix`, `oklch`, filters, 3D): rejected
  with a diagnostic that names the supported alternative where there is one.
- The base control style (`kit.ui`'s layer 2) and themes: content, not engine. This spec only makes them possible.
- Style scoping (open in the owner's decisions; a later spec).
- Third-party stylesheets beyond the subset (Q7): out of scope. Under R9 and R14 they fail the build.
- A run-time token table (later): a flat table of custom-property values that Midad's user themes can set at run time.
  v1 resolves every custom property at build time (R12).

## User stories

- As a control author, I want `margin-inline-start: 8px` on `.sidebar` and the compiler to refuse `margin-left`
  with the fix spelled out, so that RTL is right without my thinking about it.
- As Midad, I want `:focus-visible` and `:hover` to restyle only the node whose state changed, so that moving the
  mouse over a 10,000-line document costs nothing.
- As an app author, I want `var(--accent)` from `tokens.css` and a `dark.css` under `@media (prefers-color-scheme:
  dark)`, resolved at build time into values guarded by that condition, which the app switches by setting it.
- As the owner reviewing a change, I want a misspelt property to fail the build with the line and the property it
  probably meant, not to be ignored.
- As a test author, I want to compile a stylesheet, build a table, and compare a text dump of every node's computed
  style with a golden file.

## Requirements

### Input

- R1 Input is plain `.css` that a CSS parser accepts: rules, nesting (flattened at compile time), `--custom`
  properties and `var()`, `calc()`, `min()`, `max()`, `clamp()`, `@import`, and `@media` with size,
  `prefers-color-scheme` and `prefers-reduced-motion` features. Any Bayān extension must still parse as CSS.
- R1a Custom properties are declared only in `:root` rules, at top level or inside `@media`. A `--custom` declaration
  in any other rule is an error naming `:root` as the place to move it.
- R2 Values: lengths in `px` and `%`, numbers, `auto`, keywords, colours as hex,
  `rgb()`/`rgba()` and `hsl()`/`hsla()`. `calc()` and friends fold to a constant at build time when every operand
  is constant; one mixing `%` with `px` compiles to a (percentage, offset) pair resolved by layout.
- R2a `px` is a device-independent pixel: layout multiplies it by the window's scale factor and snaps per spec 004
  R16a.

### Selectors and cascade

- R3 Selectors: type (a node role, spec 001), class, `#id`, `*`, descendant and child combinators, `:not()`, `:is()`,
  `:first-child`, `:last-child`, `:nth-child(an+b)`, the state pseudo-classes from the node table's flags (`:hover`,
  `:active` = pressed, `:focus`, `:focus-visible`, `:disabled`, `:checked` = ticked, `:selected`, `:expanded`,
  `:loading`), `::placeholder`, `::selection`. Classes and `#id` live in the node table (spec 001 addendum): each
  node holds a list of interned class ids, `#id` matches the node's name, and a class change marks style through the
  table like a flag change.
- R3a `::placeholder` and `::selection` rules fill two sub-groups, and only these properties are legal in them; any
  other property there is an error naming the legal ones:
  - `::placeholder` → the placeholder sub-group of the text group: `color`, `font-family`, `font-size`,
    `font-weight`, `letter-spacing`. A field no rule sets takes the node's own computed text value.
  - `::selection` → the selection sub-group of the paint group: `color`, `background-color`. A field no rule sets
    takes the engine initial value.
- R4 A selector that can match nothing is an error: an unknown type, an unknown pseudo-class, or a contradiction the
  compiler can prove (`:checked:not(:checked)`). (Owner 2026-12-10: the example "a role that can never have the
  state" is dropped until spec 001 has a role/state table; `Table.setFlag` accepts any flag on any role today.)
- R5 Cascade: specificity, then source order across the import order. Inherited properties are the font family,
  size, weight and line height, `letter-spacing`, `text-align`, `white-space`, `overflow-wrap`, `color` and
  `direction`. Every other property takes the engine initial value
  (layer 1) when no rule sets it.

### Properties and diagnostics

- R6 One property table: each entry gives the CSS name, the value grammar, inherited or not, the output group and
  field, and which marks a change sets (layout group → layout and paint, paint group → paint, text group → layout
  and paint). An entry may override its group's marks: `overflow` sits in the paint group but a change to or from
  `scroll` marks layout and paint, because a scroll container changes layout. The parser, cascade and output are
  generated from or driven by this table only.
- R7 Logical properties only. A physical property (`margin-left`, `left`, `text-align: left`, …) is an error whose
  message gives the logical replacement. The one safe rewrite is `width`/`height` → `inline-size`/`block-size`
  (and their min/max), applied with a warning.
- R8 Unknown property: an error naming the nearest known property when one is within edit distance 2.
- R9 Supported-elsewhere CSS (the owner's cut list): an error naming the supported alternative. Strict everywhere:
  there is no warn mode, in Lawh's base styles or in apps.
- R10 v1 properties: every field of spec 004 R3 (display, position, sizes and their min/max, margin, padding and
  border widths per logical side, the flex fields, `order`, insets); paint: `background-color`, `border-color`,
  `border-radius` (one to four lengths; the corners start-start, start-end, end-end, end-start), `opacity` (whole node, no group opacity yet), `overflow` (visible, hidden, scroll, as the clip
  flag of spec 003 R4); text: `color`, `font-family`, `font-size`, `font-weight`, `line-height`, `letter-spacing`,
  `text-align` (start, end, center), `white-space`, `overflow-wrap`, `direction`.
- R11 Every diagnostic gives file, line, column, a plain-English message, and the fix or alternative when there is
  one. The compiler reports every diagnostic in a file before failing, not only the first.

### Build-time output

- R12 The compiler's output is Bayān data: the interned class and id names, the rule list in cascade order with each
  selector compiled to a matcher (subject test plus ancestor steps), and each rule's declarations as typed group
  deltas. Custom properties resolve at build time. Each distinct `@media` condition (a color scheme, reduced motion,
  one size breakpoint) is one boolean in the output; a rule or value under `@media` is guarded by its conditions,
  and the output never enumerates combinations of conditions.
- R12a The compiler is a Bayān tool under `tools/style/`. It writes one generated `.byn` file per stylesheet set; the
  file is committed, and a script fails when regenerating it gives different bytes (as for the Unicode tables).
- R12b Size breakpoints (`min-inline-size`, `max-inline-size` and their `width` aliases on `@media`) are evaluated
  against the window size; crossing one flips its boolean (R18).
- R13 The output is deterministic: the same files give the same bytes on every machine.
- R14 Properties that exist in CSS but not yet in Lawh (the Non-goals list) give "not supported yet" as an error.

### Run-time resolution

- R15 The resolver runs in the node table's service walk for nodes with the style mark (spec 001 R6) and produces
  each node's computed groups: matching rules in cascade order, then inheritance from the parent's computed text
  group, then initial values. While resolving a node it records the node's variant-sensitivity mask: the set of
  `@media` conditions guarding any rule or value that the node's matching considered.
- R16 After resolving a node, the resolver compares each group with the previous one. A changed layout or text group
  marks layout, a changed paint group marks paint, and a changed property whose table entry overrides the marks
  (R6) sets those. A node whose inherited values are unchanged does not restyle
  its children unless they carry their own style mark.
- R17 State and class changes mark style only where a selector can see them. A flag or class change marks the node.
  It marks the node's subtree only when some compiled selector tests that flag or class in an ancestor step and the
  node matches that step's compound selector, with the changed flag or class taken as present. If any selector
  uses `:first-child`, `:last-child` or `:nth-child`, a structural edit marks the affected siblings. The compiler
  records, per flag and class, the ancestor-step compounds that test it, so the run time checks those compounds
  without scanning rules.
- R18 Flipping `@media` conditions (color scheme, reduced motion, a size breakpoint crossed by a resize) marks style
  only on nodes whose variant-sensitivity mask (R15) holds a flipped condition.
- R19 A frame with no style marks and no variant change resolves no node.

### Tests

- R20 The computed groups can be dumped as text per node in table order, for golden tests.

## Acceptance criteria

- A1 Golden tests: for a set of stylesheets and tables, the computed-style dump equals a hand-written golden in
  `testdata/style/`, covering specificity ties, source order across `@import`, inheritance, `:is`/`:not`,
  `:nth-child`, nesting, `var()` and `calc()`.
- A2 Diagnostics goldens: a set of bad stylesheets gives exactly the expected diagnostics (file, line, column, text)
  for: an unknown property with a near miss, `margin-left`, `width` (warning plus rewrite), `!important` (error),
  a not-supported-yet property (error), `:has()`, a selector that matches nothing, a `--custom` declared outside
  `:root`, `margin` in a `::placeholder` rule, and two errors in one file reported together.
- A3 Setting `:hover` on one node of 10,000, with no selector using `:hover` in an ancestor step, restyles exactly one
  node (counter). With `.menu:hover .item`, hovering a `.menu` node restyles that node's subtree and no other, and
  hovering a node without `.menu` restyles exactly one node.
- A4 A paint-only change (`:hover { background-color }`) marks paint and not layout. A `font-size` change marks
  layout.
- A5 Switching from light to dark restyles only nodes whose variant-sensitivity mask holds the color-scheme
  condition (counter); crossing a size breakpoint restyles only nodes whose mask holds that breakpoint.
- A5a Toggling `overflow` between `hidden` and `scroll` marks layout; `background-color` under `::selection` marks
  paint only; inherited `letter-spacing` and `text-align` reach a child that sets neither.
- A6 An idle frame resolves 0 nodes.
- A7 Compiling the same files twice, or on another OS, gives byte-identical output.
- A8 Adding a property is one table entry: a test property added in a fixture compiles, cascades and appears in the
  dump with no other edit.

## Law candidates

- Idle does no style work (R19, A6).
- No silent CSS: every declaration in an input file either reaches a computed group or produces a diagnostic (R6, R8,
  R9, R14).
- Logical only: no physical property reaches the output (R7).

## Decisions (were open questions)

Approved 2026-12-10 by the owner after Neon's review (relayed to Lawh by the Bayān session):

- Q1 (a) classes and `#id` in the node table, a spec 001 addendum (R3).
- Q2 (a) generated `.byn` files, committed, with a freshness check (R12a).
- Q3 (a) custom properties resolve at build time, with `@media` guards (R12). A flat run-time token table for Midad's
  user themes comes later (Non-goals).
- Q4 (a) window-size breakpoints, as boolean media conditions rather than variant cross-products (R12, R12b, R18).
- Q5 (b) strict everywhere: an unsupported or unknown property is a build error in apps too (R9, R14). This reverses
  Lawh's recommendation.
- Q6 (a) `px` = device-independent pixels × the scale factor (R2a).
- Q7 out of scope (Non-goals).

Neon's review, amended into the requirements: custom properties only on `:root` (R1a); sub-groups and legal
properties for `::placeholder` and `::selection` (R3a, R15); an ancestor-step flag or class marks the subtree only
when the node matches that step's compound (R17, A3); a per-node variant-sensitivity mask recorded while resolving
(R15, R18, A5); `letter-spacing`, `text-align`, `white-space` and `overflow-wrap` inherit, and an `overflow` change
involving `scroll` marks layout (R5, R6, R16, A5a).
