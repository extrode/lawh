# 024 — Drawn macOS Theme & Shared Surfaces (0.5 / 0.6)

Status: accepted (re-scoped 2026-12-28 under Decision 023).
Created: 2026-12-27. Updated: 2026-12-28.

References: Decision 011 (`2026-12-19-011-native-look-by-default.md`), Decision 022 (`2026-12-27-022-the-app-chooses-the-look.md`), Decision 023 (`2026-12-28-023-os-controls-and-drawn.md`), `docs/research/mac-look-audit-2026-12-27.md`, `docs/research/mac-look-gaps-2026-12-27.md`.

## Problem

Spec 020 (`020-spec.md` R10) deferred visual polish to land control behavior first. Since then, Decision 023 changed the architecture: Lawh will offer both real OS controls and Lawh-drawn controls through one API, with real AppKit controls deferred to a post-spike spec once mixing is proven.

The drawn macOS look is kept as a first-class selectable theme, and much of its macOS 26 styling is already on `dev`. What remains is finishing the drawn macOS theme and the shared macOS surface infrastructure—materials, child-window popovers, transitions, inactive-window state, live accent color, and parity verification—that both drawn and mixed apps rely on.

## Outcome

On macOS, Lawh's drawn macOS theme (`@media (-lawh-platform: macos)`) matches macOS 26 AppKit at rest, on press, in dark mode, in high contrast, in inactive windows, and in RTL—while keeping zero idle CPU, sub-millisecond frames, and deterministic headless tests. Shared window surfaces (materials, popovers, animations, focus/inactive state) work cleanly both standalone and alongside real AppKit views. The cross-platform Lawh theme (`tokens.css` / `controls.css`) remains available as an opt-in theme (`Ui.setSheet`).

---

## Scope & Boundary (Decision 023)

| Layer | In Scope (Spec 024) | Deferred (Post-Spike Decision 023 Spec) |
|---|---|---|
| **Standard controls** | Lawh-drawn macOS 26 theme (`macos.css`, `switch.css`) | Real AppKit controls (`NSButton`, `NSTextField`, `NSTableView`, etc.) and mixing them with Lawh views |
| **Toolbar** | Lawh-drawn toolbar over `.titleBar` material | Real `NSToolbar` bridge |
| **Window & menus** | Existing `NSWindow` frame/traffic lights/shadow, `NSMenu` (menu bar & context menus), system panels, `NSTextView` IME (Decision 019) | — |
| **Materials & popovers** | `NSVisualEffectView` materials (opt-in `.sidebar`, pooled lifecycle), borderless child `NSWindow` popovers (`LawhOffscreenWindow` under `LAWH_OFFSCREEN=1`) | Evaluating `NSGlassEffectView` if needed for mixed native views |
| **State & motion** | `:window-inactive`, live accent color, demand-driven `AnimClock`, Reduce Motion, overlay scrollbars, cursors/scroll feel | — |

---

## Already on `dev`

The following pieces from the initial 024 draft are merged and do not need re-implementation:

- **macOS 26 flat borderless theme (`src/kit/ui/control/look/macos.css`, `switch.css`):** Imported in `look.css`. Implements macOS 26 AppKit's flat borderless fills (`#EBEBEB` / `#303030`, `border-width: 0px`, no hover fill change) for push buttons, popups, checkboxes, radios, segments, centered `NSTabView`-style pane tabs, Safari/Finder pill document tabs, borderless 16×24 steppers, thicker progress/level bars, thin split dividers, and increased-contrast edge restoration—matching `docs/research/mac-look-audit-2026-12-27.md`.
- **AppKit control heights (`src/kit/ui/control/look/tokens.css:348-357`):** `--size-control: 24px`, `--size-control-large: 28px`, `--size-control-compact: 20px`, plus row and grid header sizes, all overridable by the app (Decision 022).
- **Shadows & backdrop blur (`properties-gen.byn`, `src/kit/ui/style/effects.byn`, `list.byn`, `paint.byn`):** 55 style properties including `box-shadow` and `backdrop-filter`; multi-shadow parser with sub-pixel spreads (`0 < spread < 1`) mapped to `1` device pixel (`effects.byn:23`); `ShadowPrim` with `bounds()` damage expansion and `BackdropPrim`; already applied to `menu`, `popover`, `dialog`, `tooltip`, and `tab:selected` (`macos.css:88-100`).
- **All 10 `NSVisualEffectMaterial` values (`src/kit/platform/macos/material.byn:10-23`):** `.sidebar` (7), `.window` (12), `.underWindow` (21), `.content` (18), `.header` (10), `.titleBar` (3), `.menu` (5), `.popover` (6), `.sheet` (11), and `.hud` (13), with behind-window blur, inactive graying, and Reduce Transparency handling.

