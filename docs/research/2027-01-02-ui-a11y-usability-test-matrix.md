# UI accessibility, usability and contrast: the test matrix (2027-01-02)

What Lawh should check automatically from v0.9.0 to v1.0.0, what it checks today, and where each check can run.

Basis: source read at `bd826df2`; `node scripts/contrast-check.mjs --all` run; the other figures were calculated outside
the kit from the tokens and the `AccentPalette` formulas. No `bayan` command was run, so "today" means a test exists, not
that it passed. Files and names marked **proposed** do not exist yet.

## 1. The rules to test against

| Subject | Gate (fails the build) | Stricter or advisory | Source |
|---|---|---|---|
| Text | 4.5:1; large text 3:1 | 7:1 under increased contrast | WCAG 1.4.3, 1.4.6; spec 023 R24 |
| Edges, rings, marks, tracks | 3:1 against what touches them | under increased contrast 4.5:1 marks, 3:1 selection fills | WCAG 1.4.11; R24 |
| Perceptual contrast | none | APCA Lc 75 body, 60 other text, 45 large text and fine icons, 30 disabled and placeholder, 15 visible shapes | APCA |
| Meaning by colour | each state has a cue that is not colour | CVD distance report | WCAG 1.4.1; R27 |
| Target size | 24x24, or the 24 pt circle spacing exception | 44x44 for touch | WCAG 2.5.8, 2.5.5; R29 |
| Text size | 200% with nothing lost | | WCAG 1.4.4; R26 |
| Keyboard | all reachable, no trap, logical order, focus visible and not fully covered | indicator at least a 2 px perimeter with 3:1 change | WCAG 2.1.1, 2.1.2, 2.4.3, 2.4.7, 2.4.11, 2.4.13; APG |
| Drag | each drag has a single-pointer way that is not a drag | | WCAG 2.5.7 |
| Tips | dismissible, hoverable, persistent | | WCAG 1.4.13 |
| Semantics | name, role, value, state; errors in text; status announced | | WCAG 3.3.1, 4.1.2, 4.1.3 |

Platform guidance that differs from WCAG:

| Guide | Targets | Text |
|---|---|---|
| Apple HIG | macOS 28x28 default, 20x20 minimum; iOS 44x44 default, 28x28 minimum | 4.5:1 to 17 pt, 3:1 from 18 pt or bold; if the default look misses this, Increase Contrast must meet it |
| Microsoft, Fluent 2 | touch 40x40 at 100% scale | 4.5:1; 3:1 from 24 px regular or 18.5 px bold |

How to apply them:

- **Treat all kit text as normal text.** The largest token is 20 px at weight 600, which is under WCAG's 24 px regular and is
  not bold 700. The 3:1 allowance applies only to larger text an app supplies.
- **Disabled controls are exempt** from 1.4.3 and 1.4.11. Report them, with Lc 30 as the floor; do not gate.
- **APCA is not a WCAG conformance method.** Use it to find weak dark-mode pairs. Check the licence of its published
  constants before shipping them in the kit.
- **Never round up.** 4.49 fails.

## 2. Where the code is

There is no `src/kit/ui/a11y/`.

| Area | Modules |
|---|---|
| Controls | `src/kit/ui/control/*.byn`; look in `src/kit/ui/control/look/{tokens,controls,macos,switch,look}.css` |
| Colour | `src/kit/ui/style/accent.byn` (live accents), `forced.byn` (system colours), `resolver.byn`, `pipeline.byn`, `effects.byn` |
| Accessibility tree | `src/kit/ui/access/access.byn`, `src/kit/ui/node/ax.byn`, `src/kit/platform/{ax,ax-rules,ax-text}.byn` |
| Native trees | `src/kit/platform/macos/{ax,ax-mirror}.byn`, `src/kit/platform/windows/{ax,ax-actions,ax-text}.byn` |
| Audit of a live tree | `src/kit/driver/audit.byn` |
| Headless kit | `src/kit/ui/testkit/{ui,walk,pseudo,gallery,golden,scenes,fuzz}.byn`, `src/kit/locale/pseudo.byn` |

