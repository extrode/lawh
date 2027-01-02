# Audit v0.8.0: CSS compiler, style engine, platform looks

Base: `3ee06e83` plus a dirty working tree (no dirty file is in the audited directories). Date: 2027-01-02.

Method: static reading. No build, test, `bayan` CLI or bayan MCP check was run, and semble was not used. Findings are reasoned from source, not reproduced. Contrast figures were computed from the formulas in `accent.byn`.
Not read: `src/kit/css/diagnostics.byn`, the `applySub`/`inherit` bodies of `properties-gen.byn`, `look-gen.byn` in full, `tools/style/gen-goldens.byn`, and most test bodies.

Paths: `look/` = `src/kit/ui/control/look/`, `css/` = `src/kit/css/`, `style/` = `src/kit/ui/style/`.

## Generator drift

No drift found, within these limits.

| Pair | Check | Result |
|---|---|---|
| `css/properties.byn` to `properties-gen.byn` | 56 rows; names sorted, inherited and group columns compared by eye | agree; `applySub`/`inherit` bodies not compared |
| `css/properties.byn` to `src/kit/live/legal-gen.byn` | 56 rows; kind, word and part tables | agree |
| `legal-gen.byn` to `wire.byn` `liveTakes` | kinds 0-11 | all handled |
| look CSS to `look-gen.byn` | git order only: generated in 28458aa9, after the last CSS change a15c901a and generator change 369a4187 | no sign of staleness; the byte comparison in `scripts/check-look.sh` was NOT run, because it calls the bayan CLI |

`wire.byn` does drift from `Delta` itself: see SCL-003.

## P1

### SCL-001: Live accent makes focused selected list rows unreadable
- Severity: P1
- File: `style/accent.byn:193,202` (`selectAlpha`, `selectActive`); used by `look/macos.css:100`
- Category: Bug
- Description: `derive` makes `selectActive` the accent at alpha 46 (light) or 64 (dark), but the look draws `--on-accent` text on it. The compiled buckets are opaque (`#0064E1` for blue, pinned in `tests/look-window-inactive.test.byn:125`). macOS always supplies `accentRgb` when the colour converts to sRGB (`src/kit/platform/macos/appkit.byn:3995-4012`), and `Ui.readSettings` applies it (`src/kit/ui/control/ui.byn`, near 9178), so the derived value is the normal case. Text contrast over `#FFFFFF` / `#1E1E1E`: blue `#007AFF` dark 1.68; purple `#A550A7` light 1.27; pink dark 1.78; graphite dark 1.85. The default blue fails in dark mode. `.detail`, `.trailing` and images on the row use the same colour (`macos.css:101-104`).
- Proposed Fix: make `selectActive` opaque, as `gridSelection` already is, or a darker opaque shade as in the buckets. Keep `accentSubtle` translucent; it is paired with `--text`.
- Proposed Regression/Mutation Test: for each standard accent, light/dark and contrast on/off, composite `selectActive` over the surface and assert contrast with `onAccent` >= 4.5 (or the floor chosen in SCL-002). Add a focused list row with `accentRgb` set to the live-accent UI test. Mutation: restore alpha 46/64; both must fail.
- Lesson: test a derived palette as the pairs the look draws, not slot by slot.

### SCL-002: The default macOS blue gets black text
- Severity: P1
- File: `style/accent.byn:109-114` (`accentOnColor`)
- Category: Inconsistency
- Description: the function takes the higher contrast of white and black. For `#007AFF` black wins (5.23, white about 4.0), so primary buttons, checked segments and tabs, and grid selection get black text. The same holds for pink, red, orange, green, graphite and Windows `#0078D4` (black 4.64). AppKit draws white (`docs/research/mac-look-audit-2026-12-27.md:16,27`) and the compiled buckets use `#FFFFFF` for all but yellow among those checked. `tests/live-accent.test.byn:53-62` pins AA for `onAccent`, so this may be deliberate; the measured look and the test contradict each other and one needs an owner decision.
- Proposed Fix: when the live RGB matches a standard accent, use its compiled bucket. For custom colours prefer white down to a stated floor (for example 3.0), then black. Keep strict AA under high contrast.
- Proposed Regression/Mutation Test: `accentRgb: 0x007AFF` gives white `onAccent` in normal contrast, yellow gives black, and high contrast stays >= 4.5. Mutation: swap back to the plain maximum; the blue case must fail.
- Lesson: a platform look needs a measured reference in the test; a contrast formula alone can be right and still not match the platform.

