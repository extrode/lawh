# Audit v0.8.0: render, raster, present, anim, node, units

- Tree: dev at 3ee06e83. Scope: `src/kit/ui/{render,raster,present,anim,node,units}/`, plus callers where a finding depends on them.
- Method: code reading with Read and grep. No build or test was run, and semble and the bayan MCP were not used. Every "actual" result is derived from the code, not observed.
- One calculation was run: a Python port of the rect geometry (no pixels) of the test at `tests/effects.test.byn:75`, used in RRA-01 only.
- Paths without a prefix are under `src/kit/ui/`; `tests/` and `work/` are at the root.
- Not read: `render/contract/glyph-source.byn`, `node/ax.byn`, the full body of `node/node.test.byn`.
- L004 (draw idempotent) is retired as a duplicate of L001, so idempotency is judged here under L001.

| Severity | Count | IDs |
|---|---|---|
| P0 | 0 | |
| P1 | 1 | RRA-01 |
| P2 | 7 | RRA-02 to RRA-08 |
| P3 | 14 | RRA-09 to RRA-22 |

## P1

### RRA-01: Damage that joins into one rect can blur part of a backdrop
- **Severity / Category:** P1, Bug (L001, L043)
- **Where:** `render/recorder.byn:475-486`; `render/damage.byn:21-29`, `61-80`; `raster/raster.byn:206-235`
- **Description:** `widenForBackdrops` first runs on the raw rects. It runs again after `Damage.normalized` only when `damage.length > 1`. Overlapping rects (or more than 64 raw ones) can join into exactly one rect that partly meets a backdrop none of the raw rects met, and that rect is never widened.
  - Example: pending `(0,0,10,100)` and `(0,90,100,10)`, backdrop `(50,20,200,40)`. Neither rect meets it. Their join `(0,0,100,100)` covers x 50 to 100 of it.
  - `drawBackdrop` blurs only the covered part and repeats its edge pixels, so the result differs from a whole frame and leaves a seam until the next full repaint there.
  - Ordinary trigger: content that moves a short way diagonally beside a menu, tooltip or dialog with `backdrop-filter`.
  - The 500-step test at `tests/effects.test.byn:75` reaches this state once by the geometry port: step 445, damage `(26,43,33,15)`, backdrop `(14,34,16,10)`, an overlap of 4 by 1 pixels. The test is presumably green because that overlap shows no difference; this was not run.
- **Proposed fix:** Change the condition on line 477 to `damage.length > 0`. The loop needs no other change: `widenForBackdrops` runs until nothing grows, so one rect takes one pass.
- **Regression / mutation test:** In `tests/effects.test.byn`: a 260 by 100 window, a striped background, a backdrop at the rect above, and one node moved so that its old and new extents are the two rects above; assert `RdmgCheck.frame`. Also assert that no damage rect partly meets a backdrop on every step of the random test. Mutation: put back `> 1`.
- **Lesson:** A property established on the raw damage must be checked again after every step that joins rects, including a join down to one.

## P2

### RRA-02: Declared damage drops other changes of the same frame
- **Severity / Category:** P2, Bug (L043)
- **Where:** `render/recorder.byn:73-102`, `149-194`, `202-335`, `442-456`
- **Description:** Two ways to leave stale pixels:
  - `setPaint` replaces the whole input, including `damage`. Two declaring `setPaint` calls before one render keep only the second call's rects.
  - Paint-only setters (`setDecoration` with a new background, `setRuns`, `setRects`, `setImages`, `setPaths`, `setMaterial`) do not mark the node `wide`. With `setDamage` in the same frame, only the declared rects are damaged, whatever the other setter changed.
  - Declaring callers are `control/grid.byn:1504-1509` and `1534-1537`. I did not prove that the grid paints twice before one render, so this is certain for the renderer's API and unproven for the shipped UI.