`AxRules` X1 to X12 already run on every tree the fake platform publishes. They cover names, one focus, focus kept, state,
images, tree shape, name quality, actions, dialog scope, table headers, target size and sibling names. An unused excuse fails,
so the excuse list cannot go stale. New checks should follow that model.

**What headless can prove.** `UiTest.fake` gives computed colours, recorded frames, hit tests and the published tree. Its
raster draws glyphs as boxes. It cannot prove real glyph shaping, antialiasing, system blur, or what VoiceOver or Narrator says.

**Linux.** No native host and no AT-SPI code exist; `scripts/linux-check.sh` runs the fake platform. The roadmap puts Linux
after 1.0, so each Linux cell below is "headless only" and AT-SPI is not applicable until there is a host.

## 3. Measured today

### Failures in the default look

| Pair | Measured | Needs | Where |
|---|---|---|---|
| Live focus ring at 50% alpha on surface, light | 1.27 (yellow) to 2.06 (purple); blue 1.99 | 3 | all 8 accents |
| The same, dark | 1.78 to 3.65 | 3 | most accents |
| Text on `#007AFF` live accent, light: rest / hover / pressed | 5.23 / **4.18** / **3.34** | 4.5 | audit N-01 |
| Text on graphite live accent, light: rest / hover / pressed | 6.25 / 5.10 / **4.06** | 4.5 | N-01 |
| Text on `#007AFF` under increased contrast, light | 4.65 / 3.70 / 2.94 | 7 | `derive` aims at 4.5 in every mode |
| macOS named accents: text on accent | worst 2.39 (green, dark); pressed 2.18 | 4.5 | SCL-002 |
| macOS secondary text on subtle accent | 1.50 (yellow, dark) | 4.5 | tokens |
| macOS danger menu highlight, dark | 2.27 | 4.5 | tokens |
| macOS control border | 1.10 to 1.47 | 3, if the edge is what identifies the control | tokens |
| macOS switch, off track on window | 1.25 light, 1.35 dark | 3, same condition | `switch.css` |
| Other platforms: soft selection tint; progress track | 1.17 to 1.54; 1.13 and 1.43 | 3, same condition | tokens |
| Increased contrast: inactive grid selection; inactive text selection | 1.41 and 1.84; 1.18 and 1.48 | 3 | tokens |

The token script lists 45 pairs under their minimum, none worse than its known list. It does not see ring alpha, runtime
accents, switch tokens, disabled text or glass, so a passing release gate does not cover the first five rows.

### APCA

WCAG passes dark pairs that APCA calls weak:

| Pair | Look | Lc |
|---|---|---|
| Secondary text on window | macOS dark | -46 |
| Secondary text on window | other dark | -62 |
| Danger text | other dark, macOS dark | -55, -56 |
| Text on accent | other dark | 55 (WCAG 7.56) |
| Body text | other light | 98 |

### Glass at its limits

The macOS tint composited over pure black and pure white, with no blur or saturation. Body / secondary text:

| Surface | Light theme over black | Dark theme over white |
|---|---|---|
| Menu | 7.65 / **2.58** | **4.18** / **2.02** |
| Popover | 10.11 / **3.41** | 6.55 / **3.16** |
| Sheet | 12.38 / **4.17** | 8.28 / **4.00** |

### Colour vision

Oklab distance x100 between semantic marks. Small means hard to tell apart.

| Pair | Simulation | Distance |
|---|---|---|
| error, warning | deuteranopia, light | 1.7 |
| warning, added | protanopia, light / dark | 2.4 / 2.9 |
| error, added | deuteranopia, dark | 2.0 |
| all marks | achromatopsia | 0.3 to 2.2 |
| error, removed; info, changed | none | 0 (same colour) |

Hue alone therefore carries no state. There is no `success` token (`--mark-added` is nearest), and no toast, banner or badge
control was found.

## 4. The matrix

| Axis | Values |
|---|---|
| Look | macOS, other (Windows and Linux) |
| Theme | light, dark, increased contrast light, increased contrast dark; forced colours on Windows |
| Accent | blue, purple, pink, red, orange, yellow, green, graphite; live `accentRgb` samples |
| Window | active, inactive |
| Materials | on, reduced |

