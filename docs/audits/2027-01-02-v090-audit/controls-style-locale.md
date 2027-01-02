# Audit v0.9.0: controls, style, CSS, locale, live

Tree: `bf068aa6`. Paths are relative to `src/kit` unless they start with `tests/`, `docs/` or `tools/`; control files named alone are in `ui/control`.

Method: source reading, greps and `git diff 3ee06e83..HEAD`. No build, test or MCP check was run, so **no finding has been reproduced**. The contrast figures in N-01 come from a separate re-implementation of the formulas in `accent.byn`, not from running the kit.

Not read: `grid-geometry`, `grid-order`, `grid-paint`, `grid-window`, `icon`, `canvas`, most `textview-*`, `css/diagnostics.byn`, `ui/style/{forced,native,groups,sheet}`. Of `ui.byn` only excerpts were read.

| Bucket | New | Still open from v0.8.0 | Total |
|---|---|---|---|
| P0 | 0 | 0 | 0 |
| P1 | 0 | 1 (SCL-002, owner decision) | 1 |
| P2 | 6 | 19 | 25 |
| P3 | 11 | 37 | 48 |

## P1

**SCL-002, open owner decision.** The default macOS blue still gets black text: `accentOnColor` (`ui/style/accent.byn:109`) picks the higher contrast, which for `#007AFF` is black. N-01 depends on the outcome.

## P2, new

