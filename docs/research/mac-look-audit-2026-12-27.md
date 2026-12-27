# How our controls differ from AppKit's (2026-12-27)

The owner said of the sample apps that some controls are off and that overall they lack the OS look and feel. This
compares each control's drawing with AppKit's and records what was changed.

**Method.** AppKit's side: real `NSView` controls drawn off-screen at 4x (`cacheDisplay`) on macOS 26 (Darwin 25.6),
light and dark, at rest, pressed, disabled, checked and mixed, and with every accent color; frames in points and colors
read from the pixels and from `NSColor`. Our side: the look goldens before the change (commit `9772d2d9`), zoomed.
Off-screen AppKit draws neither its keyboard focus ring nor pointer hover, so those rows rest on `NSColor`'s focus color
and on how AppKit is known to behave. What was not covered is listed at the end.

## Found and fixed, the most visible first

| # | Control | Was | AppKit | Now |
|---|---|---|---|---|
| 1 | Every control: accent | `#2457D6` light, `#7BA3FF` dark, with dark text on it in dark | `#007AFF`; a control's fill renders as `#0077F9` / `#067DFF`, white text in both | AppKit's, for all 8 accent names |
| 2 | Push button, popup, menu button | white fill, 1 pt gray edge | `#EBEBEB` / `#303030`, no edge | the same |
| 3 | Hover on buttons, boxes, radios, slider thumbs, list rows | the fill or edge changed under the pointer | no change | no change; pressed is `#D4D4D4` / `#444444` |
| 4 | Check box, radio | white, dark `#7C808A` edge; gray when checked and disabled | borderless gray, corner about 5; checked and disabled is a faded accent | the same |
| 5 | Segments | white with a dark edge, the picked one square inside it | borderless gray, the picked one as high as the frame and rounded alone | the same |
| 6 | Pane tabs | underlined, at the leading edge | `NSTabView`: segments, centered | the same |
| 7 | Focus ring | 2 pt, opaque, painted over the control; white over a primary button | accent at half strength, outside the control | 3 pt, `#0067F4` / `#1AA9FF` at half strength, outside the control |
| 8 | Field, focused | 2 pt opaque edge | the same soft ring; the text stays put | 3 pt soft edge growing inward; the text stays put |
| 9 | Field | `#7C808A` edge; gray when disabled | 1 pt `#E8E8E8` / `#272727`; its fill does not change when disabled | 1 pt `#E0E0E0` / `#3A3A3A`; the same fill |
| 10 | Slider | 4 pt track, 16 pt round thumb with a dark edge | about 6 pt track, thumb about 21x16, white / `#DDDDDD` | 6 pt track, 20x16 thumb |
| 11 | Neutrals | bluish: window `#F5F5F7`, text `#1C1D21`; dark `#18191C`, `#ECEDF0` | gray: `#FFFFFF`, `#262626`; dark `#1E1E1E`, `#DDDDDD` | the same |
| 12 | List selection | gray, also in the focused list | `selectedContentBackgroundColor` `#0064E1` / `#0059D1`, white text; gray without focus | the same |
| 12a | Settings' column of groups | the picked group did not show: no rule for a selected quiet button | a sidebar's row is filled | filled gray, on every platform |
| 13 | Menu, a destructive item | red fill when highlighted | the accent, as any item | the same |
| 14 | Combo box | a bare chevron | a small gray button inside the field | the same |
| 15 | Stepper, progress, level | edges; 4 pt progress; accent-colored level, brown when in warning | borderless stepper; thicker bar; level green `#34C759`, yellow `#FFCC00`, red `#FF383D`; dark `#30D158`, `#FFD601`, `#FF4245` | borderless 16x24; 8 pt; the same level colors |
| 16 | Calendar, the arrow to the month before | garbled: its corners were mirrored, its curves' handles were not | a plain chevron | mirrored whole, on every platform |
| 17 | Scroll bar | bluish `#7C808A` | gray (not measured) | `#7F7F7F` / `#868686` |
| 18 | Settings sample | "As macOS does" cut to "As macOS d…"; the column of groups changed width while searching | - | the words beside a control give way; the column keeps 200 pt |
| 19 | Gallery sample, icon grid | names cut to "….pdf" | - | names 80 pt wide |

Under increased contrast the kit keeps its strong colors and edges. With standard contrast it now follows AppKit even
where that is under WCAG AA (white on AppKit's blue is 4.2); `scripts/contrast-check.mjs` counts those pairs apart and
fails when they grow. Apart from 12a and 16 the look of other platforms did not change.

## Left, each needs a decision or more engine

| Control | Difference | Needs |
|---|---|---|
| All | our controls are 28 pt high, AppKit's 24 | spec 024 Q2 |
| Popovers, menus, sheets, knobs | no shadow, no soft edge: the engine draws no shadows or gradients | spec 024 (`ShadowPrim`) |
| Popovers | drawn in the window, so cut at its edge | spec 024 Q3 |
| Toolbar | drawn as plain content | spec 024 Q1 |
| Menus, popovers | opaque; AppKit's are system materials | spec 024 Q4 |
| Field focus | the ring grows inward; AppKit's stands outside | an outside ring for fields |
| Slider, switch | whole-point sizes: AppKit's thumbs are 21 wide and 21x13 | half-point layout |
| Gallery sample, dialog | OK and Cancel are stacked, full width, neither one the default | a choice for the kit's `beginDialog`: `endSheet` already puts them in a row |
| Field and table cell, picked in a grid | a hard dark edge round the picked cell | not compared with `NSTableView` |
| Segments, focus ring | the ring round one segment is partly covered by a picked one after it | the ring painted over its siblings |
| Destructive text | `#C42B2B` / `#FF8A85`; the system's red is `#FF383C` / `#FF4245` | whether to go under WCAG AA for text (3.6) |
| All | states change at once; the switch and scroll bars fade in AppKit | transitions (spec 020 R10 put them off) |

## Not covered

- **The sample apps in dark**: off-screen runs stayed light with `-AppleInterfaceStyle Dark`. Dark was seen in the look
  goldens only.
- **Hover and the focus ring in AppKit**: not measured, see Method. The ring's width of 3 pt is an estimate.
- **Not opened side by side with AppKit**: open menus, popovers, sheets, tooltips and the calendar. Ours were looked at.
- **Accents other than blue, and increased contrast**: colors come from the measurements; only a few of ours were seen.
- **Arabic**: the gallery's first screen and a few goldens.
- **Motion**: nothing was compared while it moved.