States per control. "Invalid" is a class set by `setError`, not a `StateFlag`. A dash means the state does not apply.

| Control | Rest, hover, pressed | Focus | Selected or checked | Invalid | Disabled | Non-text parts to measure |
|---|---|---|---|---|---|---|
| Button, menu button, disclosure | yes | yes | expanded | - | yes | edge, icon, chevron, ring |
| Checkbox, radio | yes | yes | on, off, mixed (checkbox) | - | yes | box edge, mark on fill |
| Switch | yes | yes | on, off | - | yes | track on window, thumb on track |
| Segments, tabs, tab bar | yes | yes | selected | - | yes | selected fill or line |
| Slider, splitter | yes | yes | - | - | yes | track, filled part, thumb |
| Field, area, search, number, date, combo | yes | yes | text selection | yes | yes | edge, caret, placeholder, steppers |
| List, grid, tree rows | yes | yes | selected, active and inactive | grid edit | yes | row fill, sort mark, disclosure |
| Menu bar, menu, submenu, popup, palette | yes | highlight | ticked | - | yes | highlight, tick, arrow |
| Calendar | yes | yes | selected, today | - | out of range | today mark, selected fill |
| Text view | caret, selection | yes | selection, find match | diagnostics | read-only | caret, gutter, marks |
| Progress, level, status, icon | rest | - | - | level bands | - | bar on track, symbol |
| Tip, popover, sheet, modal | rest | contents | - | - | - | surface edge |

Do not store a golden for every cell. Calculate ratios for all cells, name the failing cell in the message, and keep PNG
goldens for a few scenes:

`FAIL text 3.34 < 4.5  button.primary pressed  macOS light  accent=#007AFF  fg=#FFFFFF bg=#......`

## 5. Coverage by category

"Headless" is possible in `bayan test` now and is the v0.9.0 gate. "Harness" needs real pixels or a real system tree.

### 5.1 Text contrast

- **Today:** `tests/contrast-tokens.test.byn` (grid and text view tokens, blue only), `tests/live-accent.test.byn` (5 accents,
  rest only), `tests/audit-style-controls.test.byn` (selected row, 11 accents), `tests/look-follow.test.byn`,
  `scripts/contrast-check.mjs` (token pairs, release gate), and the PNG goldens in `tests/look-goldens.test.byn`, which detect
  change and not low contrast.
- **Missing:** no test crosses controls, states, themes and accents on the colours the kit really uses.
- **Headless:**
  1. Build each control of section 4 and set each state that applies.
  2. Walk from each text node to its nearest opaque ancestor. Composite every fill, tint and opacity on the way, in sRGB, as the
     renderer does.
  3. Assert 4.5, or 7 under increased contrast. Report Lc beside it.
  4. Include placeholder, selected text, help, error and shortcut text.
  5. Test `AccentPalette.derive` directly over a grid of `accentRgb` values, including near-white, near-black and mid-grey, at
     rest, hover and pressed.
- **Harness:** macOS `scripts/look-matrix-macos.sh` and Windows `scripts/windows-ui-check.sh`. Sample the solid parts of large
  glyphs; antialiased edges give false failures.

### 5.2 Non-text contrast

- **Today:** `tests/contrast-tokens.test.byn` (increased contrast borders), `scripts/contrast-check.mjs`,
  `tests/look-states.test.byn`, `tests/look-parts.test.byn`, `tests/look-window-inactive.test.byn`, `tests/css-guards.test.byn`.
- **Missing:** the script treats the ring as opaque; the switch is not measured.
- **Headless:**
  1. Measure the ring after alpha, against the surface outside it and the control inside it.
  2. For each control, require 3:1 for at least one part that identifies it: edge, fill or mark. A faint edge beside a label that
     identifies the control on its own can take an excuse; an empty field or unchecked box cannot.
  3. Measure state marks: thumb on track, tick on fill, filled part on empty part.
  4. Under forced colours assert ratios as well as membership. `src/kit/platform/windows/contrast.test.byn` checks Aquatic and
     Desert, and only that the 8 system colours are used. Add the other built-in themes and a custom palette.
- **Harness:** ring thickness and position at 1x and 2x on macOS; 1, 1.25, 1.5 and 2 on Windows.

