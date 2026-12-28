# Tasklist — Lawh

Every task for the body of work currently underway. This file **stays put** while work moves
through it: the `status/` rotation is a three-deep sliding window over this list, not a copy of
it.

The unit is one body of work, not one task and not the whole project. "Migrate the storage layer"
is a tasklist. When that work is done the file is emptied and refilled for the next body of work,
and what shipped is summarised in `CHANGELOG.md`.

## How it feeds the rotation

```
tasklist.md        T1 [x]  T2 [x]  T3 [x]  T4 [x]  T5 [ ]  T6 [ ]  T7 [ ]
                            |       |       |
                            v       v       v
status/          previous.md  current.md  next.md      <- one task each
```

On each task completion, in this order:
1. `current.md` -> `previous.md`
2. `next.md` -> `current.md`
3. the next unchecked task here -> `next.md`, and tick it off here when it lands

`/status roll` does exactly this. `tasklist.md` is not touched by the rotation except for the
tick.

## Relationship to the neighbours

- `todo.md` is the *unscheduled* backlog: things worth doing that nobody has committed to. A task
  arrives here from there, or from a spec, or from the user directly.
- For Durable-tier work this list is `docs/specs/<NNN>-*/<NNN>-tasks.md`. Point at it rather than
  duplicating it — two copies of a task list is one stale copy.
- `milestones.md` is where the project is going. A tasklist is how one milestone gets done.

## M1 prep: Lawh as a dependency, the window through FFI (from 2026-12-10)

Goals (from the Bayān session, owner's end state): (a) Lawh's window, text and input go through Bayān FFI and the
Swift host is deleted; (b) Midad imports Lawh as a path dependency; (c) both repos pin a published tag. Platform
order: Windows first (owner, 2026-12-10); milestones unchanged.

- [x] P1 Smoke-test Bayān `feat/path-deps` against Lawh — done when: a consumer package builds Lawh's window demo
  through `Dep { name: "local/lawh", path: … }` and matches `testdata/demo/window.txt`; done 2026-12-10 (golden
  matches, `rev` at HEAD builds, a wrong sha fails BYN2864; grammar-lint finding on the board)
- [x] P2 Demos import Lawh through a path dep instead of the `kit` symlinks (`demo/*/kit`) — done when: each demo
  has a `package.byn` with `Dep { name: "local/lawh", path: "../.." }`, imports `lawh.kit.*`, demo-check passes;
  waits only for a Bayān tag with path deps (on Bayān local dev 4026e1f629, unpushed) and the pin move. Flat
  `demo/<name>/{package.byn,main.byn}` works and Lawh's grammar no longer leaks into consumers: verified 2026-12-11
  on boomerang `fix/path-deps-lawh-followups` 7abb1babd9 (BYN1012 → runs; 14 BYN5014 → 0); done 2026-12-16 on
  the v0.5.5 pin (`feat/p2-demo-path-deps`: five demos, demo-check and l10n-check pass)
- [x] P3 `kit.platform` over FFI: the five boundary calls as `extern c` AppKit calls
  (`docs/architecture/002-ffi-extern-declarations.md`), replacing the stdin/stdout transport — done when: the
  window and bidi-caret demos open from `bayan run` with no Swift process and demo-check passes; waits for Bayān
  FFI (`fix/023-ffi-b2`) in a release; Bayān lands FFI in parallel with path deps (FFI first) and posts the
  branch sha on the board once it parses `extern c {`, for an AppKit test before dev. Probed 2026-12-10 on boomerang `fix/023-ffi-b2`
  f63bce8dcd (`tmp/ffiprobe2/main.byn`): AppKit `@link`, several `objc_msgSend` prototypes via `@cName`, `NSRect` by
  value in and out (NSWindow built, content 640x480), `@exportC` all work. Probe 5 (same sha): window + CoreText into a bitmap set as `layer.contents` + polling event
  loop, on screen, no callbacks needed (`docs/architecture/003-ffi-window-probe.md`; gaps and workarounds there,
  posted on the board)
- [ ] P4 Delete the Swift host (`demo/bidi-caret/macos/`, which both demos use; `scripts/host-check.sh`) — done when: P3 merged and
  `scripts/demo-macos.sh` runs without `swiftc`; deletion confirmed by the user
- [ ] P5 UI test framework (`docs/plans/2026-12-11-005-ui-tests.md`, branch `feat/p5-ui-tests` off P3) — done when:
  `UiTest` caret and window tests, headless UI goldens and `scripts/ui-check-macos.sh` pass, and P3 is merged
- [ ] P5a Caret demo editing (branch `feat/caret-editing` off P5) — done when: typing, Backspace/Delete, ⇧-arrow
  selection and ⌘Z/⇧⌘Z have editor tests, UI tests and a ui-check script, and P5 is merged
- [x] P5b Platform text-editing defaults (spec `docs/specs/006-text-editing-defaults/`, branch
  `feat/006-text-editing-defaults` off `feat/caret-editing`) — done when: every catalogue row tested per OS
  headless, the macOS rows natively, laws L015–L017 proven
- [ ] P5c Out-of-process UI driver (spec `docs/specs/007-ui-driver/`) — done when: the spec's acceptance criteria hold
- [ ] P5d Text-rendering conformance suite (spec 008) — done when: the spec's acceptance criteria hold
- [x] P5e Controls gallery demo (owner yes, 2026-12-13; after 012 merges) — one window with every 011 control, an
  en/ar/pseudo switch and live resize, for the owner to try by hand — done when: `scripts/gallery-macos.sh` opens it,
  it has `UiTest`s and a `scripts/ui-check-macos.sh` case, and its strings come from a catalog
- [ ] P6 First Lawh release tag for Midad's `rev` pin — done when: the user tags `main` (user's call)
- [ ] P7 Windows platform layer (milestone 1, Windows first) — done when: a spec is approved; needs FFI on Windows
- [ ] P8 macOS callback backend (drawRect, NSTextInputClient, AX pull, zero idle) — plan: `docs/plans/2026-12-11-006-callback-backend.md` — done when: its steps 3-7 land (input methods: `feat/native-ime`, by decision 019, hands-on check open); live-resize redraw waits for a Bayān context pointer
  - 2026-12-16 step 1 (headless marked text) merged: `EventKind.marked` (`marked <hex> sel <s> <n>`), script words
    `marked:<hex>`/`unmark`, `TextField` marked range (commit and drop are one undo step), `FieldView` underline,
    `Platform.setInput` as a recorded call. Steps 2-7 are native and need ui-check-macos on an active session.
  - Owner 2026-12-13: next after 013 merges. Live resize must reflow during the drag (browser-like); the
    `look-check --live-drag` test gets a mid-drag screenshot asserting content fits the current size.
  - 2026-12-18 live-resize reflow done without callbacks: the host tracks the resize in its own loop
    (`NativeHost.grab`/`follow`); gate `scripts/driver-resize-macos.sh`. Step 2's `drawRect:` is no longer needed for it.