### N-01 Hovered and pressed accent fills lose text contrast
- Where: `ui/style/accent.byn:188-192`; used at `look/controls.css:83-84` (primary button), `:175-176` (segments), `:847` (menu), `look/macos.css:36` (tabs).
- Root cause: `onAccent` is chosen against `accent` only. Hover and pressed then shift lightness in a direction that depends on `dark`, not on the text colour. In light mode black text sits on a darker fill.
- Effect (contrast with `onAccent`; 4.5 is the target the kit's own test uses):

| Accent, mode | Rest | Hover | Pressed |
|---|---|---|---|
| `#007AFF`, light | 5.23 | 4.18 | 3.34 |
| `#007AFF`, light, increased contrast | 4.65 | 3.70 | 2.94 |
| `#007AFF`, dark | 5.23 | 6.14 | 3.87 |
| `#0078D4`, light | 4.64 | 3.61 | 2.75 |
| `#A550A7`, dark (white text) | 4.88 | 3.96 | 6.45 |

- Fix: shift away from the text colour (lighter under black, darker under white), in both appearances.
- Guard: `tests/audit-style-controls.test.byn:23` checks `selectActive` only. Also assert 4.5 for `onAccent` on `accentHover`, `accentPressed` and `switchOnPressed` wherever text is drawn on them.

### N-02 A date or time field gives assistive apps a stale value while a segment is edited
- Where: `date.byn:836-850` (`uiDateWords`), `:484-485` (draft shown), `:611-615` (Esc).
- Root cause: the text is cached by `value` alone (`saidOf != value`), but it is built by `uiDateText`, which also depends on `typed` and `cleared`.
- Effect: (a) once cached, typed digits and a cleared segment's placeholder are on screen but not in the AX value. (b) If the first read for a value happens during a draft, the draft text is cached, and it stays after Esc because `value` did not change.
- Fix: build `text` from the draft-aware segments on each read, or reset `saidOf` in `uiDateShow`. Keep only `said` (the long date) cached by value.
- Guard: in `tests/control-date.test.byn`, type `1`, read the tree, press Esc, read again; each value equals the segments shown. The current test (`:296`) reads once with no draft.

### N-03 An argument can break out of its bidi isolate
- Where: `locale/text.byn:43-55`; promise at `:6-8`. The pseudo-locale depth count, `locale/pseudo.byn:54-58`, reads the same marks.
- Root cause: the raw value is written between FSI and PDI. A U+2069 in it (a file name or user text) closes the isolate early; a paragraph break ends it too.
- Effect: the rest of the value can reorder the message around it.
- Fix: in `.text` arguments, drop unmatched PDIs and close unmatched isolates and embeddings. Decide separately how to treat line breaks.
- Guard: resolve with `a\u{2069}b`, with an unclosed `\u{2067}`, and with a balanced pair (unchanged). `tests/locale-catalog.test.byn:129` has no such value.

### N-04 Term references are never checked at compile time
- Where: `locale/compile.byn:292-323` (`checkOverlay`); the file does not mention `termRef`. Run time: `locale/catalog.byn:172-182`.
- Root cause: a term is looked up in the same catalog only, and a miss is just a visible mark.
- Effect: a translation using `{ -brand }` without defining it, or with a typo, ships `-brand` between missing marks, with no diagnostic. A term containing `{ $x }` always shows a missing argument, because terms are written with an empty argument list.
- Reach: no `.ftl` in this repo uses a term reference today; this affects apps.
- Fix: error on an unknown term, a term cycle, and a variable inside a term, in both source and overlay.
- Guard: one `tests/l10n-compile.test.byn` case each; that file has no term case.

### N-05 Translations can lose spans and attributes silently
- Where: `locale/compile.byn:292-323`, and `:154` (messages without a value are skipped).
- Root cause: `checkOverlay` compares ids and variables only.
- Effect: a translation that drops or misspells `<link>` loses the link. A missing attribute, or an entry holding only attributes, counts as present.
- Reach: no `.ftl` in this repo uses spans today.
- Fix: error on a span the source lacks; report a source span, attribute or value that is missing.
- Guard: compile cases for a dropped span, an added span, a missing attribute and a missing value.

### N-06 The number shown and its plural form can disagree
- Where: shown by `locale/formats.byn:261` and `platform/macos/formats.byn:299-303`; plural picked from the raw text at `locale/catalog.byn:219`.
- Root cause: the plural rule sees "1.0" (`other` in English), while the formatter drops the zero.
- Effect: `Arg.decimal` "1.0" gives "1 files". The macOS control formatter keeps fraction digits (`platform/macos/control-formats.byn:285-293`), as does Windows for controls (`platform/windows/formats.byn:534`), so the fake used in tests differs from native. The header at `locale/formats.byn:8` says visible digits are kept, yet `tests/locale-formats.test.byn:21` pins "1.0" as "1".
- Fix: choose one rule. Simplest: the fake and the macOS user formatter keep up to three given fraction digits. Windows drops zeros for user texts on purpose (`isUsers ? 0`), so include it in the decision. Otherwise, pick the plural from the rounded, shown digits.
- Guard: resolve an English `one`/`other` message with "1", "1.0" and "1.50"; the word must match the digits shown.

## P2, still open from v0.8.0

Basis R: re-read in this audit. Basis D: the cited file, or the cited part of it, is unchanged since the v0.8.0 audit. Fixes and guards are as in `docs/audits/2027-01-02-v080-audit/`.

| ID | Current location | Issue | Basis |
|---|---|---|---|
| CW-03 | `tests/control-grid-select.test.byn:504` | Model test never mixes header selection with extension. `tests/audit-style-controls.test.byn:148` now covers part of it. | D |
| CW-07 | `command.byn:60-71` | A newly added command marks nothing changed, so a late menu item stays disabled. | R |
| CW-08 | `grid-edit.byn:174`, `:275` | IME text cannot start a cell edit, and is not held while the editor opens. | R |
| CW-09 | `field.byn:444-448`, `act.byn:122-135` | AX value includes marked text; AX selection does not. | R |
| CW-10 | `textview-input.byn:253` | Control-click on macOS opens no context menu in a text view; grids do (`ui.byn:6462`). | R |
| CW-11 | `popup.byn:219-230`, `:247-262` | Type-ahead differs between a closed and an open popup. | R |
| SCL-004 | `css/values.byn:53-85` | Pairwise token choice can reject every definition. | R |
| SCL-005 | `ui/style/dump.byn:192-208` | Dump omits `text-overflow`. | D |
| SCL-007 | `css/values.byn:1094-1133`, `:1176` on | Repeated shorthand parts overwrite silently. | D |
| SCL-008 | `css/values.byn:402-441` | Out-of-range values compile. | D |
| SCL-009 | `css/values.byn:336-338`, `:926-930` | `font-family: inherit` becomes a font name. | D |
| SCL-010 | `tests/laws-css.test.byn:24-71` | The L012 test cannot see these drops. | D |
| SCL-011 | `css/properties.byn:141-163` | Physical properties with no logical replacement named. | D |
| SCL-012 | `css/values.byn:1091-1093` | A side border shorthand recolours all edges. | D |
| SCL-013 | `look/macos.css:10`, `:168` | Destructive primary button has no edge in high contrast. | D |
| SCL-014 | `look/macos.css:144-146` | Switch knob turns gray in an inactive window. | D |
| SCL-015 | `look/controls.css:990`, `:992` | Compact density breaks multi-line fields and special buttons. | D |
| SCL-016 | `look/tokens.css:137-145` | Compact tokens unused; compact untested. | D |
| SCL-017 | `css/values.byn:152-167`, `look/tokens.css:646-675` | Text-view selection and grid cursor ignore the accent. | D |

Fixed since v0.8.0, by reading the diff and the guard names: SCL-001, SCL-003, SCL-006, CW-01, CW-02, CW-04, CW-05, CW-06, CW-29. N-01 is the part of SCL-001's contrast rule that its fix did not reach.

## P3, new

| ID | Where | Root cause and effect | Fix and guard |
|---|---|---|---|
| N-07 | `locale/catalog.byn:89-90`, `:163-164` | String-literal escapes are written raw, so `{ "\u00A0" }` shows the escape. Documented at `:19`, but not diagnosed. | Decode, or error in compile. Guard: a compile case. |
| N-08 | `locale/fluent.byn:260-287` | A UTF-8 BOM is not skipped, so the first entry is an error and is dropped. | Skip it at offset 0. Guard: parse a BOM file with one message. |
| N-09 | `locale/text.byn:132`, `:145`; pseudo test at `:118-119`, `:149-150` | `Locale.system` compares tags by case only and keeps `source` as given, so `pt_BR` does not match `pt-BR`. The pseudo test is duplicated and needs a hyphen. | Normalise with `LocaleTag` once. Guard: `pt_BR` and `en_XA` inputs. |
| N-10 | `locale/tag.byn:171-177` | `tagWords` ignores its `sep` argument and splits on `-`. | Use `sep`, or remove the parameter. Guard: one call with another separator. |
| N-11 | `locale/pseudo.byn:48`, `:69` | The RTL mark and override are not restarted after a newline, so later paragraphs do not test RTL. | Restart per paragraph. Guard: a two-line ar-XB message. |
| N-12 | `locale/formats.byn:266` | The fake always gives two currency digits, so JPY differs from native. | Use the currency's digit count. Guard: JPY in `tests/locale-formats.test.byn`. |
| N-13 | `locale/compile.byn:292-323` | A plural select lacking categories its language needs (Arabic `few`, `many`) is not reported. | Report the missing categories. Guard: an Arabic overlay with `one` and `other` only. |
| N-14 | `live/wire.byn:217-221`; promise at `:9-12` | Shadow, backdrop, corner and transition values accept any text, so a malformed delta is taken and then tolerated at paint. | Validate by kind, or correct the header. Guard: a malformed shadow delta is refused. |
| N-15 | `live/wire.byn:37`, `:177`, `:183` | The vocabulary hash takes `GuardKind` twice and never the accent slots. `liveAccentSlots = 14` is a hand copy, so renumbered slots pass the handshake. | Hash the slot names once; drop the repeat. Guard: the limit equals the slot count. |
| N-16 | `textview-input.byn:85-91` | `uiInputNoted` ignores `.marked` and `.commit`. A menu opened in the same frame, after a click and then IME input, counts as opened by pointer. | Count both as key input. Guard: extend the CW-06 test with a commit. |
| N-17 | `textview-input.byn:25-46`, `:52-82` | Events a text view uses return before `Ui.handle`, so they skip its budget report and handler trace (`ui.byn:6155-6171`). Slow text input is not reported. | Open the span in `uiHandle`, or document the gap. Guard: a used key yields one handler trace. |

## P3, still open from v0.8.0

- Re-read and present: CW-15 (`grid-edit.byn:651`), CW-16 (`number.byn:246`), CW-17 (`calendar.byn:438-450`), CW-18 (`tab-bar.byn:50-74`), CW-19 (`grid-select.byn:280`), CW-20 (`grid-input.byn:134`), CW-23 (`field.byn:438`).
- Not individually re-read; no change found in the diff that addresses them: CW-12, CW-13, CW-14, CW-21, CW-22, CW-24 to CW-28, SCL-018 to SCL-037. Lines cited in v0.8.0 have moved by a few in `ui.byn`, `grid-header.byn` and `css/values.byn` after line 1092.

## Read and found sound

- `grid-tsv.byn`: quoting, CRLF, trailing tab, hidden columns and group rows.
- `grid-access.byn`: one focused element, and acts refused when disabled or behind a dialog.
- `image-load.byn`: replaced, cancelled and failed loads, and picture ownership.
- `calendar.byn`: RTL arrow keys, limits, and month and year steps.
- `live/wire.byn`: bounds, NaN and accent slot range on read.