## P2: runtime and wire

### SCL-003: Live style reload drops `accentSlot`
- Severity: P2
- File: `src/kit/live/wire.byn:616-639`
- Category: Bug
- Description: `readDelta` returns `Delta { prop, value }`. `accentSlot` appears nowhere in `src/kit/live`, while the compiler emits it (`css/emit.byn:477`) and the resolver depends on it (`style/resolver.byn:502-504`). After a live reload, an app's `var(--accent)` rules freeze at the compiled colour and stop following the OS accent. `src/demos/gallery/sheet-gen.byn:175-178` has such rules.
- Proposed Fix: write and read one slot byte for colour deltas, refuse values above 13, and raise the wire version or vocabulary hash.
- Proposed Regression/Mutation Test: round-trip a sheet with a slot and compare every `Delta` field; then resolve it with `accentRgb` set. Mutation: drop the field in `readDelta`.
- Lesson: a serializer test should compare whole records, so that a new field cannot be lost silently.

### SCL-004: `Values.choose` can reject every definition of a token
- Severity: P2
- File: `css/values.byn:53-82`
- Category: Bug
- Description: shadowing is not transitive. With a two-condition definition first, a plain one second and a one-condition one third, all active: plain beats the first by order, the third beats plain by order, and the first beats the third by condition count. None survives and `var()` reports "is not defined here". `tests/css-guards.test.byn:209` puts the plain definition first, so it misses this.
- Proposed Fix: use one total order, condition count then source order, with plain definitions as count 0; or keep a running winner instead of pairwise elimination. Check the intended rank of a later plain definition first.
- Proposed Regression/Mutation Test: compile all six orders of plain, `dark`, and `dark and contrast`; each must resolve. Mutation: restore pairwise elimination.
- Lesson: a "best of" choice needs a total order; test all permutations of three.

### SCL-005: The style dump omits `text-overflow`
- Severity: P2
- File: `style/dump.byn:192-208`; `tools/style/gen-properties.byn:178-193`
- Category: Test-Gap
- Description: the dump does not print `text-overflow`, so no dump golden can catch its loss. `box-shadow`, `backdrop-filter` and `font-style` are also out of the name order the header promises, and `StyleProps.read` prints only the largest radius when corners differ.
- Proposed Fix: add the property, restore the order, and print four radii when they differ.
- Proposed Regression/Mutation Test: loop over every `PropId`, set a non-default value, and assert that the dump changes. Mutation: remove any dump line.
- Lesson: drive completeness tests from the property table, not from a hand-written list.

## P2: Law 012 (silent drops)

### SCL-006: `border: solid` vanishes without a diagnostic
- Severity: P2
- File: `css/values.byn:1094-1129`; `css/emit.byn:459-480`
- Category: Bug
- Description: `expandBorder` skips `solid`. Alone it returns an empty list, and `declTexts` loops over nothing and reports nothing. The same applies to the four side shorthands.
- Proposed Fix: report an error at the declaration when the expansion is empty, asking for a width or colour.
- Proposed Regression/Mutation Test: `border: solid` and `border-block-end: solid` each yield one diagnostic at line and column. General guard: an empty expansion without an error fails the L012 test. Mutation: remove the check.
- Lesson: an empty result is a drop; enforce L012 where expansions are consumed.

