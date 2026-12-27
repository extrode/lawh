# Spike Report: Real AppKit Controls Inside a Lawh Window (2026-12-28)

**Question:** Can Lawh keep its own API, layout, and renderer while having the macOS host mount real AppKit controls for selected control kinds?

**Short answer:** Yes, mechanically it is straightforward via Bayān's `extern c` + Objective-C runtime (`src/kit/platform/macos/native-controls.byn`, ~260 lines for 9 control kinds). The hard parts are not creating or positioning controls—they are **z-order**, **focus/event routing**, **accessibility deduplication**, **scrolling/clipping**, and **off-screen snapshot parity**.

> **Verification note:** This spike was compiled and verified with `bayan build demo/native-controls/main.byn -o out/demo/native-controls`, but **no screen or live GUI session was available** during this run. Everything below explicitly separates what the code does from what remains unverified visually/interactively.

---

## 1. Z-Order (Lawh Overlays vs. Real AppKit Subviews)

- **What the code does:** Lawh renders its entire display list into a `CGBitmapContext` and sets it as the `contentView`'s backing `CALayer.contents`. In `native-controls.byn`, the 9 AppKit controls are added as subviews of `contentView` via `addSubview:`. Any drawn Lawh overlay (menu, popover, tooltip, dialog sheet) is painted into `contentView`'s layer, so **AppKit subviews always composite on top of it**.
- **Unverified:** Visual overlap and hit-testing order when toggling the overlay in `demo/native-controls/main.byn` on a live display.
- **What fixes it, and at what cost:**
  1. **Use native popovers/menus (`NSMenu`, `NSPopover`, child `NSWindow`) for overlays:** Lawh already has `menuShow` (`NSMenu`) in `src/kit/platform/macos/menu.byn`. Child `NSWindow`s (`addChildWindow:ordered:NSWindowAbove`) float above all subviews with zero layer hacks. *Cost:* Drawn popovers/tooltips must either become child windows or native `NSPopover`s; adds window-lifecycle and focus-ring management.
  2. **Overlay sibling `NSView` above all control subviews:** Split Lawh's renderer into two layers: a base `contentView` layer (behind controls) and a transparent `LawhOverlayView` subview kept topmost (`addSubview:positioned:NSWindowAbove`) that draws only overlays. *Cost:* Two bitmap/layer surfaces (or a second `CALayer` with `zPosition`), plus hit-test forwarding (`hitTest:` returns `nil` outside overlay rects) so clicks pass through to controls below.
  3. **Hide/snapshot controls while an overlay is open:** Fragile and breaks live animations/focus rings; not recommended.

## 2. Focus, Tab Order, Key Equivalents, and Menu Commands

- **What the code does:**
  - `NativeHost` keeps a hidden `LawhInputView` (`NSTextView`) as first responder and intercepts `eventKeyDown` in its polling `nextEventMatchingMask:` loop (`src/kit/platform/macos/appkit.byn:2286`).
  - Because `appkit.byn` consumes `eventKeyDown` directly (sending it to `menuTakesKey`, `LawhInputView`, or `Native.keyEvent`) and **does not** call `[NSApp sendEvent:]` for normal key events, **typing into a real `NSTextField` or `NSSearchField` or pressing Space on a focused `NSButton` will be intercepted by Lawh's loop unless `appkit.byn` forwards key events when `window.firstResponder` is a mounted native control**.
  - Mouse clicks *do* pass through `[NSApp sendEvent:]` (`appkit.byn:2380`), so clicking a real `NSButton`, `NSSwitch`, `NSPopUpButton`, `NSSegmentedControl`, or dragging `NSSlider` triggers `LawhControlTarget.lawhControlAct:`. However, `appkit.byn` *also* forwards the mouse event to Lawh's `mouseEvent()`, which means a click on a native control currently hits both AppKit and Lawh unless hit-tested/filtered.
  - Default button (`keyEquivalent = "\r"`) requires AppKit's `performKeyEquivalent:` path, which `appkit.byn` currently only runs for the main menu (`menuTakesKey`), not `window.contentView`.
- **Unverified:** Live Tab traversal between drawn controls and real subviews, Return-key activation of the default button, and ⌘C/⌘V inside `NSTextField` with Lawh's menu bar.
- **What a real design needs:**
  - In `appkit.byn`'s `eventKeyDown`: if `window.firstResponder` is a hosted native control (not `LawhInputView`), forward the event via `[NSApp sendEvent:]` (after menu key equivalents), and intercept `Tab` / `Shift-Tab` at the boundary to hand focus back to Lawh's drawn focus ring.
  - In `eventMouseDown`: if `[contentView hitTest:]` hits a hosted native control, let `[NSApp sendEvent:]` handle it and suppress Lawh's `mouseDown` (or only notify Lawh of focus transfer).

