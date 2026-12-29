# AppKit controls inside a Lawh window — spike (2026-12-28)

**Result:** Lawh kept its control API, layout, and bitmap renderer while a real macOS host mounted nine AppKit controls over layout slots. The normal host does not opt in. This answers the mounting question in [decision 011](../decisions/2026-12-19-011-native-look-by-default.md), not the parity question. All nine bindings produced their expected action summaries when invoked through AppKit APIs. A follow-up added and checked a mixed focus ring and native editing shortcuts off-screen; accessibility integration is still not ready to ship. The adapter, native bindings, and probes live in `prototypes/native-controls/`. The kit retains the window handle, an opt-in event-target hook (absent by default), and a way to clear drawn focus.

## Reproduce

From the repository root on macOS, with Bayān 0.5.8:

```sh
export BAYAN=/Users/sy/Developer/extrode.com/lawh/tmp/bayan/bayan-0.5.8-macos-arm64/bayan
"$BAYAN" build prototypes/native-controls/main.byn -o /tmp/lawh-native-controls-spike
prototypes/native-controls/check.sh /tmp/lawh-native-controls-spike /tmp/lawh-native-controls-evidence
```

The smoke test forces off-screen mode; it uses in-process view, responder, and rendering APIs, not posted input events or screen capture. The fake-host run uses only Lawh model events. The evidence directory has `demo.png` (side by side), `demo-cache.png`, `demo-menu-{raw,repaired}.png`, `demo-scroll.png`, `drawn.png` (no window), and the probe logs. The run below was on arm64 macOS 26.6.2 (25G83), backing scale 2.

**Owner's live command** (opens a normal window): `"$BAYAN" run prototypes/native-controls/main.byn`. Try both menu buttons, scroll the last row, and click the drawn and AppKit fields. Then try Tab/Shift-Tab, Return, ⌘Z/⇧⌘Z and ⌘X/⌘C/⌘V/⌘A in the active window; the off-screen run does not verify hardware delivery.

## Tried, result, unverified

| Area | Tried and observed | Unverified / consequence |
|---|---|---|
| 1. Z-order | Opened an actual drawn `Ui.overlayAt(.menu)` over the AppKit push and default buttons. Their native pixels appeared over the menu; AppKit hit testing still found the button in the overlap. The repair hid intersecting native subviews until the menu closed. The menu then rendered unobstructed and the AppKit hit was gone. | The repair hides the entire intersecting control, not only the overlap. Did not build a separate overlay surface or child window, or test mouse activation and restoration with a real pointer. |
| 2. Focus and keys | The owner reported that Tab and ⌘Z did not work in the original demo. Off-screen, `selectNextKeyView:` did not reach the search field. A separate two-field AppKit probe still did not reach search after setting `nextKeyView` in both directions. Direct `makeFirstResponder:` worked; the prototype now uses it for native stops and Lawh focus for drawn stops. The in-process check traverses all 21 stops and wraps in both directions. Bare `NSWindow.performKeyEquivalent:` did not consume ⌘Z or change the edited text; direct undo through the field editor’s `NSUndoManager` worked, and `NSTextView` did not respond to `undo:`. | A missing mixed ring and missing edit-command dispatch were observable; the off-screen loop result does not isolate why AppKit did not traverse on the owner’s active window. No active-window hardware keys or keyboard-layout variants tested. |
| 3. Accessibility | Queried AppKit's in-process window and content AX children **after** Lawh published. The content had one synthetic Lawh group; its direct row groups ran from scroll/slider back up to push and header. Only one published push-button entry appeared, the drawn one. Its real peer answered title `Push Button` directly but role `AXUnknown`; it was absent from the published hierarchy. No published duplicate was seen: the native peer was missing, not merged. | External AX clients, VoiceOver traversal, native-only AX ordering, and a merged ordered tree with single ownership per slot were not tested. |
| 4. Off-screen snapshots and fake | `CALayer.renderInContext:` and `cacheDisplayInRect:toBitmapImageRep:` both produced 1560×1120 PNGs showing the native views and the Lawh bitmap without screen capture. `UiTest.fake("tab,tab")` presented 3 frames with window handle 0, no native events. The separate Lawh `--snapshot` produced a drawn-only image with no window. | No byte parity claim for the two AppKit capture methods or the active-window appearance. The fake host did not emulate AppKit. |
| 5. Scroll and clipping | Mounted the slider as a child of a masking `NSView` framed by a real Lawh scroll viewport. After `ui.scrollTo` advanced 13 points, the slider's y-up origin within its parent moved from 56 to 69 points. The 28-point control extended past the 84-point viewport; the PNG showed it cut at the same top edge as the drawn slider row. | No hardware scrolling, nested/horizontal clipping, or hit testing at a scroll clip edge. |
| 6. RTL/mixed caret | Both fields displayed `ABC אבג 123` with the Latin run, digits, then Hebrew run from left to right. Starting at the gap after `ABC `, AppKit editor commands `moveLeft:` then `moveRight:` produced UTF-16 offsets `4 → 5 → 11`. Lawh's field handling yielded UTF-8 offsets `4 → 6 → 4` on Left then Right. The first Left goes to the same logical gap (after the first Hebrew character); Right does not. | One mixed string and one start gap. Pure RTL, mouse placement, graphemes with accents, IME, selection affinity, and selection round-trips were not verified. Do not share caret indices directly. |

