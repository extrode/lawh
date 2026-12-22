# Plan 014 V2b — image pixels in headless UI goldens

Status: implemented by Sol (GPT) in `700144c5`, reviewed by Neon with no high/medium findings, and integrated in `c28c8af8`.

## Verified starting point

- `Platform.drawImage` (`src/kit/platform/platform.byn`) delegates to a native host unchanged; without a host its fake call contains only image dimensions, rect and alpha.
- `UiTest.framesOf` / `UiFrame.raster` (`src/kit/ui/testkit/ui.byn`) ignore that call. `UiSession.frame()` already calls the same `framesOf`; there is no separate image parser in `session.byn` to update.
- Image bytes are premultiplied RGBA (`render/contract/list.byn` and `Platform.drawImage`). Do not premultiply them again.
- `Software.drawImage` (`raster/raster.byn`) defines center sampling, bilinear 1/256 weights, edge clamping, alpha scaling and source-over behavior to mirror.

## Call format

Keep one fake call per draw and the existing eight-token prefix unchanged; append a payload:

- `empty` for an empty image.
- `solid <rrggbbaa>` when every pixel is identical: O(1) transcript size, including large solid test images.
- `rle <runCount> <len>:<rrggbbaa> ...` for repeated runs.
- `raw <lowercase-hex-rgba>` when raw is shorter than RLE, bounding pathological payloads to eight hex characters per pixel rather than allowing RLE expansion.

Choose the shorter of RLE and raw for non-solid images; never truncate or downsample, because the golden must contain actual pixels. Build payloads with `StrBuf`/byte lists, not quadratic string rebuilding. Native host and stdio behavior do not change. Existing `startsWith("image ")` checks and call counts remain valid; update the one exact assertion in `tests/present.test.byn`.

## Frame and raster

1. Add an owning `UiImage` (order, width, height, rect, alpha, optional clip, `List<u8>` pixels) and `UiFrame.images` in `testkit/ui.byn`. Decode solid/RLE/raw into owned lists and validate exact byte counts and malformed input. Accept a legacy eight-token metadata-only call as an image with no drawable pixels.
2. Assign a per-frame sequence to fills, paths and images. Keep the existing raster branch untouched when `images.length == 0`, so every non-image golden remains byte-identical, including hand-built frames. With images, composite fills/paths/images in call order; glyph runs retain their existing final pass.
3. Rasterise into the scaled `PixelBuffer` with rect/clip intersection, center sampling and the same integer bilinear/edge-clamp rules as `Software.drawImage`. Treat source bytes as already premultiplied, apply image alpha with `Blend.scaled`, then `Blend.over`. Move owned pixel lists into `UiImage`; borrow spans only during drawing.

## Tests and gates

- Add focused `tests/ui-image-golden.test.byn` coverage with uniquely named helpers: solid, non-solid/RLE and raw fallback, malformed payload, legacy call, alpha over a fill, clip/clip-none, up/downscale, fill→image→fill and image/path ordering, and a large solid image whose call stays O(1).
- Prove `UiSession.frame()` accepts the new payload through the shared parser. Keep all existing non-image expectations unchanged except the intentional exact image-call assertion.
- Run focused tests and the full suite. Regenerate with `bash scripts/gen-goldens.sh ui`, inspect every changed PNG (only actual image regions may change), then `bash scripts/gen-goldens.sh ui-embed`. Also regenerate Look goldens with `bash scripts/check-look.sh --goldens` when the suite identifies image-bearing Look scenes, and refresh their embedded cases. `gallery-grids` must show four deterministic file icons.
- Run `bash scripts/l10n-check.sh`, full laws, structure audit and `git diff --check`. Neon reviews the complete diff before integration.

## Delivery

- Added focused parser/raster/live-session coverage in `tests/ui-image-golden.test.byn`; updated the exact fake image-call assertion in `tests/present.test.byn`.
- Refreshed 12 image-bearing PNGs: two UI gallery goldens and ten Look image/menu/scroll goldens, plus embedded cases. Inspection confined every change to image regions; non-image goldens are unchanged and `gallery-grids` shows four file icons.
- Main-branch verification: **2,811 passed**; l10n-check and `git diff --check` pass; full `laws-check.js --run` reports **All laws hold (36 enacted, 19 proposed)**. Structure audit reports zero errors with the known naming/numbering/external-worktree warnings.
- Sol's implementation commit is `700144c5`; the main-branch integration merge is `c28c8af8`.

## Separate blocker

V3 sticky/group-aware layout remains blocked on the owner decisions in `2026-12-21-014-v3-sticky-group-layout.md`; none of that work is part of V2b.
