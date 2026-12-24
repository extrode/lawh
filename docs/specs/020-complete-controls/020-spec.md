# 020 — Complete controls (0.5)
Status: draft (2026-12-24); nothing built. Plan `020-plan.md`, tasks `020-tasks.md`.
Created: 2026-12-24

Evidence: `docs/research/native-controls-2026-12-24.md` (AppKit measured, WinUI and GTK read in their source), called
**[N]** below. **[H]** is Apple's Human Interface Guidelines, the page of the control's name. **[W]** and **[G]** are the WinUI 3
and GTK 4 sources listed in [N], **[A]** the W3C ARIA Authoring Practices pattern of the control's name. **Choice** marks what no
source settles and this spec decides.

## Problem

An app that needs a switch, a choice of three or a date builds it from buttons. Dalil's settings screen makes each switch from a
button, a hidden label and a "knob" row, and each choice from three buttons in a row it colors itself
(`dalil/src/window/settings-screen.byn:262-318`). Its batch rename steps through name formats and letter cases with a button whose
words change at each press (`batch-rename.byn:146-165`), since there is no popup button. None of them say to VoiceOver what they are.

## Outcome

Each standard control of a desktop app is one call, keeps the user's platform's keys, says what it is, works in Arabic, and is
tested without a window. The set is closed: what is left out is listed with the reason.

## What there is, and what is missing

| Control | In the kit today | 0.5 |
|---|---|---|
| Label, button, checkbox, field, text area, list, grid, icon, image, canvas, scroll, split, progress, spinner, status bar | `Ui` and `View` (019 R7b) | nothing |
| Dialog | `Ui.overlay(…, as: .modal)`, `v.beginDialog` | a default button, button order, the sheet (R70) |
| Menu | drawn and native (`Ui.overlay(as: .menu)`, `popUpMenu`), type-select (`ui.byn:3310`) | scrolls when too tall (R12) |
| Tooltip | `Ui.setTooltip` (011 R21) | on `Controls`; follows a change of language (R81) |
| Tab bar for documents | `Ui.tabBar` (011 R22), pointer only: its node has no behavior, so no key reaches it (`ui.byn:2767`) | keys, `View` (R78) |
| Search field | only its accessibility flag (`AxCaps.search`, `node/ax.byn:118`) | R55 |
| Combo box, slider, switch, radio button | only roles (`node/node.byn:15-40`) | R20 to R60 |
| Popup button, segments, number field, date, time, calendar, disclosure, level, popover | nothing | R20 to R80 |
| Pull-down button | `v.button` with `v.beginMenu` | its mark and role (R30) |

The native twins (`native-twins/macos/`) hold none of the new ones.

**Against the platforms.** Every control of [H]'s "Selection and input", "Status" and "Menus and actions" that a macOS app can
use is above or here:

| Left out | Why |
|---|---|
| Color well, image well, path control, token field, rating (HIG) | One kind of app each. Dalil's path bar is its own already. A color well opens the system's panel; add it when an app asks |
| Standalone stepper (HIG) | Shows no value, so [H] always puts a field beside it. The number field has both (WinUI `NumberBox` and GTK `SpinButton` made the same choice) |
| Circular slider, two-thumb slider, vertical slider | No app needs one; WinUI and GTK have no circular one |
| Three-state checkbox | A gap in `Ui.checkbox`, not a new control: `work/todo.md` |
| Link (WinUI, GTK) | Not in the HIG; needs `text-decoration` in the style compiler. 011 T35 keeps it |
| Toolbar, tree (011 R7) | A toolbar is a row with commands; the grid has tree rows. Neither is asked for |
| Date range, clock face, week numbers | Later, on the calendar of R62 |
| Expressions in a number field (WinUI) | `AcceptsExpression` is off by default there too |
| Recent searches in a search field | The app's data; a popover (R14) can show them |
| Banner, toast, avatar, carousel (libadwaita); info bar, teaching tip, person picture (WinUI) | Not in the HIG; a column with a class does them |

## Shared requirements

### What a control is
- R1 A new control is `Ui` calls (made, read, set), a `View` call that takes its action, a handle type of its own and `Controls`
  calls, in the forms of 019 R4 to R7. "The API" below lists all of them; the listing compiles.
- R2 A control's value belongs to the control, as a checkbox's tick does: the user's change is in it before its event comes, and
  the app may set another. Setting the value it has is a compare and nothing else (019 R12). A setter posts nothing.
- R3 Events go through the one queue as `control` events from the control's node (011 R7a). `change` comes when the user changed
  the value; `settle` when a slider's thumb is let go. Where the value is a number, `x` holds it. The rest is read from the control.
- R4 A value given by code is brought into range, never refused: below the lowest is the lowest, NaN is the lowest, an index past the
  items is none (-1). With `high < low`, `high` is taken as `low`. Making a control can't fail.
- R5 A disabled control takes no focus, key, press or accessibility action; its value can still be set. One disabled under a held
  press drops the press and posts nothing.
- R6 Every shown or spoken word is a `Text`, resolved again when the language changes (L027): items, names, tips and the kit's own
  words ("Clear", "Next month"), which are catalog messages in `src/kit/locales/` with Arabic (list in R91).