- **Proposed fix:** In `setPaint`, when the node has an unrendered change, append the earlier damage to the new; if the earlier change declared none, leave `damage` null. For the single setters, state in the `setDamage` comment that the rects must cover every change since the last render, or keep a per-node "undeclared change" flag that `setDamage` callers clear on purpose.
- **Regression / mutation test:** In `tests/render-damage.test.byn`: (1) move prim A, `setPaint` with A's rects, move prim B, `setPaint` with B's rects, render once, assert equality with a whole frame. (2) `setDamage` of one corner plus a new background through `setDecoration`, same assertion. Mutation: drop the append.
- **Lesson:** Per-frame accumulators must be merged by setters, never replaced with the rest of the input.

### RRA-03: Every restyle of a clipping node invalidates its whole subtree
- **Severity / Category:** P2, Bug (performance)
- **Where:** `render/recorder.byn:162-163`; `style/pipeline.byn:280`, `201-218`
- **Description:** `setDecoration` ignores the input's rect, but its geometry test compares `paddingBox(inputs[s])` (the real rect) with `paddingBox(input)`. `decorationOf` always passes a zero rect, so for any `clips: true` node with a non-zero rect the two differ and `geometry` is always true. A hover colour change, or a rewrite with identical values, marks `wide` and re-records every descendant. The early return on line 168 is unreachable for these nodes, and declared or compared damage is discarded. Pixels stay correct. Scroll views, text inputs and grid parts use `overflow: hidden`.
- **Proposed fix:** Compare the insets, not the boxes: give a copy of `input` the stored rect before calling `paddingBox`, or compare the four effective border widths.
- **Regression / mutation test:** In `tests/render.test.byn`: a clipping node of 10 by 10 with one child. Call `setDecoration` with the same values and a zero rect; assert nothing is pending and the next frame records 0. Then change only the background; assert `recorded == 1`. Mutation: restore the comparison with the input's own rect.
- **Lesson:** When a setter documents a field as ignored, no comparison in it may read that field.

### RRA-04: Per-side borders paint translucent corners twice
- **Severity / Category:** P2, Bug
- **Where:** `render/recorder.byn:844-859`
- **Description:** The top and bottom strips span the full width and the left and right strips the full height. Where two sides meet, a translucent colour, or any colour under opacity below 1, blends twice and the corner is darker. The uniform ring avoids this (`raster/raster.byn:131` states no pixel blends twice). Both back ends are affected, since the strips are in the list. `table::part(header)` has both an inline-end and a block-end border (`control/look/controls.css:439-442`), so a faded or translucent grid line shows it.
- **Proposed fix:** Start the left and right strips below the top strip and end them above the bottom strip, clamped to the rect.
- **Regression / mutation test:** A 20 by 20 box, no background, border colour alpha 128, widths top 2, right 2, bottom 2, left 0. Assert that the top-right pixel equals a mid-edge pixel; repeat with an opaque colour at opacity 0.5. Mutation: restore the full height.
- **Lesson:** Test every decoration once with alpha; opaque colours hide overlap.

### RRA-05: The presenter's square border ring can leave its box and overlap itself
- **Severity / Category:** P2, Bug (the host side of L002 and L043)
- **Where:** `present/present.byn:317-323`; reference `raster/raster.byn:133-170`
- **Description:** The four ring fills are cut by the clip only, not by `b.rect`.
  - With a border wider than the box is high or wide, the fills go past the box. Those pixels are outside the chunk's extent, so damage never cleans them.
  - With `h < 2 * w`, the top and bottom fills overlap, and a translucent border blends twice.
  - The raster confines the ring to the box, so the two back ends disagree. The recorder fixed the same fault for per-side strips (test at `tests/render-damage.test.byn:163`).
- **Proposed fix:** Clamp the top height to `min(w, h)`, the bottom height to what remains, and each side likewise.
- **Regression / mutation test:** In `tests/present.test.byn`: a 10 by 1 box with a 3 px translucent border. Replay the fake platform's fills into a buffer and compare it with `Software`; also assert that each fill lies inside the box. Repeat with 4 by 5 and border 3. Mutation: remove the clamp.
- **Lesson:** A geometry fix in one back end needs the same case run against the other.