The prototype handles ⌘Z/⇧⌘Z/⌘X/⌘C/⌘V/⌘A with an `NSMenu` used only for key equivalents while a native field editor has focus. The window does not install a global Edit menu. Undo and redo target the field editor’s undo manager through the prototype's actions; the four remaining selectors target the editor. For redo, a lowercase `z` menu equivalent with the Shift mask did not match the uppercase `Z` event in a direct `performKeyEquivalent:` probe. The uppercase equivalent with the same mask matched. The smoke passes local `NSEvent`s straight to the registered event callback without posting them. It checks both native fields and verifies pasteboard contents using a process-local replacement of `generalPasteboard` with a unique board. The old direct `writeSelectionToPasteboard:types:` probe returned false; it is not how the working copy command is dispatched.

The original full test run after removing the duplicate window hook reported 3,491 passed and one 60-second timeout, the existing macOS R26 Finder-tags test (`src/kit/platform/macos/files.test.byn:25`); an isolated retry also hung. An independent Swift Foundation probe on a fresh `/tmp` file stopped at `URL.setResourceValues` for the same tags and hit its 15-second alarm. The spike does not touch that path. The follow-up passed all 3,492 tests, including R26, with `LAWH_OFFSCREEN=1`. Logs: `/tmp/lawh-nc-final-tests.log` (follow-up), `/tmp/lawh-native-controls-tests.log` and `/tmp/lawh-nc-tag-baseline.log` (original).

## 7. Proposed sequence, smallest first

Keep the public `Ui` API, Lawh nodes, layout, commands, and renderer. Ask the host for a **per-kind, default-unsupported** capability. Adopt only with the system theme, in an eligible slot; otherwise keep the same drawn control. Custom themes, Harf's terminal UI, fake and snapshot hosts, and other OSes stay on that fallback until their hosts explicitly opt in. One Lawh node owns state, bounds, tab order, and its AX slot; an adopted control replaces its drawing and AX proxy rather than adding a second peer. When an overlay or a new theme forces fallback, transfer ownership, state, and focus together.

1. **Push button first** (~400–650 lines including shared capability, lifecycle, clipping eligibility, one AX owner, snapshot/fake checks and tests). Start with non-scroll slots and drawn fallback when overlapped. Adopt the Return-default variant only after command precedence and key delivery pass live.
2. **Checkbox, switch** (~120–220 more). Test model-to-host state updates, activation, mixed state where available, and AX labels/order. These are also good default candidates.
3. **Segmented and slider** (~250–450). Require equivalent Lawh selection/range contracts first. Pilot the slider only after clip, focus, and click tracking tests; retain drawn variants for custom presentation.
4. **Pop-up** (~250–450). Keep it drawn by default until menu ownership, overlay hit testing, keyboard behavior, and dismissal pass.
5. **Text and search fields last** (~600–1,000, exploratory). Keep them drawn until the application has one coherent mixed focus ring, edit command dispatch, IME, selection/undo semantics, and an explicit UTF-8/UTF-16 and caret-affinity boundary. Do not adopt a general text area on the strength of this spike.

These are rough production estimates, not measured development times. Separately compare a dedicated overlay surface to the spike's hide-on-overlap fallback if hiding would be visible or move focus.

## 8. Per-kind adapter size

Nonblank, noncomment lines of mount/configuration plus action body in `prototypes/native-controls/native-controls.byn`; common FFI, tag/handle declarations, dispatch scaffolding, layout, lifecycle, sample UI, and probes excluded. Default is a push-button configuration, counted separately.

| Variant | Mount | Action | Total |
|---|---:|---:|---:|
| Push button | 7 | 1 | 8 |
| Default push button | 11 | 1 | 12 |
| Checkbox | 7 | 2 | 9 |
| Switch | 3 | 2 | 5 |
| Text field | 10 | 2 | 12 |
| Search field | 7 | 2 | 9 |
| Segmented | 14 | 2 | 16 |
| Pop-up | 12 | 6 | 18 |
| Slider | 7 | 2 | 9 |