---

## Remaining Gaps

1. **Popovers in borderless child `NSWindow`:** In-window `popover`, `menu.popup-list`, and `.date-popup` clip at the parent window edge (`mac-look-audit-2026-12-27.md:49`) and paint under real `NSView` subviews. Hosting them in a borderless child `NSWindow` with `.popover` / `.menu` material solves both. Under `LAWH_OFFSCREEN=1`, child windows must use `LawhOffscreenWindow` (`src/kit/platform/macos/offscreen.byn`) so watching-mode checks (`scripts/with-screen.sh --watching`) never pull windows onto visible displays.
2. **Materials — opt-in sidebar & view pooling:** Translucent `.sidebar` material is **opt-in** per app/view (not forced on every sidebar). Each `NSVisualEffectView` allocates ~0.5–1.5 MB of WindowServer backing; `material.byn` must pool or destroy effect views when surfaces hide so `native.gallery-peak-footprint-mb` stays under its 38 MB ceiling (`testdata/perf/budgets.txt:21`).
3. **Source-list sidebar style:** Transparent rows sitting over opt-in `.sidebar` material with inset rounded selection (`mac-look-gaps-2026-12-27.md:32`).
4. **Split view:** `NSSplitViewController`-style inset full-height sidebar support and persistent divider positions by name (`autosaveName`).
5. **Grid cell focus ring:** Picked cells/fields inside a grid currently draw a hard dark edge (`mac-look-audit-2026-12-27.md:52`); align with `NSTableView` focus treatment.
6. **Segmented control focus ring z-order:** A focus ring around an unselected segment is clipped or covered by an adjacent selected segment (`mac-look-audit-2026-12-27.md:53`); paint the ring above sibling segments.
7. **`:focus` vs. `:window-inactive`:** `macos.css:80-81` keys list selection off `list:focus listItem:selected` and `list.led listItem:selected`, which desaturates on widget blur inside an active window. macOS distinguishes an unfocused control in an active window from an inactive window (`!NSWindow.isKeyWindow`), where primary buttons, checked checkboxes/radios, on switches, slider fills, active segments, tab indicators, date segments, and active lists all turn neutral gray and focus rings hide.
8. **Dynamic accent color vs. compiled `@media`:** `appkit.byn` currently maps `NSColor.controlAccentColor` to the nearest compiled `@media (-lawh-accent: ...)` bucket (`look-gen.byn`, checked by `scripts/check-look.sh`). Supporting live dynamic accents (including Multicolor per-app accents) requires extending the style evaluator (`kit.ui.style`) for runtime accent tokens and verifying `scripts/contrast-check.mjs` across accents, while preserving the user's accent hue under `prefers-contrast: more` instead of collapsing to blue.
9. **Transitions & animations:** States snap today (`020-spec.md` R10). Switch knob slide (~150 ms ease-out), segmented pill slide, sheet presentation, and overlay scrollbar fade-out (~800 ms idle) need a demand-driven `AnimClock` with zero idle timers and instant completion under `prefers-reduced-motion: reduce`.
10. **Cursors, scrolling feel, and minor polish:** Native macOS cursor shapes, overlay scrollbar feel, SF Symbols / system font rendering consistency, horizontal button row in `beginDialog` (`mac-look-audit-2026-12-27.md:51`), and Settings window layout helper. Whole-point knob/thumb snapping (`20×12` switch knob, `20×16` slider thumb in `switch.css:41-45`, `macos.css:59`) is acceptable unless sub-point layout centering is later warranted.

---

## Engine & Budget Impact

Every addition must hold `testdata/perf/budgets.txt` and Lawh's idle laws (Law 003: idle frame does nothing; Law 008: idle does no layout; Law 011: idle does no style work; Law 043: damage covers visual bounds).

| Feature | Design | Budget & Idle Impact |
|---|---|---|
| **Demand-driven `AnimClock`** | Fixed-slot pool of active transitions driven by `Platform.wakeIn` / `CVDisplayLink` only while `active.length > 0`; cancels immediately when settled. `prefers-reduced-motion: reduce` forces 0 ms. | 0% CPU and 0 wakeups when still; 0 leaked bytes (`headless.frame-leaked-bytes` 89 / 130 B). |
| **Live Appearance & `:window-inactive`** | Observe `NSControlTintDidChangeNotification`, `NSWindowDidBecomeKeyNotification`, `NSWindowDidResignKeyNotification`, and `NSWorkspace` accessibility notifications. | 0 ms at idle; single dirty frame on focus or system-setting change. |
| **`NSVisualEffectView` pooling** | Attach effect views only for visible opted-in surfaces; release/pool when surfaces hide. | Keeps `native.gallery-peak-footprint-mb` (27.5 MB baseline / 38 MB ceiling) within budget. |
| **Child-window popovers** | Borderless child `NSWindow` (or `LawhOffscreenWindow` under `LAWH_OFFSCREEN=1`) created on open and closed on dismiss. | Zero cost when no popover is open; `speed.frame-1000-median-ms` (0.61 / 0.9 ms) and `speed.input-key-commit-ms` (0.22 / 0.33 ms) unaffected. |

