[neon-think1 · 2 round(s) · 118s]

# AppKit Showcase (`native-twins/macos/appkit-showcase/`) — Design

## 1. Window Structure, Navigation & File Layout

**Single main window** (`NSWindow`, 1180×780 default, min 900×600) using `NSSplitViewController` with `.fullSizeContentView` style mask and `.unified` toolbar style so macOS 26 Liquid Glass sidebar/toolbar chrome renders natively:

- **Left pane — Category Sidebar** (`NSSplitViewItem(sidebarWithViewController:)`, width 220–280 pt):
  - `NSOutlineView` with `.sourceList` style, 12 categories grouped under 3 section headers (*Inputs & Actions*, *Data & Text*, *Chrome & Overlays*).
  - Top of sidebar: live `NSSearchField` filtering controls by class name, HIG keyword, or `lawh:yes` / `lawh:no` / `new:26`.
- **Right pane — Detail Page** (`NSSplitViewItem(viewController:)`):
  - Flipped `NSScrollView` containing a vertical `NSStackView` of **Control Cards** (one card per control).
  - Sticky top **Page Header**: category title, count of controls, and count of Lawh matches (`Lawh: X / Y`).
- **Unified `NSToolbar`** (always visible):
  1. Sidebar toggle (`.toggleSidebar`)
  2. **Appearance segmented control**: `System | Light | Dark`
  3. **Direction segmented control**: `LTR | RTL`
  4. **Size pop-up**: `Mini | Small | Regular | Large | Extra Large (26)`
  5. **State toggles**: `Disabled` checkbox, `Simulate Inactive` button (spawns a small floating utility window to steal key/main status)
  6. **Filter pill**: `All | Lawh: Yes | Lawh: No | New in 26`
- **Status bar** (24 pt bottom strip): logs the last live control event (e.g. `NSButton (push) → action`, `NSSlider → 0.64`) so interactive controls prove they are wired.

**File layout** (compiled with `swiftc -O` via `native-twins/macos/build.sh`, no Xcode project):

native-twins/macos/appkit-showcase/
├── main.swift              # NSApplication setup, AppDelegate, MainMenu, WindowController
├── ShowcaseState.swift     # Shared observable state (appearance, RTL, controlSize, disabled, filter)
├── ControlCard.swift       # Reusable card view: header, metadata strip, live demo area, HIG note
├── Catalog.swift           # Category enum + ControlSpec metadata (class, HIG, Lawh status, macOS 26 flag)
└── Pages/
    ├── ButtonsPage.swift       # Cat 1: Buttons & Toggles
    ├── PickersPage.swift       # Cat 2: Selection & Pickers
    ├── TextPage.swift          # Cat 3: Text & Search
    ├── IndicatorsPage.swift    # Cat 4: Sliders, Steppers & Indicators
    ├── CollectionsPage.swift   # Cat 5: Lists, Tables, Outlines & Browsers
    ├── LayoutPage.swift        # Cat 6: Containers, Tabs & Splits
    ├── ChromePage.swift        # Cat 7: Window Chrome, Toolbars & Menus
    ├── OverlaysPage.swift      # Cat 8: Popovers, Sheets, Alerts & Panels
    ├── MaterialsPage.swift     # Cat 9: Materials, Vibrancy & Liquid Glass
    └── SwiftUIOnlyPage.swift   # Cat 10: SwiftUI-Only Reference (hosted via NSHostingView)

Add one line to `native-twins/macos/build.sh`:

build appkit-showcase native-twins/macos/appkit-showcase/*.swift native-twins/macos/appkit-showcase/Pages/*.swift

---

## 2. Full Control Inventory by Category

`[macOS 26]` marks APIs or visual styles introduced in macOS 26 (Tahoe). `Lawh` reflects `src/kit/ui/control/`.

### Category 1 — Buttons & Toggles (`ButtonsPage.swift`)
| Control | Class | Variants / Styles / Sizes Shown | HIG: When to use | Lawh (`src/kit/ui/control/`) |
|---|---|---|---|---|
| Push Button | `NSButton` | `.push`, `.rounded`, `.flexiblePush`, `.accessoryBar`, `.accessoryBarAction`, `.badge`; default (`keyEquivalent = "\r"`), destructive (`hasDestructiveAction`), tinted (`bezelColor`), glass bezel `[macOS 26]`; all 5 `ControlSize`s (incl. `.extraLarge` `[macOS 26]`) | Initiate an immediate action | **Yes** (`button.byn`) |
| Checkbox | `NSButton` | `.switch` buttonType; off / on / mixed (`allowsMixedState`) | Independent binary or tri-state option | **Yes** (`checkbox.byn`) |
| Radio Group | `NSButton` | `.radio` buttonType in horizontal & vertical `NSStackView` | Mutually exclusive choice (2–5 options) | **No** |
| Switch | `NSSwitch` | Off / on, all control sizes | Instant on/off setting (no Apply button) | **Yes** (`toggle.byn`) |
| Disclosure Triangle | `NSButton` | `.disclosure` bezel + `.pushOnPushOff` | Expand/collapse hierarchical list rows | **Yes** (`chevron.byn`) |
| Disclosure Button | `NSButton` | `.roundedDisclosure` | Expand/collapse a secondary detail pane | **No** |
| Help Button | `NSButton` | `.helpButton` | Open context-sensitive Help | **No** |
| Image / Icon Button | `NSButton` | `.recessed`, `.inline`, `.circular`, borderless SF Symbol | Compact toolbar or inline icon action | **Partial** (`button.byn` + `icon.byn`) |
| Segmented Control | `NSSegmentedControl` | `.selectOne`, `.selectAny`, `.momentary`; styles `.automatic`, `.rounded`, `.texturedRounded`, `.capsule`, `.separated` | Switch views or group closely related actions | **No** |

### Category 2 — Selection & Pickers (`PickersPage.swift`)
| Control | Class | Variants / Styles / Sizes Shown | HIG: When to use | Lawh |
|---|---|---|---|---|
| Pop-Up Button | `NSPopUpButton` | `pullsDown = false` (value selection, checkmarked item) | Pick 1 item from 5+ mutually exclusive options | **No** |
| Pull-Down Button | `NSPopUpButton` | `pullsDown = true` (action menu, icon or title) | Present a menu of commands from a button | **No** |
| Combo Box | `NSComboBox` | Editable text + dropdown list, auto-complete | Pick from common values or type a custom one | **No** |
| Combo Button | `NSComboButton` | `.split` (primary action + menu) and `.unified` | Primary action with related secondary actions | **No** |
| Date Picker | `NSDatePicker` | `.textFieldAndStepper`, `.clockAndCalendar`, `.textField`; elements `.yearMonthDay`, `.hourMinuteSecond` | Enter or pick a date/time | **No** |
| Color Well | `NSColorWell` | `.default`, `.minimal`, `.expanded` (popover + `NSColorPanel` button) | Choose a color value | **No** |
| Path Control | `NSPathControl` | `.standard` (breadcrumbs) and `.popUp` | Show or navigate a file-system or hierarchy path | **No** |

### Category 3 — Text & Search (`TextPage.swift`)
| Control | Class | Variants / Styles / Sizes Shown | HIG: When to use | Lawh |
|---|---|---|---|---|
| Label | `NSTextField` | Non-editable label, wrapping label, selectable label, secondary/tertiary color | Static read-only text | **Yes** (`field.byn` / text) |
| Text Field | `NSTextField` | `.squareBezel`, `.roundedBezel`, placeholder, formatter, clear/error state | Single-line text entry | **Yes** (`field.byn`) |
| Secure Text Field | `NSSecureTextField` | Masked entry | Password / secret entry | **No** |
| Search Field | `NSSearchField` | Live filter, recents menu, cancel button, bezel | Filter or search content | **No** |
| Token Field | `NSTokenField` | Editable tokens with menu per token | Structured multi-value entry (tags, recipients) | **No** |
| Text View | `NSTextView` | Scrollable plain & rich text, ruler, find bar (`usesFindBar`), bidi/RTL sample | Multi-line editing or document body | **Yes** (`area.byn`, `textview.byn`) |

### Category 4 — Sliders, Steppers & Indicators (`IndicatorsPage.swift`)
| Control | Class | Variants / Styles / Sizes Shown | HIG: When to use | Lawh |
|---|---|---|---|---|
| Slider | `NSSlider` | Linear horizontal, linear with tick marks (`numberOfTickMarks`), vertical, circular | Adjust a continuous or discrete range | **No** |
| Stepper | `NSStepper` | Paired with numeric `NSTextField` | Increment/decrement a precise number | **No** |
| Progress Bar | `NSProgressIndicator` | `.bar` determinate (0–100%) and indeterminate | Show progress of a finite or unknown-length task | **Yes** (`progress.byn`) |
| Spinner | `NSProgressIndicator` | `.spinning` indeterminate, all sizes | Compact activity indicator | **Yes** (`progress.byn`) |
| Level Indicator | `NSLevelIndicator` | `.continuousCapacity`, `.discreteCapacity`, `.rating`, `.relevancy`; warning/critical thresholds | Display a level, capacity, or star rating | **No** |
| Scroller | `NSScroller` | `.overlay` and `.legacy` | Scroll position feedback | **Yes** (`scroll.byn`) |
| Status / Badge | `NSTextField` / `NSMenuItemBadge` | Inline pill badge | Unread counts or status tags | **Partial** (`status.byn`) |

### Category 5 — Lists, Tables, Outlines & Browsers (`CollectionsPage.swift`)
| Control | Class | Variants / Styles / Sizes Shown | HIG: When to use | Lawh |
|---|---|---|---|---|
| Table View | `NSTableView` | `.inset`, `.fullWidth`, `.plain`, `.sourceList`; sortable columns, alternating rows, row actions (swipe) | Multi-column structured data or simple lists | **Yes** (`grid.byn`, `list.byn`, `swipe.byn`) |
| Outline View | `NSOutlineView` | Hierarchical tree with disclosure triangles, section headers | Tree / nested data and sidebars | **Yes** (`grid.byn` groups/disclosure) |
| Collection View | `NSCollectionView` | `NSCollectionViewGridLayout` (icon grid) & `NSCollectionViewCompositionalLayout` | Visual grids of cards or thumbnails | **No** |
| Column Browser | `NSBrowser` | Multi-column Finder-style drill-down | Deep hierarchical navigation | **No** |
| Image View | `NSImageView` | `.frameNone`, `.framePhoto`, `.frameGrayBezel`, `.frameGroove`, SF Symbol with hierarchical/palette rendering | Display raster images or vector symbols | **Yes** (`image.byn`, `icon.byn`) |

### Category 6 — Containers, Tabs & Splits (`LayoutPage.swift`)
| Control | Class | Variants / Styles / Sizes Shown | HIG: When to use | Lawh |
|---|---|---|---|---|
| Tab View | `NSTabView` | `.topTabsBezelBorder`, `.noTabsBezelBorder` + `NSSegmentedControl` | Switch between peer views in one container | **Yes** (`tab-bar.byn`) |
| Split View | `NSSplitView` / `NSSplitViewController` | Vertical & horizontal, `.thin` / `.paneSplitter` dividers, collapsible sidebar & inspector (`NSSplitViewItem.Behavior.inspector`) | Resizable multi-pane workspace | **Yes** (`split.byn`) |
| Box | `NSBox` | `.primary` grouped card, `.separator` horizontal/vertical line | Visually group related controls or divide sections | **No** |
| Stack View | `NSStackView` | Horizontal/vertical auto-layout distribution | Linear arrangement of controls | **Yes** (layout engine) |
| Scroll View | `NSScrollView` | Vertical, horizontal, rulers, floating headers | Content larger than its viewport | **Yes** (`scroll.byn`) |

### Category 7 — Window Chrome, Toolbars & Menus (`ChromePage.swift`)
| Control | Class | Variants / Styles / Sizes Shown | HIG: When to use | Lawh |
|---|---|---|---|---|
| Toolbar | `NSToolbar` | `.unified`, `.unifiedCompact`, `.expanded`, `.preference`; `.prominent` item `[macOS 26]`, `NSSearchToolbarItem`, `NSMenuToolbarItem`, `NSToolbarItemGroup` | Window-level primary actions and navigation | **No** |
| Titlebar Accessory | `NSTitlebarAccessoryViewController` | `.bottom` (banner/tab strip), `.trailing` | Persistent contextual bar attached to titlebar | **No** |
| Window Tabs | `NSWindow` (`tabbingMode`) | Button to spawn a tabbed child window (`addTabbedWindow`) | Multiple documents in one window | **No** |
| Menu Bar & Context Menu | `NSMenu` / `NSMenuItem` | Submenus, key equivalents, section headers (`NSMenuItem.sectionHeader`), palette selection (`NSMenu.PresentationStyle.palette`), badges (`NSMenuItemBadge`), icons | App commands and right-click context actions | **Yes** (`menu-bar.byn`, `submenu.byn`) |
| Tooltip | `NSView.toolTip` | Native delayed hover tooltip | Brief label for icon-only controls | **Yes** (`tooltip.byn`) |

### Category 8 — Popovers, Sheets, Alerts & Panels (`OverlaysPage.swift`)
Each item renders a launch button + live result readout:
| Control | Class | Variants / Styles Shown | HIG: When to use | Lawh |
|---|---|---|---|---|
| Popover | `NSPopover` | `.transient`, `.semitransient`, `.applicationDefined`; preferred edges | Contextual inspector anchored to a control | **Yes** (`overlay.byn`) |
| Sheet | `NSWindow.beginSheet` | Modal sheet attached to window | Document-modal workflow | **Yes** (`overlay.byn`) |
| Alert | `NSAlert` | `.informational`, `.warning`, `.critical`; suppression checkbox, accessory view, destructive button | Important confirmation or error | **No** |
| Open / Save Panel | `NSOpenPanel` / `NSSavePanel` | File & directory picker, allowed `UTType`s, accessory view | Standard file system open/save | **No** (host-level) |
| Color Panel | `NSColorPanel` | Shared floating color picker | System-wide color selection | **No** |
| Font Panel | `NSFontPanel` | Shared floating font picker | System-wide typography selection | **No** |

### Category 9 — Materials, Vibrancy & Liquid Glass (`MaterialsPage.swift`)
Rendered over a rich colorful backdrop image so translucency and refraction are immediately visible:
| Control | Class | Variants / Styles Shown | HIG: When to use | Lawh |
|---|---|---|---|---|
| Liquid Glass View `[macOS 26]` | `NSGlassEffectView` | `.regular`, `.clear` styles; `tintColor`, `cornerRadius` (guarded with `#available(macOS 26, *)` fallback) | Floating controls, toolbars, and navigation chrome over content | **No** |
| Glass Effect Container `[macOS 26]` | `NSGlassEffectContainerView` | Grouped morphing glass elements with `spacing` | Cluster related glass controls so they blend cleanly | **No** |
| Visual Effect View | `NSVisualEffectView` | `.sidebar`, `.headerView`, `.menu`, `.popover`, `.hudWindow`, `.underWindowBackground`, `.contentBackground`; `.withinWindow` vs `.behindWindow` | Legacy/structural translucent surfaces and vibrancy | **No** |

### Category 10 — SwiftUI-Only Controls (`SwiftUIOnlyPage.swift`)
Hosted inside an `NSHostingView` so the owner can see what exists only in SwiftUI (no direct AppKit equivalent):
- `Gauge` (`.accessoryCircular`, `.accessoryLinear`, `.linearCapacity`)
- `ContentUnavailableView` (empty/search state)
- `ShareLink` (system share sheet)
- `LabeledContent` (form key-value row)
- `MeshGradient` (animated/static mesh background)
- `GlassEffectContainer` / `.glassEffect()` `[macOS 26]` (SwiftUI Liquid Glass modifier)
- Noted as **not hosted** (requires entitlements/frameworks): `PhotosPicker`, `TipView` (TipKit), `Map` (MapKit).

---

## 3. State & Environment Matrix

| Dimension | How the Showcase Shows It | Toggle Location |
|---|---|---|
| **Rest** | Default rendered control | Always visible |
| **Hover** | Move pointer over any live control | Live interaction |
| **Pressed** | Click/hold any live control | Live interaction |
| **Focused** | Tab / click into control (plus a "Focus First" shortcut `⌘⇧F`) | Live interaction |
| **Disabled** | Toolbar `Disabled` toggle sets `isEnabled = false` on all demo controls on the current page | **In-app** |
| **Inactive window** | Toolbar `Simulate Inactive` button opens a small floating `NSPanel` and makes it key, turning the main window inactive so the user sees unfocused chrome/selection colors side-by-side | **In-app** |
| **Light / Dark** | Toolbar `System \| Light \| Dark` sets `window.appearance = nil / .aqua / .darkAqua` | **In-app** |
| **LTR / RTL** | Toolbar `LTR \| RTL` sets `userInterfaceLayoutDirection` recursively on the detail view + flips `NSStackView`s (and `--locale ar` CLI flag sets `NSForceRightToLeftWritingDirection` for full-window RTL including sidebar/titlebar) | **In-app** (content) & **Launch flag** (chrome) |
| **Control Sizes** | Toolbar `Size` pop-up updates `controlSize` on all `NSControl`s on the current page | **In-app** |
| **Increased Contrast** | Cannot be overridden per-window cleanly without private APIs; showcase displays a live badge reading `NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast` with a button to open *System Settings → Accessibility → Display* | **System-only** |
| **Accent Color** | macOS reads accent color from `NSColor.controlAccentColor` (system-wide). Showcase displays a live swatch of the active accent color + button to open *System Settings → Appearance* | **System-only** |

---

## 4. Control Card Layout (What Each Control Tells the Reader)

Every control is rendered inside a uniform `ControlCard` (`NSBox` with `.primary` style, 12 pt padding):

1. **Header row** (horizontal `NSStackView`):
   - **Control Name** (bold 14 pt) + **Class Name** (`NSTextField` monospace pill, e.g. `NSButton`)
   - **`New in 26` badge** (accent pill, shown only when `isNewIn26 == true`)
   - **Right-aligned Lawh badge**: `Lawh: Yes (button.byn)` in green, `Lawh: Partial (...)` in amber, or `Lawh: No` in secondary gray.
2. **HIG one-liner**: 1–2 lines in secondary label color explaining *when to use it* per Apple's macOS HIG.
3. **Live Demo Area**: interactive instances of the control's variants/styles, responding to the toolbar's `Size`, `Disabled`, `Light/Dark`, and `LTR/RTL` toggles, and logging actions to the status bar.

---

## 5. Scope: One Worker Session vs. Leave for Later

**Build in Session 1 (complete, shippable):**
- Full shell (`main.swift`, `ShowcaseState.swift`, `ControlCard.swift`, `Catalog.swift`, `build.sh` target).
- All 10 pages with every control listed in Section 2 wired and interactive.
- All in-app toggles (Light/Dark, LTR/RTL, Size, Disabled, Simulate Inactive, search/filter) and System Settings deep-links for Increased Contrast & Accent Color.
- `#available(macOS 26, *)` guards around macOS 26 APIs (`NSGlassEffectView`, `NSGlassEffectContainerView`, `.extraLarge` control size, `.prominent` toolbar style) so it compiles cleanly on macOS 26 SDK and degrades gracefully if needed.

**Leave for Later (Phase 2):**
- Side-by-side Lawh drawn control embedded next to each AppKit control (requires FFI/bridge from Lawh's renderer).
- Automated `--snapshot` / `--ui-script` headless capture mode (like `shared/twin.swift`) for visual regression diffs across macOS releases.
- Niche/heavy AppKit classes: `NSRuleEditor` / `NSPredicateEditor`, `NSTouchBar`, `PDFView`, `WKWebView`, `AVPlayerView`, `QLPreviewView`.
