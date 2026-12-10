# Todo — Lawh

The unscheduled backlog: everything known to be worth doing that nobody has committed to a date.
Items enter here from anywhere (a review comment, an out-of-scope note, a bug found in passing)
and leave by being promoted into `status/next.md` or dropped with a reason.

Keep it honest rather than tidy. A backlog that only contains things someone intends to do is a
wish list; the value is in recording the ones nobody has got to yet.

## Now-ish

- 2026-12-10 remove Swift host when bayan FFI emits calls (coordination board: lawh → bayan FFI). When bayan posts
  that FFI with items (1)–(6) is on its dev, this is Lawh's next task, before new features: `kit.platform` calls
  CoreText/AppKit itself per `docs/architecture/001-platform-boundary.md`, `demo/bidi-caret/macos/` goes.

Small, clear, and could be picked up without a design decision.

- 2026-12-10 host input: IME composition (marked text, `setMarkedText:`) is not forwarded; the host gets only
  committed text through `insertText:`. Needs a `compose <hex> <caret>` event in `kit.platform` and NSTextInputClient
  on the host's view. The live keyDown mapping (arrows, ⌘Z, Return) is checked by hand only; `--snapshot --keys`
  covers the event lines, not the keyCode table.
- LOW (review 2026-12-10, fbdb4c5..15f3f84): the host drops Option, so ⌥←/⌥⌫ arrive as plain `left`/`backspace`;
  word moves need `alt-` names in the key set (`demo/bidi-caret/macos/main.swift` keyDown, contract 001).
- LOW (review 2026-12-10, fbdb4c5..15f3f84): `--fake-host` in `demo/bidi-caret/main.byn` accepts only
  left/right/home/end, so `scripts/demo-check.sh` cannot replay up/down, shift-, edit keys or `text` events.
- Replace kit.ui.node's `u32` state word with `Set<StateFlag>` when Bayān ships `Set<T>` (not in 0.4.4).
- Rename `StateFlag.ticked` to `checked` if Bayān ever makes `checked` contextual; it is a reserved keyword in 0.4.4.
- kit.ui.node `dump` carries its depth (O(n)), but no test fails if it goes back to `depthAt` per node: `dump` is not
  `ref this` and Bayān 0.4.4 has no module-level mutable counter (`@threadLocal var` is BYN1069). Add a count when it can.
- LOW (review 2026-12-09): `tests/node.test.byn:384-385` asserts `1 + d + siblings`; spec R6 acceptance still says
  `d + siblings`. Settle with the open-question proposal in `001-spec.md`.
- LOW (review 2026-12-09): the slot-retire branch (`node.byn:544-547`, generation at `u32` max) has no test; needs a
  test-only way to set a slot's generation.
- kit.ui.node `Table.make(tag:)` defaults to 0, so two untagged tables still accept each other's ids; the window host
  must hand each window a distinct tag, or `make` counts them itself once Bayān allows a module `Atomic<u32>` (BYN2015 in 0.4.4).
- LOW (review 2026-12-09): `BidiParagraph.line` panics when `from > until` (`src/kit/ui/text/bidi.byn:144`), with no test:
  Bayān 0.4.4 has no way to assert a panic (Bayān gap). Add one when it does.
- Call `scripts/check-unicode-tables.sh` from CI once the tables are in (spec 002 R7 fresh-run, R8 imports)
- MEDIUM (review 2026-12-10, 43e3f68..3aa24a2; fix in the thin-host rewrite, not the old host): in
  `demo/bidi-caret/macos/main.swift` (1) `--snapshot --keys` keeps only the last key's error, so a bad key passes;
  (2) stdout then stderr read on the main thread with no timeout: deadlock past ~64 KB stderr, frozen window on a
  hung program; (4) `parseFrame` does not bound run/cluster offsets or the slot, so one bad line traps, and it
  rejects an empty text; (5) a ligature spanning two clusters gives the second a zero-width edge on the wrong side.
- LOW (review 2026-12-10): no test for a grapheme cluster that crosses a run boundary (`caret.byn` decision:
  it belongs to the run holding its first byte); NSMs take the preceding type (W1), so a case needs a hand-built
  `BidiLine`.
