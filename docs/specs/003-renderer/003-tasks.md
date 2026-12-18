# 003 — Tasks
Plan: ./003-plan.md

Build order. Each task is one branch off `dev` with its tests; break-check each new test.

- [x] T1 Node table service outputs — files: `src/kit/ui/node/node.byn`, `tests/node.test.byn` (+ `testdata/node/`,
  `tests/node-goldens-cases.test.byn` if a dump changes) — covers: R5, R5a, R5b — done when: `Walk.paintIds` lists
  the cleared paint ids in pre-order; `Walk.removed` lists the ids removed by `remove`/`replace`/`clearRegion` since
  the last service, then empties; `relocate` and `Change.geometry` mark the whole subtree for paint; `Change.paint`
  marks paint only; the existing node tests pass.
- [x] T2 Display-list types and blend math — files: `src/kit/ui/render/list.byn`, `src/kit/ui/render/paint.byn`,
  `src/kit/ui/raster/blend.byn`, `tests/raster.test.byn` — covers: R2, R3, R4, R13, R14, R25 — done when: types
  compile in the two modules; `mul` equals `round(x·y/255)` for all 65,536 (x, y); premultiply → scale → over
  matches hand-computed values.
- [x] T3 Damage normalization — files: `src/kit/ui/render/damage.byn`, `tests/damage.test.byn` — covers: R7 —
  done when: overlap fixpoint, least-waste merge with re-run, tie by lowest pair, window clip; the 9-rect acceptance
  case passes; a seeded property test shows output is non-overlapping, ≤ 8, inside the window, and covers every input
  pixel.
- [x] T4 Synthetic glyph source — files: `src/kit/ui/render/glyph-source.byn`, `tests/render.test.byn` — covers:
  R12, R17 — done when: every (glyph, size) gives a deterministic mask with 0, partial and 255 coverage; phase ≠ 0
  fails.
- [x] T5 Software back end — files: `src/kit/ui/raster/buffer.byn`, `src/kit/ui/raster/raster.byn`,
  `tests/raster.test.byn` — covers: R9, R10, R11, R13, R14, R15, R16, R16a, R2 (ring/fill) — done when: clear and
  draw within damage only (sentinel test); rounded rect plus border is one blend per pixel; glyphs placed at
  `(o + 32) >> 6`; `pixelsWritten` meets the R16 bound with 1 base plus 3 marks in 10×10 of 1920×1080; the LRU
  cache stays under its byte cap and evicts the oldest.
- [x] T6 Recorder — files: `src/kit/ui/render/recorder.byn`, `tests/render.test.byn` — covers: R1, R4, R5, R5a,
  R5b, R6, R8 — done when: `setPaint` invalidates by `.paint`/`.geometry`/nothing; `frame` records only
  `paintIds`, damages old and new bounds, damages removed bounds, resizes damage the window; the 10,000-node
  one-leaf test records exactly 1 chunk; the idle frame gives 0 chunks, empty damage and 0 pixels; timing of R7 and
  assembly on 10k noted in the PR text.
- [x] T7 Test kit: PNG and golden compare — files: `src/kit/ui/testkit/png.byn`, `src/kit/ui/testkit/golden.byn`,
  `tests/render-goldens.test.byn` — covers: R19, R20, R22 — done when: encode→decode round-trips; `checkFormat`
  rejects a wrong size, a non-stored block and 257×1; a one-pixel flip fails naming x, y, expected and actual.
- [x] T8 Test kit: stand-in shaper, scenes, edit generator — files: `src/kit/ui/testkit/shaper.byn`,
  `src/kit/ui/testkit/scenes.byn`, `src/kit/ui/testkit/edits.byn` — covers: R18, R24 — done when: a mixed
  Arabic/English line shapes to one glyph per cluster in visual order; scenes build; the generator is seeded and
  reproducible.
- [x] T9 Golden tool and goldens — files: `tools/golden/gen-goldens.byn`, `tests/golden/render/*.png`,
  `tests/render-goldens-cases.test.byn`, `scripts/check-goldens.sh` — covers: R19, R20, R21, R23, R15 (import
  check) — done when: `render` writes the acceptance goldens (filled rect, rounded rect with border, partial-alpha
  overlap, nested clips, glyph run clipped at a damage edge, mixed Arabic/English line, translucent ring); `embed`
  output is fresh per the script; every golden test runs draw-twice; goldens land in their own `test:` commit.
- [x] T10 Incremental equals full — files: `tests/render.test.byn` — covers: R11, R24, R5a, R5b — done when: a few
  hundred seeded edit sequences, plus the move-parent, clip-change, sibling-reorder and remove cases, give
  incremental buffers byte-equal to full renders.
- [x] T11 Cross-platform goldens — covers: R14 — done when: the suite passes on Linux x64 (ccc offload, asked
  first) with goldens made on macOS arm64.

Laws (drafted with `/laws new`; enactment is the owner's edit):

- [x] T12 enact L001 incremental equals full (L-a) — done when: owner sets `status: enacted`.
- [x] T13 prove L001 via /prove — after T10 — done when: `laws-check.js --run` holds.
- [x] T14 enact L002 no pixel outside damage (L-b) — done when: owner sets `status: enacted`.
- [x] T15 prove L002 via /prove — after T5 — done when: `laws-check.js --run` holds.
- [x] T16 enact L003 idle frame does nothing (L-c) — done when: owner sets `status: enacted`.
- [x] T17 prove L003 via /prove — after T6 — done when: `laws-check.js --run` holds.
- [~] T18 enact L004 draw twice equals once (L-d) — done when: owner sets `status: enacted`. — dropped: L004 retired by the owner 2026-12-10.
- [~] T19 prove L004 via /prove — after T9 — done when: `laws-check.js --run` holds. — dropped: L004 retired by the owner 2026-12-10.
- [x] T20 enact L005 back end sees only the contract (L-e) — done when: owner sets `status: enacted`.
- [x] T21 prove L005 via /prove — after T9 — done when: `laws-check.js --run` holds.
- [~] T22 enact L006 goldens decode within bound (L-f) — done when: owner sets `status: enacted`. — dropped: L006 retired by the owner 2026-12-10.
- [~] T23 prove L006 via /prove — after T9 — done when: `laws-check.js --run` holds. — dropped: L006 retired by the owner 2026-12-10.

## Analyze

Every R1–R25 (with R5a, R5b, R16a) maps to at least one task: R1 T6; R2 T2, T5; R3 T2; R4 T2, T6; R5 T1, T6;
R5a T1, T6, T10; R5b T1, T6, T10; R6 T6; R7 T3; R8 T6; R9–R11 T5, T10; R12 T4; R13 T2, T5; R14 T2, T5, T11;
R15 T5, T9; R16 T5; R16a T5; R17 T4; R18 T8; R19 T7, T9; R20 T7, T9; R21 T9; R22 T7; R23 T9; R24 T8, T10; R25 T2.
Every task traces to a "Changes by area" entry of the plan. No orphans. T11 needs the user's yes for a cloud session;
T12–T22 (even) needed the owner's enactment: given 2026-12-10 for L001, L002, L003, L005; L004, L006 retired.
- [x] T24 R7 amendment: more than 64 raw damage rectangles collapse to their bounding rectangle — files: src/kit/ui/render/damage.byn, tests/damage.test.byn — covers: R7 — done when: a frame with 65 rects gives one bounding rect, 64 still merge pairwise, break-checked
