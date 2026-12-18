# 004 — Plan
Spec: ./004-spec.md

## Approach

A new module `kit.ui.layout` holds a `Layout` struct beside the node table, the way spec 003's `Renderer` does: per
slot, generation-checked state that outlives the frame (style, direction, parent-relative offset, size, measure cache,
absolute-descendant list), and one entry point, `layout.run(ref table, at: width, by: height, through: measurer)`, called
before `Renderer.render` each frame. It walks the table from the root, descending only into nodes with the layout or
descendant mark, nodes whose available size changed, and absolute descendants R11a marked. Measure and arrange are two
functions over the same walk: arrange calls measure on each child with a probe, measure hits the node's cache first.
Logical-to-physical mapping happens per node at the top of measure (R4, R5) into a physical scratch record, so the
flex and block algorithms are written once, in physical terms, with a `reversed` flag for RTL rows.

Units are `f64` (R0). The pinned Bayān 0.4.4 compiles C with `-std=c11 -ffp-contract=off` (checked in the binary's
compiler command line), so no multiply-add is fused and IEEE results are identical across machines; the `i64` 26.6
fallback is not needed. Snapping (R16a) happens only in the output functions.

Rejected:
- **`Owned<dyn IMeasurer>` held by `Layout`** (spec R2 text): Bayān 0.4.4 has only `dyn ref I` and `dyn ref readonly I`,
  no owned or by-value `dyn`. The measurer is passed per call as `dyn ref IMeasurer`, the same reading spec 003's plan
  made for its raster back end. Same decision (an interface, no closures), different ownership; noted here, not a
  spec change.
- **Layout calling `table.service()`**: `service()` clears every mark in one walk and is the renderer's input. Layout
  instead reads marks, clears only the layout bit per node, and sets paint/geometry marks (R14), leaving the descendant
  bits for the render's service walk. This needs two node-table additions (below). Who services the table once per
  frame stays the open item in `work/todo.md`; this plan does not need it settled because layout never services.
- **Window coordinates stored per node**: stale when an ancestor moves (Neon's point, R13). Offsets are stored;
  window rectangles are summed on output and in hit-testing.
- **Taffy-style full recompute**: fails R13, R15, A4.

## Tech / dependencies

- Bayān 0.4.4 (pinned tag `v0.4.4`), no new libraries.
- f64 members used: `.floor`, `.rounded()`, `.abs`, `.clamped(from:, through:)`; f64→i32 by explicit cast after
  snapping (traps on nan; layout never produces nan from finite inputs, and a test feeds the largest A9 value).
- Allocation: `provide alloc: arena` around the pass for scratch (R20). Arena has `reset`. A probe test (T1) proves a
  list built under the provided arena and dropped before `reset` leaves the table's own lists intact; if it does not,
  scratch falls back to lists owned by `Layout` and cleared (not freed) each frame, which meets R20's intent (no
  per-frame heap growth) and is noted as the fallback.
  **Probe result (T1):** passed. Scratch lists built under `provide alloc: arena` are released by `reset` with the
  test allocator's leak check on, and a `List` made outside the block and grown inside it keeps its data after
  `reset` and after the arena's memory is reused, so 0.4.4 lists keep the allocator they were made with. `run`
  makes one `Arena` per non-idle frame and drops it at the end (R20); no fallback.

## Changes by area

- `src/kit/ui/node/node.byn` — two additions, nothing removed (R13, R14):
  - `firstChild(of:)` / `nextSibling(of:)` returning `NodeId?` without allocating (the walk must not build a `List`
    per node; `children(of:)` allocates).
  - `settleLayout(id)`: clears only the layout bit. Paint marks are set with the existing `invalidate(id, .paint)` /
    `.geometry`, which already propagate the descendant mark (spec 001 R5).
- `src/kit/ui/layout/style.byn` — `LayoutStyle` (R3): enums `Display`, `Position`, `FlexDirection`, `FlexWrap`,
  `Justify`, `Align`; `Length` (points / percent / auto); `Sides` per logical side; `Direction` (inherit, ltr, rtl).
  Engine initial values in `LayoutStyle.initial`. Percent of indefinite → auto in one resolver.
- `src/kit/ui/layout/measurer.byn` — `IMeasurer` (R2): `measure(handle, probe) -> Size`; `Probe` = (inline f64, mode
  definite | atMost | minContent | maxContent). Paragraph handles are an opaque `u32` the measurer issued;
  `Layout.setText(id, handle)` records it and marks content.
- `src/kit/ui/layout/physical.byn` — per-node logical → physical mapping (R4, R5): margins/padding/border by own
  direction; position in parent by parent's direction; absolute insets by the containing block's direction.
- measure cache (in `layout.byn`, built there rather than in a `cache.byn`), **3 slots** per node (R6): one for the definite probe arrange makes,
  one for min-content, one for max-content, which is what flex asks of a child in a frame; round-robin replacement.
  Cleared when the node is marked for layout. Key compares f64 bits exactly, and holds the percent bases (width and
  height) and the parent's direction besides the probe, since each changes the answer. Only measure-only results are
  cached; the arrange of this frame answers a repeat of its own key.
- block flow (in `layout.byn`, not a `block.byn`) (R7, R8, R12): border-box, margins add, children stacked on the block
  axis.
- `src/kit/ui/layout/flex.byn` — CSS flex §9 for R3's fields (R9, R9a, R12): line collection, flexible-length
  resolution with min/max freezing loop, main/cross alignment, wrap, `align-content`, `gap`, `order` as a stable sort
  of item indices in scratch. No baseline, no collapse.
- `src/kit/ui/layout/positioned.byn` — relative shift after arrange; absolute placement against the containing block's
  padding box; per-containing-block absolute-descendant list rebuilt when a structural change lands in its subtree
  (R10, R11, R11a).