---

## Requirements

### Engine & Platform
- **R1 (Animation Clock & Reduce Motion):** A demand-driven `AnimClock` drives switch knob slide, segmented pill slide, overlay scrollbar fade-out, and sheet presentation. When no animation is active, zero timers are armed and idle CPU is 0% (Laws 003, 008, 011). On macOS, read `NSWorkspace.accessibilityDisplayShouldReduceMotion` and expose `@media (prefers-reduced-motion: reduce)`; when active, all transitions complete in 0 ms.
- **R2 (Inactive Window Precedence):** Propagate `NSWindow.isKeyWindow` / `isMainWindow` to the root (`:window-inactive`). Define explicit precedence between `:focus`, `.led`, and `:window-inactive`:
  - In an active window: focused controls show focus ring and accent selection; unfocused `list.led` keeps accent selection; other unfocused lists use `--select-inactive`; primary buttons, checked boxes/radios, switches, sliders, and active tabs/segments stay accented.
  - In an inactive window (`:window-inactive` overrides `:focus` and `.led`): all accent-filled controls desaturate to neutral inactive fills and focus rings hide.
- **R3 (Live Accent & High Contrast):** Support live `NSColor.controlAccentColor` updates (on `NSControlTintDidChangeNotification`) in `kit.ui.style` rather than snapping solely to static `@media (-lawh-accent: ...)` buckets, deriving hover/pressed/subtle/focus-ring shades that pass `scripts/contrast-check.mjs`. Under `prefers-contrast: more`, preserve the user's accent hue with increased contrast instead of collapsing to blue.
- **R4 (Materials — Opt-In Sidebar & Pooling):** Sidebars remain opaque by default; translucent `.sidebar` material is opt-in per app/view. `material.byn` pools or destroys `NSVisualEffectView` instances when surfaces hide so active backing surfaces stay minimal and `native.gallery-peak-footprint-mb` stays below 38 MB. Under `accessibilityDisplayShouldReduceTransparency`, materials fall back to opaque macOS surface tokens.
- **R5 (Child-Window Popovers):** On macOS, `popover`, `menu.popup-list`, and `.date-popup` host in a borderless child `NSWindow` with system vibrancy and OS drop shadow so they extend past parent window bounds and paint cleanly above any native `NSView` subviews. When `LAWH_OFFSCREEN=1`, child popovers must use `LawhOffscreenWindow` so watching-mode runs never surface on visible displays. Headless and `testkit` runs fall back to in-window overlays.

### Drawn macOS Theme & Controls
- **R6 (macOS 26 Flat Chrome):** Keep `macos.css` and `switch.css` faithful to macOS 26 AppKit's flat borderless fills (`#EBEBEB` / `#303030`, no hover fill change, `border-width: 0px`), restoring control edges under `prefers-contrast: more`. Do not add pre-macOS-26 Sonoma gradients or bevels.
- **R7 (Destructive Red Contrast):** Use `#C42B2B` (light; `#FF8A85` dark) for destructive **text and icons** so WCAG AA (>= 4.5:1) holds in `scripts/contrast-check.mjs`. Use `#FF383C` (light; `#FF4245` dark) **only for large filled surfaces** (such as `level.critical` fills or filled destructive surfaces).
- **R8 (Focus Rings & Z-Order):** Keep soft outer focus rings without shifting text-field borders or text position. Replace the hard dark edge on picked grid cells/fields with `NSTableView`-aligned focus styling. Paint segmented control focus rings above sibling segments so an adjacent selected segment never clips or covers the ring.
- **R9 (Source-List Sidebar & Split View):** Add a source-list sidebar style whose rows sit transparently over opt-in `.sidebar` material with inset rounded selection. Add `NSSplitViewController`-style inset full-height sidebar behavior and persistent divider positions by name (`autosaveName`).
- **R10 (Overlay Scrollbars, Cursors & Scroll Feel):** Scrollbars fade out after ~800 ms of scroll inactivity, expand on hover, and arm no timer once hidden. Match native macOS cursor shapes, scroll feel, and system font / symbol rendering.
- **R11 (Settings Window & Dialog Layout):** Provide a standard macOS Settings window helper/layout (centered icon+label toolbar tabs, auto-fitting pane height). Align `beginDialog` button layout with macOS horizontal action rows (matching `endSheet`).