### RRA-06: A rounded clipping box clips its children square
- **Severity / Category:** P2, API-Shape
- **Where:** `render/recorder.byn:470`, `767-776`
- **Description:** `childClips` holds only the padding-box `Rect`, and the contract's chunk clip has no radii. With `overflow: hidden` and `border-radius`, a child's background or image fills the corner that CSS cuts round. I found no note of this as an accepted limit in `work/todo.md` or the specs, but the search was by keyword.
- **Proposed fix:** Either document it where the CSS reference lists `overflow`, or add one optional rounded clip (rect plus `Corners`) to the chunk, applied by both back ends. The first is the smaller step for v0.8.0.
- **Regression / mutation test:** A 20 by 20 clipping box with radius 8 and a red child filling it: pixel (0, 0) keeps the clear colour. Incremental and whole frames must agree when only the child changes. Mutation: ignore the radii.
- **Lesson:** A clip type that holds only a rect silently limits every later decoration feature.

### RRA-07: Corner radii are capped one by one, not scaled as CSS does
- **Severity / Category:** P2, Bug
- **Where:** `raster/raster.byn:152`, `598-601`; `present/present.byn:436-443`, `460`; quadrant choice `render/contract/list.byn:78-82`
- **Description:** Each radius is capped at half the shorter side. CSS scales all radii by one factor, and only when two neighbours add up to more than their side. A 40 by 40 box with `border-radius: 40px 0 0 0` therefore gets 20, and `30px 30px 0 0` on a 60 by 40 box gets 20 and not 30. Uniform radii give the same result both ways. The two back ends agree, so parity tests do not show it.
- **Proposed fix:** Resolve the radii once in the recorder with the CSS factor, and let back ends use them as given. `Corners.radius(...)` must then pick the corner by its own arc box, since an arc can cross the middle of the box.
- **Regression / mutation test:** In `tests/effects.test.byn` next to `cornerShot`: 40 by 40 with top-left 40 only, and assert that pixel (8, 8) is clear (it lies outside the radius 40 arc and inside a radius 20 one). Add a case where neighbours add up to more than the side. Mutation: restore the half-side cap.
- **Lesson:** When two back ends share a wrong rule, comparing them proves nothing; pin the value from the standard.

### RRA-08: Law tests never draw effects, and the effects test changes one node a frame
- **Severity / Category:** P2, Test-Gap
- **Where:** `testkit/scenes.byn:10-29`, `107-127`; `tests/laws.test.byn:9-80`; `tests/effects.test.byn:75-102`
- **Description:** `Look` has no shadow, backdrop, per-side border, uneven corners, `hollow` or material, so the L001, L002 and L003 seeded edits never cover them.
  - `tests/effects.test.byn` does compare partial and whole frames with shadows and backdrops, and `cornerShot` covers corners. Mostly one node changes per frame, and the objects under the glass are opaque flat boxes of at most 20 by 15, which makes RRA-01 nearly invisible.
  - `RdmgCheck.drawn` draws both pictures from the same chunks. It proves the damage, not that recording by change equals recording afresh; only L001's `fullRender` does that.
- **Proposed fix:** Add `shadows`, `backdrop`, `corners` and side borders to `Look`, two scenes that use them, and edits that change them in the existing generator. Apply 1 to 3 edits before each draw.
- **Regression / mutation test:** The extended L001 run is the test. Seeded mutations it must catch: `> 1` in RRA-01; shadow bounds left out of the extent; the widening removed.
- **Lesson:** A new paint field is finished only when the law scenes' generator can produce it.

## P3

### RRA-09: Shadows and backdrops ignore uneven corners
- **Severity / Category:** P3, Inconsistency (documented limit)
- **Where:** `render/recorder.byn:621-626`; `render/paint.byn:43-45`; `render/contract/list.byn:250-277`
- **Description:** Both use the largest radius for all four corners. A box with `12px 12px 0 0` has a square bottom with a rounded blur and shadow behind it.
- **Proposed fix:** Give both prims `Corners`. Until then, have the CSS compiler warn when uneven corners meet either property.
- **Regression / mutation test:** Corners 8 8 0 0 with a backdrop over stripes: the bottom-left pixel is blurred. Mutation: pass `radius` only.
- **Lesson:** A limit documented only in source is invisible to the author of a style sheet.