### SCL-007: Repeated shorthand components are overwritten silently
- Severity: P2
- File: `css/values.byn:1105-1120` (border), `css/values.byn:1185-1207` (flex)
- Category: Bug
- Description: `border: 1px 2px red`, `border: red blue` and `flex: 10px 20px` keep only the last component. CSS treats all three as invalid.
- Proposed Fix: error when a component that is already set appears again.
- Proposed Regression/Mutation Test: one case for a second width, colour and basis, each with a diagnostic. Mutation: remove one "already set" check.
- Lesson: a loop that assigns by component type must detect the second assignment.

### SCL-008: Out-of-range values compile
- Severity: P2
- File: `css/values.byn:402-441` (`convert`)
- Category: Bug
- Description: no range check was found in emit, parse or properties. Negative padding, border width, font size, sizes, gap, flex-grow and radius are accepted, as is opacity outside 0..1. Paint later clamps radius without a word (`style/effects.byn:49-52`, `style/pipeline.byn:294`). `tests/laws-css.test.byn:24-71` counts such `-3px` cases as effective.
- Proposed Fix: add a non-negative flag to the property table and check it in `convert`. For opacity, either error or clamp with a warning, since CSS clamps.
- Proposed Regression/Mutation Test: for every flagged property `-3px` is an error; `margin` and `inset` still accept it. Mutation: clear the flag on one property.
- Lesson: emitting a delta does not mean the author's value took effect.

### SCL-009: `font-family: inherit` is taken as a font name
- Severity: P2
- File: `css/values.byn:336-338,926-930`
- Category: Bug
- Description: `readFamily` runs before the keyword checks, so `inherit`, `initial` and `unset` become family names. Other properties give an error for them. Also, a quoted name containing a comma splits, because names are joined with commas.
- Proposed Fix: reject CSS-wide keywords for every property in one place before the family reader, and reject a comma inside a quoted name.
- Proposed Regression/Mutation Test: every property crossed with `inherit`, `initial`, `unset` yields a diagnostic; quoted `"inherit"` stays a name. Mutation: move the family reader first again.
- Lesson: free-text values need the reserved-word check first.

### SCL-010: The L012 law test cannot see these drops
- Severity: P2
- File: `tests/laws-css.test.byn:24-71`
- Category: Test-Gap
- Description: the seeded loop uses one rule with one declaration. Its names omit `border`, the side borders, `flex`, `box-shadow`, `backdrop-filter`, `transition`, `font-family` and multi-value radii, so SCL-006, 007 and 009 pass unseen.
- Proposed Fix: take names from `Properties` and the shorthand table, and generate one to four components per value.
- Proposed Regression/Mutation Test: the widened loop is the test. Mutation: make one expander return an empty list; the loop must fail for every shorthand.
- Lesson: a law test must enumerate its domain from the source table.

## P2: Law 013 (logical only)

### SCL-011: Several physical properties get no logical replacement
- Severity: P2
- File: `css/properties.byn:141-163`; fallback at `css/emit.byn:751-756`
- Category: Bug
- Description: `physical()` lacks `border-{left,right,top,bottom}-{color,style}`, `border-{top,bottom}-{left,right}-radius` and `overflow-x/y`; `physicalValues()` covers only `text-align`, not `justify-content: left/right`. These fall to "is not a property Lawh knows" or a generic value error, possibly with a wrong suggestion. They are refused, so nothing is dropped; the law's named replacement is missing.
- Proposed Fix: map the radii to `border-start-start-radius` and its siblings, and `justify-content` to `start`/`end`. For side colours and styles name `border-color` or the logical side shorthand, since there is no per-side colour.
- Proposed Regression/Mutation Test: a table of every CSS physical longhand asserts that the diagnostic names a property or value Lawh accepts. Mutation: delete one row.
- Lesson: take the list from the CSS specification, not from properties met so far.