- `src/kit/ui/layout/layout.byn` — `Layout` struct, `run`, the incremental walk (R13, R15), mark handling (R14),
  changed-id list in table order (R17), `display: none` skip (R10), arena scope (R20).
- `src/kit/ui/layout/output.byn` — window rectangles by summing offsets, R16a edge snapping (RTL: s1 = round(W − right),
  s2 = round(W − left), physical left = W − s2), content box, overflow per side, scroll content size (R16); `dump`
  (R19).
- `src/kit/ui/layout/hit.byn` — `paintOrder` (R18: in-flow siblings, then positioned, each by `order` then tree order,
  parent before descendants) and `hitTest(point, scroll offsets)` walking that order backward with clip and scroll
  handling (R18).
- `src/kit/ui/render/recorder.byn` — integration (R16a, R18): `render` takes an optional order from
  `layout.paintOrder` instead of tree pre-order; a helper writes each changed node's snapped rectangle into its
  `PaintInput.rect`. Spec 003's tests stay as they are (no order given = pre-order, which R18 equals when no `order`
  or positioning is used).
- `src/kit/ui/testkit/measurer.byn` — `FakeMeasurer : IMeasurer` (A7): fixed advance per char, greedy breaks at
  spaces, counters `shapes` and `probes`.
- `testdata/layout/*.txt` + `tools/node/gen-goldens.byn` (given a prefix and names) + `tests/layout-goldens-cases.test.byn` —
  hand-written expected dumps (A1), embedded by the node golden tool rather than a copy of it, with a freshness check added to
  `scripts/check-goldens.sh`.
- `tests/layout-*.test.byn` — units per file above, goldens (A1, A2, A3), incremental (A4, A5), hit-testing (A6),
  absolute (A8), tall (A9), measurer counters (A7), seeded incremental-equals-full.

## Data / interfaces

```byn
public interface IMeasurer {
    Size measure(ref this, u32 paragraph, for Probe probe)
}
public struct Probe { public f64 inline; public ProbeMode mode }   // definite | atMost | minContent | maxContent

public struct Layout {
    public static Layout make() uses alloc
    public void setStyle(ref this, ref Table table, for NodeId id, to LayoutStyle style) uses alloc fails NodeError
    public void setText(ref this, ref Table table, for NodeId id, to u32 paragraph) uses alloc fails NodeError
    public Pass run(ref this, ref Table table, at f64 width, by f64 height, through dyn ref IMeasurer m) uses alloc
    public Rect borderBox(ref this, ref Table table, of NodeId id)   // snapped, window coords
    public Rect contentBox(ref this, ref Table table, of NodeId id)
    public Overflow overflow(ref this, of NodeId id)
    public List<NodeId> paintOrder(ref this, ref Table table) uses alloc
    public NodeId? hitTest(ref this, ref Table table, at Point p, scroll ref readonly ScrollOffsets s)
    public string dump(ref this, ref Table table) uses alloc
}
public struct Pass { public List<NodeId> changed; public i64 measured; public i64 arranged }
```

Per-slot state (generation-checked against the table, like `Renderer`): `style`, `direction` (resolved),
`offset` (f64 x, y from parent border box, physical), `size` (f64), `availInline/availBlock` last given, `cache[3]`,
`paragraph?`, `absList` (for containing blocks), `overflow`. Dump line: `id role bx,by,bw,bh cx,cy,cw,ch ot,or,ob,ol`.

## Risks & mitigations

- **Flex algorithm size.** CSS §9 is long and easy to get subtly wrong. Mitigation: goldens are hand-computed from the
  spec text per case (A1), not from the engine; each flex golden notes the §9 step that decides it.
- **Arena semantics unproven** (R20). T1 probe; fallback above.
- **Paint-order change to the recorder** touches merged 003 code and the proposed laws L001/L004. Mitigation: order is
  optional, default unchanged; 003's 169 tests and goldens must pass unchanged.
- **Marks shared with the renderer.** Layout must leave descendant bits for `service()`. Test: after `run`,
  `service()` still reports every node layout marked for paint (A5).
- **A9 size** (40,000 nodes): test time. Run once in the suite; if over ~2 s locally, it moves to the offload host.
- **No auth, input handling, data exposure or external calls**: headless, in-process.
- **Spec 005 writes `LayoutStyle`.** This plan fixes its shape; 005's plan maps declarations onto these fields.

## Coverage check

| R | Covered by |
|---|---|
| R0 | Approach (f64, `-ffp-contract=off`); output.byn snapping; A9 test |
| R1 | style.byn, layout.byn per-slot state, node.byn sibling walk, setText |
| R2 | measurer.byn `IMeasurer` (as `dyn ref`, rejected `Owned<dyn>` noted); testkit FakeMeasurer |
| R3 | style.byn |
| R4, R5 | physical.byn |
| R6 | layout.byn cache (3 slots) |
| R7, R8 | layout.byn block flow |
| R9 | flex.byn |
| R9a | flex.byn order sort; hit.byn paintOrder |
| R10 | layout.byn none skip; hit.byn |
| R11, R11a | positioned.byn |
| R12 | layout.byn, flex.byn (min wins; overflow reported) |
| R13 | layout.byn walk; offsets in per-slot state |
| R14 | layout.byn marks; node.byn `settleLayout` |
| R15 | layout.byn early exit; A4 zero-measure test |
| R16 | output.byn |
| R16a | output.byn snapping; recorder integration |
| R17 | layout.byn `Pass.changed` |
| R18 | hit.byn; recorder order parameter |
| R19 | output.byn `dump`; testdata/layout goldens |
| R20 | layout.byn arena scope (probe + fallback) |

No uncovered requirement.