### RRA-10: `ShadowPrim.bounds` is smaller than the blur
- **Severity / Category:** P3, Bug
- **Where:** `render/contract/list.byn:261-266`; `raster/raster.byn:605-609`; `src/kit/platform/macos/appkit.byn:3644-3651`
- **Description:** The comment says "every pixel the shadow can touch", and the bounds grow by `spread + blur + 1`. Three box passes reach further: blur 20 gives 21 px of bounds against 27 px of reach, so the faint tail is cut. The raster is consistent with itself, so L001 holds.
  - On macOS the clip for the native shadow is `blur + max(spread, 0) + 2` in points. At scale 2 that is up to 3 device pixels past the bounds, and more with a negative spread. Whether CoreGraphics puts visible ink there was not checked; if it does, a moved shadow leaves a ghost.
- **Proposed fix:** Compute the reach from the box sizes the raster uses, and clip the native shadow to the same bounds.
- **Regression / mutation test:** Blur 20, alpha 255: draw into a buffer larger than the bounds with the bounds cut disabled, and assert no ink outside `bounds()`. On the host, move a shadowed box and compare with a fresh window. Mutation: put back `+ 1`.
- **Lesson:** Derive an effect's bounds from the kernel that draws it.

### RRA-11: `PaintStrips` ignores a run's turn
- **Severity / Category:** P3, Bug (latent, L043)
- **Where:** `render/strips.byn:51-70`
- **Description:** The hash covers colour, font and size, not `turn`, and the strips are marked at unturned coordinates. A compared node with turned text would get missing or misplaced damage. The only `setCompared` caller is the text view (`control/ui.byn:7260-7262`), where I found no turned runs.
- **Proposed fix:** Treat a chunk with any turned run as not comparable (use its extents).
- **Regression / mutation test:** In the compared test (`tests/render-damage.test.byn:218`), change only a run's turn and assert equality. Mutation: remove the guard.
- **Lesson:** A hash used to skip work must cover every field the drawing reads.

### RRA-12: `setPaint` ignores a change of `hollow` or `material` alone
- **Severity / Category:** P3, Inconsistency
- **Where:** `render/recorder.byn:78-87`, `682-689`
- **Description:** An input that differs only in these fields counts as equal and returns early, so the change is lost. When something else also differs, the input is replaced and `material` takes the new input's value, normally false until `setMaterial` runs again.
- **Proposed fix:** Compare `hollow`. Keep the stored `material` in `setPaint`, as it has its own setter.
- **Regression / mutation test:** Toggle `hollow` alone and assert the node is pending; `setMaterial(true)`, then `setPaint` with a new background, and assert the chunk still clears. Mutation: remove either line.
- **Lesson:** Keep the equality test beside the struct's fields, so that a new field is seen.

### RRA-13: A backdrop is at full strength at any opacity above 0
- **Severity / Category:** P3, Inconsistency
- **Where:** `render/recorder.byn:624-628`; `render/contract/list.byn:268-277`
- **Description:** `BackdropPrim` has no alpha. A fading glass surface keeps full blur until opacity reaches 0, then the blur disappears in one frame.
- **Proposed fix:** Add `alpha` to the prim and mix the blurred with the unblurred pixels by it.
- **Regression / mutation test:** Stripes under a backdrop at opacity 0.5: a pixel lies between its value at 0 and at 1. Mutation: fix alpha at 255.
- **Lesson:** Opacity applies to a node's whole output, filters included.

### RRA-14: `AnimClock.start` with an unchanged goal starts again
- **Severity / Category:** P3, Inconsistency
- **Where:** `anim/clock.byn:106-126`; `control/transition.byn:203`
- **Description:** Calling `start` for an active key with the same end value gives it a full new duration. A caller that does so every frame never settles and never lets the loop idle. CSS transitions keep running in the same case. The callers (`control/choice.byn:268-269`, `control/toggle.byn:83`, `control/ui.byn:4507`, `6428`) appear to call on change only.
- **Proposed fix:** If the key is active and `to` equals its end value, return true and change nothing.
- **Regression / mutation test:** Start 0 to 1 over 100 ms, start again with the same goal at 50 ms, and assert it settles at 100 ms. Mutation: remove the check.
- **Lesson:** Starting towards the current goal must be idempotent.