### SCL-012: A side border shorthand recolours all four edges silently
- Severity: P2
- File: `css/values.byn:1091-1093`; `css/properties.byn:130-133`
- Category: API-Shape
- Description: `border-block-start: 2px solid red` sets the single `border-color`, so edges given by another rule change colour too. It is documented in a code comment and pinned in `tests/css-values.test.byn:345-351`, but the author gets no warning.
- Proposed Fix: warn when a side shorthand carries a colour, or add per-side colours.
- Proposed Regression/Mutation Test: a side shorthand with a colour yields the warning; width only does not. Mutation: remove the warning.
- Lesson: tell the author where a shorthand reaches further than in CSS.

## P2: look sheets

### SCL-013: Destructive primary button has no edge in high contrast
- Severity: P2
- File: `look/macos.css:10` against `look/macos.css:168`
- Category: Bug
- Description: `button.primary.destructive { border-width: 0px }` is more specific than `button { border-width: ... }` in the contrast block, despite its comment "every control keeps an edge". In light high contrast `--fill-neutral` is `#FFFFFF` (`tokens.css:284`) on a white surface, so the button shows only its red label.
- Proposed Fix: add `button.primary.destructive` to the selector list at line 168.
- Proposed Regression/Mutation Test: with macOS and contrast on, assert a non-zero border for every button class combination. Mutation: remove the added selector.
- Lesson: an accessibility override must match the specificity of the rule it reverses.

### SCL-014: The macOS switch knob turns gray in an inactive window
- Severity: P2
- File: `look/macos.css:144-146` against `look/switch.css:47`
- Category: Bug
- Description: line 144 handles the track of `toggle.mac-switch`, but line 146, `:window-inactive toggle:checked:not(:disabled)::part(knob)`, outranks `toggle.mac-switch:checked::part(knob)` and paints the knob `--text-secondary`. `switch.css:41` says the knob is the same in every state. `tests/look-window-inactive.test.byn` checks only the track.
- Proposed Fix: add a `toggle.mac-switch` knob rule beside line 144 with `--switch-knob`.
- Proposed Regression/Mutation Test: extend that test to assert that the knob colour is equal before and after focus-out. Mutation: remove the new rule.
- Lesson: when a variant overrides one part, check every part the general rule touches.

### SCL-015: Compact density breaks multi-line fields and special buttons
- Severity: P2
- File: `look/controls.css:990,992`
- Category: Bug
- Description: `.density-compact textInput` ties with `textInput.area` (318), `.textview` (330) and `.cell-editor` (468) and comes later, replacing `block-size: auto` with one control height; a text area then stays at its 70px minimum instead of growing. `.density-compact button` likewise overrides `button.large` (95), `.combo-button` (626), `.date-button` (656) and `.calendar-day` (675), and outranks `menu button` (832).
- Proposed Fix: move the compact rules ahead of the variants, or have compact density change the tokens instead of the properties.
- Proposed Regression/Mutation Test: in a `density-compact` subtree, check the size of each variant above; a text area with ten lines must grow. Mutation: move the rules back to the end.
- Lesson: a density switch belongs in tokens; a descendant rule overrides every variant.

### SCL-016: Compact tokens are defined but never used, and compact is untested
- Severity: P2
- File: `look/tokens.css:137-145,272,419,421,532`
- Category: Test-Gap
- Description: `--size-{row,menu-item,icon,scrollbar,day,control-large}-compact` have no use in `src` or `tests`. `docs/specs/011-standard-controls/011-design-language.md:204-220` specifies compact sizes and `:689` asks for compact goldens of button, field, row and status bar. No `.byn` file in `src/kit` or `tests` mentions `density-compact`.
- Proposed Fix: wire the tokens up with SCL-015, or delete those the spec does not need.
- Proposed Regression/Mutation Test: a token lint (each `--x` is read by some `var()`, with an allow list) and the four compact goldens. Mutation: remove one compact rule.
- Lesson: an unused token is a spec item that was not finished.