### Verification & Budgets
- **R12 (AppKit Parity Twin):** Extend `native-twins/macos/appkit-gallery` (spec 016) to cover all 020 controls across light, dark, high contrast, inactive window, and RTL (Arabic).
- **R13 (Off-Screen Reference Capture):** Provide an off-screen side-by-side capture harness (`LAWH_OFFSCREEN=1` + AppKit off-screen render) that computes `parity-probe diff` and writes contact sheets to `tmp/parity/look-macos/`.
- **R14 (Perf, Memory & Idle Gates):** All metrics in `testdata/perf/budgets.txt` stay under ceiling (including `native.gallery-peak-footprint-mb` <= 38 MB with materials). Add automated checks confirming 0 timer wakeups 1 s after a switch toggle or scroll settles, and 0 animation frames under Reduce Motion.

---

## Non-Goals

- Real AppKit controls (`NSButton`, `NSTextField`, `NSTableView`, `NSToolbar`, etc.)—deferred to the post-spike Decision 023 spec.
- Pre-macOS-26 (Sonoma/Ventura) gradients and bevels, or software refraction shaders for macOS 26 Liquid Glass.
- Pixel-for-pixel equality with private `CoreUI` assets across macOS point releases; the bar is visual parity verified by side-by-side contact sheets.
- Windows (Win32/Direct2D) and Linux (GTK 4) native looks, and the Metal GPU backend (0.8).

---

## Mergeable Slices (In Order)

| Slice | Scope | Estimate |
|---|---|---|
| **S1 — Inactive Window, Dynamic Accent & Contrast** | `:window-inactive` propagation and `:focus`/`.led` precedence, live `NSColor.controlAccentColor` in `kit.ui.style`, HC accent preservation, destructive red rule (`#C42B2B` text/icons, `#FF383C` large fills), `contrast-check.mjs` update. | **S** (2–3 days) |
| **S2 — Demand-Driven `AnimClock`, Reduce Motion & Scrollbars** | `AnimClock` via `Platform.wakeIn`, `prefers-reduced-motion` bridge, switch knob & segmented pill slides, sheet presentation, overlay scrollbar fade-out, idle-wakeup test. | **M** (4–5 days) |
| **S3 — Child-Window Popovers & Material Pooling** | Borderless child `NSWindow` for `popover` / `menu.popup-list` / `.date-popup` (`LawhOffscreenWindow` under `LAWH_OFFSCREEN=1`), `NSVisualEffectView` pooling/teardown in `material.byn`, gallery memory check (<= 38 MB). | **M** (3–4 days) |
| **S4 — Drawn Theme & Chrome Polish** | Opt-in source-list sidebar style, split view inset sidebar + `autosaveName`, grid cell focus ring, segmented focus ring z-order, cursors & scroll feel, Settings helper & `beginDialog` button row, golden updates. | **M** (4–5 days) |
| **S5 — AppKit Parity Harness & Contact Sheets** | Expand `native-twins/macos/appkit-gallery`, off-screen side-by-side capture + `parity-probe diff`, contact sheets in `tmp/parity/look-macos/`. | **M** (3–4 days) |

---

## Resolved Decisions

- **Decision 023 scope (owner, 2026-12-28):** Spec 024 covers the drawn macOS theme and shared window surfaces/materials/popovers/animations. Real AppKit controls and `NSToolbar` move to the post-spike Decision 023 spec.
- **macOS 26 flat fills (owner, 2026-12-28):** Stay faithful to macOS 26 AppKit's flat borderless fills (`mac-look-audit-2026-12-27.md`, `macos.css`); no Sonoma gradients/bevels and no software refraction.
- **Sidebar translucency (owner Q2, 2026-12-28):** Translucent `.sidebar` material is opt-in, not forced on every sidebar.
- **Child-window popovers (owner Q3, 2026-12-28):** Use borderless child `NSWindow` on macOS (with `LawhOffscreenWindow` under `LAWH_OFFSCREEN=1`), falling back to in-window overlay headless/`testkit`.
- **Destructive red contrast (owner ruling #3, 2026-12-28):** `#C42B2B` for text and icons (WCAG AA >= 4.5:1); `#FF383C` only for large filled surfaces.
- **Control heights & customizability (Decision 022, 2026-12-27):** AppKit regular heights (`24/28/20px`) by default, app-overridable via tokens.