### Look (decision 013 D7)
- R7 The new controls are **native**: they look as the kit's sheet says, and an app's sheet (`Ui.addSheet`) may set only their layout:
  `inline-size`, `block-size`, their `min-` and `max-` forms, `margin-*`, `align-self`, `flex-*` and `order`-like placement. Any
  other property an app rule sets on a native control or a part of it is dropped, and said once per control kind and property on
  stderr (`lawh: slider: background-color is not the app's to set; use setCustom`). A whole look (`Ui.setSheet`) is a kit sheet and is not
  held to this.
- R8 Height is held to the control's range at run time: `min` and `max` come from the kit's sheet as custom layout limits per control
  (`min-block-size`, `max-block-size` in the kit's rule), which an app rule can't widen. Width has a lowest only.
- R9 `c.setCustom(control, to: true)` makes a control lookless: the kit's rules for its fill, border, radius and color no longer reach
  it or its parts, and the app's rules may set anything. Its keys, focus, value and accessibility stay (L023).
  Controls from before 0.5 (button, checkbox, field) are not made native here, since both apps restyle them; that waits for the
  one rename (0.9).
- R10 The parts are nodes with `::part(name)`, never drawn by the app. Values from the design language (011) are used as they are:
  fills, borders, focus ring, disabled, type, `size-control` 28 and 24. The new tokens are in R90. No control needs a shadow, a
  gradient or a transition. States change at once, so reduced motion changes nothing.

### Groups, popups, presses
- R11 A control of several items is one stop for Tab. Tab goes to the picked item, else the first enabled one. The kit keeps which
  item has the key place; coming back by Tab goes to the picked item again.
- R12 A menu taller than the room above and below its anchor scrolls: by wheel, by the arrows (the highlighted item is brought in
  view), and while the pointer rests on its first or last visible row when more is hidden there. The app does nothing for it. This is
  also Dalil's ask (`dalil/work/todo.md:162`).
- R13 A control's own list or calendar opens in the window's overlay layer: below the control, start edges aligned, at least as wide,
  above when there is no room below. It closes at Esc, a press outside, focus leaving the window, the control disabled, hidden or
  removed. The press that closes it does nothing else (as `routeOverlay` does today). An item too long is cut with "…".
- R14 `OverlayKind` gains `popover`: it holds any controls, takes the focus when it opens (its first control) and gives it back when it
  closes (L026), lets Tab go round inside it, and leaves the window usable: a press outside closes it. `v.beginPopover(anchor, for:)`
  is its `View` call. The calendar popup and the combo box's list are built on it.
- R15 A held stepper arrow repeats: at once, after 500 ms, then every 100 ms (AppKit's own times [N]; GTK 500 and 50 ms), by
  `Platform.wakeIn`, so an idle window has no timer. It stops at release, at the end of the range, when the pointer leaves the
  arrow (and goes on when it comes back), and when the window loses focus.
- R16 The wheel changes no control's value, whatever has the focus: it scrolls the page. **Choice:** WinUI and GTK let it change a focused
  number; a scrolled form that changes its own numbers is worse.

### Accessibility
- R17 An assistive app can act on a control. A `control` element (`LawhAxControlElement`, beside `LawhAxGridElement`,
  `platform/macos/ax.byn:50`) answers `AXPress`, `AXIncrement`, `AXDecrement`, `AXShowMenu` and a set `AXValue`, as its node says it can. Each
  is queued as an `ax` event (`press`, `increment`, `decrement`, `menu`, `value` with the text in `text`) with the node's key, and
  does what the key or press does, posting the same `change`. Today only grid rows and text views take actions (`ui.byn:3926`).
- R18 `AxCaps` gains `actions` (a set of the five) and `spoken: string?`, the value as said (AXValueDescription): "50%", "21 Rajab
  1448". `MacRole` gives the roles and subroles of [N]; `Role` gains `popupButton`, `menuButton`, `radioGroup`, `stepper`, `searchField`,
  `dateField`, `disclosure`, `level` and `popover`. A role is only added, never renumbered.
- R19 "VoiceOver says" below is what VoiceOver should say from role, name and value in English, name first. **Not heard yet**: [N] measured
  the attributes, not the speech. 0.6 hears each; a difference is fixed there.

## Choosing one: popup button, segments, radio buttons, tabs

One control, `Choice`, with four looks. The value is an index; -1 is none.

| Style | Use it for | Use another when |
|---|---|---|
| `.popup` | 4 to about 15 exclusive items, or little room [H] | All should be seen at once: radio buttons. The user may type another: a combo box. Items do things: a menu button |
| `.segments` | 2 to 5 short, close choices that act at once: a view, an alignment [H] | More than 7, or long words: a popup |
| `.radios` | 2 to 5 choices with longer words in a form or sheet | On or off: a checkbox or switch |
| `.tabs` | Up to 6 panes of one window part [H] | Documents the user opens and closes: `v.tabs` |

- R20 Item text is set with `c.setItems`; the picked **index** stays if it is still in range, else it becomes -1. With equal texts it is a compare.
  `c.setItemEnabled` turns one off: keys, type-select and presses pass over it. A disabled item may still be the picked one.
- R21 The user can't get back to none. An action comes only when the index changes; picking the picked item closes a popup and posts nothing.
- R22 With `.tabs` the app shows the pane of `c.picked(choice)` with `setShown` in `refresh`; hidden panes keep their state (019 R4b).

**Parts.** The node has class `popup`, `segments`, `radios` or `tabs`.
- `.popup`: `label` (the picked item, `min-inline-size` of the widest item, so the button doesn't change width), `chevron` (up and down, on
  macOS; down elsewhere). Its list is a `menu` overlay whose items have the tick lead they have today.
- `.segments`: `segment` for each, of equal width, holding `label`; the picked one has `:selected`. A 1 px `border-subtle` line between two
  that are not picked.
- `.radios`: `radio` for each, holding `ring-area` > `circle` (16) > `dot` (6, shown when `:checked`), then `label`; one below the other, gap
  `space-3`. Look as the checkbox's table (011 design language 5.3), round.
- `.tabs`: `tab` for each, holding `label`; the picked one has `:selected` and a 2 px `accent` line at its end edge.

**States.** rest, hover, pressed, focus-visible (the ring round the item with the key place; round the whole popup button), disabled
(whole or one item), and for a popup expanded. In a window without focus the picked segment is `select-inactive`.

### Keys
- R23 Popup, closed:

| Key | macOS | Windows | Linux |
|---|---|---|---|
| Space | opens | opens [W] | opens |
| Return | goes on to the default button | opens [W] | opens |
| ↑ ↓ | opens [Choice, as NSPopUpButton is known to] | picks the one before or after, closed [W] | goes on |
| ⌥↓ ⌥↑ | opens | opens [W] | goes on |
| F4 | goes on | opens [W] | goes on |
| Home, End | goes on | picks the first, last [W] | goes on |
| A letter | goes on | picks the next item that starts so [W] | goes on |

- R24 Popup, open (all): the picked item is highlighted at first; ↑ ↓ move without wrapping, Home and End go to the ends, letters
  type-select (`menuKey`), Return and Space pick and close, Esc closes and changes nothing, Tab closes and changes nothing (Windows: and moves on [W]).
  On Windows F4, Alt+↑ and Alt+↓ close too [W].
- R25 Segments and tabs:

| Key | macOS [N] | Windows (`SelectorBar`, `docs …/selector-bar`) | Linux (`AdwToggleGroup` [G]) |
|---|---|---|---|
| ← → | move the key place, wrapping | move and pick, no wrapping | move the key place, no wrapping |
| Space | picks | picks | picks |
| Return | goes on | goes on | picks |

  Home and End go on everywhere. For `.tabs`, ← → move and pick on every system, as ARIA's tabs do; on Linux Home and End also go to the
  first and last tab (`GtkNotebook`). ⌃⇥ stays the app's (`ui.byn:3995`).
- R26 Radio buttons (all systems): ↑ ↓ ← → move and pick, not wrapping, passing over disabled ones; Space picks the focused one when none is
  picked. WinUI and GTK do this; on macOS it is a **Choice** ([N] couldn't show AppKit's). On Windows Ctrl+arrow moves without picking [W].
- R27 **Pointer.** Segments, radios and tabs pick at release over the pressed item, as a button; sliding off cancels. A popup opens at
  press; a release over an item after 200 ms or more picks it, so press-drag-release works in one move, and a quick click leaves it open.
  Placement on macOS: the picked item over the button, as an NSPopUpButton; else R13's rule. A radio's label is part of its target.
- R28 **Right to left.** Segments and tabs run from the right; ← goes to the item at the left on screen, so to the next one [N]. In radios the
  circle is at the right, and ← → go by order: ← next, → before. The popup's chevron is at the left.
- R29 **Accessibility.**

| Style | Role | Items | VoiceOver says |
|---|---|---|---|
| popup | AXPopUpButton, value the picked text, AXPress and AXShowMenu | a menu with ticks | "Theme, Dark, pop up button" |
| segments | AXRadioGroup | AXRadioButton/AXSegment, value 0 or 1, place in the group, AXPress | "Dark, selected, radio button, 2 of 3, Theme, radio group" |
| radios | AXRadioGroup | AXRadioButton, the same | the same |
| tabs | AXTabGroup | AXRadioButton/AXTabButton | "General, selected, tab, 1 of 4" |

  UIA: ComboBox with ExpandCollapse and Value; RadioButton and TabItem with SelectionItem.
- R30 **Pull-down button.** `v.menuButton(words, for:)` is a button with a down chevron (part `chevron`) and role AXMenuButton with
  AXShowMenu. Pressing it asks for its action **at press**, and the app opens a menu with `v.beginMenu(from:)`; ↓ and ⌥↓ do the same as Space.
  UIA: Button with ExpandCollapse. Use it for a set of commands; its words don't change with what is picked.

**Tests.** `control-choice`: each table row as a script, on each `Convention`; disabled items; set items under a pick; press-drag-release. `look-goldens`:
each style in light, dark and high contrast, all states; one right to left. `ui-parity`: the four twins' roles.

## Choosing several: joined buttons that stay down

- R31 `Choices` is the segments look where each item is on or off by itself: Bold, Italic, Underline [H]. For choices in a form, use
  checkboxes. `c.isPicked(choices, at:)` reads one; the action comes at each flip and `x` is the item's index.
- R32 Parts and states as `.segments`, class `segments several`. Keys: ← → move the key place, wrapping on macOS only; Space flips [N]; Return
  flips on Linux [G]. RTL and pointer as segments.
- R33 Role AXGroup with AXCheckBox/AXSegment items, value 0 or 1, AXPress [N]. Says "Bold, checked, checkbox". UIA: Button with Toggle.
- **Tests.** `control-choices`: flips by key, press and `ax press`; the key place is kept apart from what is on.

## Switch: `v.toggle`

(`switch` is a word of Bayān, so the call is `toggle`.)

- R34 For a setting that acts at once, beside its label in a row of a settings list [H]. In a form that is sent as a whole, and for
  many options one below the other, use a checkbox. It shows no words, so its name is required; put a label before it.
- R35 Parts: `track` (38 by 22, `radius-full`), `knob` (18, 2 from the edge). Off: `track` color with a `border-control` border, knob `text-secondary`; on:
  `accent`, knob `on-accent`. The place of the knob tells on from off without color. States: rest, hover, pressed, focus-visible (ring round the
  track), disabled, each on and off.
- R36 Keys:

| Key | macOS [N] | Windows [W] | Linux |
|---|---|---|---|
| Space | flips | flips | flips |
| Return | goes on | goes on | flips (window activation, `gtkwindow.c:1338-1341`) |
| → / ← | on / off | on / off | go on |
| ↑, End / ↓, Home | go on | on / off | go on |

  A key that asks for the state it has does nothing and is used.
- R37 A click flips. A drag moves the knob along and flips on release past the middle, else goes back; a drag of under 3 points is a click.
- R38 Right to left: off is at the right, on at the left; ← is on [W]. AppKit's own is not measured.
- R39 Role AXButton/AXSwitch [N] (today's `MacRole` gives AXCheckBox, `node/ax.byn:196`: change it), value 0 or 1, AXPress. Says "Wi-Fi, on, switch".
  UIA: Button with Toggle.
- **Tests.** `control-toggle`: the key table; drag past, short of and back over the middle; RTL; an equal set marks nothing.

## Slider: `v.slider`

- R40 For a value whose place in a range matters more than its digits: zoom, volume, size. When the user has a number in mind, use a number field;
  for a wide range, put one beside it [H]. For moving a pane, use a split; to show a value, a level.
- R41 With `step` 0 the value is any in the range; else it is `low + k·step`, computed from the whole `k`, so 0.1 steps don't drift, and
  rounded to the step's own digits. `low` and `high` can always be reached, the last step being shorter when `step` doesn't divide the range.
  `marks` (0 or 2 and up) draws that many evenly spaced ticks; it doesn't change where the value may stop.
- R42 `change` comes at each value the user passes through (live, [H]), and `settle` once when the thumb is let go or a key is up: for work too heavy to do
  live. Moves within one step post nothing. What `refresh` sets during a drag shows at once and does not end the drag.
- R43 Parts: `track` (4 high, `track` color), `fill` (from the start edge to the thumb, `accent`), `thumb` (16 round, `fill-neutral`, 1 px `border-control`),
  `mark` (1 by 6, below the track). The thumb's center goes from 8 points inside one end to 8 inside the other. States: rest, hover (thumb),
  pressed, focus-visible (ring round the thumb), disabled. Smallest width 64.
- R44 Keys. A "small" step is `step`, or a twentieth of the range when it is 0 [N]; a "page" is a tenth of the range, at least one step.

| Key | macOS [N] | Windows [W] | Linux [G] |
|---|---|---|---|
| → ← | small, by side | small, by side | small, by side |
| ↑ ↓ | small up, down | small up, down | small up, down |
| Page Up, Page Down | to the highest, the lowest | go on | page up, down |
| Home, End | go on | lowest, highest | lowest, highest |
| Ctrl + arrow | go on | as without | page |
| + − | go on | go on | small up, down |

  Key repeat is the system's; `settle` comes 500 ms after the last key, by `wakeIn`, or when the focus leaves. (`PlatformEvent` has no key-up.)
- R45 Pointer: a press on the thumb takes hold where it is; a press on the track moves the thumb's center there and takes hold. The drag goes on
  outside the control. Esc during a drag puts the old value back and posts one `change` and `settle`. (GTK pages at a track press; one rule is kept, **Choice**.)
- R46 Right to left: lowest at the right; ← makes it larger, → smaller, as measured in AppKit and read in WinUI; ↑ ↓, Home and End don't turn.
- R47 Role AXSlider, value, lowest and highest, AXIncrement and AXDecrement by a small step, settable value. `spoken` is the number in the format
  locale with the step's digits; the app can give its own with `c.setSpoken(slider, to: Msg.percent(…))`. Says "Zoom, 1.5, slider". UIA: Slider with RangeValue.
- R48 The value's numbers are never drawn by the control; a label beside it is the app's.
- **Tests.** `control-slider`: the key table, both directions; 1,000 random drags end on a step in range; `low + k·step` for 0.1 over 0 to 100 prints one digit;
  Esc; one `settle` per hold; a drag repaints only thumb and fill (`frameDamage`). Goldens: ends, middle, marks, states, RTL.

## Number field: `v.number`

- R49 A number that is typed, with small arrows to step it. For a position in a range, a slider; for a number that is a name (a year in a file
  name, a phone number), a plain field.
- R50 The value is an `f64` of `places` fraction digits (0 to 9), in range. What is typed is a draft until Return, Tab, a step or focus leaving takes it:
  then it is read, brought into range, written back in the locale's form, and `change` comes if the value differs. A draft that is no number goes
  back to the last value. Esc drops the draft and is used; with no draft it goes on.
- R51 Shown and read in the format locale: digits, grouping, decimal mark, minus. Read also: ASCII, Arabic-Indic (٠) and Persian (۰) digits in any
  locale, the ASCII `-` and U+2212, grouping marks anywhere before the decimal mark; "." and "٫" as decimal marks where "." doesn't group. Other
  characters can't be typed. While the field has focus grouping marks are not shown, so the caret steps through digits only.
- R52 Parts: `field` (a text field with its parts), `stepper` with `up` and `down` (each with an icon). On macOS the stepper is a separate 13 by 22 block 4 points after the field;
  elsewhere the arrows are inside the field's border at its end (WinUI inline, GTK). States: the field's and the button's; `up` is disabled at the highest, `down` at the
  lowest. `arrows: false` leaves the stepper out, not the keys.
- R53 Keys: the field's own, and

| Key | macOS | Windows [W] | Linux [G] |
|---|---|---|---|
| ↑ ↓ | a step (**Choice**: AppKit's field does nothing, its stepper does [N]) | a step | a step |
| ⌥↑ ⌥↓ | ten steps (**Choice**) | go on | go on |
| Page Up, Page Down | go on | ten steps (`LargeChange`) | ten steps |
| Ctrl + Home, End | go on | text keys | lowest, highest |

  A step starts from the draft when it reads as a number, goes to `value ± step` (not to a grid) and stops at the ends. The new text is selected on Windows
  and Linux, the caret goes to its end on macOS. The arrows are not a Tab stop. Shift-click on an arrow goes ten steps ([H], macOS).
- R54 Right to left: the arrows are at the left of the field; the digits keep their order. Role: the field AXTextField with the number's text and `AxCaps.range`;
  the stepper AXIncrementor with AXIncrement and AXDecrement [N], left out of UIA, where the whole is a Spinner with RangeValue and Value.
  Says "Copies, 3, text field", then "Copies, 3, stepper".
- **Tests.** `control-number`: "١٢٫٥", "12,5" in `de`, "1,234.5" in `en`, "-", "", "1e5", 400 digits; every exit (Return, Tab, press elsewhere, dialog closed) takes the
  draft once; hold and repeat with a held clock; read(write(x)) = x for each locale over random values (a law, below).

## Search field: `v.search`

- R55 A field to filter or find [H]. It returns a `Field`, so `c.text`, `c.fill`, `c.setLead` and `submit:` work as on any (019 R16b). `for:` comes at
  every change; an app that searches slowly starts a `Jobs` that replaces the last one (019 R17), so the field needs no delay.
- R56 Parts: the field's, and `magnifier` before the text (no target), `clear` after it: a round × shown while there is text, a press on it empties the
  field, posts `change` and keeps the focus. `radius-full` on macOS, `radius-md` elsewhere. Its placeholder is "Search" unless `c.setHint` gives another.
- R57 Keys: the field's. Esc with text empties it and posts `change`, and is used, also inside a dialog or popover: the overlay closes at the next Esc.
  Without text Esc goes on. This needs `routeOverlay` (`ui.byn:3344`) to ask the focused control first; a combo box's open list (R59) and a number's draft (R50) use the same
  door. On Windows and Linux ↓ goes on to the led list. (Esc emptying is AppKit's and WinUI's `AutoSuggestBox` restores the typed text; GTK posts `stop-search` [G].)
- R58 Right to left: the magnifier at the right, × at the left. Role AXTextField/AXSearchField [N], × a button named "Clear" for the pointer and VoiceOver, not a Tab stop.
  Says "Files, search text field". UIA: Edit with Value.
- **Tests.** `control-search`: Esc twice in a dialog; × keeps focus; leading a list still works; `script`-mixed text; goldens empty, typed, focused, disabled, RTL.

## Combo box: `v.combo`

- R59 Text with a list of likely answers, where another is fine: a font, a size, a server. If only the items count, use a popup button; if there are thousands to
  search, a search field that leads a list. The value is the text: `c.text(combo.field)`. `for:` comes at every change of it, by typing or by picking;
  `submit:` at Return with the list closed.
- R60 The list shows the items as given, not filtered. Typing opens nothing by itself; when the list is open the first item that starts with the text (case and
  marks folded as in `Collator`) is highlighted and brought in view. An app that suggests as the user types gives new items with `c.setItems`, and
  `c.openItems(combo)` shows them. The list holds rows for what is in view only (R8 of 011), so 10,000 fonts cost as 10.

| Key | macOS (**Choice** where [N] is silent) | Windows [W] | Linux |
|---|---|---|---|
| ↓, ⌥↓ | opens | opens, also ↑ | opens |
| F4 | goes on | opens, closes | goes on |
| Open: ↑ ↓ | highlight, the text stays | highlight and fill the text | highlight, the text stays |
| Open: Return | takes the item, closes | takes, closes | takes, closes |
| Open: Esc | closes, the text as typed | closes, the text as before opening | closes, as typed |
| Open: Tab | takes the highlighted item if an arrow put it there, closes, goes on | takes, goes on | closes, goes on |

  All text keys stay the field's: ← → Home End, ⌘A, the input method. While text is being composed the arrows and Return are the input method's. Nothing is completed inside the field
  (`NSComboBox.completes` is false by default [N]).
- R61 Parts: `field`, `button` with `chevron`, and the popover `list` with `item`, at most 10 high, then it scrolls. Pointer: the button toggles the list and focuses the
  field; a press on an item takes it. States: the field's, and expanded. RTL: the button at the left; the list's text aligns by the window's direction. Role AXComboBox, value the text, `expanded`,
  AXShowMenu and AXConfirm; the list AXList, each item with its place. The highlighted item is announced as it changes. Says "Font, Menlo, combo box". UIA: ComboBox with ExpandCollapse and Value.
- **Tests.** `control-combo`: the table on each `Convention`; 10,000 items make at most the rows in view; `setItems` while open keeps the highlight by text; composing with the list open;
  removing it while open closes the list.

## Date, time and calendar: `v.date`, `v.time`, `v.calendar`

- R62 `v.date` is a field for a day the user knows; its popup is the calendar. `v.calendar` shows the month always, for picking by weekday. `v.time` is
  hours and minutes. A moment is a date and a time side by side, and its time zone is the app's. For "in the last week", use a popup button of words.
- R63 The value is a `CalendarDate`, always Gregorian (`locale/formats.byn:21`), whatever calendar is shown; a time is a `ClockTime`, 0 to 23 hours. A day that doesn't
  exist (31 February) is brought to its month's last. Days outside `first … last` can't be picked: arrows stop there, typing is brought in.
- R64 The **calendar** is `kind`, else the format locale's (R85). Umm al-Qura is a table of month lengths for 1300 to 1600 AH (ICU's
  `UMALQURA_MONTHLENGTH`, Unicode license); a field in it keeps to 1882-11-12 … 2174-11-25. In the calendar grid a Hijri month shows the Gregorian day small under each number when
  `kind` is `ummAlQura`, and the header shows both months. **Choice**, common in Saudi calendars; not sourced.
- R65 **Field parts**: one `segment` for each number, `literal` for what is between, in the order and with the marks of the locale's numeric date; `button` with a calendar icon.
  Segments show two digits for day and month and four for the year; the era is never shown, but read out. The time field has `hour`, `minute`, `second` if asked, and `dayPeriod` where the
  clock is 12-hour. The order on screen is what the bidi algorithm gives the whole formatted text, so an Arabic date starts at the right and a Hebrew one, which has no
  direction marks, at the left.
- R66 **Field keys**, one table for the three systems but where said. WinUI's date picker has no text field, so the source is AppKit [N] and the Win32 date picker
  (learn.microsoft.com, "Date and Time Picker"); GTK has none and follows Windows.

| Key | Does |
|---|---|
| ← → | the segment at that side; stops at the ends (macOS, Linux), wraps (Windows) |
| ↑ ↓ | one more, one less. Day 31 up is 1 of the same month; month carries into the year and keeps the day in range (31 January up is 29 February 2024 [N]); hour and minute wrap within the day and hour |
| Home, End | Windows, Linux: the segment's lowest, highest; macOS: go on |
| 0–9, ٠–٩, ۰–۹ | types into the segment; a digit that can't be followed by another moves to the next segment |
| Backspace | clears the segment to its placeholder ("dd") until something is typed; leaving it so puts the value back |
| the literal, "/", "-", "." | the next segment |
| a, p, ص, م | in `dayPeriod`: that half |
| ⌥↓ (all), F4 (Windows) | opens the calendar |
| Esc | drops what is typed in the segment, else goes on |
| Tab | the whole field is one stop |

  `change` comes when a segment is complete and the date differs, not at each digit: a typed year takes effect at four digits or on leaving.
- R67 **Calendar parts**: `header` with `title` ("Rajab 1448"), `previous` and `next`; `weekday` seven times; `day` 42 times, always six rows, so the popup doesn't change height; days of the
  months around are `:other`-like by class `outside`; `today` by class; the picked day `:selected`. 28 by 28 each (24 compact). The first weekday and the weekend are the region's.
  `title` is a button that opens a popup of the twelve months and a number field for the year.
- R68 **Calendar keys**: ← → a day by side, ↑ ↓ a week, crossing months [N][W][G]; Page Up and Page Down a month (WinUI; **Choice** on the others), with ⇧ a year; Home and End the first and last day of the
  month [W]; Return and Space pick; Esc closes the popup. In the popup the arrows move a key place and Return picks and closes; in a `v.calendar` on macOS arrows pick at once [N]. ⌘ or Ctrl with ← → goes a month and with
  ↑ ↓ a year on Linux [G]. Pointer: a press picks and, in the popup, closes; the wheel over it goes by months (GTK) in the popup only.
  On macOS a click in a segment also opens the calendar (`NSDatePicker.presentsCalendarOverlay`), the focus staying in the field, and `button` is hidden by the macOS sheet.
- R69 **Right to left**: the week runs from the right, ← is the next day, `previous` is at the right, its arrow mirrored. **Accessibility**: the field AXDateTimeArea, value the
  date, `spoken` the long date in the shown calendar with weekday, AXIncrement and AXDecrement on the current segment, AXShowMenu; the segment change is announced ("month, 7"). The calendar: a grid, AXGroup of
  buttons named by the full date, `selected`, today's named "today"; UIA Calendar with Grid and Table. AppKit's month is one AXDateTimeArea with no children [N], so this says more than AppKit.
  Says "Due, Thursday, 24 December 2026, date time area".
- **Tests.** `locale-calendar`: every month of the table against Unicode's; the day pairs in [N]; day → Hijri → day over the whole range. `control-date`: each key on en-US, en-GB, ar-SA, ar-EG, he; paste "24/12/2026"; `first`
  and `last`; DST-free (no zone anywhere). Goldens: the month in en-US, ar-SA (Umm al-Qura, Arabic digits), de-DE. Law below.

## Sheet: `v.beginSheet`

- R70 A sheet is a short task tied to the window: name a thing, set an export [H]. For a warning or one question use `Platform.alert`; for something used again and again
  beside the document, a popover or a pane. Only one is open per window; a second begun over it is a dialog on top, and the first keeps its state.
- R71 It is today's modal overlay (scrim, focus kept inside, focus given back) placed `.sheet`: centered across, its top at the title bar's lower edge plus 8 points, and growing
  down; never larger than the window less 16 points: its middle scrolls and its buttons stay. The window's title bar and other windows stay usable. It is drawn in the window, so it can't reach past it. A native
  NSWindow sheet can; that is question 2.
- R72 `v.endSheet(sheet, by: words, for: action)` ends it with its button row: Cancel, which does what Esc does, and the accept button, which it returns. `cancel:` gives Cancel other words. Order at the
  end edge: macOS and Linux Cancel then accept; Windows accept then Cancel (WinUI `ContentDialog`, close button last). Tab order is the order on screen.
- R73 The accept button is the sheet's **default button**: class `primary`, and Return presses it from anywhere in the sheet where the focused control doesn't use Return: a one-line field without `submit:` lets
  it through, a focused Cancel on Windows and Linux takes it, a text area takes it. Disabled, it does nothing and Return is used. `c.setDefault(dialog, to: button)` gives any dialog one; an empty handle takes it
  away. A button that destroys should not be the default: end with `c.setDefault(sheet, to: Button {})` and class `destructive`.
- R74 At opening the focus goes to the first field, its text selected; without one, to the accept button (Windows, Linux) or the first control (macOS).
  Esc, and ⌘. on macOS, do the sheet's action after the kit closed it (019 R4b); a held list, draft or search text takes Esc first (R57).
- R75 Parts: `dialog.sheet`, `body`, `actions`. Role AXSheet (today AXGroup/AXDialog), its name read at opening. Says "Rename, sheet". UIA: Window, modal.
- **Tests.** `control-sheet`: Return from each kind of control; order by `Convention`; a window 200 points high; L026 with a sheet over a sheet; `view-sheet`: accept disabled, cancel once. Golden tree of the sheet.

## Disclosure: `v.beginDisclosure`

- R76 Hides what is seldom needed under a title: "Advanced" [H]. One of several panes is tabs; a list's levels are the grid's tree rows. Shut, what is inside takes no room, focus
  or accessibility, and keeps its state; the focus inside goes to the title when it shuts. Its action, if any, comes at each opening and shutting by the user.
- R77 Parts: `title` (a press target holding `chevron` and `label`), `body`, indented by 20. `:expanded`. Keys: Space (all), Return (Windows, Linux); → opens and ← shuts, mirrored
  right to left (**Choice**, as an outline row). A click anywhere on the title. The chevron points to the end edge shut and down open, by two icons (011 design language 2). Role AXDisclosureTriangle, value 0 or 1,
  AXPress [N]. Says "Advanced, collapsed, disclosure triangle". UIA: Group with ExpandCollapse.
- **Tests.** `control-disclosure`: shut with focus inside; what is inside keeps typed text; keys both directions; no action from `setOpen`.

## Document tabs: `v.tabs`

- R78 The tab bar of 011 R22 on `View`: `v.addTab(title, to:, for:, closing:)` gives each tab its own two actions, as a made row has (019 R16a); `c.setTab`, `c.setText`, `c.setEdited`, `c.index(tab)`, `c.remove(tab)`. `moved:` comes
  once, when a drag ends (`tabMoved`); `tabMove` stays for `Ui` apps.
- R79 It gains keys: the bar is one Tab stop on the active tab; ← → move and pick by side, Home and End go to the ends on Linux; Space and Return are used and do nothing; Backspace and Delete go on; the menu key posts
  `contextMenu` from the tab. The × is named by a catalog message in place of the literal "Close tab" (`ui.byn:2788`) and is an AX custom action of the tab. Role AXTabGroup named by `name`; tabs AXRadioButton/AXTabButton with their place.
- **Tests.** `control-tab-bar` grows: keys, RTL, close of the focused tab gives the focus to the next, else the one before.

## Level: `v.level`

- R80 How full something is, now: disk, battery. For work that ends, progress. The HIG has it (Gauges, macOS level indicator), GTK too (`LevelBar`); WinUI uses its progress bar. It is the progress bar's parts `track` and `fill`, 8 high,
  class `level`, whose fill is `accent`, and from `warning` `warning`, from `critical` `danger` (`c.setLevelMarks`; with `critical < warning` low is bad: a battery). Never by color alone: the app shows the number beside it. No focus, no
  keys, no events. RTL fills from the right. Role AXLevelIndicator, value, lowest, highest [N], `spoken` "80%". Says "Disk space, 80%, level indicator". GTK role meter; UIA ProgressBar with RangeValue, read-only.
- **Tests.** `control-level`: both orders of the marks; golden of the three colors, RTL.

## Tooltip: `c.setTip`

- R81 The tooltip exists; `Controls` gains `c.setTip(control, to:)`. A tip's text is kept as a `Text` and follows a change of language: today `setTooltip` stores the words
  (`ui.byn:2745-2755`) and `relocalize` (`ui.byn:2289`) doesn't touch them. On Windows a tip also shows when the focus comes by keyboard, after the same delay (learn.microsoft.com, "Tooltips"); not on macOS or Linux. A cut item or
  label (R13) has its whole text as a tip unless the app gave one.
- **Tests.** `control-tooltip` gains: language change with a tip open; keyboard focus on each `Convention`.

## Localization

- R82 Digits. A number, date or time a control shows uses the format locale's digits. `kit.locale` gains `Digits.of(tag)` (CLDR `defaultNumberingSystem`: arab for ar-SA, ar-EG and ckb, arabext for fa, latn for ar and ar-AE [CLDR 49]) and
  `Digits.read(text)`, which takes the three sets R51 names.
- R83 `IFormats` gains `decimalMark(tag)`, `groupMark(tag)`, `dateOrder(tag)` (segments and what is between), `monthName(tag, at:, in: kind)`, `weekdayName(tag, at:)`, `longDate(tag, for:, in: kind)`, `dayPeriod(tag, at:)`. `FakeFormats` answers
  from vendored CLDR 49 for en, en-GB, de, ar, ar-SA, ar-EG and he, for tests and other systems.
- R84 On macOS the answers come from CoreFoundation (`CFNumberFormatter`, `CFDateFormatter`), the implementation spec 012 left for later (`formats.byn:1-4`): all locales, no tables in the app. Asked once per locale and kept; asked again at a change of
  language or region. The one table on every system is Umm al-Qura's (3,612 months in 301 numbers, about 1.2 KB), so a date means the same everywhere.
- R85 `Region.of(tag)`: first weekday, weekend, 12- or 24-hour clock, calendar. From CLDR's `weekData`, `timeData` and `calendarPreferenceData`; on macOS from the user's own settings (`CFLocaleCopyCurrent`), which win. CLDR 49 gives SA the Gregorian calendar
  first where macOS gives Umm al-Qura [N]; the kit follows macOS there on every system, as one entry in the generator. Persian calendars are not built: `fa-IR` shows Gregorian.
- R86 `Ui.locale` changes: values stay, shown text is made again, a draft is taken first (R50).

## Kept true

- R87 **Idle**: no control asks for a tick; a held arrow and a slider's `settle` use one wake each (constitution, "Zero work when idle"; L003).
- R88 **Speed**: `handle` and frame of each control stay in the handler budget (12 ms, L031); 200 of any one control in a page change one value by redrawing that one's box. Nothing is allocated by setting an equal value or by a drag that stays on its step.
- R89 **Memory**: numbers per control are measured on the reference Mac and written to `benchmarks/`; there is no limit until then.

### Tokens and messages
- R90 New tokens: `size-switch-track` 38 by 22, `size-knob` 18, `size-thumb` 16, `size-track` 4, `size-level` 8, `size-day` 28 (24 compact), `size-radio-dot` 6, `warning` in the four color sets, checked at 3:1 against `bg-window` as section 3.2 of the design language does. All else is there.
- R91 New kit messages, with Arabic: `clear`, `increase`, `decrease`, `show-calendar`, `previous-month`, `next-month`, `today` (`{ $date }, today`), the segment names (`day`, `month`, `year`, `hour`, `minute`, `second`, `day-period`) and their placeholders (`dd`, `mm`, `yyyy`),
  `close-tab`, `search-hint`, `level-spoken`. Cancel and OK exist (`dialog-cancel`, `dialog-ok`).

