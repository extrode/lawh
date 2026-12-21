# Current Task: Rasterise images in headless UI goldens

**Task:** V2b — retain image presenter calls in `UiTest` frames and rasterise their pixels, then refresh affected goldens

**From:** work/tasklist.md V2b, `docs/plans/2026-12-21-014-v2b-image-goldens.md` and the testkit entry in `work/todo.md`

**Started:** 2026-12-21, while V3 waits for owner decisions

## Dependencies
- V2 is committed at `4801de1c`: real grid icon images, 2,801 tests, l10n-check, full laws and final Neon review pass.
- `UiTest.framesOf` currently ignores `image ` calls and `UiFrame.raster` draws fills, paths and synthetic glyphs only. Consequently `gallery-grids` loses placeholder borders but cannot show the new icon pixels.

## What to do
1. Neon designs the smallest compatible call/frame representation that carries actual pixel data without breaking existing fake-platform call assertions or making large image transcripts unbounded.
2. Sol implements parsing, ordered/clipped image rasterisation and focused tests; existing non-image goldens must remain byte-identical.
3. Regenerate and inspect affected goldens, then embedded cases. Verify `gallery-grids` now shows the four deterministic file icons.
4. Run the full suite, l10n-check, laws, structure audit and diff checks. Neon reviews the complete diff before merge.

## Delivery
- Neon owns design and final review; Sol (GPT) owns coding and focused tests; the main session owns integration and gates.

## Blocked separately
V3 sticky/group-aware layout is **not** being implemented around its owner blocker. See `work/status/next.md`, `docs/plans/2026-12-21-014-v3-sticky-group-layout.md` and the coordination board.