### 5.3 Colour vision and cues that are not colour

- **Today:** no CVD test. Cues: gutter shapes in `tests/contrast-tokens.test.byn`; the error mark and words in
  `tests/control-access.test.byn`.
- **Headless:**
  1. The gate: for each pair of states, compare recorded frames with colour removed. They must differ in text, glyph, path, edge
     or position. Pairs: valid and invalid, on and off, selected and not, error and warning, added and removed, level bands.
  2. The report: simulate each semantic pair with the Machado 2009 severity 1.0 matrices on **linear** RGB for protanopia,
     deuteranopia and tritanopia, and use luminance for achromatopsia. Brettel 1997 is the better model for tritanopia.
  3. Selection that differs only by a fill is a luminance cue: require 3:1 between the two fills, or a second cue.
- **Harness:** none needed. Simulation is arithmetic on known colours.
- **Success and info:** test them when a control shows them. Do not add tokens only for this matrix.

### 5.4 Glass and reduced transparency

- **Today:** `tests/reduced-transparency.test.byn` (opaque fallbacks), `tests/effects.test.byn`,
  `tests/control-material.test.byn`, `tests/macos-material.test.byn`, `src/kit/platform/macos/material.test.byn`. R28 checks
  contrast on the opaque fallback only.
- **Headless:**
  1. Composite each tint over black and over white, then run 5.1 and 5.2 on both.
  2. Also try the backdrop luminance nearest the text when it lies between the two composites: contrast is worst there.
  3. With reduced transparency or increased contrast, assert every surface is opaque and has no backdrop effect.
- **Harness:** macOS, screen needed: a menu, popover and sheet over black, white and a checkerboard. Windows: the Mica backdrop
  (`src/kit/platform/windows/title-bar.byn`) over dark and light wallpaper, active and inactive. The system
  material adds its own tint and saturation, so the headless figure bounds Lawh's tint and does not measure the final pixels.

### 5.5 Targets, clipping, scale and pseudo-locales

- **Today:**
  - targets: `tests/platform-ax-rules.test.byn` (X11), `tests/hit-areas.test.byn`, `tests/layout-hit.test.byn`,
    `tests/torture-b9-hit.test.byn`
  - text size: `tests/text-scale.test.byn`; `src/demos/gallery/gallery.test.byn` (fit and overlap at 1.0, 1.5, 2.0 with overlays;
    widths 640, 900, 1200 in English and Arabic)
  - pseudo: `tests/ui-pseudo.test.byn`, `tests/laws-locale.test.byn`, `tests/locale-pseudo.test.byn`, `tests/ui-gallery.test.byn`
  - mirroring: `tests/locale-rtl-switch.test.byn`
  - cut text: `tests/control-label-truncate.test.byn`, `tests/control-tip.test.byn` (a cut label shows its full text as a tip)
  - pixel scale: `tests/platform-snapshot-scale.test.byn` (1, 2, 3), `tests/ui-goldens.test.byn` (2)
- **Missing:** the pseudo audit uses the smaller `UiGallery`, without combo, date, number, slider, switch or grid. No test
  combines long text, mirroring and 200%. Fractional scales run only in the Windows script.
- **Headless:**
  1. Run the demo gallery's fit and overlap audit over en-XA and ar-XB x text scale 1, 1.5, 2 x widths 640, 900, 1200.
     en-XA adds about 100% under 10 characters, 35% up to 50, and 20% above. Raise the middle band to reach +40% there.
  2. Hitboxes: for siblings that take a press, no area may intersect. The centre and four inset corners of each must hit-test to
     that control or its child.
  3. Cut text is a failure unless it ends in "…" and its full text is in both the tip and the accessible name.
  4. Snap layout at 1.25, 1.5 and 1.75: hairlines stay at least 1 device pixel, nothing overlaps after rounding.
  5. List every target below 24x24. X11 has fixed allowances for menu items (22), splitters (9) and scroll bars (12). These are
     the kit's exceptions, not automatic WCAG ones; each needs a recorded reason.
  6. Report targets under 28x28 (macOS) and 44x44 (touch). Gate touch only when Lawh supports a touch platform.