- [ ] P9 BiDi input spec 015 (owner 2026-12-13; draft `docs/specs/015-bidi-input/015-spec.md` 2026-12-17, awaiting owner review; 014 went to the UI test kit) — per-paragraph base direction and
  alignment in fields and areas (UAX #9 P2/P3 per paragraph, like `unicode-bidi: plaintext`), an "Insert Unicode
  control character" context submenu (LRM RLM ZWJ ZWNJ ZWSP LRE RLE LRO RLO PDF LRI RLI FSI PDI), the macOS Edit >
  Writing Direction menu, caret/selection at paragraph edges, torture tests — done when: the spec's criteria hold
- [x] P10 Pin Bayān v0.5.5, then v0.5.6 when tagged (user 2026-12-16) — L22 migration (`bayan format --input-forms`),
  BYN3224, BYN1093 for 0.5.6 — done when: `scripts/install-bayan.sh` takes the release's SHA256SUMS, the suite,
  laws, generated-file checks, `scripts/build-check.sh` and demo-check pass on it, board line posted. 0.5.5 half
  done 2026-12-16 (`chore/bayan-055-pin`, merged to dev); 0.5.6 half done 2026-12-17 (`chore/bayan-056-pin`): no source change needed (no `is { } k`, so no BYN1093); `memoryLimit` is BYN3106 on a `.lib`, so it belongs to apps (Midad, Dalil), not Lawh
- [x] P11 Midad consumes Lawh as a path dependency (user 2026-12-16) — done when: Lawh documents the consumer setup
  (`docs/architecture/010-using-lawh.md`), a consumer smoke package builds against Lawh's public API through `Dep {
  path: }`, and the board has the ask for Midad to drop `scripts/vendor-lawh.sh`
- [x] P12 Window calls for a document app (Midad's ask, board 2026-12-16): `Platform.setTitle`, `setEdited`, `alert`
  (an `alertReply` event) and `chooseFile` (open and save panels, a `fileChosen` event) on every backend; the fake and
  scripted ones record calls and take answers from script words (`alert:<n>`, `file:<hex>`, `file:cancel`) — done
  2026-12-16 (`feat/p12-window-calls`): tests/platform-window-calls.test.byn; natively, the title, the alert and its reply,
  and the save panel were seen on screen; accepting or cancelling a panel was not driven (the display was asleep)

- [x] P13 UI tests, one way (spec `docs/specs/014-ui-test-kit/`, owner 2026-12-17): `UiTest.live` over the app's own `run`, `el` finder, auto-waiting checks, one failure report, replay steps; headless first, native checks stay — done when: `014-tasks.md` T1–T11 are ticked and A1–A9 hold
## Dalil asks (2026-12-19, `~/Developer/ikhbat.org/handoff/dalil-lawh-2026-12-19/`)

- [x] D1 Grid takes an app's cells (`ICells` holding a `List`; BYN3004/3005) — blocks Dalil M2 — lead-b4h4
- [x] D2 Grid header click → `sort` (017 T19); keys, mouse, `activate`, active row, multi-select wired (T20); T20b — lead-b4h4
- [x] D3 F1–F12 chords; `ui.selectRange`/`selectAll` on a field; `ui.setPlaceholder`; `Chord.display` — builder-6ws9
- [ ] D4 P2 after doc 022's API choice: grid tree rows, styled spans in cells and labels, label ellipsis + middle
  truncation, image decode off the UI thread + file icons, multi-row inline edit, command registry (chords, about,
  group, enumeration), context menu at the pointer + native menu bar, list in a modal taking height, per-row look (T13a), tile view
- [ ] D5 P3: tooltips, slider, segmented/switch, `line-through`, `box-shadow`, `danger` label, unified title bar + drag region,
  sidebar material, image zoom, text-view styles painted (018 T15), spinner in a grid cell, `Io.run` off the UI thread

## Caret (decision 012)

- [x] C1 Bidi arrow style: OS default (macOS visual) + user setting for logical; one preference for fields, text view
  and grid editors; caret-walk test in both styles (visual: screen positions once, one way, no loop) — done when: the
  native field tests pass unchanged, both styles walk every `CaretWalk.texts()` text, and the playground has the toggle
- [x] C2 Text view per decision 014: tabs on wrapped rows measure from the row's start edge (LTR and RTL); multi-copy in
  document order, empty skipped; M ≠ N paste puts the whole clipboard at each caret; ⌃⌫ deletes only the last mark
  (as the field and NSTextView, todo line) — done when: tests for each, goldens updated, `bayan test` green

## Plan 014 verification and follow-ups (details in `docs/plans/2026-12-21-014-grid-group-headers-icon-view.md`)

- [x] V1 Verify compilation and test group headers/icon view — 2,797 tests, l10n-check, Neon review and laws pass; T7/T8 done 2026-12-21
- [x] V2 Add icon image support through `ICells` and replace the gallery's bordered placeholders with real images — 2,801 tests, l10n-check, full laws and final Neon review pass; T9 done 2026-12-21
- [x] V2b Make headless UI goldens retain and rasterise image presenter calls, then refresh affected image goldens — Sol `700144c5`, main merge `c28c8af8`; 2,811 tests, l10n-check, full laws and final Neon review pass; 12 image-bearing UI/Look PNGs refreshed (`docs/plans/2026-12-21-014-v2b-image-goldens.md`)
- [x] V3 Sticky group headers (per-grid `GridStickyGroups` pushUp default / swap / off) and exact grouped icon layout via `ICells.groupHeaderCount`/`groupHeaderRow` — Sol `012e6803` (merge `bf9676c2`) + Opus follow-up (merge `346d68b2`); 2,828 tests, l10n-check, full laws; Neon re-review: merge-ready, 0 findings (owner decisions 2026-12-22, `docs/plans/2026-12-21-014-v3-sticky-group-layout.md`)

## Midad asks (2026-12-22)

- [x] M1 Native menu shifted key equivalents (plan `docs/plans/2026-12-22-024-native-menu-key-equivalents.md`) — done
  when shifted menu items and synthetic NSEvents use normalized shifted twins, canonical chord names and the legacy
  Control-Shift-quote binding stay intact, competing letter/bracket chords route exactly once in direct AppKit and
  fake/snapshot tests, driven/snapshot logs and pixels agree, and the full gates plus Neon review pass

## Midad asks (2026-12-26)

- [x] N1 ⇧Return told apart from Return
- [x] N2 A wrapped right-to-left row keeps its first letters when its space hangs
- [x] N3 Disclosure arrows follow the appearance
- [x] N4 The caret keeps blinking after an early tick
- [x] N5 A line's direction, starting side and insets (spec 018 R5a, Midad 023 L1)

## macOS controls look integration (2026-12-28)

- [x] Resolve `feat/mac-controls-look` against `dev`, preserve text-view and Harf/Midad fixes, and run the seven
  merge gates with Bayān 0.5.8.
- [x] Render every gallery control off-screen in light/dark and LTR/RTL, fix the macOS field ring, verify its
  bitmap regression, and record remaining visual differences in `work/todo.md`.