### SCL-017: Text-view selection and grid cursor ignore the accent
- Severity: P2
- File: `css/values.byn:152-167`; `look/tokens.css:646-675`
- Category: Inconsistency
- Description: `--view-selection` follows the accent only in the high-contrast buckets. Neither it nor `--grid-cursor` is an accent slot, so with a purple accent, lists and grids are purple while text-view selection stays blue.
- Proposed Fix: add both to the accent buckets and as slots, or record that they are fixed on purpose.
- Proposed Regression/Mutation Test: with purple bucket and with live RGB, assert that both hues differ from blue. Mutation: remove one slot row.
- Lesson: keep one list of accent-following tokens and check buckets, slots and `derive` against it.

## P3

### SCL-018: `border: calc(1px + 1px) red` is misread
- Severity: P3
- File: `css/values.byn:1112`
- Category: Bug
- Description: the function token is parsed as a colour, giving a wrong "not a function" error, though `border-width: calc()` works.
- Proposed Fix: try length functions before colours.
- Proposed Regression/Mutation Test: `border: calc(1px + 1px) solid red` gives width 2. Mutation: restore the order.
- Lesson: a shorthand should reuse the longhand reader.

### SCL-019: Unchecked number growth in the tokenizer
- Severity: P3
- File: `css/tokens.byn:232-241`; `css/selectors.byn:240-248`
- Category: Bug
- Description: `1e2000000000` loops two billion times and a longer exponent overflows `i64`. `digitsOf` has the same overflow, and `:nth-child` values are `i64` but emitted as `i32`.
- Proposed Fix: cap exponent digits and report; check the `i32` range for `:nth-child`.
- Proposed Regression/Mutation Test: huge exponent and huge `:nth-child` each give a diagnostic promptly. Mutation: remove the cap.
- Lesson: bound any loop whose count comes from input.

### SCL-020: `:nth-child(1 2)` is read as 12
- Severity: P3
- File: `css/selectors.byn:586-592`
- Category: Bug
- Description: spaces are removed before parsing.
- Proposed Fix: allow spaces only around the sign.
- Proposed Regression/Mutation Test: `1 2` and `2 n` are errors; `2n + 1` is accepted. Mutation: strip all spaces again.
- Lesson: do not delete separators before parsing.

### SCL-021: Effect numbers are rounded, and stray commas accepted
- Severity: P3
- File: `css/values.byn:935-941,641`
- Category: Inconsistency
- Description: corners, shadows, blur and milliseconds are rounded to hundredths without notice while lengths keep six decimals. `rgb(,,1,2,3)` is accepted.
- Proposed Fix: use one precision, and require a single comma between arguments.
- Proposed Regression/Mutation Test: `0.125px` radius survives; the malformed `rgb()` is an error. Mutation: restore the rounding.
- Lesson: use one number formatter for all emitted values.

### SCL-022: Focus ring uses the largest corner on all four
- Severity: P3
- File: `style/pipeline.byn:181-198`
- Category: Bug
- Description: a ring around an owner with uneven corners does not follow them. No kit sheet uses uneven corners, so only apps are affected.
- Proposed Fix: pass all four radii to the ring.
- Proposed Regression/Mutation Test: owner with radii 0, 4, 8, 12 gives four matching ring radii. Mutation: use the maximum.
- Lesson: when a scalar becomes four values, check every reader.

### SCL-023: No kit look uses `transition`
- Severity: P3
- File: `look/controls.css`, `look/macos.css`, `look/switch.css`
- Category: Inconsistency
- Description: the engine supports it and honours reduced motion, but no look sheet declares one, so state changes are instant on every platform. This may be intended for macOS controls.
- Proposed Fix: record the choice, or add it where the platform animates.
- Proposed Regression/Mutation Test: if added, assert an intermediate frame, and none under reduced motion. Mutation: remove the declaration.
- Lesson: a feature no kit sheet uses has no look-level coverage.

