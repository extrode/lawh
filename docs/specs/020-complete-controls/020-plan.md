# 020 plan — Complete controls
Spec `020-spec.md`, tasks `020-tasks.md`. Evidence `docs/research/native-controls-2026-12-24.md`.

## Shape

A control is a behavior kind, a state struct the kit keeps and a few part nodes, as the grid and the text view are.
`ui.byn` is 6,873 lines, so it gains only the calls, one list per control and one line in each of `route`,
`pointerDown`, `beginFrame` and `forget`. The rest is a file per control in `src/kit/ui/control/`:

| File | Holds | Pure? |
|---|---|---|
| `group.byn` | one Tab stop, the key place, picking (R11): used by choice, choices, tab bar | the moves are |
| `choice.byn` | popup, segments, radios, tabs, several (R20 to R33) | the key tables are |
| `toggle.byn`, `slider.byn` | R34 to R48 | steps, places on the track and keys are |
| `press.byn` | hold and repeat (R15) | the times are |
| `number.byn` | the draft, its reading, the stepper (R49 to R54) | reading and stepping are |
| `search.byn`, `combo.byn` | on `UiField` (R55 to R61) | keys are |
| `popup-list.byn` | the kit's own list in an overlay, in-view rows | |
| `date.byn`, `calendar.byn` | segments; the month (R62 to R69) | keys, typing and the 42 days are |
| `sheet.byn`, `disclosure.byn`, `level.byn` | R70 to R80 | |
| `src/kit/locale/calendars.byn`, `umm-al-qura-gen.byn`, `region-gen.byn`, `digits.byn` | R82 to R85a | all |

Key tables are functions from (key, convention, right to left, state) to what to do, in a union. So every row of the
spec's tables is one test line with no window, and `ui.convention` picks the column.

## Where it touches what is there

- **Own lists (`popup-list.byn`).** `UiList` rows are bound by the app's `IRows` in `uiFrame`. The kit's popup lists
  need rows without the app: `UiList` gains `own`, the item texts; `syncLists` (`ui.byn:5069`) fills those rows itself
  and leaves them out of `binds`, so `ui.frame(to:)` draws them too.
- **Overlays.** `OverlayKind.popover` takes `.modal`'s focus scope and giving back, without its scrim or blocking;
  `menuKey` runs for `.menu` only, as now. `routeOverlay` (`ui.byn:3342`) first offers Esc to the focused control when
  it is inside the top overlay (search text, draft, open list), which answers whether it used it.
- **Scrolling menus (R12).** The items stay nodes. The menu gets a `content` part in a scroll view when `placeOverlay`
  finds it taller than its room; `focus` on an item reveals it. Menus stay whole, not virtual: Dalil's 200-item menu
  costs 16 to 19 ms today (`dalil/work/todo.md:161`), over the 12 ms budget, so a `.popup` choice uses `popup-list`
  and only app menus keep nodes.
- **D7 (R7 to R9).** `StyleRule` (`style/sheet.byn:170`) has no origin, and `append` merges the sheets. It gains
  `isApp`, set by `Styler.appendSheet`. The node table gets two bits, `native` and `custom`. Where the resolver
  applies a rule's `deltas`: on a native node (or a part of one) an app rule's non-layout deltas are skipped and
  noted; on a custom node the kit rule's paint deltas are. The noted (role, property) pairs are kept in a set and
  printed once. `calm` proof: with no app sheet the resolver does the same work as now.
- **Accessibility.** `axTakeAction` (`platform/macos/ax.byn:95`) returns a word and a key; it gains a text for
  `value`. `LawhAxControlElement` is made the way `LawhAxGridElement` is. `Ui.route` sends `ax` events by the key's
  bit 62 to the grid as now, else to the control.
- **Field.** `UiField` serves search, combo and number. It gains an optional `outer` node its events are posted from,
  and `accepts` for the number's characters.
- **View.** Only `bind`, as for the controls there are. `endSheet` is `button`, `cancelButton`, `setDefault` and
  `finish`.

## Order

Most asked for and cheapest first. Each step lands alone, with its tests, its gallery section, its twin control,
goldens and its `View` calls.

