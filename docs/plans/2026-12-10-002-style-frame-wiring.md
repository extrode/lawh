# Style into the frame loop

Spec 005's plan (`docs/specs/005-style-compiler/005-plan.md`, "Frame order for a host") leaves two gaps: nothing
copies the paint group into the renderer's `PaintInput`, and no single call runs a frame. A host or Midad would have
to rebuild both.

## Changes

1. `src/kit/ui/render/recorder.byn` — `Renderer.setDecoration(ref table, for id, to input)`: sets every paint field
   from `input` but keeps the node's rect and glyph runs (layout and text own those). Same invalidation as
   `setPaint`.
2. `src/kit/ui/layout/layout.byn` — `Layout.factor`: the scale factor, read-only.
3. `src/kit/ui/style/resolver.byn` — `Styler.paintChanged`: ids whose paint group or border widths changed, or that
   were resolved for the first time, in the last `run` (the plan's `StylePass.paintChanged`, kept as a field like
   the `resolved` counter so `run` stays `void`). `Styler.conditions(inlineSize, dark, reducedMotion)` delegates to
   the private sheet.
4. `src/kit/ui/style/pipeline.byn` — `Pipeline { styler, layout, renderer, dark, reducedMotion }` and
   `Pipeline.frame(ref table, width, height, clear, measurer) -> Frame`:
   conditions from `width / layout.factor` → `styler.run` → `setDecoration` per `paintChanged` (background, border
   colour, block-start border width and radius scaled and rounded half up, clips, opacity) → `layout.run` →
   `layout.place` → `renderer.render` in layout's paint order.
5. `tests/style-pipeline.test.byn` — first frame paints the styled box; idle frame records nothing; a class change
   re-records only that node; a breakpoint flip restyles; a non-styled node keeps its own `setPaint` runs.

## Out of scope (todo)

- Text colour and font into glyph runs (the caller shapes text).
- Per-side border widths and colours (the renderer draws one uniform border).