### SCL-024: Dead search-field radius
- Severity: P3
- File: `look/controls.css:315-317`; `look/macos.css:49`
- Category: Inconsistency
- Description: the `--radius-full` rule is always replaced by `--radius-md` from the later sheet.
- Proposed Fix: delete the block in `controls.css`.
- Proposed Regression/Mutation Test: assert the macOS search radius is `--radius-md`. Mutation: remove the `macos.css` rule.
- Lesson: keep a platform's overrides in its own sheet.

### SCL-025: Inactive-window rules are stronger than the header promises
- Severity: P3
- File: `look/macos.css:1-4` against `130-163`; `style/sheet.byn:256-274`
- Category: API-Shape
- Description: the header says selectors are never stronger than those of `controls.css`, so an app's sheet wins. The `:window-inactive` rules are stronger and can beat an app's `.primary` rule. `NativeLook.drops` limits this for custom controls.
- Proposed Fix: rank app rules above kit rules on origin, or correct the comment and document the selector an app needs.
- Proposed Regression/Mutation Test: an app's `button.primary` colour in an inactive window, pinned to the chosen behaviour. Mutation: change the append order.
- Lesson: "the app wins" needs a cascade origin, not a selector convention.

### SCL-026: Literal colours and sizes in the look
- Severity: P3
- File: `look/macos.css:71-73,184-186`; `look/controls.css:343,626`
- Category: Inconsistency
- Description: level colours, the text-view type size and the 26px combo button are not tokens, so themes and compact density cannot change them.
- Proposed Fix: add tokens.
- Proposed Regression/Mutation Test: lint for hex colours outside `tokens.css`. Mutation: add one literal.
- Lesson: a token rule needs a lint.

### SCL-027: Glass, shadow and sheet scrim exist only for macOS
- Severity: P3
- File: `look/tokens.css:491-560`; `css/parse.byn:390`
- Category: Inconsistency
- Description: the glass, shadow, `--scrim-sheet`, `--bg-menu/popover/sheet` and grid-size tokens sit under `-lawh-platform: macos`, and the parser accepts no other platform. An app sheet using them elsewhere fails to resolve them. `docs/decisions/2026-12-19-011-native-look-by-default.md:5` plans one theme per OS and `011-design-language.md:634` puts macOS first, so this is unfinished work rather than a regression.
- Proposed Fix: give these tokens generic defaults (`none` or opaque) now; add `windows` and `linux` with their looks.
- Proposed Regression/Mutation Test: every token defined under a platform guard also has an unguarded value. Mutation: remove one default.
- Lesson: guarded tokens need an unguarded default.

### SCL-028: Tokens without generic dark or high-contrast values
- Severity: P3
- File: `look/tokens.css:27`
- Category: Inconsistency
- Description: `--select-active`, `--knob` and `--knob-edge` keep their light values in the generic dark and contrast blocks. Latent: only `macos.css` reads them.
- Proposed Fix: add the values.
- Proposed Regression/Mutation Test: each colour token in the light block exists in all four. Mutation: remove one.
- Lesson: check token sets for equal keys.

### SCL-029: Graphite focus colour is opaque
- Severity: P3
- File: `look/tokens.css:632,672`
- Category: Inconsistency
- Description: light graphite `--focus` and `--switch-ring` are `#99999E`, while other accents use alpha `80`. Uncertain: it may be a measured value.
- Proposed Fix: check against the measurement, then add alpha or a comment.
- Proposed Regression/Mutation Test: all normal-contrast accents share the ring alpha, or graphite is a named exception. Mutation: change one alpha.
- Lesson: comment an exception in a regular table.

### SCL-030: Light high contrast keeps shadows
- Severity: P3
- File: `look/tokens.css:540-542` against `560-562`
- Category: Inconsistency
- Description: light high contrast keeps the menu, popover and sheet shadows; dark clears them.
- Proposed Fix: use one policy or comment the difference.
- Proposed Regression/Mutation Test: computed shadow of a menu in both contrast schemes. Mutation: change one token.
- Lesson: review contrast pairs together.