## 3. Accessibility Tree (Duplicates and Order)

- **What the code does:** `src/kit/platform/macos/ax.byn` publishes Lawh's entire node tree as `NSAccessibilityElement`s on `contentView` (`accessibilityChildren`). Mounting real `NSControl` subviews on `contentView` means AppKit's own accessibility machinery *also* exposes those `NSControl`s—resulting in **duplicate AX elements** (one from `ax.byn`, one from AppKit) unless `ax.byn` omits or substitutes nodes that are backed by a real subview.
- **Unverified:** Inspecting the live AX tree with Accessibility Inspector / `axprobe.swift`.
- **What a real design needs:**
  - When a node is mounted as a real AppKit control, `AxPublisher` / `ax.byn` must **not** synthesize an `NSAccessibilityElement` for it; instead, `contentView.accessibilityChildren` should interleave the real `NSView` at that node's exact index in Lawh's layout/reading order so VoiceOver navigation order matches visual order with zero duplicates.

## 4. Off-Screen Snapshot, Golden Tests, and the Fake Backend

- **What the code does:**
  - `NativePlatform.snapshot` has `window == 0` (bitmap context only, no `NSWindow`). `NativeControlsSpike.attach(0)` is a no-op, so snapshots and `--fake-host` (`UiTest.fake`) continue to run without crashing and render only Lawh's drawn controls.
  - `NativePlatform.driven` opens a real `NSWindow` and writes `CGBitmapContextCreateImage` of Lawh's bitmap—which **will not include AppKit subviews**.
- **Unverified:** `cacheDisplayInRect:toBitmapImageRep:` or `CGWindowListCreateImage` capture of mounted subviews on macOS.
- **What a real design needs:**
  - **Fake backend & unit tests:** Always report "native controls not supported" so all existing `UiTest.fake` tests stay 100% deterministic and cross-platform.
  - **Off-screen snapshots / goldens with real controls:** Composite `contentView` via `-[NSView cacheDisplayInRect:toBitmapImageRep:]` (or `bitmapImageRepForCachingDisplayInRect:` + `cacheDisplayInRect:`) into the output PNG when a window exists. Note that OS-version-dependent pixels (macOS 15 vs 26) mean native-control goldens should be parity/smoke checks rather than strict cross-OS-version pixel locks.

## 5. Scrolling and Clipping a Real Control Inside a Lawh Scroll View

- **What the code does:** The spike places controls in a non-scrolling column. Every frame, `spike.sync(frames)` sets each subview's `frame` from `ui.box(node)`.
- **Unverified:** Clipping a real `NSControl` partially scrolled out of a Lawh `scrollView`.
- **What happens & what fixes it:**
  - Setting `frame` alone lets a scrolled-out `NSControl` overflow outside the Lawh `scrollView`'s viewport and cover headers/toolbars.
  - **Fix:** Mount controls inside a clipping container `NSView` (with `wantsLayer = true`, `layer.masksToBounds = true`) whose frame matches the Lawh `scrollView`'s viewport rect, and position the control relative to that container. Hide (`setHidden:true`) controls scrolled completely outside the viewport. *Cost:* One clip-container `NSView` per active `scrollView` that contains native controls, updated each frame on scroll.

## 6. RTL and BiDi Text in `NSTextField` vs. Lawh's Logical Caret (Decision 010)

