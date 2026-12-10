# 005 — Style compiler: CSS subset, selectors, build-time cascade into typed groups
Status: draft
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

## User stories

- As a control author, I want `margin-inline-start: 8px` on `.sidebar` and the compiler to refuse `margin-left`
  with the fix spelled out, so that RTL is right without my thinking about it.
- As Midad, I want `:focus-visible` and `:hover` to restyle only the node whose state changed, so that moving the
  mouse over a 10,000-line document costs nothing.
- As an app author, I want `var(--accent)` from `tokens.css` and a `dark.css` under `@media (prefers-color-scheme:
  dark)`, resolved at build time into two precompiled variants the app switches between.
- As the owner reviewing a change, I want a misspelt property to fail the build with the line and the property it
  probably meant, not to be ignored.
- As a test author, I want to compile a stylesheet, build a table, and compare a text dump of every node's computed
  style with a golden file.

## Requirements

### Input

- R1 Input is plain `.css` that a CSS parser accepts: rules, nesting (flattened at compile time), `--custom`
  properties and `var()`, `calc()`, `min()`, `max()`, `clamp()`, `@import`, and `@media` with size,
  `prefers-color-scheme` and `prefers-reduced-motion` features. Any Bayān extension must still parse as CSS.
- R2 Values: lengths in `px` (device-independent pixels) and `%`, numbers, `auto`, keywords, colours as hex,
  `rgb()`/`rgba()` and `hsl()`/`hsla()`. `calc()` and friends fold to a constant at build time when every operand
  is constant; one mixing `%` with `px` compiles to a (percentage, offset) pair resolved by layout.

### Selectors and cascade

- R3 Selectors: type (a node role, spec 001), class, `#id`, `*`, descendant and child combinators, `:not()`, `:is()`,
  `:first-child`, `:last-child`, `:nth-child(an+b)`, the state pseudo-classes from the node table's flags (`:hover`,
  `:active` = pressed, `:focus`, `:focus-visible`, `:disabled`, `:checked` = ticked, `:selected`, `:expanded`,
  `:loading`), `::placeholder`, `::selection`.
- R4 A selector that can match nothing is an error: an unknown type, an unknown pseudo-class, or a contradiction the
  compiler can prove (`:checked:not(:checked)`, a role that can never have the state).
- R5 Cascade: specificity, then source order across the import order. Inherited properties are the font family,
  size, weight and line height, `color` and `direction`. Every other property takes the engine initial value
  (layer 1) when no rule sets it.

### Properties and diagnostics

- R6 One property table: each entry gives the CSS name, the value grammar, inherited or not, the output group and
  field, and which marks a change sets (layout group → layout and paint, paint group → paint, text group → layout
  and paint). The parser, cascade and output are generated from or driven by this table only.
- R7 Logical properties only. A physical property (`margin-left`, `left`, `text-align: left`, …) is an error whose
  message gives the logical replacement. The one safe rewrite is `width`/`height` → `inline-size`/`block-size`
  (and their min/max), applied with a warning.