- **Harness:** real text widths on both systems at each scale. Fallback fonts are wider than the headless metrics suggest.

### 5.6 Keyboard and focus

- **Today:** `tests/control-focus.test.byn` (Tab, modal trap, focus restored, fuzz), `tests/control-overlay.test.byn` (Escape,
  nested modals), `tests/control-access-walk.test.byn` (`walk()`, `tryWalk()`), `tests/control-keys.test.byn`,
  `tests/windows-conventions.test.byn`, `tests/control-command-chords.test.byn`, `tests/palette.test.byn`,
  `tests/control-fuzz.test.byn`, `tests/ui-fuzz.test.byn`, and one file for most controls, such as
  `tests/control-slider.test.byn`. Native: `scripts/look-check-macos.sh` walks by Tab and finds lost rings.
- **Missing:** the demo gallery is not walked; no single table compares keys with APG; no test asks whether the ring is covered.
- **Headless:**
  1. Walk every demo gallery page forward and back, left-to-right and right-to-left. Each enabled control is reached once per
     group, backward is the exact reverse, and the walk ends.
  2. Order follows reading order. Arrow keys mirror where direction has meaning.
  3. At each stop after key input, the frame has a ring that is inside all clips, not under a later fill, and scrolled into view.
  4. Each overlay: focus goes in, Tab stays in a modal, Escape closes one level, focus returns to the opener or the next
     focusable if it has gone.
  5. Traps: Tab leaves every control. Where Tab is input, as in a text view or grid edit, a documented key must leave.
  6. One table of control x key x result from these APG patterns: checkbox, radio, switch, slider, spinbutton, combobox, listbox,
     tabs, grid, treeview, menubar, toolbar, dialog, disclosure, tooltip, window splitter. Where macOS or Windows differs, the
     platform wins and the table says so.
  7. Each drag (slider, splitter, column width, reorder) has keys **and** a pointer way without dragging. Keys alone do not meet
     2.5.7.
- **Harness:** the system's own chords, Full Keyboard Access and menu access keys, through `scripts/driver-accept-macos.sh` and
  `scripts/windows/uia-tree.ps1`.

### 5.7 Accessibility tree

- **Today:**
  - rules and shape: `tests/platform-ax-rules.test.byn`, `tests/platform-ax.test.byn`, `tests/laws-ax.test.byn`
  - names, roles, acts: `tests/control-names.test.byn`, `tests/ax-roles-names.test.byn`, `tests/control-ax-act.test.byn`
  - text and values: `tests/control-access.test.byn`, `tests/access-text-lines.test.byn`,
    `tests/control-textview-access.test.byn`, `tests/control-grid-access.test.byn`
  - announcements: `tests/control-announce.test.byn`
  - native adapters: `src/kit/platform/macos/{ax-control,ax-mirror}.test.byn`,
    `src/kit/platform/windows/{ax,ax-actions,ax-text}.test.byn`
  - live tree: `scripts/driver-ax-audit-macos.sh` (X1 to X12 at launch and after Tab)
- **Missing:**
  - Invalid is not a property. `setError` gives a mark, words, help and an announcement, but neither AXInvalid nor UIA
    `IsDataValidForForm` is set.
  - The date field reports an old value while being edited (audit N-02, `src/kit/ui/control/date.byn`).
  - X1 to X12 do not run on a live Windows tree.
- **Headless:**
  1. For every editor (field, area, search, number, date, combo, grid cell, text view): after **each** key, the published value
     equals the shown text. Repeat for delete, paste, undo, input-method composition, and cancel. No secure field was
     found in the kit; if one is added, it must never publish its text.
  2. Each state change publishes the new state once and posts one matching notification.
  3. `setError` publishes invalid, links or includes the words, and announces once. Clearing it removes all three. The same error
     set again is silent.
  4. Names survive a change of language, and no raw key or isolate escape appears in them (audit N-03).
- **Harness:** macOS and Windows: the same rules on the real tree at launch, after Tab, with each overlay open, and mid-edit.
  VoiceOver and Narrator speech stays a short manual script per release.

### 5.8 System preferences