| # | Step | Why here | Size |
|---|---|---|---|
| 1 | `v.toggle` and `group.byn` with segments, one and several | Dalil's settings screen builds both by hand (`settings-screen.byn:262-318`) and the gallery's and `api-l1`'s mode buttons are segments | M |
| 2 | Accessibility actions (R17, R18) for button, checkbox and step 1 | Every later control needs them; it is small while there are few | M |
| 3 | `popup-list.byn`, the popup button, scrolling menus | Dalil: three buttons that step through choices (`batch-rename.byn:146-165`), and long folder menus (`todo.md:162`) | M |
| 4 | Radios, menu button, `.tabs` | The same control; little left | S |
| 5 | Sheet and default button | Dalil opens nine `.modal` panels with hand-made button rows; Midad asks in its status bar | M |
| 6 | Search field, `setHint`, `setTip` and tips that follow the language | Dalil's Filter (`calm.byn:106`), settings search, palette; Midad's find | S |
| 7 | D7: native controls take layout only | After there are native controls, before an app has styled them. Its message is loud early | M |
| 8 | Digits, `ICalendarWords`, `Region`; CoreFoundation behind them on macOS | Number and date need them; Dalil's dates are English today (`todo.md:91`) | L |
| 9 | Number field, hold and repeat | Dalil's start number and the missing counter fields (`todo.md:110`); Midad's go to line | M |
| 10 | Slider | Dalil's icon size and image zoom; Midad's text size. Neither asks loudly: keys do it today | M |
| 11 | Level | Dalil's drive bars use progress (`places.byn:1037`) | S |
| 12 | Disclosure, popover on `View` | No app has one by hand | S |
| 13 | Combo box | Midad's font, one day | M |
| 14 | Calendars, then the calendar, then date and time fields | The largest, asked for by neither app but as Dalil's date filter; the arithmetic lands first, alone | L |
| 15 | Document tabs: keys and `View` | Both apps have working bars; the gain is keys and VoiceOver | M |
| 16 | The proof: gallery page, twins, parity, the two examples, `UiFuzz`, benchmarks, the owner's look at the goldens | | M |

Stops that make sense if 0.5 must be shorter: after 7 (what Dalil needs), or after 11 (all but combo, date and tabs).

Time: writing step 1 to 16 is a matter of turns, not days; what costs is the suite (about 3.5 minutes a run,
`for-ai.md` section 2), the native runs, which need the screen, and the owner's looks. No date is given here.

## Risks

| Risk | What we do |
|---|---|
| Drawn popups are cut by a small window | They scroll; question 2. `placeOverlay` is the one place child windows would replace |
| Whose look (question 1) comes back as "make it native" after the goldens | Parts and sizes are tokens, so a macOS sheet replaces a look without code. Ask before step 1's goldens |
| `ax` actions run while the kit's loop waits | They are queued, as the grid's are; never call the program from AppKit |
| Esc goes to the control first: a dialog that must close at once doesn't | Only a control with something to drop takes it, once; tests per control inside each overlay kind |
| The default button changes what Return does in today's dialogs | Only a dialog given one has it |
| `isApp` on every rule slows the resolver or grows the 1,000-rule sheet | One bool; measure `tools/budget` before and after step 7 |
| CoreFoundation formats differ between macOS versions, so text goldens drift | Goldens and tests use `FakeFormats`; a native check compares shapes, not strings |
| CLDR and macOS disagree (SA's calendar) | One table row in the generator with the reason; question 3 |
| Umm al-Qura past 1600 AH or before 1300 | The field stops at the table's ends (R64) |
| A slider's or a number's `f64` prints noise (0.30000000000000004) | Steps are whole numbers `k`; printing rounds to the step's digits; LC tests it |
| Keys on Windows and Linux are read in the source, never felt | Headless now by `ui.convention`; each table is checked by hand in 0.7 and after 1.0 |
| AppKit's radio, popup and combo keys were not measured | Marked **Choice**; the twin's script in step 16 settles them in a key window, with the owner's screen |
| `ui.byn` grows again | A control may add its calls and one list; review refuses logic there |

## Checks that need a screen or a long run

`ui-check-macos.sh`, `driver-check-macos.sh`, `parity-check-macos.sh`, `look-check-macos.sh`, `perf-check.sh`, the
full suite, `check-look.sh --goldens`, `l10n-check.sh`; VoiceOver by hand (0.6).

## Review of this spec (self, 2026-12-24)

Read as someone who has to build it. What would have been guessed, and where it is now said:

| Gap | Now |
|---|---|
| Can the picked item be a disabled one; what `setItems` does to the pick | R20 |
| Which node posts when a control holds a field; what `c.focus` does | R5a |
| Who takes Esc when a search field is in a dialog | R57, plan "Overlays" |
| How a one-line field lets Return through | R73, `setSubmits` |
| How the kit's list gets rows without the app's `IRows` | plan "Own lists" |
| How an app rule is told from the kit's | plan "D7" |
| `settle` for keys with no key-up event | R44 |
| Two-digit years; "no date"; what today is; midnight | R66, R63, R85b |
| Whether the last step may be short | R41 |
| Return on a Linux switch (first written as flipping; GTK binds it to the default button) | R36 |
| ← → in a column of radio buttons (first written as moving; WinUI's do nothing) | R26 |
| → at a date's last segment (first written as stopping; AppKit went on to the first) | R66 |
| AXSheet on something that is no window | R75 |
| Where the choice between Hijri and Gregorian comes from when the sources differ | R85, question 3 |

Still open: the three questions, the speech (R19), and AppKit's keys marked **Choice**.