### SCL-031: Invalid cell editor loses its red border when inactive
- Severity: P3
- File: `look/macos.css:136`; `look/controls.css:472`
- Category: Bug
- Description: `:window-inactive textInput.cell-editor:focus` ties with the invalid-focus rule and comes later, so the error mark disappears.
- Proposed Fix: add `:not(.invalid)`.
- Proposed Regression/Mutation Test: a focused invalid editor keeps `--danger` after focus-out. Mutation: remove the `:not`.
- Lesson: window state must not hide validation state.

### SCL-032: Two mechanisms for inactive windows
- Severity: P3
- File: `look/controls.css` (`.segments.inactive`), `look/macos.css:130-163`
- Category: API-Shape
- Description: segments have a class and the rest use `:window-inactive`, so the two can disagree.
- Proposed Fix: drop the class if nothing else needs it.
- Proposed Regression/Mutation Test: segments desaturate with only the pseudo-class. Mutation: remove the segment rule.
- Lesson: remove the old path when a general one arrives.

### SCL-033: A look sheet cites a scratch file
- Severity: P3
- File: `look/controls.css:3`
- Category: Inconsistency
- Description: the header refers to `tmp/t3l-report.md`, which is not a durable source.
- Proposed Fix: cite the spec or a file in `docs/research`.
- Proposed Regression/Mutation Test: lint `src` for `tmp/` references. Mutation: add one.
- Lesson: source comments should cite tracked files.

### SCL-034: Law 013 and its test give different counts
- Severity: P3
- File: `tests/laws-css.test.byn:143`; law 013 text
- Category: Inconsistency
- Description: the law says "pinned at 24"; the test asserts 28.
- Proposed Fix: update the law, or remove the number from it.
- Proposed Regression/Mutation Test: the existing pin is enough once the number has one home. Mutation: add a row; the pin must fail.
- Lesson: keep a count in one place.

### SCL-035: Missing logical shorthands
- Severity: P3
- File: `css/properties.byn:128-138`
- Category: API-Shape
- Description: there is no `border-inline`, `border-block`, `border-inline-width`, `border-block-width`, `row-gap` or `column-gap`, though margin and padding have pairs.
- Proposed Fix: add the border pairs; list the gaps as not supported yet if layout cannot split them.
- Proposed Regression/Mutation Test: expansion of each name, or its "not supported yet" message. Mutation: remove one row.
- Lesson: give sibling property families the same shape.

### SCL-036: Impossible breakpoints and skipped blocks are only partly reported
- Severity: P3
- File: `css/parse.byn:288-291,426-429`
- Category: Inconsistency
- Description: `min` 900 with `max` 600 is not flagged, so its rules can never apply. Declarations inside a block skipped for a bad header get no diagnostic of their own; the header error covers them.
- Proposed Fix: warn when min exceeds max, and say in the header error that the block was skipped.
- Proposed Regression/Mutation Test: one case for each message. Mutation: remove the comparison.
- Lesson: a rule that can never match is a silent drop to its author.

### SCL-037: Scripts disagree on the Bayān version
- Severity: P3
- File: `scripts/check-look.sh`, `scripts/check-style.sh`, `scripts/style-compile.sh`
- Category: Inconsistency
- Description: the "no bayan" messages name 0.5.1 and 0.5.6; `style-compile.sh` does not compare the version with the pin in `scripts/install-bayan.sh`.
- Proposed Fix: print the pin from `install-bayan.sh` in all three.
- Proposed Regression/Mutation Test: lint that no other script contains a literal Bayān version. Mutation: add one.
- Lesson: read a pin; do not copy it.

## Checked and found sound

- Per-corner radii are logical and mirror in RTL (`style/effects.byn:37-47`, repaint at `style/resolver.byn:904`).
- Reduced transparency is handled by `Pipeline.isOpaque` (`style/pipeline.byn:76,205-211`).
- `--scrim-sheet` has values for all four macOS schemes (`look/tokens.css:497,517,536,556`).
- Reduced motion is honoured in `src/kit/ui/control/transition.byn`.
