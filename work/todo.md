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
- LOW (review 2026-12-09): a `NodeId` from another window's table resolves silently (`node.byn:148-151`; every table
  starts root `{0,1}`); add a per-table tag before the accessibility bridge holds ids across windows.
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
- LOW (review 2026-12-10): `CaretStops.offset(0)` on an empty line returns 0, not the line's start
  (`src/kit/ui/text/caret.byn:31`); an empty line at byte x > 0 would insert at the paragraph start. Store the
  line start in `CaretStops`; test `line(from: x, until: x)`.
- Spec 003 renderer: `Renderer.render` rebuilds `frame.order` from `table.nodes()` on every non-idle frame, O(nodes) even when one leaf changed; cache the order and update it on reorder/insert/remove when a profile shows it matters.
- Spec 003 R7 cost: owner amended R7 2026-12-10 (over 64 raw rects collapse to their bounding rect); built as 003 T24.
- Spec 005 plan (Neon, 2026-12-10): a theme change invalidates the root once, not 20,000 leaf rectangles.
- Spec 003 (review 2026-12-10): `Software.draw` tests every chunk in `frame.order` per damage rect, O(damage × nodes) per non-idle frame; same remedy as the order cache above.
- Spec 003/004/005 integration: `Table.service()` hands paint and removed ids to its one caller and `Renderer.render` calls it; a layout or style pass that services the table first would drop them (old bounds never damaged). Decide in the 004/005 plans who services once per frame and how the renderer gets the result.
- Spec 003 L005/R25: `kit.ui.raster` imports only `kit.ui.render`, but that module holds the recorder, which imports `kit.ui.node`, so back ends still depend on the node table transitively. Splitting the contract types into their own module would make the import check mean what L005 says.
- Spec 003: an idle `service()`/`render` allocates empty lists (paint ids, removed ids, pending, order); R8 counts chunks and pixels only. Return early on idle if a profile shows it.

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
- Column flex automatic minimum (spec 004 R9): uses the item's content height including its own specified block size; CSS ignores the specified size there (row direction does, via `Fit.contentMin`). src/kit/ui/layout/flex.byn
- MEDIUM (review 2026-12-10, feat/004-layout): spec 004 R6 promises one measure per distinct key per frame, but 3
  cache slots per node (R6 allows 2–4) re-measure in rows nested 3 deep (85 of 127 measures repeated); 4 slots still
  repeat. Needs a spec call: a per-frame intrinsic-size memo outside the slots, or R6 relaxed. `layout.byn` `compute`.
- MEDIUM (review 2026-12-10, feat/004-layout): `borderBox`/`edgesOf`/`hasBox` walk the anchor chain per call, so
  `place` and a missed `hitTest` are O(n·depth) (11,111 nodes: ~0.75 ms per missed hit). Cache window rects per pass.
- LOW (review 2026-12-10, feat/004-layout): column flex base size from content is clamped by the item's min/max block
  size (row is fixed via `Fit.contentMax`); and the scaled shrink factor uses the border-box base, CSS the inner base
  (`flex.byn` shrink loop).
- LOW (review 2026-12-10, feat/004-layout): `Renderer.render(through: order)` drops a held chunk whose node is not in
  `order` (a node painted but not laid out since its insert). Draw the rest after, or assert.

## Dropped

Not doing, with the reason. Kept so the same idea does not get re-raised every quarter.

- (nothing yet)
- LOW: the layout random-edit harness (`LayoutWorld`, tests/layout-incremental.test.byn) never takes `Layout.run`'s idle short cut after a width-only edit (the root keeps a descendant mark), so mutations there show only in the R14 resize test (found proving L009/L010, 2026-12-10)
- LOW perf (005 review): `Styler.resolveOne` matches every rule per node, O(nodes x rules); index rules by subject class/role/id when sheets grow (src/kit/ui/style/resolver.byn).
- LOW perf (005 review): `structuralHolds` walks siblings from `firstChild` per test, O(n^2) on a 10,000-child parent with any structural selector; cache sibling index per frame (resolver.byn).
- LOW perf (005 review): `Table.create` allocates one class list per node even with no classes (src/kit/ui/node/node.byn); unmeasured.
- LOW (005 review): huge lengths (`1e300px`) saturate to ~9.2e12pt in `emitFloat` with no diagnostic (src/kit/css/emit.byn); deterministic, but silent.
- LOW (005 review): `tools/style/compile.byn` re-parses the loaded set once per newly found `@import` (O(N^2) parse in chain length); on-demand reads need an `fs` capability on `ISheetSource.read` in src/kit/css/parse.byn.
- LOW (005): emitted sheets (`Emitter.write`) declare never-reassigned locals with `var`, giving BYN2311 warnings in tests/style-*-cases and fixture sheets; emit `let`.
- LOW (005 review): with a structural selector in an ancestor step, `childrenChanged` marks every child subtree, broader than the siblings whose match can change (src/kit/ui/style/resolver.byn).
- LOW (005 review): `min(0%, 10%)` folds to `points 0`, not `percent 0` (src/kit/css/values.byn).
- LOW perf (005 review 2): `ancestorStructural` is sheet-wide, so one structural ancestor step makes every `childrenChanged` mark all child subtrees of any parent (src/kit/ui/style/resolver.byn); scope it to parents whose children can match the step.
- LOW perf (005 review 2): `emit.byn` `flush` de-duplicates diagnostics by a linear scan of an ever-growing list, O(n^2) in diagnostic count.
- LOW (005 review 2): two custom-property guards on nested breakpoints that are not word subsets (`min-width:600px` vs `min-width:900px`) are still rejected as overlapping in emit.byn's C1 check; treat implied ranges as nested.
- Pipeline (plan 2026-12-10-002): text colour, font and size from the text group do not reach glyph runs; the caller shapes and sets runs (src/kit/ui/style/pipeline.byn).
- Pipeline (plan 2026-12-10-002): the renderer draws one uniform border, so per-side border widths collapse to the block-start side.
- LOW (pipeline review): `decorationOf` rounds border width alone while layout snaps box edges, so at fractional scales the drawn ring can be 1px off the content inset (src/kit/ui/style/pipeline.byn).