- R8 Unknown property: an error naming the nearest known property when one is within edit distance 2.
- R9 Supported-elsewhere CSS (the owner's cut list): a warning by default, an error in strict mode, naming the
  supported alternative. Strict mode is set per package.
- R10 v1 properties: every field of spec 004 R3 (display, position, sizes and their min/max, margin, padding and
  border widths per logical side, the flex fields, `order`, insets); paint: `background-color`, `border-color`,
  `border-radius`, `opacity` (whole node, no group opacity yet), `overflow` (visible, hidden, scroll, as the clip
  flag of spec 003 R4); text: `color`, `font-family`, `font-size`, `font-weight`, `line-height`, `letter-spacing`,
  `text-align` (start, end, center), `white-space`, `overflow-wrap`, `direction`.
- R11 Every diagnostic gives file, line, column, a plain-English message, and the fix or alternative when there is
  one. The compiler reports every diagnostic in a file before failing, not only the first.

### Build-time output

- R12 The compiler's output is Bayān data: the interned class and id names, the rule list in cascade order with each
  selector compiled to a matcher (subject test plus ancestor steps), and each rule's declarations as typed group
  deltas. Custom properties resolve at build time; a value that differs between `@media` variants becomes one entry
  per variant, chosen at run time by the active variant set.
- R13 The output is deterministic: the same files give the same bytes on every machine.
- R14 Properties that exist in CSS but not yet in Lawh (the Non-goals list) give "not supported yet" as a warning,
  or an error in strict mode.

### Run-time resolution

- R15 The resolver runs in the node table's service walk for nodes with the style mark (spec 001 R6) and produces
  each node's computed groups: matching rules in cascade order, then inheritance from the parent's computed text
  group, then initial values.
- R16 After resolving a node, the resolver compares each group with the previous one. A changed layout or text group
  marks layout, and a changed paint group marks paint. A node whose inherited values are unchanged does not restyle
  its children unless they carry their own style mark.
- R17 State and class changes mark style only where a selector can see them. A flag or class change marks the node.
  If any compiled selector tests that flag or class in an ancestor step, it marks the node's subtree. If any selector
  uses `:first-child`, `:last-child` or `:nth-child`, a structural edit marks the affected siblings. The compiler
  records which flags and classes appear in ancestor steps, so the run time knows without scanning rules.
- R18 Switching the active `@media` variant set (color scheme, reduced motion, a size breakpoint crossed by a resize)
  marks style only on nodes matched by a rule whose values differ between the old and new sets.
- R19 A frame with no style marks and no variant change resolves no node.

### Tests

- R20 The computed groups can be dumped as text per node in table order, for golden tests.

## Acceptance criteria

- A1 Golden tests: for a set of stylesheets and tables, the computed-style dump equals a hand-written golden in
  `testdata/style/`, covering specificity ties, source order across `@import`, inheritance, `:is`/`:not`,
  `:nth-child`, nesting, `var()` and `calc()`.
- A2 Diagnostics goldens: a set of bad stylesheets gives exactly the expected diagnostics (file, line, column, text)
  for: an unknown property with a near miss, `margin-left`, `width` (warning plus rewrite), `!important` in default
  and strict mode, `:has()`, a selector that matches nothing, and two errors in one file reported together.
- A3 Setting `:hover` on one node of 10,000, with no selector using `:hover` in an ancestor step, restyles exactly one
  node (counter). With such a selector, it restyles that node's subtree and no other.
- A4 A paint-only change (`:hover { background-color }`) marks paint and not layout. A `font-size` change marks
  layout.
- A5 Switching from light to dark restyles only nodes whose matched rules differ between the variants.
- A6 An idle frame resolves 0 nodes.
- A7 Compiling the same files twice, or on another OS, gives byte-identical output.
- A8 Adding a property is one table entry: a test property added in a fixture compiles, cascades and appears in the
  dump with no other edit.

## Law candidates

- Idle does no style work (R19, A6).
- No silent CSS: every declaration in an input file either reaches a computed group or produces a diagnostic (R6, R8,
  R9, R14).
- Logical only: no physical property reaches the output (R7).

## Open questions

- Q1 Where node classes and `#id` live. (a) In the node table: a class list per node (interned ids) and `#id`
  matching the node's name. This is a spec 001 addendum, and a class change marks style through the table.
  (b) A side table in the style module, keyed by node id. Recommended: (a). Classes are node state like flags, and
  (b) duplicates the removal bookkeeping.
- Q2 Output form. (a) The compiler is a Bayān tool (`tools/style/`). It writes a generated `.byn` file per
  stylesheet set, committed and checked for freshness by a script, as the Unicode tables are. (b) A data blob the
  app loads. That needs `fs` or embedding (Bayān 0.4.4 has neither in a library). Recommended: (a). Moving to a
  build step is a later swap once Bayān has build hooks.
- Q3 Custom properties at run time. (a) Build time only, with `@media` variants as precompiled sets (R12).
  (b) Also run-time `--custom` set from app code. Recommended: (a). (b) breaks "everything resolves at build time",
  and a theme switch is a variant.
- Q4 Size breakpoints. (a) `@media (min-width…)` is evaluated against the window size and switches variants when a
  breakpoint is crossed (R18). (b) Only color-scheme and reduced-motion in v1. Recommended: (a). Midad's sidebar
  wants a narrow-window rule.
- Q5 Strict mode default. (a) Default warn, per the owner's decision; Lawh's own base styles build in strict mode.
  (b) Strict by default everywhere. Recommended: (a), as decided.
- Q6 Unit of `px`. (a) Device-independent pixels times the window scale factor, with snapping per spec 004 R16a.
  (b) Device pixels. Recommended: (a). Spec 003 excludes fractional scale factors from the renderer, not from
  layout input.
- Q7 Third-party stylesheets beyond the subset: the owner's open question. This draft applies R9 and R14 (warn or
  strict). Anything more is the owner's call.