- **Today:** `tests/platform-settings.test.byn`, `tests/anim-clock.test.byn`, `tests/anim-wiring.test.byn`,
  `tests/transition.test.byn`, `tests/look-parts.test.byn` (spinner), `tests/reduced-transparency.test.byn`,
  `tests/css-guards.test.byn`, `src/kit/platform/windows/settings.test.byn`.
- **Headless:**
  1. For each preference, change it while the gallery is open. The next frame must equal a fresh start with that setting, with
     focus, selection, text and scroll unchanged.
  2. Reduced motion: no moving, scaling or parallax. State arrives in one frame, and progress still shows that work continues.
  3. Increased contrast: section 1 limits, and each control has an edge. The destructive primary button has none (SCL-013).
  4. Pairs: increased contrast with each of 200% text, dark, reduced transparency, and live accent. Forced colours override
     accent.
  5. No animation flashes more than three times in a second (WCAG 2.3.1).
- **Harness:** change each setting in the system while the app runs, on both platforms, and check that it arrives.

## 6. Where each category runs

| Category | Headless, v0.9.0 | macOS harness | Windows harness | Linux |
|---|---|---|---|---|
| Text contrast | all cells | sample | sample | headless only |
| Non-text contrast | all cells | ring at 1x, 2x | ring at 4 scales, forced colours | headless only |
| CVD, cues | all | not needed | not needed | headless only |
| Glass | bounds | real material | Mica window backdrop over dark and light wallpaper | not applicable |
| Targets, clipping | all, synthetic text widths | real fonts | real fonts, fractional scales | headless only |
| Keyboard | all | system chords | system chords | headless only |
| Tree | published tree | `driver-ax-audit-macos.sh` | rules on UIA, to write | AT-SPI after a host exists |
| Preferences | all | live change | live change | headless only |

Two limits on the harness: `scripts/windows-ui-check.sh` and `scripts/look-matrix-macos.sh` are not in the release check, and
the macOS pixel checks need a screen.

## 7. How to build it

- **One helper.** Contrast is calculated separately in `accent.byn`, `tests/contrast-tokens.test.byn` and
  `scripts/contrast-check.mjs`. Add `src/kit/ui/testkit/contrast.byn` (**proposed**) with four functions: composite, WCAG ratio,
  APCA Lc, CVD simulation. Use `AccentPalette.contrastRatio` for the ratio.
- **Test the helper first.** Black on white is 21:1, and Lc 106.04; white on black Lc -107.88; `#888` on `#fff` Lc 63.056.
- **Two test files.** `tests/contrast-matrix.test.byn` for 5.1 to 5.4, `tests/usability-matrix.test.byn` for 5.5 to 5.8
  (both **proposed**). Extend existing files where the subject is already there.
- **One known-failure list.** Each entry has the cell, the measured value, the reason and the owner. A worse value fails, a new
  cell fails, and an entry that now passes fails until it is removed. The list can only shrink.
- **No list for increased contrast.** It is the answer to every low-contrast default, so it must pass with no entries.
- **Every cell must be seen.** Assert the number of cells visited, so a control that fails to build cannot pass unseen.

## 8. Checklist

P0 is a user-visible defect or a blind gate. Order within a group is the order to do them.

### v0.9.0

| # | P | Work | Done when |
|---|---|---|---|
| 1 | P0 | Contrast helper and its vectors | section 7 values match |
| 2 | P0 | Fix N-01 in `accent.byn`: text on accent at hover and pressed; 7:1 under increased contrast | the `accentRgb` grid passes in all modes |
| 3 | P0 | Fix N-02: date field value while editing | value equals shown text after each key, for every editor |
| 4 | P0 | Focus ring at 3:1 after alpha | all accents and live samples pass, light and dark |
| 5 | P0 | Text and non-text matrix, active and inactive window | all cells counted; known list committed; none under increased contrast |
| 6 | P0 | Publish invalid as a property in the tree and both native adapters. It adds API, so it must precede the freeze | 5.7 item 3 passes |
| 7 | P1 | Glass bounds | both extremes pass or are listed |
| 8 | P1 | Walk the demo gallery both ways, both directions, with ring visibility | 5.6 items 1 to 4 pass |
| 9 | P1 | Demo gallery in en-XA and ar-XB at 200%, three widths | no cut, clip or overlap |
| 10 | P1 | Destructive primary edge under increased contrast (SCL-013) | 5.8 item 3 passes |
| 11 | P1 | Non-colour cue gate | each state pair in 5.3 differs without colour |
| 12 | P2 | Hitbox intersection and five-point hit test | 5.5 item 2 passes |
| 13 | P2 | Forced colour ratios on more themes | 5.2 item 4 passes |

