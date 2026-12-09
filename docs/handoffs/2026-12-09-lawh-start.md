# Lawh: start handoff

Date: 2026-12-09. Name picked by the owner 2026-12-09 (لوح, the tablet Midad's ink goes on). Bayān import name: `kit.ui`.

## What this is

A UI library in Bayān: markup and CSS-subset styles compiled at build time, a retained node table, layout,
a renderer with software and GPU back ends, text with correct BiDi, about 20 controls, three OSes. The decisions
the owner made so far are in `docs/design/2026-12-09-kit-ui-decisions-so-far.md`; the sizing and the
recommended order in `docs/design/2026-12-09-kit-ui-what-it-takes.md`; what the earlier Rust attempt (Loom) teaches
in `docs/design/2026-12-09-loom-what-to-borrow.md`.

## Where things stand

- No code. Bayān 0.5.0 is being cut; Bayān cannot call C yet (spec 023 phase 4), so nothing can open a window.
- What can start now, without C: everything headless. Node table, layout, style compiler, renderer into a
  pixel buffer with golden images, event routing. That is phase 0 below.
- Midad (`~/Developer/extrode.com/midad`) runs its own phase 0 (buffer, display map, cursor model) in parallel, on top of
  this repo's text layer.
- Draft specs: `docs/specs/001-node-table/001-spec.md`, `docs/specs/002-text-layer/002-spec.md` (owner review next).

## Phases

| Phase | Gate | Delivers |
|---|---|---|
| 0 | Bayān 0.5.0 | Headless: node table with dirty bits and a11y fields, display list + damage + software rasterizer with golden images, flex layout subset with logical properties, style compiler for a CSS subset |
| 1 | Bayān spec 023 phase 4 (FFI) | Windows platform layer, shaping (HarfBuzz) and glyph atlas, Midad's window on screen |
| 2 | phase 1 | Text input with IME on Windows, scroll, focus, first controls; second app (small file browser) |
| 3 | Bayān markup feature | Markup lowering into the node table, the rest of the controls, theming |
| 4 | phase 3 | GPU back end (D3D11), UIA accessibility, memory budget measured against File Pilot |
| 5 | Bayān 027 phase 2 (threads) | macOS, then Linux |

## First steps

1. Spec 001 (node table): ids, roles, names, state flags as pseudo-classes, dirty bits with descendant
   propagation. Borrow Loom's `02-deep-design.md:99-139`.
2. Spec 002 (text layer `kit.ui.text`): UAX #9, UAX #29, width; imports only core and std so it can move to
   Bayān `std.text` later (decision 001). Midad's buffer and cursor depend on it.
3. Spec 003 (renderer): display list chunked per node, damage rectangles in the back-end contract, software
   rasterizer for rects, rounded rects, borders and coverage-mask glyph blits; golden-image format and harness.
4. Spec 004 (layout): flex subset, measure/arrange, logical→physical resolution per node.
5. Spec 005 (style compiler): CSS subset, selectors, cascade at build time into typed style groups; rejects
   unknown properties and dead selectors.

## Decided

- 2026-12-09: hybrid core; text layer in Lawh, promotable to Bayān `std.text`
  (`docs/decisions/2026-12-09-001-hybrid-core-and-text-home.md`).

## Open owner calls

1. Priority of Bayān spec 023 phase 4 (FFI); Lawh phase 1 and Midad's window both wait on it.
2. Software-only v1, or software plus a GPU back end before the memory goal counts as met.