### RRA-15: A full animation pool drops a running animation silently
- **Severity / Category:** P3, API-Shape
- **Where:** `anim/clock.byn:129-144`, `229-241`
- **Description:** With all slots busy (32 by default), `start` overwrites the one that ends soonest and returns true. The evicted key reads null, which means settled, so it jumps to its end. The result is correct but the jump is undocumented for callers. The test at `tests/anim-clock.test.byn:208` fixes the behaviour.
- **Proposed fix:** Say in the doc comment of `start` that the evicted key jumps to its end. No code change.
- **Regression / mutation test:** At the `Ui` level, toggle more switches than the pool holds and assert that each ends at its goal. Mutation: on eviction, leave the evicted slot's last value in place.
- **Lesson:** A fixed pool needs its overflow behaviour in the public comment.

### RRA-16: A NaN duration or time never settles
- **Severity / Category:** P3, Bug
- **Where:** `anim/clock.byn:53-59`, `98`, `157`, `189`
- **Description:** `NaN <= 0` and `elapsed >= NaN` are both false, so the slot stays active and keeps asking for wakeups. No current caller passes NaN: durations are constants. The event time comes from the host and was not checked.
- **Proposed fix:** Write the guard as `!(duration > 0.0)` and treat it as an immediate end; end a slot when `!(elapsed < duration)`.
- **Regression / mutation test:** Start with a NaN duration: no active slot. Advance with NaN: it settles. Mutation: restore `<= 0.0`.
- **Lesson:** Write float guards so that NaN takes the safe branch.

### RRA-17: One easing name, two curves
- **Severity / Category:** P3, API-Shape
- **Where:** `anim/clock.byn` (`AnimEase`); `control/transition.byn` (`TransitionEase`)
- **Description:** `easeOut` and `easeInOut` are cubic polynomials in one and the CSS Bezier curves in the other. A control animated by the clock and one animated by CSS, side by side, move differently. The clocks also sample differently: `AnimClock.value` is as of the last `advance`, transitions use the last event time.
- **Proposed fix:** Use the Bezier evaluator for both, or rename the clock's cases (`cubicOut`, `cubicInOut`).
- **Regression / mutation test:** Assert that both give the same value at t = 0.25, 0.5 and 0.75. Mutation: restore the polynomial.
- **Lesson:** Names borrowed from CSS must carry the CSS definition.

### RRA-18: `ImageStore.add` accepts pixels that are not premultiplied
- **Severity / Category:** P3, API-Shape
- **Where:** `render/contract/list.byn:147-155`; `raster/blend.byn:32-36`; `raster/buffer.byn:26-32`
- **Description:** A channel above its alpha makes `over` exceed 255, which then goes through `u8(...)` on write. I did not verify whether that conversion traps or wraps. The requirement is in a comment only (`control/ui.byn:947`).
- **Proposed fix:** Clamp each channel to its alpha once in `add`.
- **Regression / mutation test:** Add a pixel (255, 255, 255, 10), draw it over white, and assert white. Mutation: remove the clamp.
- **Lesson:** Check a data invariant where the data enters, since the inner loop cannot afford it.

### RRA-19: Node table leftovers and repeated scans
- **Severity / Category:** P3, Bug (memory and performance)
- **Where:** `node/node.byn:1286-1311`, `903-916`, `332-338`, `746-752`
- **Description:**
  - `release` leaves the slot's entries in `givenSlots` and `givens` until the slot is reused, and for good when the slot is retired.
  - `axTree` scans all texts and all given slots for each node, O(n * m).
  - `setTestId` and `setHelp` mark layout and paint although neither changes a pixel.