- Spec 003 R7 cost: owner amended R7 2026-12-10 (over 64 raw rects collapse to their bounding rect); built as 003 T24.
- Spec 005 plan (Neon, 2026-12-10): a theme change invalidates the root once, not 20,000 leaf rectangles.
- Spec 003/004/005 integration: `Table.service()` hands paint and removed ids to its one caller and `Renderer.render` calls it; a layout or style pass that services the table first would drop them (old bounds never damaged). Decide in the 004/005 plans who services once per frame and how the renderer gets the result.
- LOW (review 2026-12-10, ebf9491..ec5cbfc): `tests/laws-style.test.byn:51-53` falls back to `t.root` when `append` fails, then edits its classes with only `childrenChanged` sent; unreachable on a live node, but the L011 harness would then make an unannounced edit.
- LOW (Fable review 2026-12-10, zero percent): a `calc()` mixing a percentage that cancels with px (`calc(50% - 50% + 10px)`, `calc(0% + 0px)`) converts to points; CSS keeps any calc with a percentage term percentage-based. Needs a "has a percent term" flag on `Quant` and emitting `.calc(0, px)` (src/kit/css/values.byn `convert`).
- Spec 003: an idle `service()`/`render` allocates empty lists (paint ids, removed ids, pending, order); R8 counts chunks and pixels only. Return early on idle if a profile shows it. (Restored: closed by perf/render-order-cache without a code change, review 2026-12-10.)
- LOW perf (review 2026-12-10, perf/render-order-cache): `Pipeline.frame` always passes `through: layout.paintOrder` (src/kit/ui/style/pipeline.byn), so the renderer's cached pre-order never runs on the production path; `drawn` is still rebuilt O(order) per damaged frame. Cache or diff `layout.paintOrder` if a profile shows it.
- LOW (review 2026-12-10, batch 4): the render-order cache key is `table.shape` + `table.nodeCount` (src/kit/ui/render/recorder.byn `refreshTree`); add `table.tag` so a Renderer handed a second table with equal counters rebuilds.
- LOW (review 2026-12-10, fix/node-table-tag): `Layout.tag` is one field overwritten by every `ensure` (src/kit/ui/layout/layout.byn); a Layout that sees ids from two tables, or outlives a table rebuild, stamps stale tags and `changed`/`paintOrder` ids come back `gone`, skipped silently. Store the tag per table or assert one table per Layout.
- LOW (review 2026-12-10, test/node-bidi-gaps): the O(n) `dump` test (`src/kit/ui/node/node.test.byn` ~164) counts only moves through the passed `moves` reference; a per-node depth lookup via public `depth(idAt(s))` or an uncounted loop stays O(n·depth) and passes. Count via a table-level step counter instead.

## Later

Real, but needs a decision, a dependency, or more information first. Say which.

- Style resolution (spec 005) must mark children when an inherited value changes; the node table's walk only
  clears marks and does not guess (needs spec 005).
- Node names are stored as the caller's string; confirm the ownership rule for borrowed strings before markup
  lowering (phase 3) builds tables from parsed text (needs Bayān memory-model answer).
- Map kit.ui.node roles to ARIA, or widen the closed list of 30 (needs the owner, spec 001 open question).
- Bayān 0.4.4 enforces a particle on every labelled required parameter (BYN5006), though spec §10 (Q1312) lets a
  parameter use its own name; APIs are shaped around particles until the compiler follows the spec (Bayān gap).
- Bayān gap: no tuple destructuring in `let` (`let (a, b) = f()`); `kit.ui.text` `decodeAt` packs two values into an i64 instead. Revisit when Bayān has it.
- kit.ui.text `graphemes(text)` as a `for`-able, allocation-free view (spec 002). Needs Bayān: a struct cannot hold a borrowed `ReadOnlySpan<u8>` in 0.4.4 (BYN3001); `graphemeEnd(text, from:)` stands in
- Bayān gap: 0.4.4 rejects a non-particle label on a required parameter (BYN5008/BYN5006, e.g. `missing bool missing`), though spec §10 (revised 2026-12-04) says the label is "otherwise its own name"; kit.ui.text works around it with particles and small structs
- Bayān 0.4.4 gap: a public free function added to `kit.ui.text` (`caretStops`, even a one-line `caretProbe(i64 x)` in bidi.byn) is BYN2001 "not defined" from `tests/`, while `graphemeEnd` resolves; caret stops are a static `CaretLayout.stops(text, for:)` instead. Find the rule and file it upstream.
- Demo: `bayan run`/`build demo/bidi-caret/main.byn` prints 8 BYN5014 warnings (stderr) for words in bidi.byn that the root `package.byn` grammar already lists; the root grammar does not reach a script outside the package. Harmless; a demo `package.byn` might silence it.
- MEDIUM (review 2026-12-10, feat/004-layout): spec 004 R6 promises one measure per distinct key per frame, but 3
  cache slots per node (R6 allows 2–4) re-measure in rows nested 3 deep (85 of 127 measures repeated); 4 slots still
  repeat. Needs a spec call: a per-frame intrinsic-size memo outside the slots, or R6 relaxed. `layout.byn` `compute`.

## Dropped

Not doing, with the reason. Kept so the same idea does not get re-raised every quarter.

- LOW (review 2026-12-10): draw held chunks missing from `Renderer.render(through: order)` — dropped 2026-12-10: layout's order leaves out `display: none` subtrees on purpose and the renderer cannot tell those from "not laid out yet", so the fix (ccc `fix/render-unordered-chunk`, unmerged) painted hidden text; the pipeline always lays out before it renders.
- (nothing yet)
- LOW: the layout random-edit harness (`LayoutWorld`, tests/layout-incremental.test.byn) never takes `Layout.run`'s idle short cut after a width-only edit (the root keeps a descendant mark), so mutations there show only in the R14 resize test (found proving L009/L010, 2026-12-10)
- LOW (005 review): `tools/style/compile.byn` re-parses the loaded set once per newly found `@import` (O(N^2) parse in chain length); on-demand reads need an `fs` capability on `ISheetSource.read` in src/kit/css/parse.byn.
- Pipeline (plan 2026-12-10-002): text colour, font and size from the text group do not reach glyph runs; the caller shapes and sets runs (src/kit/ui/style/pipeline.byn).
- Pipeline (plan 2026-12-10-002): the renderer draws one uniform border, so per-side border widths collapse to the block-start side.
- LOW (perf/node-class-alloc): `Table.removeClass` keeps an emptied class pool entry on the node, since giving it back appends to `classFrees` and `removeClass` has no `uses alloc`; it is returned when the node is freed or `setClasses([])` runs.
