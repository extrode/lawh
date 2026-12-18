# Constitution — Lawh

Binding project rules. These are the WON'T-change decisions. Agents and humans obey them;
changing one is a deliberate governance act, not a casual edit. This is NOT lessons-learned
(see docs/lessons/) and NOT mechanical conventions (see docs/conventions.md).

Status: draft (from the owner's kit.ui decisions, the 2026-12-09 sizing and Loom's lessons; awaiting the owner's review) · Last reviewed: 2026-12-09

## Stack constraints
- Written in Bayān. Hand-written assembly only for kernels a profile shows are hot (blits, coverage
  rasterization, UTF-8 scans), never as the bulk of the code.
- C only through Bayān's FFI (spec 023 phase 4) and only for what Bayān cannot do itself: OS windowing and
  input, GPU APIs, the shaper (HarfBuzz or the platform shaper), font loading.
- No runtime CSS parser and no reflection: markup and styles are compiled at build time. The style compiler
  rejects unknown properties and selectors that can match nothing.
- No hand-mirrored bindings in other languages. If a C ABI is ever exposed, every binding is generated from
  one source.
- Pin the Bayān release in use; a Bayān upgrade is its own commit.

## Architecture invariants
- Everything above the platform layer builds and tests headless: node table, layout, style resolution,
  renderer (software back end into a pixel buffer), event routing, text.
- One renderer emits a display list of quads and glyph runs; back ends (software first, then D3D11 / Metal /
  Vulkan or GL) consume the same list. Damage rectangles are part of the back-end contract from the first
  version. App code never changes between back ends.
- Zero work when idle: no timers unless an animation or caret blink runs. Dirty bits (style, layout, paint,
  descendant) skip clean subtrees; only damaged rectangles redraw.
- Hit-testing uses the current frame's layout, never the previous frame's.
- The platform layer owns the window; no host app runs a second window procedure.
- Logical properties (start/end) resolve to physical ones per node, before layout.
- Lists, tables and trees are virtualized from the first version.
- `kit.ui.text` imports only Bayān `core` and `std`, never another Lawh module, so it can move to Bayān
  `std.text` without a rewrite (decision 001).
- BiDi (UAX #9), grapheme clusters (UAX #29) and line breaking (UAX #14) are part of the text core; each OS
  shapes and draws glyph runs with its own text engine behind the platform boundary (decision 003); glyph caches
  key on font, glyph id and size, never on code point.
- Every node has a stable id, a role and an accessible name from the first node-table design, so the OS
  accessibility bridges (UIA, NSAccessibility, AT-SPI) can be added without a rewrite.
- Interface text (anything shown or announced: labels, titles, tooltips, accessible names, announcements) is a
  `Text`, never a `string`: a catalog message, or `Text.verbatim` for user data and identifiers. Law L027
  (every shown or announced text is a catalog message or marked verbatim) enforces it.
- Grown under a real app (Midad): a feature lands when an app needs it. Exception: the standard control set
  of spec 011 (M2 and M3) is built ahead, so a simple app needs no custom controls (owner, 2026-12-11).

## Budgets
- App binary: 2–3 MB for a typical app; measured on every release.
- Idle window at 1080p: under 20 MB private working set with a GPU back end (to be confirmed against
  File Pilot measured on wlt1).

## Testing
- Golden tests drive layout, style and event routing; golden images (pixel-exact, software back end)
  drive the renderer. Every pixel test also draws twice with partial-alpha content.
- A test never expects a default value as proof that wiring works.
- No milestone is gated on a manual check alone; a manual check names the build's commit.
- UAX #9 and UAX #29 pass Unicode's own conformance files in full.
- Every UI-facing change ships with a `UiTest` (`src/kit/ui/testkit/ui.byn`); a change to the windowed path also
  with a `scripts/ui-check-macos.sh` case (docs/architecture/004-ui-testing.md). Added 2026-12-11: the user
  found gaps by hand that no test drove.
- Every UI test runs under the handler budget and hang checks (`UiTest.frames` fails a test on a budget report;
  L031), so a slow handler fails CI rather than a user.
- A rule here that a test can check is also a law: state it in `docs/laws/` and point at it
  from here. The constitution is read; laws are run.

## Governance
- Supersedes ad-hoc practices. To change a rule: record the change + date + why, right here.