- **What the code does:** `NSTextField` uses AppKit's field editor (`NSTextView`), which implements **macOS visual BiDi caret movement and split carets** (and `userInterfaceLayoutDirection` for RTL alignment).
- **Conflict with Decision 010:** `docs/decisions/2026-12-19-010-logical-bidi-caret.md` specifies **logical-order caret movement** (arrow direction from the text's first strong character, single leftmost caret at bidi boundaries) across all platforms. A real `NSTextField` will **not** obey Decision 010—it will use macOS's native visual caret.
- **Unverified:** Live Arabic/Latin mixed input in the mounted `NSTextField` and `NSSearchField`.
- **Recommendation:** Either explicitly exempt single-line native `NSTextField`/`NSSearchField` from Decision 010 (accepting native macOS caret behavior for short form inputs while keeping Decision 010 for Lawh's drawn `TextView`/editor), **or** keep `TextField` drawn if strict Decision 010 parity is required everywhere.

## 7. Proposed Design

### Host Capability Architecture (Drawn Fallback by Default)
Add an optional capability query to `IPlatformHost` (defaulting to `false` for all kinds):
- `bool supportsNativeControl(ControlKind kind)` → `false` by default (fake backend, Harf terminal UI, Linux/Windows until implemented, snapshots, and custom-themed apps).
- When `theme == .native` **and** `host.supportsNativeControl(kind)` is `true`, `Ui` still runs its normal layout and state machine, skips painting that control's chrome, and emits a `NativeControlSpec` (id, kind, frame, clipRect, enabled, value/title, rtl) to `host.syncNativeControls(...)` during `frame()`.
- Native control callbacks queue standard `PlatformEvent`s (`.control`) through the existing `dropMark` / `takeDrop` queue so app code (`demo/hello`, Dalil, etc.) sees **zero API change**.

### Which Controls Should Be Real vs. Drawn

| Control Kind | Real Native or Drawn? | Rationale |
|---|---|---|
| Push button / Default button | **Real** (`NSButton`) | Native bezel, liquid/vibrancy press animation, default-button pulse, AX. |
| Checkbox / Radio | **Real** (`NSButton`) | Native checkmark animation, focus ring, high-contrast adaptation. |
| Switch | **Real** (`NSSwitch`) | Native spring animation and track material. |
| Pop-up button | **Real** (`NSPopUpButton`) | Native pull-down/pop-up menu positioning, type-ahead, and chevron. |
| Segmented control | **Real** (`NSSegmentedControl`) | Native sliding selection pill and separator behavior. |
| Slider | **Real** (`NSSlider`) | Native tick marks, knob shadow, and track fill. |
| Search field | **Real** (`NSSearchField`) | Native magnifying glass, clear button, recent-searches menu. |
| Single-line text field | **Real** (`NSTextField`) *if* Decision 010 exemption is accepted; else **Drawn** | Native focus ring, autofill, Dictation/IME, context menu. |
| Multi-line `TextView` / code editor | **Drawn** | Custom virtualization, decorations, syntax, Decision 010 caret, millions of lines. |
| `Grid` / data table | **Drawn** | Custom virtualization, inline editing, Lawh laws 034–042. |
| Custom content / `Canvas` / `SplitView` | **Drawn** | App-owned rendering and layout. |

### Incremental Implementation Plan (Smallest First)
1. **Event & focus boundary in `appkit.byn`:** Route `keyDown` to `firstResponder` when it is a hosted control; filter `mouseDown` hit-tested to hosted controls; handle `Tab` handoff at boundaries.
2. **Host capability & `syncNativeControls` hook on `IPlatformHost`:** Default no-op/false; start with **Push Button + Default Button** only.
3. **AX interleaving in `ax.byn`:** Omit synthesized `NSAccessibilityElement` for mounted nodes and insert the real `NSView` in `accessibilityChildren` order.
4. **Overlay z-order:** Add topmost transparent `LawhOverlayView` (or child `NSWindow` for popovers) so drawn overlays appear above native controls.
5. **Scroll clipping:** Add per-`scrollView` clipping container `NSView` (`masksToBounds = true`).
6. **Roll out remaining control kinds:** Checkbox, Switch, Pop-up, Segmented, Slider, Search Field, and (pending Decision 010 ruling) Text Field.
7. **Snapshot capture:** Add `cacheDisplayInRect:` compositing path for native-control parity tests.

## 8. Lines of Code per Control Kind (Spike)

Measured in `src/kit/platform/macos/native-controls.byn` (total file: ~260 lines, including ~115 lines of shared target/queue/mount/frame plumbing):

| Control Kind | AppKit Class | Setup + Event LOC | Notes |
|---|---|---:|---|
| Shared plumbing (target class, queue, `ncPlace`, `ncMount`, `sync`) | `LawhControlTarget` | ~115 | Paid once for all controls |
| Push button | `NSButton` | ~11 | `bezelStyle = 1`, title, action |
| Default button | `NSButton` | ~14 | Same + `setKeyEquivalent:"\r"` |
| Checkbox | `NSButton` | ~12 | `buttonType = 3`, title, `state` |
| Switch | `NSSwitch` | ~7 | `state` |
| Text field | `NSTextField` | ~13 | Placeholder, `delegate` (`controlTextDidChange:`), `stringValue` |
| Search field | `NSSearchField` | ~13 | Placeholder, `delegate`, `stringValue` |
| Segmented control | `NSSegmentedControl` | ~18 | `segmentCount`, `setLabel:forSegment:`, `selectedSegment` |
| Pop-up button | `NSPopUpButton` | ~18 | `addItemWithTitle:`, `indexOfSelectedItem`, `titleOfSelectedItem` |
| Slider | `NSSlider` | ~11 | `minValue`, `maxValue`, `doubleValue`, `continuous` |
