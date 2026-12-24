# 023 — Accessible everywhere (0.6)
Status: draft (2026-12-24). Nine small fixes are built (audit, A1 to A9); the rest is not.
Created: 2026-12-24

Audit `023-audit.md` (B numbers, sources [P], [N], [S]), plan `023-plan.md`, tasks `023-tasks.md`. **Choice** marks what no
source settles.

## Problem
Lawh gives every node a role and a name, and stops halfway: an assistive app can read a button and can't press it (B1), a
dialog opens in silence (B4), "12 files moved" is never said (B10), tabs and sorting need a mouse (B5, B14), and
increased contrast doesn't reach grids or code (audit, "Contrast"). Nothing stops the next control from doing the same.

## Outcome
A person who is blind, sees little, or uses only a keyboard or a switch does everything in a Lawh app that others do. The
app's author does nothing for it but give names. A mistake fails a test, not a user.

## What 020 already does
020 (0.5) brings the way back from an assistive app (R17, T5: `press`, `increment`, `decrement`, `menu`, `value`), the
spoken value (R18), tab keys and the × as an action (R78, R79), and tips on `View` (R81). This spec builds on those and
doesn't repeat them. **If 0.6 comes before 020 T5, T5 moves here and is first**: nothing else matters as much.

## Requirements

### Acting
- R1 Every element that a click or a key can act on takes the same act from an assistive app, by 020's `ax` events, with
  the same events posted. A disabled one, or one behind a dialog, takes none (as A8 for grids).
- R2 What 020 R17 doesn't name:

  | Element | Takes |
  |---|---|
  | Every Tab stop | `focus` (AXFocused set): gets the focus and is brought in view |
  | List row, grid row | `select` alone, `add` and `take` (AXSelected set to true with others kept, to false), `press` as Return, `menu` |
  | Tree row | `open`, `shut` (AXDisclosing set) |
  | Tab | `press`; custom actions Close (020 R79), Move Left, Move Right |
  | Grid header cell | `press` sorts; custom actions Move Left, Move Right, Fit Width |
  | One-line field | `value`, `range` (as a text view's), `press` as Return (AXConfirm) |
- R3 A split divider takes `increment` and `decrement`: one arrow-key step. A scroll view takes the four page actions of
  NSScrollView ([P]: AXScrollUpByPage and its kin).
- R4 `Ui.addAction(node, title, key)` and `v`'s form of it give an app's own control or row a custom action
  (`accessibilityCustomActions`). It is for what the app does by drag, hover or swipe. It posts `action`, `text` the key.

### Saying what it is
- R5 **Menu items** are AXMenuItem with their name, their shortcut and their tick, submenus included. The platform's form
  of the shortcut and mark is the sink's work. An item built from a checkbox stays one stop.
- R6 **Names.** Making a control without a name can't pass a test (X1). A label names its control by
  `c.setLabel(field, by: label)`: AXTitleUIElement, and a click on the label gives the control the focus, or flips a
  checkbox. A split view, a tab bar and a grid take a `name`; a divider is named after its split view. A canvas that takes
  keys takes a role with its name (`button`, `slider`, `textInput`, `group`, `image`).
- R7 **Text** is a value: AXStaticText carries its words as AXValue and has no label. In the kit's tree it stays `name`, so
  tests and UIA (Name) don't change. An element whose text has another language than the window says it (AXLanguage,
  macOS 26), from the script of its text when the app gives none.
- R8 **Text input** answers as a text view does (018 R18, R19): by letter, word, line, range and place. Built by 018's T24 and
  T25, which put fields on the text view. If those are later than 0.6, `uiAxText` gives `area` for fields while an
  assistive app is on.
- R9 **Headings.** `v.heading(words, level: 1 to 3)` is a label with class `heading`, `title` or `strong`, and role heading:
  AXHeading with AXHeadingLevel on macOS 26, AXStaticText before. A list row skipped by `setRowSkips` and a grid's group
  row are level 2 headings; places count only rows that can be chosen.
- R10 **Landmarks.** `v.beginRegion(.sidebar | .main | .search | .toolbar | .status, name)`. macOS: AXToolbar for a toolbar; AXGroup
  with the name for the rest. The status bar is `.status` of itself. Which subrole makes VoiceOver list a native group
  as a landmark is **not known**; T8 finds out by ear before the call is fixed.
- R11 **Refused values.** `c.setError(field, to: Text?)` shows the words under the field, with a mark and not only a red
  edge, adds them to the field's help, says them (R17), and clears with null. A grid's refused cell edit does the same.