- **Proposed fix:** Remove the given entry in `release`; build one slot-indexed lookup per `axTree` call; mark nothing visual in the two setters, after checking which mark the accessibility update relies on.
- **Regression / mutation test:** Give 1000 nodes access names, remove them, and assert `givens` is empty; `setTestId` on a drawn node, then a frame with `recorded == 0`. Mutation: undo each change.
- **Lesson:** Release must clear every side table keyed by slot.

### RRA-20: Detached popover subtrees cost the main window work
- **Severity / Category:** P3, Inconsistency
- **Where:** `render/recorder.byn:360-371`, `410`, `424`, `496`, `640-653`
- **Description:** Removing a detached node adds its extent to the main window's damage. Detached backdrops widen main-window damage. `inDetached` walks the ancestors of each painted and ordered node. Pixels stay correct. Strips of removed slots are also kept until the slot is reused.
- **Proposed fix:** Keep one "in detached" flag per slot, set when the tree order is rebuilt, and use it at these places.
- **Regression / mutation test:** Detach a subtree with a backdrop, render, remove one of its nodes, and assert the main frame's damage is empty. Mutation: remove the flag check at line 410.
- **Lesson:** A second output surface needs its own damage list, not exceptions in the first one's.

### RRA-21: The raster's glyph cache scans linearly
- **Severity / Category:** P3, Bug (performance)
- **Where:** `raster/raster.byn:516-548`
- **Description:** Each glyph drawn scans the cache, and eviction is O(n). This back end serves tests and headless runs, so the cost is test time.
- **Proposed fix:** None for v0.8.0. If tests become slow, key the cache by a hash map.
- **Regression / mutation test:** Draw 500 distinct glyphs twice and assert, through a counter, that the second pass rasterizes none. Mutation: evict on every insert.
- **Lesson:** Measure reference back ends by test time before optimizing them.

### RRA-22: No pixel test of the presenter's partial repaint, and no test of a few clock edges
- **Severity / Category:** P3, Test-Gap
- **Where:** `tests/present.test.byn`; `tests/present-clip.test.byn`; `tests/anim-clock.test.byn`; `present/present.byn:207-225`
- **Description:** By test names and a keyword search:
  - Only the cull test (`tests/present.test.byn:244`) compares pictures. None compares a partial present with a whole one for shadows, backdrops, `cleared` or uneven corners.
  - No test file names `presentPopover`; it may be reached through `Ui`.
  - The clock has no test for a same-goal start, a NaN input or time going backwards.
- **Proposed fix:** Replay the fake platform's calls into a `PixelBuffer`, as the cull test does, for a seeded run of edits, whole against partial.
- **Regression / mutation test:** That run. Mutations: skip the clip on a partial repaint; drop `clearRect`; test shadows by `rect` in place of `bounds()`.
- **Lesson:** L001 covers only the software back end; each host path needs its own whole-against-partial check.

## Already tracked, not counted

| Item | Where | Tracked at |
|---|---|---|
| A rounded box cut by its clip goes out with square corners; a test fixes this (`tests/present.test.byn:134`) | `present/present.byn:293` | `work/todo.md:170`, `297` |
| Stale main-window pixels when a popover detaches | `render/recorder.byn:338-357`, `448-464` | `work/todo.md:471` |
| Synthetic glyph bounds miss ink | `render/recorder.byn:704-722` | `work/todo.md:471` |
| A shadow removes the node's own clip | `render/recorder.byn:598-603` | `work/todo.md:471` |
| macOS `blurRect` buffers only grow | `src/kit/platform/macos/appkit.byn:3708` | `work/todo.md:30` |
| Dalil's recents menu fails the L043 check | | `work/todo.md:440` |

RRA-02 and RRA-10 are possible causes of the last one; neither was tested against it.

## Checked, no finding

- `Damage.normalized` never drops a pixel, and its results do not overlap.
- Opaque-fill culling in the presenter respects paint order.
- L005: the raster imports only the contract.
- A uniform ring and fill blend from one source per pixel in the raster.
- `units/units.byn`: conversions and rounding, with good tests.
- Node link, unlink and generation checks.