### v1.0.0

| # | P | Work | Done when |
|---|---|---|---|
| 14 | P0 | Run X1 to X12 on the live UIA tree | same report as macOS, no unexplained failure |
| 15 | P0 | Put the Windows UI check in the release check | release fails when it fails |
| 16 | P1 | Live audits with overlays open and mid-edit | both platforms |
| 17 | P1 | APG key table | each control has a row; platform differences noted |
| 18 | P1 | Pointer alternative to each drag | 5.6 item 7 passes |
| 19 | P1 | Live preference changes, and pairs of preferences | 5.8 items 1 and 4 pass |
| 20 | P1 | Real-pixel samples: ring, glass, text at each scale | macOS and Windows |
| 21 | P2 | Fractional scales headless | 5.5 item 4 passes |
| 22 | P2 | APCA and CVD reports | written beside the known list; never fail |
| 23 | P2 | VoiceOver and Narrator script | one signed run per release |
| 24 | P2 | Known-failure list | each remaining entry accepted by the owner |

After 1.0: AT-SPI with the Linux host, and a 44x44 gate with the first touch platform.

## 9. Decisions for the owner

| Question | Recommendation |
|---|---|
| Keep Apple's low-contrast accent pairs in the default macOS look (SCL-002)? | Keep only as listed exceptions. Do not claim WCAG AA for that look; claim it for Increase Contrast once that passes. |
| Change the focus ring's 50% alpha? | Yes, and adjust the colour too. On white, opaque `#FFCC00` is 1.51, `#FF9500` 2.20 and `#34C759` 2.22, so alpha alone cannot fix yellow, orange or green in light mode. |
| Secondary text on glass? | Use body colour on menus, or raise the tint's alpha. Every glass surface fails today at the extremes. |
| Is APCA a gate? | No. Report only. |
| Menu items at 22 pt? | Keep on macOS as a recorded native exception. X11 already needs 24 under increased contrast or larger text. |

## 10. Sources

- WCAG 2.2: <https://www.w3.org/TR/WCAG22/>
- APCA: <https://git.apcacontrast.com/documentation/APCAeasyIntro.html>
- Apple HIG, accessibility: <https://developer.apple.com/design/human-interface-guidelines/accessibility>
- Fluent 2, accessibility: <https://fluent2.microsoft.design/accessibility>
- APG patterns: <https://www.w3.org/WAI/ARIA/apg/patterns/>
- Machado, Oliveira and Fernandes 2009, "A Physiologically-based Model for Simulation of Color Vision Deficiency"
- In this repository: `docs/specs/023-accessible/023-spec.md`, `docs/audits/2027-01-02-v090-audit/controls-style-locale.md`,
  `docs/plans/2026-12-20-012-path-to-1-0.md`

The APCA levels 90, 75, 30 and 15 were read at the source; 60 and 45 are from general knowledge and should be confirmed before
the report uses them.

## Summary

1. Semantics, focus and the published tree are well covered headless; colour on real controls is not.
2. No test crosses control, state, theme and accent. The token gate passes while live accents and focus rings fail.
3. Worst default failures: focus ring 1.27 to 2.06 in light mode, text on pressed `#007AFF` 3.34, secondary text on glass 2.02.
4. Increased contrast also fails for live accents, and must pass with no exceptions.
5. Semantic colours merge under CVD, so shape and text cues are the gate and simulation is a report.
6. Invalid is missing as a tree property; adding it changes the API, so it belongs before the 0.9.0 freeze.
7. All eight categories can be gated headless now with one contrast helper and two test files.
8. Before 1.0: run the tree rules on live Windows UIA and add the Windows UI check to the release check.
9. Linux stays headless only until a host exists.