- R12 **Busy.** `loading` is in the tree as `busy`. macOS has no public attribute for a control [S]: the value description
  says "busy", in the user's language.
- R13 **Tables.** Header cells are AXButton/AXSortButton with AXSortDirection; columns have AXHeader and AXIndex; rows AXTableRow,
  tree rows AXOutlineRow with AXDisclosing, AXDisclosedByRow and AXDisclosedRows. A list is an AXTable of one column with
  no header (**Choice**: it is what NSTableView gives for the same look, and VoiceOver's table keys then work).
- R14 A menu, dialog or popover that opens and shuts is said: AXMenuOpened, AXMenuClosed (HIServices' `AXNotificationConstants.h`); a dialog has AXModal where the
  element allows it.

### Telling of changes
- R15 `AxNote` gains `title`, `rowCount`, `selectedRows`, `selectedCells`, `selectedChildren`, `expanded`, `collapsed`, `gone`. A change posts
  one note, on the element AppKit posts it on, and never AXValueChanged for a selection. `gone` (AXUIElementDestroyed) is
  posted before an element is released.
- R16 The full tree is given when any client reads it, not only VoiceOver or Switch Control: the first question any
  element is asked turns `axActive` on for the program's life, as a text view's does today (`noteAxClient`).
- R17 `c.announce(words, urgency)`: `.now` cuts in (an error), `.next` waits its turn (a result; the default), `.quiet` may be
  dropped (progress). The same words within 1 second are said once. On `Ui` it goes to `Platform.announce`, which
  gains the priority (High 90, Medium 50, Low 10 [S]).
- R18 A status bar's message is said, `.quiet`, when it has held still for 500 ms. `c.setLive(label, to: urgency)` does the
  same for any label ("3 results"). WCAG 4.1.3.
- R19 A job (`Jobs`, 019) with a `name` that ran 3 seconds or more says "<name>, done" or "<name>, failed", `.next`. A bar of
  known length says each quarter, `.quiet`. Both are kit messages with Arabic.

### Focus
- R20 A dialog, menu or popover that opens takes the focus: a dialog's first field, else its default button, else its first
  control (020 R74's rule, for every dialog); a menu opened by a key or an assistive app its first enabled item; one
  opened by the pointer the menu itself, nothing lit. The focused element is inside before the focus note is sent, so
  the dialog's name is read first.
- R21 Whatever moves the focus with it shown brings it in view, not only Tab (A7): `c.focus`, `focus` from an assistive app,
  focus given back. After the next layout, since the control may be new. A scroll view with nothing to scroll is no Tab
  stop, unless it holds nothing that is one.
- R22 The focus is never nowhere while the window has a control: a focused control that is disabled, hidden or removed passes
  it to the next, and a closed menu whose opener is gone does as a dialog does (`restoreFocus`). For a disabled one the
  move waits a frame, so a button that dims while it works and comes back keeps it.
- R23 Everything has keys. New: in a grid, ⌃⌥↑ goes to the header (**Choice**), where ← → walk the columns, Space sorts,
  ⌥← ⌥→ change the width by 10 points, ⌥⇧← ⌥⇧→ move the column, Esc and ↓ go back. The keys are commands (019 R20), so an
  app or user can change them.

### Seeing
- R24 **Contrast.** Text has 4.5, control edges, focus rings and marks 3, in each of the four sets under each accent;
  increased contrast asks 7 of text and 4.5 of marks, and 3 of any fill that shows a selection.
  `scripts/contrast-check.mjs --check` runs in the release check; its `known` list only shrinks.
- R25 **Proposed colors** (the owner decides, question 1; goldens change):

  | What | Now | Proposed | Ratio, worst case |
  |---|---|---|---|
  | Grid selection, dark | `#1F5BD6` | `#2D68E2` | 3.24 against the row (was 2.73); white on it 5.01 |
  | Text on the current match | the code's color | `text` | 9.44 light, 5.28 dark (was 2.87, 2.33) |
  | Search match | `#FFE58F`, `#5C4B12` | `#FFF1BF`, `#3D330F` | 4.78, 4.71 (was 4.11, 3.20) |
  | Other occurrences | `#E0E3EB`, `#393C46` | `#EAECF1`, `#2F323B` | 4.57, 4.83 (was 3.99, 4.15) |
  | Added lines' color, light | `#2E7D32` | `#286C2C` | with the above; 5.45 on a selection of `#E0EEFF` |
  | Selected code | `#B3D7FF`, `#2F4A78` | either `text` over the same fill: 11.29 light, 7.56 dark; or `#E0EEFF`, `#22355A` with code colors: 4.59, 4.59, but a fainter fill (1.18, 1.34 against the page) | recommended: the first in increased contrast, the second else |
  | Selected code, window not focused | `#DCDCDC`, `#3A3F4A` | `#ECECEC`, `#31353F` | 4.57, 4.62 |
  | Tag dots | none | a 1 px `border-control` edge | 3.95 light, 3.67 dark (was 1.43) |
  | Grid and code selection, increased contrast | as normal | `accent` with `on-accent` text | 10.57 light, 10.98 dark |
  | Grid lines, header, stripe, increased contrast | as normal | `border-subtle`, `bg-sunken` with `text`, no stripe | 7.00, 18.42 light; 10.01, 19.16 dark |
  | Selected row, active tab, progress track, increased contrast | a fill of 1.24 to 2.03 | the same with a 2 px `accent` edge (track: 1 px `border-control`) | 10.57 and more |
- R26 **Text size.** `v.setTextScale(1.0 to 2.0)` scales type, and the control heights, icons and row heights that hold it.
  At 2.0 in a window of 1,000 by 700 no gallery text is cut and no control overlaps another. ⌘+, ⌘− and ⌘0 are commands
  the app adds in one call. Whether macOS tells an app outside the App Store of its text size setting is not known;
  if it does, it is the first value.
- R27 A sign is never color alone: a refused field (R11); a chosen row and tab in increased contrast (R25); lines added,
  changed and removed in a gutter have shapes of their own.
- R28 Text over a material keeps R24 on the material's opaque fallback, and the kit uses the fallback when transparency is
  reduced or contrast increased (`PlatformSettings.reducedTransparency`, new).

### Reaching
- R29 A pointer target is 24 by 24 or has that much room (WCAG 2.5.8): the tab's × gets a 24 by 24 hit area round its 16,
  tag dots are 10 apart, a scroll thumb is taken from the bar's whole 12 points and more, a divider from 9 with the
  arrow keys besides. Menu items are question 2. A hit area is not a change of look.
- R30 What takes a drag also takes a press and an arrow, or a custom action (R4): tabs, columns, dividers.
- R31 Nothing but the caret, tooltips, submenus and type-select has a time, and those of the last three only save steps.
  A held key's repeat and the double-click time are the system's.

## The audit in every UI test
Rules are rows of a table, not code spread over tests: `AxRules.all()` in `kit.platform` (`ax-rules.byn`), over
`PlatformAxNode`s alone, so the driver can run the same ones on a real window and Windows gets them free.

`AxRule { string id, AxNeed need, List<string> roles, string says }`: `need` is an enum and one `switch` judges it (Bayān
can't store a function that captures, and a struct that holds one can't be sent).

| Rule | For | Must |
|---|---|---|
| X1 | every role a user works with (`uiFuzzNamed`'s, and tab, tab group, table, list, dialog, image, menu item, splitter, heading) | have a name, or a label (`labelledBy`). A placeholder isn't one: it goes when you type |
| X2 | all | one focus at most; on an enabled element with a size, inside the window |
| X3 | all while the window has an enabled control | after a key or a click, some element or the window has the focus, never one that is gone (R22) |
| X4 | checkbox, switch, radio: a tick. Tab: selected. Slider, splitter, scroll bar: a range with low ≤ now ≤ high. Progress: a range, or busy | say their state |
| X5 | image, canvas | have a name or be marked decorative. Checked on the kit's table, as `Access.nodes` drops nameless images |
| X6 | all | unique key; a parent before its child; a finite frame; index inside the count |
| X7 | names | hold a letter or digit ("×" fails), not start or end with the role ("Save button") |
| X8 | an element that is enabled and takes a click | take an act (R1), once 020 T5 is in |
| X9 | while a dialog is open | everything lies in it or above it |
| X10 | table | each cell's column has a header, if any has one; rows ascend |
| X11 | targets | 24 by 24, or the room (R29) |
| X12 | siblings of one role | not all the same name, unless each has help or a value |

- R32 The rules run on each published tree: in a live session after each step (where `uiFuzzRules` runs, which they
  replace), and on the fake host, which writes `ax-fault <rule> <key> <role> <name>` into its calls, where `UiTest.frames`
  fails on it as it does on a `budget` line. So every UI test of Lawh and of its apps has them, asking for nothing.
- R33 An excuse is data too: `UiStart.excuse("X7", for: "zoom-minus", because: "…")`, on the test's own list; one that no
  longer matches anything fails. Excuses in Lawh's tests are counted, and the number only falls.
- R34 Once per screen, `ui.walk()` presses Tab until the first stop comes again: every enabled control was met, or is an item
  of a met group (020 R11); each was in view (R21); ⇧Tab gives the reverse.
- R35 A table golden for the publisher: for each control in each state, the calls the sink got (`make`, `set`, `post`), so a
  lost or doubled note (R15) shows as a line. No window needed (`tests/platform-ax.test.byn` has the sink).
- R36 The release check runs R32's rules through the driver on the real gallery, and contrast (R24). **Screen.**
- R37 Cost: on a page of 1,000 elements the rules take under 5 ms a tree, in tests only; an app pays nothing.

## The owner's VoiceOver session
After the tasks marked "before listening". Build: `bash scripts/gallery-macos.sh`. VoiceOver at its default settings; VO is
⌃⌥. Write what differs, in words; don't judge from memory. Quoted lines are what
**should** be heard; none was heard yet, so a difference may be this list's mistake: play the same step in the AppKit
twin (`native-twins/macos/appkit-gallery`), which decides.

| # | Do | Should hear |
|---|---|---|
| 1 | ⌘F5, then click the gallery's window | "Lawh — every control, window" |
| 2 | VO-U, ← → to Headings | Every control, Text, Buttons and choices, Pictures, Lists and panes, Grids, Progress, Menus and dialogs |
| 3 | ↓ to "Buttons and choices", Return, then VO-→ | "Press me, button" |
| 4 | VO-Space | The press; then "Last event: …" from the status bar, without moving |
| 5 | VO-→, VO-Space twice | "Wrap long lines, unchecked, checkbox"; "checked"; "unchecked" |
| 6 | Tab to "Name" | "Name, edit text, hello", the text selected or the caret's place |
| 7 | ← ← ⌥← , then type x | "l", "l", the word "hello"; "x" |
| 8 | Tab to Notes, ↓ | "line two" |
| 9 | Tab to the list; ↓ ↓ | "Numbered rows, table"; "Row 2"; "Row 3", each once |
| 10 | VO-⇧-End | The last row, and its number is right |
| 11 | Tab to the divider; → → | "splitter" with a name and a value that grows |
| 12 | Tab to "Files by day"; ↓; VO-→ | "Files by day, table"; "Today" as a heading; name and column of each cell |
| 13 | VO-↑ to the header, VO-Space | "Name, sort button, ascending" (R13, R2) |
| 14 | VO-F to find "Busy" | "Busy", as a busy indicator; no "group, group, group" |
| 15 | On "Edit menu": VO-Space, ↓ ↓ | "menu", "Cut", "Copy", each "menu item" with its shortcut, never "button" |
| 16 | Esc | "Edit menu, button": back where it was |
| 17 | On "Open a dialog": VO-Space | The dialog's name, "Discard the changes?", "OK, button" |
| 18 | Tab four times; Esc | Only OK and Cancel; then "Open a dialog, button" |
| 19 | Press العربية; repeat 3, 9, 15 | The change is said; Arabic words in an Arabic voice; → goes to the previous one |
| 20 | VO off. System Settings, Keyboard, Full Keyboard Access on. Tab, Space, Tab-H | Every control lit in turn, in view, pressed by Space; Help lists them |
| 21 | Voice Control on: "Show names", "Click Press me" | Every control has its label; the press works |
| 22 | Accessibility Inspector, the gallery, Audit | No finding, or the finding written down |
| 23 | Increase Contrast on, then off; Reduce Motion; the pointer at its largest | Grid and code selection plain to see; dots stand still |

Then the same in Dalil (open a folder, sort, rename, pick several, Get Info) and in Midad (open, find, next match, fix
an error): the gallery has no real work in it.

## What Windows will need (0.7)
The same tree; no new question to a control. Sources: MicrosoftDocs/win32 `WinAuto/uiauto-support*controltype.md`,
sdk-api `UiaRaiseNotificationEvent`; read, not run.

| In the tree | UIA |
|---|---|
| role, name, help | ControlType, Name, HelpText; `testId` as AutomationId; `labelledBy` as LabeledBy |
| `press` | Invoke. A checkbox and a ticked menu item: Toggle instead |
| tick | ToggleState (also `mixed`) |
| expanded; `open`, `shut` | ExpandCollapse |
| selected; `select`, `add`, `take` | SelectionItem, Selection on the parent. **Required of a tab** |
| range; `value`, `increment` | RangeValue; indeterminate progress has none |
| value | Value; fields and text views Text and TextEdit, from 018's mirror |
| place | PositionInSet, SizeOfSet, Level |
| table | Grid, Table, GridItem, TableItem; sort direction is ItemStatus text |
| records past the window | VirtualizedItem or ScrollItem, by the grid's keys |
| heading, region | HeadingLevel, LandmarkType |
| announce, urgency | UiaRaiseNotificationEvent, its processing from the urgency; live label: LiveSetting |
| dialog | Window pattern's IsModal, IsDialog |
| busy, error | ItemStatus, IsDataValidForForm |
| notes (R15) | PropertyChanged, StructureChanged, Selection and Focus events: one per note |

So the tree must hold **meaning, never macOS's words**: `macRole` ("AXColumn", "AXBusyIndicator") becomes roles `column`
and `busy` (T3), and a role is added, never renumbered. UIA asks from other threads and by element, not by tree: the
provider needs a copy it can read off the UI thread, as the macOS elements are. Frames are in points; UIA wants
pixels on the screen. A plain separator is dropped for every system (A5); UIA has a Separator type, and Narrator loses
nothing by it.

## Laws
L019, L026, L027, L031, L039 and L052 hold as they are. L026 is still *proposed*, with nothing proven. Proposed (the owner
numbers them):
- **LA, every tree keeps the rules.** After any run of input each published tree passes `AxRules.all()`.
- **LB, the focus is never lost.** While the window has an enabled control, the focus is on one that is shown and enabled, or it
  was never given.
- 020's **LE** (the assistive way is the user's way) covers R1 to R3.

## Done when
1. Every requirement has a test with its number; B1 to B32 each name a fix that landed or a reason in the audit.
2. The rules run in Lawh's, Dalil's and Midad's suites with their excuses written down.
3. The session above was held, by the owner, on a named build; what differed is fixed or written down. **And once by a
   person who uses VoiceOver every day**: neither the owner nor an AI is one.
4. An Accessibility Inspector audit of the gallery finds nothing.
5. `contrast-check.mjs` has an empty `known`, or the owner's reason beside each line.

## Questions for the owner
1. **Colors** (R25): all, or only those for increased contrast? Recommended: all; the light and dark ones are small moves.
2. **24-point targets** (R29): menu items 24 high, or 22 as AppKit's? Recommended: 22, and 24 under a text scale above 1 or in
   increased contrast.
3. **Order**: 0.6 needs 020 T5 and 018 T24, T25. Recommended: those three first, whichever release they are in.
4. **A list as a table** (R13): recommended, but it changes the role apps' tests look for (`AXList`).
5. Who is the daily VoiceOver user of "Done when" 3?

## Self-review, as a hostile reviewer
- *"You audited accessibility without a screen reader."* True. Attributes were measured, speech wasn't, and every such line
  says so. R10 and R13's list are bets on what VoiceOver does with them; the session comes before the calls are frozen.
- *"B1 blocks everything and you didn't fix it."* 020 T5 has its design and tests; a second one here would clash with it. It is
  first in the plan. Until then an app on this branch is still not usable with Switch Control.
- *"A1 may do nothing."* A ticked item is still an AXButton, now with a value. AppKit's own two-state button is AXCheckBox/AXToggle
  [P]; what VoiceOver says of a button with value 1 is unheard. The tree is right; R5 makes the element right.
- *"A7 posts `scroll` events nobody asked for."* On purpose: apps follow a view by them, as with the wheel. An app that
  loads more on `scroll` will now do so on Tab, which is what a keyboard user needs.
- *"A8 checks only grids."* So do assistive actions today. R1 states it for all.
- *"The rules pass a bad name."* They can't tell "Button 3" from a good name. X7 and X12 catch the common slips; the rest is
  for the session and the app's author.
- *"X7 will fail good apps."* "=" in a calculator is a fine label and a poor name; the app gives a name or an excuse. If
  excuses in Dalil and Midad pass 10, the rule is wrong, not the apps.
- *"R19 is chatter."* Three seconds and `.next` are guesses, marked for the session; `Jobs` without a name say nothing.
- *"R23's ⌃⌥↑ is VoiceOver's own prefix."* It is, and with VoiceOver on it never arrives: then VO reaches the header by itself
  and R2's `press` sorts.
- *"Contrast by token pair misses what is really drawn."* Yes: opacity (a loading button's dim dots), materials, an app's own
  sheet. The script covers the kit's flat pairs only.
