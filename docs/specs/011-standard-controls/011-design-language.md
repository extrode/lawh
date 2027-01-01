# 011 — Default design language
Status: approved by the owner 2026-12-12 as the Lawh theme, after a browser preview of these tokens (spec R14, Q3); per-OS tuning in section 7.2
Created: 2026-12-11

Covers R13 (tokens), R14 (each control's parts and states) and R16 (motion). Inputs: owner, "elegant, beautiful, yet
sleek and fast"; Neon n1 and n2 (`tmp/controls/neon-n1.out`, `neon-n2.out`): one restrained token-driven Lawh look,
OS system font, light/dark, high contrast, no imitation of native widgets, per-OS behaviour kept. Where the inputs
are silent, this document chooses and marks it **Choice**.

Names are CSS custom properties in kebab-case, declared in `:root`. Sizes are CSS px; the style compiler accepts
no other unit (`values.byn:459`). Colours are hex. Contrast ratios are WCAG 2.x relative luminance, computed from the
hex values below.

Decision 022 (2026-12-27) replaces "no shadow, blur or translucency" below for macOS, where floating surfaces have all
three (`look/tokens.css`, `look/macos.css`). It still holds for the look on other systems.

## 1. Principles
1. **Quiet.** Neutral surfaces, one accent colour, hairline borders. Colour carries meaning (selected, checked,
   focused, destructive), never decoration.
2. **Solid.** Every look is a flat fill, a border and text. No shadow, gradient, blur or translucency is needed to
   read correctly. This is what the style system can draw today (section 2) and what is cheapest to paint.
3. **State by fill, not by effect.** Hover, pressed and selected are one-step fill changes with fixed values, so
   contrast is checked once per pair and there is nothing to animate.
4. **Content first.** Controls are small and tight (13 px text, 28 px controls) so a window holds information, as in
   an editor or file browser. Density is a token set, not a second design.
5. **Focus is always visible by keyboard and never by mouse.** Ring on `:focus-visible` only (flag `focusVisible`).
6. **Accessible by construction.** Text 4.5:1, UI boundaries and glyphs 3:1 in light, dark and high contrast. Disabled
   is exempt by WCAG and is the only state allowed below it.

Reference points, not copies: macOS Sonoma (system font, 13 px density, accent-filled menu highlight), Fluent 2
(4 px spacing grid, layered neutral surfaces), Radix/shadcn (token roles, hairline borders, restrained radius),
Linear (one accent, calm secondary text). Corner radii, the inset-row list and the part structure are Lawh's own.

## 2. What the style system can express
Source: `src/kit/css/properties.byn`, `emit.byn`, plan "Parts and state style hooks" and Risks.

| Available | Not available (todo gap) |
|---|---|
| `background-color`, `border-color` (one colour for all sides), per-side `border-*-width`, `border-radius` (one to four values), `opacity`, `overflow` | `box-shadow`, `outline`, `transform`, gradients, `background-image`, `z-index`, `cursor`, `text-decoration`, `text-overflow` |
| `color`, `font-family/size/weight`, `line-height`, `letter-spacing`, `text-align`, `white-space`, `direction` | `transition`, `animation`, `@keyframes` |
| Logical margin, padding, inset, border; `gap`; flex; `position: absolute` | Grid, `position: sticky` |
| `rgba()`/`hsla()` alpha, `transparent`; `var()` per `@media` guard | `color-mix()`, `calc` of colours |
| `@media (prefers-color-scheme)`, `@media (prefers-reduced-motion)`; `:hover :active :focus :focus-visible :disabled :checked` and the other node flags; `::part()` (plan) | `prefers-contrast` guard; a guard that combines dark with high contrast (`emit.byn:332`) |

Consequences, each applied below:
- **Elevation without shadow.** Three levels, shown by surface colour and a border: `window` (level 0), `surface`
  (1: content, fields), `raised` (2: menus, dialogs). In dark mode each level is lighter than the one below. In
  light mode `raised` and `surface` are both white, so a 1px `border-raised` carries the step. A modal adds a scrim,
  one full-window rectangle in `scrim` with alpha.
- **Focus ring without outline.** One `focus-ring` node per layer (the window content, and each overlay), absolute,
  `border-width: 2px`, `display: none` until a control has `:focus-visible`. The kit moves it onto that control's
  focus area (its border box, or the part the control names as `ring-area`), copies the owner's radius, and sets
  its colour. It sits last in its layer, so no scroll view clips it; the kit intersects its rectangle with the
  owner's scroll ancestors so it never shows outside a viewport. Text fields and text areas use the border swap
  instead (section 5.4). **Choice.**
- **No truncation ellipsis.** Labels wrap or clip at the box edge. Controls are laid out so that app text is not
  truncated by default; ellipsis returns with `text-overflow`.
- **No rotation.** An expanded chevron is a second icon (`chevron-down` against `chevron-end`), swapped by the
  `expanded` flag, not a rotated one.
- **No motion.** All state changes are immediate (section 9).

## 3. Tokens

### 3.1 Colour roles
Four sets: `light`, `dark` (`prefers-color-scheme`), `hc-light`, `hc-dark` (increased contrast; the guard does not
exist yet, section 7).

| Token | light | dark | hc-light | hc-dark | Use |
|---|---|---|---|---|---|
| `bg-window` | `#F5F5F7` | `#18191C` | `#FFFFFF` | `#000000` | window background, level 0 |
| `bg-surface` | `#FFFFFF` | `#1F2024` | `#FFFFFF` | `#000000` | content, fields, lists, level 1 |
| `bg-sunken` | `#ECECF0` | `#141518` | `#F0F0F0` | `#0F0F0F` | status bar, disabled fills, wells |
| `bg-raised` | `#FFFFFF` | `#2A2B30` | `#FFFFFF` | `#000000` | menus, dialogs, level 2 |
| `text` | `#1C1D21` | `#ECEDF0` | `#000000` | `#FFFFFF` | primary text, glyphs |
| `text-secondary` | `#565A63` | `#B4B7BF` | `#2B2B2B` | `#E0E0E0` | captions, placeholders, shortcuts |
| `text-disabled` | `#9A9DA5` | `#6B6E77` | `#6E6E6E` | `#9E9E9E` | disabled text and glyphs |
| `border-subtle` | `#D5D7DD` | `#3B3D44` | `#595959` | `#B3B3B3` | dividers, button and card outlines |
| `border-control` | `#7C808A` | `#7E828C` | `#000000` | `#FFFFFF` | field, checkbox and thumb boundaries |
| `border-control-hover` | `#5B5F69` | `#9EA2AC` | `#000000` | `#FFFFFF` | field and checkbox border on hover |
| `border-raised` | `#9EA2AC` | `#4F525A` | `#000000` | `#FFFFFF` | edge of menus and dialogs |
| `fill-neutral` | `#FFFFFF` | `#2E2F35` | `#FFFFFF` | `#000000` | default button and checkbox fill |
| `fill-neutral-hover` | `#F0F0F4` | `#38393F` | `#E6E6E6` | `#2B2B2B` | hover on neutral fills and rows |
| `fill-neutral-pressed` | `#E3E4EA` | `#43454C` | `#CCCCCC` | `#444444` | pressed on neutral fills |
| `accent` | `#2457D6` | `#7BA3FF` | `#0A2FA8` | `#9DBBFF` | primary fill, checked fill, focus ring |
| `accent-hover` | `#1D4BBF` | `#92B3FF` | `#07227F` | `#B6CCFF` | hover on accent fill |
| `accent-pressed` | `#173FA3` | `#6491F2` | `#041760` | `#7FA5FF` | pressed on accent fill |
| `on-accent` | `#FFFFFF` | `#0A1226` | `#FFFFFF` | `#000000` | text and glyphs on accent and danger fills |
| `accent-subtle` | `#E3EBFD` | `#2A3A5E` | `#CFDBFF` | `#1F3A8A` | selected row, text selection |
| `select-inactive` | `#E4E5EA` | `#3A3F4A` | `#D9D9D9` | `#3A3A3A` | selected row when the window or list is not focused |
| `focus` | `#2457D6` | `#8DB0FF` | `#0A2FA8` | `#9DBBFF` | focus ring on neutral surfaces |
| `danger` | `#C42B2B` | `#FF8A85` | `#9A0000` | `#FF9C96` | destructive text and fill, invalid |
| `track` | `#E6E7EC` | `#33353B` | `#D9D9D9` | `#2B2B2B` | progress and scroll bar track |
| `thumb` | `#7C808A` | `#7E828C` | `#000000` | `#FFFFFF` | scroll thumb at rest |
| `thumb-hover` | `#5F636D` | `#A0A4AE` | `#333333` | `#D0D0D0` | scroll thumb hover |
| `thumb-pressed` | `#454851` | `#C0C3CB` | `#555555` | `#A8A8A8` | scroll thumb dragged |
| `danger-hover` | `#A82424` | `#FFA29D` | `#7A0000` | `#FFB3AE` | hover on danger fill (7.14 / 9.67 / 11.49 / 12.31 with `on-accent`) |
| `danger-pressed` | `#8A1C1C` | `#FFB8B4` | `#5A0000` | `#FFC9C5` | pressed on danger fill (9.28 / 11.32 / 14.64 / 14.41) |
| `scrim` | `rgba(0,0,0,.32)` | `rgba(0,0,0,.56)` | `rgba(0,0,0,.60)` | `rgba(0,0,0,.72)` | behind a modal |
| `scrim-sheet` | `rgba(0,0,0,.18)` | `rgba(0,0,0,.38)` | `rgba(0,0,0,.60)` | `rgba(0,0,0,.72)` | behind a sheet or a palette, macOS only |

`accent-subtle` is not the focus colour: a selected row keeps `text` on it and shows focus by ring. The ring on an
accent fill uses `on-accent` (section 4.4).

### 3.2 Contrast, checked pairs
Text pairs need 4.5, UI pairs 3.0. Ratios are for light / dark / hc-light / hc-dark.

| Pair | Needs | Ratio |
|---|---|---|
| `text` on `bg-window` | 4.5 | 15.47 / 15.02 / 21.0 / 21.0 |
| `text` on `bg-sunken` | 4.5 | 14.29 / 15.60 / 18.43 / 19.17 |
| `text` on `bg-surface` and `bg-raised` | 4.5 | 16.84 / 13.90 and 12.07 / 21.0 / 21.0 |
| `text-secondary` on `bg-window` | 4.5 | 6.35 / 8.76 / 14.16 / 15.91 |
| `text-secondary` on `bg-surface` | 4.5 | 6.91 / 8.11 / 14.16 / 15.91 |
| `text-secondary` on `bg-raised` | 4.5 | 6.91 / 7.04 / 14.16 / 15.91 |
| `text-secondary` on `bg-sunken` | 4.5 | 5.87 / 9.10 / 12.42 / 14.52 |
| `text-secondary` on `fill-neutral-hover` | 4.5 | 6.08 / 5.73 / 11.34 / 10.73 |
| `text-secondary` on `fill-neutral-pressed` | 4.5 | 5.45 / 4.77 / 8.82 / 7.38 |
| `text` on `fill-neutral-pressed` | 4.5 | 13.27 / 8.18 / 13.08 / 9.74 |
| `text` on `accent-subtle` | 4.5 | 14.09 / 9.62 / 15.23 / 10.34 |
| `text-secondary` on `accent-subtle` | 4.5 | 5.78 / 5.61 / 10.27 / 7.83 |
| `text` on `select-inactive` | 4.5 | 13.39 / 9.02 / 14.88 / 11.37 |
| `on-accent` on `accent` | 4.5 | 6.16 / 7.56 / 10.58 / 10.99 |
| `on-accent` on `accent-hover` | 4.5 | 7.47 / 8.97 / 13.60 / 13.07 |
| `on-accent` on `accent-pressed` | 4.5 | 9.23 / 6.10 / 16.20 / 8.73 |
| `on-accent` on `danger` | 4.5 | 5.63 / 8.18 / 8.85 / 10.45 |
| `accent` as text on `bg-surface` | 4.5 | 6.16 / 6.61 / 10.58 / 10.99 |
| `danger` as text on `bg-surface` | 4.5 | 5.63 / 7.15 / 8.85 / 10.45 |
| `border-control` on `bg-surface` | 3.0 | 3.95 / 4.23 / 21.0 / 21.0 |
| `border-control` on `bg-window` | 3.0 | 3.63 / 4.57 / 21.0 / 21.0 |
| `border-control` on `bg-sunken` | 3.0 | 3.36 / 4.75 / 18.43 / 19.17 |
| `border-control` on `bg-raised` | 3.0 | 3.95 / 3.67 / 21.0 / 21.0 |
| `border-control` on `fill-neutral` | 3.0 | 3.95 / 3.47 / 21.0 / 21.0 |
| `border-control-hover` on `bg-surface` | 3.0 | 6.39 / 6.37 / 21.0 / 21.0 |
| `border-control-hover` on `fill-neutral` | 3.0 | 6.39 / 5.22 / 21.0 / 21.0 |
| `border-control-hover` on `fill-neutral-pressed` | 3.0 | 5.04 / 3.75 / 13.08 / 9.74 |
| `focus` on `bg-surface` | 3.0 | 6.16 / 7.58 / 10.58 / 10.99 |
| `focus` on `bg-window` | 3.0 | 5.66 / 8.19 / 10.58 / 10.99 |
| `focus` on `bg-raised` | 3.0 | 6.16 / 6.58 / 10.58 / 10.99 |
| `focus` on `accent-subtle` | 3.0 | 5.15 / 5.25 / 7.67 / 5.41 |
| `on-accent` ring on `accent` | 3.0 | 6.16 / 7.56 / 10.58 / 10.99 |
| `accent` on `accent-subtle` (checked glyph, selected icon) | 3.0 | 5.15 / 4.57 / 7.67 / 5.41 |
| `accent` on `track` (progress fill) | 3.0 | 4.99 / 4.98 / 7.50 / 7.41 |
| `thumb` on `track` | 3.0 | 3.20 / 3.19 / 14.88 / 14.16 |
| `thumb-hover` on `track` | 3.0 | 4.87 / 4.91 / 8.95 / 9.18 |
| `thumb-pressed` on `track` | 3.0 | 7.40 / 6.95 / 5.28 / 5.95 |

Exempt, by design:
- `text-disabled` (2.71 / 3.19 / 5.10 / 7.84 on `bg-surface`) is disabled text, exempt under WCAG 1.4.3.
- `border-subtle` (1.32 / 1.62 / 7.0 / 10.02 on `bg-window`) and `border-raised` in light and dark (2.35 / 2.25 on
  `bg-window`, 2.56 / 1.81 on `bg-raised`) are separators and elevation edges. Every control they enclose is identified by its text or glyph,
  and the control boundary tokens (`border-control`) pass 3:1. They reach 3:1 or better in both high-contrast sets.
- The overlay-style scroll thumb is never the only cue to scrolling (section 5.6).

### 3.3 Type scale
Font: the OS system font (`font-family: system-ui`, resolved by the platform: SF Pro on macOS), monospace
`ui-monospace` for code. Line heights are unitless. Weights 400, 500, 600 only.

| Token | Size | Weight | Line height | Use |
|---|---|---|---|---|
| `type-caption` | 11 | 400 | 1.27 (14) | status bar secondary, shortcut hints |
| `type-small` | 12 | 400 | 1.33 (16) | status bar, secondary labels |
| `type-body` | 13 | 400 | 1.38 (18) | default text, fields, list rows, menu items |
| `type-body-strong` | 13 | 600 | 1.38 (18) | row titles, emphasis |
| `type-control` | 13 | 500 (macOS 400) | 1.38 (18) | button labels |
| `type-title` | 15 | 600 | 1.33 (20) | dialog title, section heading |
| `type-heading` | 20 | 600 | 1.30 (26) | window or page heading |
| `type-mono` | 12 | 400 | 1.50 (18) | code, paths, numbers in columns |

**Choice:** 13 px is the base because the audience is editor and file browser apps; macOS system text is also 13.
Letter-spacing is 0 everywhere. Text size scaling (section 7.1) multiplies sizes and line heights; the scale ratio stays.

### 3.4 Spacing
4 px grid with 2 and 6 as half steps.

| Token | px | Typical use |
|---|---|---|
| `space-0` | 0 | |
| `space-1` | 2 | ring gap, icon nudge |
| `space-2` | 4 | list inset, menu padding, icon-to-text in dense rows |
| `space-3` | 6 | |
| `space-4` | 8 | field padding, gap between controls in a row, label to box |
| `space-5` | 12 | button padding, status bar item gap |
| `space-6` | 16 | form group gap, dialog button row gap above |
| `space-7` | 20 | dialog padding |
| `space-8` | 24 | section gap |
| `space-9` | 32 | window padding on large layouts |

All padding, margin and inset in the default sheet use the logical properties (`padding-inline-start` and so on);
the compiler rejects the physical ones (`properties.byn:122`).

### 3.5 Radii and borders
| Token | Value | Use |
|---|---|---|
| `radius-sm` | 4 | checkbox box, small thumb ends, tags |
| `radius-md` | 6 | buttons, fields, list rows, menu items |
| `radius-lg` | 10 | menus, dialogs, popovers |
| `radius-full` | 999 | scroll thumb, progress track, pills |
| `border-width` | 1 | every outline |
| `border-width-focus` | 2 | focus ring and focused field |

Nested radii: a row at `radius-md` inside a list inset by `space-2` sits in a container of `radius-lg`.

### 3.6 Sizes and density
`density` is two sets of heights. Regular is the default; compact is for dense tools. **Choice:** the density is
chosen by the app (root class `density-compact`), not by the OS.

| Token | Regular | Compact |
|---|---|---|
| `size-control` (button, field, dropdown) | 28 | 24 |
| `size-control-large` (large button) | 36 | 32 |
| `size-row` (list row) | 28 | 22 |
| `size-menu-item` | 26 | 22 |
| `size-status-bar` | 24 | 20 |
| `size-checkbox` (box) | 16 | 14 |
| `size-icon` | 16 | 14 |
| `size-bar` (progress thickness) | 4 | 3 |
| `size-scrollbar` (legacy track) | 12 | 10 |

Icon sizes are 12, 14, 16, 20 and 32 (alert). Targets: a pointer target is at least 24 px in its smaller side,
including the 24 px compact controls; the 9 px split divider and 6 px overlay thumb are widened by a transparent
hit area (5.6, 5.7).

### 3.7 State layers
One rule for all controls. Values come from the colour table; a state replaces fill, border or text, never stacks.

| State | Rule |
|---|---|
| rest | role fill, role border, `text` |
| hover | fill `fill-neutral-hover` (accent fills: `accent-hover`); border unchanged |
| pressed (`:active`) | fill `fill-neutral-pressed` (accent: `accent-pressed`) |
| focused (`:focus-visible`) | focus ring shown in `focus` (`on-accent` on an accent fill); fields: border becomes `focus`, 2 px |
| disabled | text and glyphs `text-disabled`; fill `bg-sunken`; border `border-subtle`; no hover or pressed |
| selected | fill `accent-subtle`, text unchanged; when not focused, `select-inactive` |
| checked (`:checked`) | fill and border `accent`, glyph `on-accent` |
| expanded | disclosure glyph swaps to its expanded icon; no fill change |
| loading | content `text-secondary`; an indeterminate progress part replaces the glyph; input ignored |

Precedence when states combine: disabled over everything; pressed over hover; checked and selected combine with
hover and pressed by taking the hover or pressed value of their own fill; focus ring is independent of all of them.
Alpha overlays (`rgba`) would compile, and are not used: a state layer needs a stacked fill value per pair, and
fixed solid fills make every pair checkable in section 3.2.

### 3.8 Focus ring
- 2 px, `focus`, radius equal to the owner's radius, drawn inside the owner's focus area so it never changes layout.
  It is the one `focus-ring` node of section 2, not a node per control; it is hidden at rest and costs nothing.
- Shown on `:focus-visible` (keyboard, or the canvas or text field being focused by keyboard). A pointer press on a
  button does not show it. Text fields and text areas always show their focus border, as every OS does.
- Over an accent fill the ring is `on-accent`, 2 px inside the fill. Over `accent-subtle` it is `focus` (5.15 or
  better in all four sets).
- High contrast: the same ring with the high-contrast `focus` colour; the field border is already `border-control`
  at full contrast, so the focus change is width (1 to 2) plus colour.

## 4. Shared structure
### 4.1 Parts
Names are the plan's part names, used as `control::part(name)`. A control lists only the parts it has. There is no
`ring` part: focus is shown by the window's `focus-ring` node (section 2), and a control that wants the ring around
less than its whole box names that part `ring-area`. Text fields and text areas show focus by border (5.4).

### 4.2 Layer order at rest
Window `bg-window`, then content surfaces `bg-surface`, then overlays (`bg-raised`) in the overlay layer
(plan, Overlay facility), then a modal's `scrim` under its dialog. Paint order is child order; there is no z-index.

### 4.3 Disabled and loading
The kit sets the `disabled` flag; the sheet does the rest. A disabled control is not focusable and is not hovered.

### 4.4 Ring on accent
Primary buttons keep the ring inside the fill: the kit sets the ring's class to `on-accent` when the owner has an
accent or danger fill, 2 px. Their 1 px border is the fill colour, so the ring is the only edge. A checkbox's ring
sits in its margin outside the fill and stays `focus`.

## 5. Controls (M2)
Sizes are regular density; compact is in section 3.6. "Parts" are named per the plan. Each table row is a state;
a cell that says "as rest" means unchanged.

### 5.1 Label
Parts: the text. Role: text, no state of its own.

| Variant | Text | Notes |
|---|---|---|
| default | `type-body`, `text` | |
| secondary | `type-body`, `text-secondary` | |
| strong | `type-body-strong`, `text` | |
| caption | `type-caption`, `text-secondary` | |
| title / heading | `type-title`, `type-heading`, `text` | |
| disabled | `text-disabled` | when its control is disabled, or by the flag |

A label tied to a control (`labelled-by`) is not focusable. Selectable label text uses the text selection colours
(`accent-subtle`, `text`). No truncation (section 2); `white-space: normal` is the default, `nowrap` clips.

### 5.2 Button and variants
Parts: `button` (box), `icon` (optional), `label`, `spinner` (when loading). Height `size-control`,
padding-inline `space-5` (`space-4` when icon-only: square, width = height), gap `space-4`, `radius-md`,
`type-control`, `align-items: center`, `justify-content: center`, min inline size 64 for text buttons.

| Variant | Fill | Border | Text | Use |
|---|---|---|---|---|
| default | `fill-neutral` | `border-subtle` | `text` | most buttons |
| primary | `accent` | `accent` | `on-accent` | one per window or dialog |
| quiet | transparent | transparent | `text` | toolbars, icon buttons, inline |
| destructive | `fill-neutral` | `danger` | `danger` | delete, discard |
| destructive primary | `bg-surface` | `danger`, 2 px (`border-width-focus`) | `danger` | confirm delete in an alert |

| State | default / destructive | primary / destructive primary | quiet |
|---|---|---|---|
| hover | `fill-neutral-hover` | `accent-hover` (danger: `danger-hover`) | `fill-neutral-hover` |
| pressed | `fill-neutral-pressed`; destructive label `text` (`danger` on it is under 4.5) | `accent-pressed` | `fill-neutral-pressed` |
| focused | ring in `focus` | ring in `on-accent` | ring in `focus` |
| disabled | `bg-sunken`, `text-disabled`, `border-subtle` | same as default disabled | transparent, `text-disabled` |
| loading | as rest, label `text-secondary`, `spinner` in place of the icon (or before the label) | `spinner` in `on-accent` | as rest |

Destructive buttons are outlined, never filled with `danger` (owner decision 2026-12-12): with the red accent a
filled primary and a filled destructive primary differed by 1.10:1 (light) and 1.09:1 (dark), so the shape, not the
hue, tells them apart. Destructive primary hover and pressed follow the default column (`fill-neutral-hover`,
`fill-neutral-pressed`, label `text` when pressed); its focus ring is `focus`. `danger-hover` and `danger-pressed`
stay in the colour table for alert icons and any app use.

Disabled primary is neutral, not a faded accent, so it does not read as a colour the app chose.

Keyboard: Space and Enter activate; pressed shows while Space is held. A default button in a dialog is the primary
variant and answers Enter.

### 5.3 Checkbox
Parts: `box` (16 px, `radius-sm`, 1 px `border-control`, fill `fill-neutral`), `mark` (check or dash icon, 12 px,
vector), `label`, and `ring-area`, a 20 px square holding the box (a 2 px margin), so the ring never touches the
label. Gap box to label `space-4`. Target is the whole row, box plus label.

| State | Box |
|---|---|
| unchecked rest | fill `fill-neutral`, border `border-control` |
| unchecked hover | fill `fill-neutral-hover`, border `border-control-hover` |
| unchecked pressed | fill `fill-neutral-pressed`, border `border-control-hover` |
| checked | fill `accent`, border `accent`, `mark` check in `on-accent` |
| checked hover / pressed | `accent-hover` / `accent-pressed` |
| mixed (partly checked) | as checked, `mark` is a dash |
| focused | ring in `focus` around the box, in the margin outside the fill, so also `focus` when checked |
| disabled | fill `bg-sunken`, border `border-subtle`, label `text-disabled`; checked: fill `bg-sunken`, border `text-disabled`, mark `text-disabled` (recessive, never heavier than an enabled unchecked box) |

RTL: the box moves to the inline-end of the row, which is the visual right; the mark is not mirrored (a check has no
direction).

### 5.4 Text field
Parts: `field` (box), `text`, `placeholder`, `selection`, optional `leading` and `trailing` icon slots. Height
`size-control`, padding-inline `space-4` (`space-3` on the side of a slot), `radius-md`, fill `bg-surface`,
border 1 px `border-control`, `type-body`. `placeholder` uses `text-secondary` (the kit's `::placeholder`).
`selection` uses `accent-subtle` as background and `text`; unfocused: `select-inactive`.

| State | Look |
|---|---|
| rest | as above |
| hover | border `border-control-hover` |
| focused | border `focus`, 2 px; padding reduced by 1 px on each side so the box does not move |
| disabled | fill `bg-sunken`, border `border-subtle`, text `text-disabled` |
| read-only | as rest with border `border-subtle`; text selectable |

The caret is `text`, 1 px wide (2 px in high contrast), blinking per the OS blink value (plan Risks).

Invalid is not one of the R2 states and no node flag exists for it, so M2 does not ship it. Its look is fixed now so
adding the flag later changes no structure: border 2 px `danger` with the same 1 px padding compensation as focus;
invalid and focused: border 2 px `danger` plus the focus ring node not shown (the border already carries both), and
a message under the field in `danger` at `type-small`.

Typed text direction follows the content (RTL text right-aligns with `text-align: start`); the caret and placeholder
sit on the inline-start side.

### 5.5 Text area
A text field with these differences: `size-control` becomes `min-block-size` of three lines (3 x 18 + 2 x `space-4`
= 70), padding-block `space-3`, vertical scrolling through its own scroll view (5.6), `white-space: pre-wrap`.
States are the text field's. The scroll bar is laid out in the padding box, inset 2 px from its inline-end edge, so the 1 px or 2 px focus border
never overlaps it. **Choice:** no
resize handle.

### 5.6 Scroll view and scroll bars
Parts: `viewport` (clips, `overflow: hidden`), `content`, `bar-block`, `bar-inline` (each with `track`, `thumb`).
The scroll view has no fill or border of its own; it takes its parent's.

Two bar styles, chosen by the OS setting "show scroll bars" (automatic and when scrolling means overlay; always
means legacy), and settable by the app:

| | Overlay (default on macOS) | Legacy (always visible) |
|---|---|---|
| Layout | absolute over the content, no space reserved | reserved: `size-scrollbar` 12 px wide strip |
| Track | none | `track` fill |
| Thumb at rest | 6 px thick, `thumb`, `radius-full`, inset 2 px from the edge | 8 px thick, `thumb`, `radius-full`, inset 2 px |
| Thumb hover | thickness 10 px, `thumb-hover`; the track area behind it appears in `track` at 10 px | `thumb-hover` |
| Thumb pressed | `thumb-pressed` | `thumb-pressed` |
| Visibility | shown while scrolling and while the pointer is over the edge zone; hidden 800 ms after the last movement, immediately (no fade) | always |
| Disabled (content fits) | not shown | track only, no thumb |

A thickness change of an absolute-positioned bar causes no content relayout. The hit area of the overlay thumb is
the 12 px edge strip, wider than the 6 px drawn thumb (target rule, section 3.6). Minimum thumb length 24.
Clicking the track pages; dragging the thumb scrolls and reports the offset the user asked for (R6). The bar is
usable alone, against an app scroll model, in either style.

Focus: the scroll view takes focus when it has no focusable child; the ring is shown inset 2 px. Bars are not
focus stops.

RTL: the block (vertical) bar sits at the inline-end edge, which is the left in an RTL window; the inline
(horizontal) bar's thumb starts at the right and offset 0 is the right. Positions use `inset-inline-end`; no
physical `left` or `right` appears.

### 5.7 Split view
Parts: `pane` (two or more), `divider` (between panes), `line` (inside the divider), `grip`. The divider is 9 px of
hit area, transparent, holding a 1 px `line` centred in `border-subtle`.

| State | Look |
|---|---|
| rest | `line` 1 px `border-subtle` |
| hover | `line` 1 px `border-control-hover`; resize cursor is a platform matter (`cursor` is not supported) |
| pressed (dragging) | `line` 3 px `accent` |
| focused (keyboard, arrows resize by 8 px) | `line` 3 px `focus`, and `grip` shown: 5 px by 24 px, `radius-full`, `focus`, centred on the line, so focus is a shape as well as a colour; no ring node |
| disabled | `line` as rest, no hover |

Minimum pane size 120 px (**Choice**). Double-click resets the pane to its initial size. RTL: the first pane is at
the inline-start side, so panes mirror; arrow-key directions follow the visual direction (Left arrow grows the left
pane in either direction).

### 5.8 Separator
A 1 px line in `border-subtle` (high contrast: the same token, 7:1 or better), horizontal by default
(`block-size: 1px`, `align-self: stretch`) or vertical. A vertical separator in a toolbar or status bar is 14 px
long, centred. Role separator, not focusable, no states. An inset separator has `margin-inline` `space-4`.

### 5.9 Icon
Vector glyphs on a 16 px grid, 1.5 px strokes, drawn in a single colour (the control's `color`), round caps and
joins. Sizes 12, 14, 16, 20, 32. Colour follows the owner: `text` in a button, `text-secondary` in a row,
`text-disabled` when disabled, `on-accent` on an accent fill, `accent` when a row is selected and the icon is
the leading one. An icon has no hover, pressed or focus of its own.

Directional icons (chevrons, back and forward arrows, list indents, "send") carry a `mirror` flag and are drawn
reversed when `direction: rtl`. Non-directional icons (check, plus, close, search magnifier, file, folder) never
mirror. **Choice:** the glyph set is one family (24 base glyphs at M2: check, dash, plus, close, chevron-end,
chevron-down, chevron-up, arrow-start, arrow-end, search, file, folder, folder-open, warning, info, error, more,
sort-asc, sort-desc, sidebar, refresh, copy, trash, settings). The list is a proposal for the golden review.

### 5.10 Image
Raster, drawn at its pixel size scaled by display scale; no chrome, no border, no states. Optional `radius-md` or
`radius-lg` clip (`overflow: hidden`). Not focusable. When a selected row contains an image, the image is
unchanged. No alpha dimming when the owner is disabled; **Choice**, since a disabled image can be handled by the
app (a dimmed asset) and group opacity is a per-frame cost.

### 5.11 List rows
Parts: `list` (container, `bg-surface`, padding `space-2`), `row`, `leading` (icon or image), `title`,
`detail` (secondary text), `trailing` (shortcut, count, disclosure), The row is `size-row` high,
padding-inline `space-4`, gap `space-4`, `radius-md`, `type-body`, no border, no separators between rows (rows
are inset by `space-2` so selection reads as a rounded chip).

| State | Row |
|---|---|
| rest | transparent, `text`; `detail` and `trailing` `text-secondary` |
| hover | `fill-neutral-hover` |
| pressed | `fill-neutral-pressed` |
| selected, list focused | `accent-subtle`; leading icon `accent` |
| selected, list not focused or window inactive | `select-inactive` |
| selected + hover | `accent-subtle` unchanged (**Choice**: selected fill does not step on hover) |
| focused row (`:focus-visible`) | ring 2 px `focus` over any fill |
| expanded (tree rows, M3) | disclosure icon `chevron-down`; collapsed `chevron-end` |
| disabled | text, glyphs `text-disabled`; no hover, not selectable |
| loading | `trailing` shows a spinner |

A list row is a virtual item (R8): one pooled row node carries these states and is restyled in place, so a state
change is a flag set and a repaint of that row. Multiple selection extends over adjacent rows; adjacent selected
rows are not merged into one fill (each keeps its radius and the 2 px list inset shows through). Disclosure
chevrons for a nested row are indented `space-6` per level on the inline-start side.

RTL: the row's `leading` is at the visual right, `trailing` at the left, indentation grows from the right, the
disclosure chevron is `chevron-end` mirrored (pointing left), and `detail` aligns to inline-end. Numbers keep
their own order.

### 5.12 Status bar
Composite: a container with labels and controls. Height `size-status-bar`, fill `bg-sunken`, 1 px
`border-block-start-width` in `border-subtle` (the only border), padding-inline `space-5`, gap `space-5`,
`type-small` in `text-secondary`; vertical separators 14 px between groups. Controls inside it (a quiet button, a
zoom dropdown) take the compact density regardless of the root density. Items are start-aligned; a `spacer` pushes
status items such as line and column to the inline-end. Not focusable itself. A button state inside it follows 5.2.
RTL: the order mirrors; no reordering by the app is needed.

### 5.13 Progress
Parts: `track`, `fill` (determinate), `segment` (indeterminate), optional `label`.

| | Determinate | Indeterminate |
|---|---|---|
| Track | `size-bar` high, full inline size, `radius-full`, `track` | same |
| Fill | `accent`, width = value; fills from the inline-start edge, so RTL fills from the right | `segment`, 40% of the track, `accent` |
| Motion | none; value changes are immediate | the segment travels along the track in 1.2 s per loop, driven by `tick` events |
| Reduced motion | as rest | static segment at the inline-start, 40%, no ticks |
| Disabled | fill `text-disabled` | segment `text-disabled`, no motion |

Not focusable. The label (a `type-small` percentage) sits at the inline-end of a bar, or is omitted; the
accessibility value carries the number regardless. Spinner (a small indeterminate): 16 px, a 270 degree arc
cannot be drawn with the current primitives (no rotation), so the **Choice** is a three-dot pulse for `loading`
inside buttons and rows (three 4 px `radius-full` dots in the owner's text colour, one raised to full colour at a
time, stepping every 250 ms); reduced motion: three dots static at `text-secondary`. The pulse repaints only on a
step, 4 times a second, and the kit requests one wake-up per step rather than a tick per frame. The indeterminate
bar above is continuous motion and does tick per frame, only while visible.

### 5.14 Canvas focus ring
A canvas has no look; the app paints inside it. It takes part in tab order. On `:focus-visible` the kit shows a
focus ring above the app's paint: 2 px `focus`, over the canvas border box, `radius-sm`. Pointer focus does not show it. An app
may turn the ring off (`ring: none` on its sheet) if it draws its own focus. The ring is `focus` on whatever the
app paints, so the app should keep its edge area clear (a 2 px margin) to hold 3:1.

### 5.15 Context menu
Overlay root `.menu` (plan). Parts: `menu` (box), `item`, `check`, `label`, `shortcut`, `submenu-glyph`
(class `chevron`), `separator`. No ring: the highlighted item is the focus.

Box: fill `bg-raised`, 1 px `border-raised`, `radius-lg`, padding `space-2`, min inline size 180, `type-body`.
Elevation is the border and surface step (section 2), no shadow.
Item: `size-menu-item` high, padding-inline `space-4`, `radius-md`, label at the inline-start, shortcut at the
inline-end in `text-secondary`, a 16 px leading slot for a check.

| State | Item |
|---|---|
| rest | transparent, `text` |
| highlighted (hover or keyboard) | fill `accent`, text, check and shortcut `on-accent` |
| pressed | `accent-pressed` |
| disabled | `text-disabled`, not highlighted |
| checked (`ticked`) | `check` icon visible in the leading slot (`text`; highlighted: `on-accent`) |
| destructive | label `danger`; highlighted: `danger` fill, `on-accent` text |

Separator: 1 px `border-subtle`, margin-block `space-2`. Opens at the pointer (`overlayAt`), or under a row from
the keyboard (`rowRect`), flipped and shifted to stay in the window. A menu is dismissed by Escape or an outside
press, with no animation; focus goes back where it was. Keys as NSMenu: ↑/↓ move the highlight over enabled items,
skipping separators, without wrapping; Return and Space activate; typing selects by title prefix (1 s reset). A
`menuItem` shortcut (`Chord.display`) is `space-6` past the label, at the inline end. RTL: slots mirror: check slot and
label at the visual right, shortcut at the left, a submenu glyph is `chevron-end` mirrored. A submenu opens toward
inline-end (visual right in LTR, left in RTL) and flips to inline-start when it would leave the window.

One item of a menu is lit: the highlight is the focus, and the pointer moving over an enabled item takes it. Submenus
(`submenuItem`, `openSubmenu`): a rest of 200 ms on the item, a press, or the key toward the inline end, Return or Space
posts `submenu`, and the app opens and fills it. Its first item is level with its parent item, which keeps a `bg-sunken`
fill (class `open`) while the highlight is in the submenu. The key toward the inline start goes back. Another item of the
parent menu closes it, but not while the pointer heads for the submenu (300 ms after its last step that way). Escape or an
outside press closes the whole cascade with one `dismiss`, from the root menu.

### 5.16 Dialog and alert
Overlay root `.modal`. Parts: `scrim`, `dialog` (box), `icon` (alert), `title`, `message`, `content`, `actions`.

Scrim: full window, `scrim` colour. Box: fill `bg-raised`, 1 px `border-raised`, `radius-lg`, padding `space-7`,
inline size 320 to 480 (alert 320, centred in the window at a third of its height). `title` is `type-title`;
`message` `type-body` in `text-secondary`, with `space-4` above. `actions` sit `space-6` below, in a row of
`space-4` gaps, aligned to inline-end, ordered per OS convention (macOS: cancel left of default, default last; the
kit orders them, the app only names them). One primary action (default), a destructive action is the
destructive primary. A dialog's `icon` (32 px) sits at the inline-start with the text beside it.

States: the buttons carry their own (5.2). The dialog itself has none; focus is trapped in it (R10) and the ring
shows on the focused control, in the dialog's layer. A window with a dialog open is not dimmed by opacity; the scrim is the one fill.
RTL: icon at the right, actions aligned to the left (inline-end), button order mirrored.

### 5.17 Menu bar (note)
Native on macOS (non-goals, R6): the system draws it, so the Lawh look does not apply and the OS settings apply
by themselves. Lawh supplies items, key equivalents and enabled and checked state from the command registry (R9).
Open or save panels are native. A non-native menu bar (Windows, Linux) is M3 and uses the menu look of 5.15, a
`size-control` bar in `bg-window` with items at `radius-md`. Not designed here.

## 6. Right-to-left
Layout is logical throughout (section 3.4): `direction: rtl` on a window or subtree mirrors row order, padding,
borders and inset without per-control rules. The per-control rules that need more are in each control's
section. Together:

| Control | RTL behaviour |
|---|---|
| Checkbox | box on the visual right, label to its left; mark not mirrored |
| Button | icon and label order reversed with the row; icon-only unchanged; directional icons mirror |
| Text field | text and caret start at the right; leading slot at the right |
| Scroll bars | block bar at the left edge; inline bar offset 0 at the right |
| Split view | first pane at the right; arrow keys follow visual direction |
| Disclosure and submenu chevrons | `chevron-end`, mirrored to point left; `chevron-down` never mirrors |
| List rows | leading at right, trailing at left, indentation from the right |
| Progress | fills from the right |
| Status bar | order mirrors; the spacer pushes to the left edge |
| Menu | check slot right, shortcut left, submenus open toward inline-end (left), flipping at the window edge |
| Dialog | icon right, actions left, order mirrored |
| Numbers, code, Latin runs | keep left-to-right order inside an RTL line (bidi, text layer) |

### 6.1 Arabic label typography
- **Font:** the OS system font, which falls back for Arabic script to the platform Arabic face (SF Arabic on
  macOS); no Latin-only font is named alone in a `font-family` list. Monospace code stays Latin.
- **Size:** the same sizes as Latin. Arabic glyphs are visually smaller at the same size; at `type-caption` and
  `type-small` (11 and 12) Arabic text is raised by one point (12 and 13) in text that is wholly Arabic.
  **Choice**, for golden review.
- **Line height:** taller than Latin to hold the vowel marks and tall letters: 1.6 at `type-body` (21), 1.5 at
  `type-title` (23), 1.45 at `type-heading` (29), 1.6 at small and caption. A control's height does not change:
  the extra leading is absorbed by the control's fixed `size-control`, so text in controls uses `line-height`
  equal to the control's inner height, and only multi-line text (messages, text area, list detail) takes the
  taller leading.
- **Letter-spacing: always 0** for Arabic text. Letter-spacing breaks the connection between letters. The type
  scale has none anywhere (3.3); the Arabic rule sets `letter-spacing: 0` anyway so an app override cannot reach it.
- **Weight:** 400, 500 or 600 only; heavier weights thicken the joins too far. Button labels (500) use 600 where the
  face has no 500.
- **Selector:** the kit sets the class `script-arabic` on a text node (label, row title, field, menu item) whose
  dominant script is Arabic, never on a window or a container, so a bilingual window keeps Latin file names and code
  at Latin metrics. A text node of mixed script takes its dominant script; glyph shaping per run stays in the text
  layer. **Choice;** attribute selectors are cut (`properties.byn:165`) and the compiler has no `:lang()`, so a class
  is the only hook. The kit must set it (section 10).

## 7. Following the OS
| Setting | Mechanism today | Behaviour |
|---|---|---|
| Dark mode | `@media (prefers-color-scheme: dark)` guard around the colour tokens; the plan notes `Pipeline.dark` is never set by the platform yet | all colour tokens switch together; no layout change |
| Increased contrast | no guard exists (plan, contradiction 2); needs a `prefers-contrast` guard and a way to combine with dark (`emit.byn:332` rejects combined guards) | the hc sets of 3.1; the field and checkbox borders become `border-control` at full contrast; borders in `border-subtle` become 7:1 or better; no other layout change |
| Reduced motion | `@media (prefers-reduced-motion: reduce)` exists | all state changes are already immediate; indeterminate progress and the pulse become static (5.13); overlay scroll bars appear and hide without fade (also the default) |
| Accent colour | open (section 7.1) | |
| Text size | open (section 7.1) | |
| System font | `system-ui` resolved by the platform | |
| Scroll bar style | OS setting | picks overlay or legacy bars (5.6) |
| Caret blink | existing platform blink value | zero stops the blink; no tick is requested |

### 7.1 Open owner choice: accent colour and text size
The plan (Risks) gives two ways to carry an OS accent colour into build-time styles, and a way for text size.
This document uses the compile-time default accent in section 3.1 until the owner chooses.

| Option | What it does | For | Against |
|---|---|---|---|
| (a) Runtime colour slots | the compiler emits a small table of named colour slots (`accent`, `accent-hover`, `accent-pressed`, `accent-subtle`, `on-accent`, `focus`) the styler overwrites at run time | any OS accent colour, including a custom one; one stylesheet | the kit must derive hover, pressed, subtle and `on-accent` from the chosen hue at run time, and nothing guarantees the derived pairs reach 4.5:1 or 3:1, so the derivation must clamp lightness and the goldens cannot cover every hue; a new compiler feature |
| (b) Compiled accent guards | a fixed set of accents (macOS offers about nine, plus graphite) is compiled in as guards | every pair is a fixed hex and is in the contrast table above, goldens cover each | stylesheet size grows by accents x modes (nine x four), no custom colour; the guard combination limit (`emit.byn:332`) must be lifted for accent with dark |

**Owner decision 2026-12-12: (b).** Recommendation (Neon, agreed): **(b)**, capped to the macOS system accents (blue, purple, pink,
red, orange, yellow, green, graphite; multicolor shows as blue), with a custom OS colour mapped to the nearest compiled accent. Run-time derivation of `on-accent` and the
hover steps flips awkwardly on mid-luminance hues (yellow, orange) and cannot be checked by goldens; (b) keeps every
pair in 3.2 a fixed, tested hex and a switch O(1). Lifting the guard combination limit is already needed for `hc-dark`.

Text size: the root font size scales through one styler input. Sizes in this document are px and the compiler takes
no `rem`, so scaling means multiplying every `type-*` size, line height and `size-*` height by the scale. It is
unconfirmed that one styler input can do that for sizes written as px; if not, the tokens would need to be
declared as values the styler can scale. Open with the owner's accent choice.

### 7.2 Per-OS tuning (owner decision 2026-12-12)
**Superseded 2026-12-19 by decision 011** (`docs/decisions/2026-12-19-011-native-look-by-default.md`): native
theme and controls by default on each OS; this Lawh theme becomes an option.

The default on every OS is this Lawh theme, tuned per OS (option A). It does not imitate native widgets.
- **Varies per OS, as one token override set per OS:** system font resolution, the OS accent mapped to the
  compiled accents (7.1 (b)), scroll bar style (5.6), `size-*` heights, `radius-*`, and focus ring colour.
  Behaviour (keys, chords, menus, panels) already follows each OS.
- **macOS values** are sections 3.1–3.6 as written, since macOS is the first milestone. Windows and Linux override
  sets are written when each backend lands, and they get their own goldens.
- **Native-looking themes** (option B: Aqua-like, Fluent-like, Adwaita-like stylesheets) are optional M3 themes
  (tasks T42). They wait for `box-shadow` and gradients in the style compiler (section 2). They replace the sheet
  only, so the API and behaviour are unchanged.
- **Real native widgets** (option C) were considered and not chosen: they would replace spec 011's own controls.

## 8. Speed
- **Cheap, used everywhere:** solid rectangle fills; 1 px borders in one colour; one radius; text in one colour.
  These are what a display list holds today (rectangles and glyph runs, plan contradiction 5), and each state is a
  flag set plus a repaint of the one node.
- **Moderate, used sparingly:** `opacity` (scrim only: one full-window rectangle, painted once when a modal opens
  and not again); vector icons (a vector primitive, plan Risks; rasterised once per size and colour and cached);
  the `focus-ring` node (one per layer, not per control, `display: none` at rest).
- **Not used:** shadows, blur, gradients, backdrop effects, per-frame opacity changes. They are outside the style
  system and would add per-frame work.
- **Rule: a control at rest requests no ticks.** A tick is requested only while something is moving, and stops
  with it: the text caret blinks only in the focused field and only if the OS blink is nonzero, and stops when the
  field or window loses focus; the pulse wakes 4 times a second and the indeterminate bar ticks per frame, both only while visible and `loading`; the
  overlay scroll bar's hide delay is one timer, not a tick loop; a dragged thumb or divider updates on pointer
  events, not on ticks. A window with a focused button, an idle list and a stopped progress bar does no work.
  This is a testable rule: a driver test reads the platform's tick requests over one idle second and expects none
  (with the caret blink off).
- **List rows** reuse pooled nodes (R8), so scrolling restyles by flag, not by rebuilding.

## 9. Motion tokens
Defined now (R13 lists motion among the tokens), applied when the style system gains `transition` (a separate
spec, plan Risks). Non-normative for M2: they are **not declared in `:root`** until then, so the shipped sheet holds
no unused property. Until then every state change is immediate, which also satisfies reduced motion (R16).

| Token | Value | Intended use |
|---|---|---|
| `motion-instant` | 0 ms | reduced motion, and all of M2 |
| `motion-fast` | 100 ms | hover and pressed fills, ring appear |
| `motion-base` | 160 ms | checkbox mark, menu appear |
| `motion-slow` | 240 ms | dialog and scrim appear |
| `motion-ease` | cubic-bezier(0.2, 0, 0, 1) | all; decelerating, no overshoot, no spring |

Rules: motion never delays input (a control is interactive at the first frame of its change); nothing loops except
progress and the caret; under reduced motion every token is `motion-instant`.

## 10. Needed edits outside this document
Not made here (this change owns this one file); recorded so the plan picks them up.
- `prefers-contrast` media feature and combination with dark in the style compiler (7, needed for the hc sets).
- A way to set `Pipeline.dark`, contrast and reduced motion from the platform (plan, contradiction 2).
- Runtime accent and text size path, after the owner's choice (7.1).
- Kit sets the `script-arabic` class per Arabic text node and a `mirror` flag on directional icons (5.9, 6.1).
- Native present draws radii square (plan, contradiction 11). This look needs rounded rectangles (inset list rows,
  menus, buttons). If they land late, the goldens wait; the radius tokens are the only place to change (all
  `radius-*` to 0 with full-bleed rows) and nothing else in the sheet depends on them.
- The `focus-ring` node and its `ring-area` naming, and `grip`, `line`, `segment`, `mark` (plan, Parts and state
  style hooks).

## 11. Golden coverage
Per R14 and R17: each control in each state of its section, in `light`, `dark` and `hc-light` (and `hc-dark`
when the guard exists), at regular density; compact density for button, field, row and status bar; one RTL set for
checkbox, field, row, split view, scroll bar, menu and dialog; one Arabic text set (label, button, field, row).
Every golden of a control holds all its states in one sheet inside the 256 by 256 cap
(plan, contradiction 12).

## 12. Critique log
Neon's review of the first draft (`tmp/011/neon-design-1.out`), items not applied or applied in part. Every other
item was applied. Contrast ratios in 3.2 were recomputed from the hex values with the WCAG formula after the edits.
- 1, `border-control` darker: rejected. Computed, `#7C808A` is 3.95:1 on `bg-surface` and 3.36:1 on `bg-sunken`;
  dark `#7E828C` is 3.47:1 on `fill-neutral`. All pass 3:1, and Neon's own figures in the item disagree with each other.
- 2, `hc-dark` surface ramp: rejected. High-contrast dark is pure black with white borders by convention; edges come
  from `border-subtle` (10.02:1), `border-control` and `border-raised` (21:1), not from fill steps, and a grey step
  would reduce contrast.
- 3, `bg-window` to `#F2F3F5`: rejected; it would move every light ratio for no gain. `border-raised` darkening applied.
- 5, keep `type-heading` letter-spacing -0.2 px: rejected. The contradiction is fixed the other way, 0 everywhere, so
  Arabic needs no exception; the tightening is too small to see and one less rule.
- 7, per-run script selector: applied in part. The class moves from the subtree to the text node; `:lang()` and
  `:script()` do not exist in the compiler and per-run metrics belong to the text layer, not this sheet.
- 8 and 9, taller controls (30 px, 26 px): rejected. Text in a control takes `line-height` equal to the inner height
  (26 px inside a 28 px control with a 1 px border), which holds Arabic's 21 px leading; 28 px matches macOS regular controls and
  the target rule (24 px minimum) holds.
- 10, pick (b): applied as a recommendation only; the accent choice stays an open owner choice (criteria item 4).
- 12, `invalid` state in M2: applied in part. No node flag exists and R2 lists none, so the look is fixed (5.4) and
  the state ships when the flag does.
- 14, light `select-inactive` to `#E6E7EC`: rejected. Light `select-inactive` (`#E4E5EA`) never equals another fill;
  only the dark collision was real and is fixed (`#3A3F4A`).
- 15, set `radius-md` to 0: rejected as a default. Section 10 records the dependency and the single-place fallback.
- 17, `font-variant-numeric: tabular-nums`: rejected. The property does not exist in the style system
  (`properties.byn`); columns of numbers use `type-mono`.
- 20, remove motion tokens: applied in part. R13 lists motion among the tokens, so they stay in this document but are
  not declared in `:root` in M2.
