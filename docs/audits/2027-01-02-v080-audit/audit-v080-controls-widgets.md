# Audit v0.8.0: controls and widgets

Scope: `src/kit/ui/control/` without `look/`. `ui.byn` was read only to check behaviour; where a cause lies there it is marked "(out of scope cause)".

Method: source reading and text search of the sources and `tests/`. Nothing was built or run, so **no finding has been reproduced**. semble and the bayan MCP were not used.

Coverage
- Read in full: palette, popup-list, popup, combo, field, transition, overlay, focus, submenu, menu-bar, menu-button, menu-scroll, tab-bar, toggle, list, list-drag, group, disclosure, act, command, split, tooltip, search, default, number, number-form, scale, press, swipe, slider, choice, textview-ime, textview-input, grid-edit, grid-input, scroll, progress, level, status.
- Read in part: date, calendar, grid-header, grid-select, grid-drag, grid-keys, string-source, textview-edit, textview-select, textview-transfer, ui.byn.
- Not read: grid (searched only), grid-access, grid-geometry (searched only), grid-groups, grid-order, grid-paint, grid-tsv, grid-window, the other textview-* files, announce, icon, image, image-load, canvas. No finding there means not audited.

Paths below are relative to `src/kit/ui/control/`; tests are in `tests/`. "Lesson" is a proposed wording; no law number is assigned (the highest found in test names is L064).

| Severity | Bug | Inconsistency | API-Shape | Test-Gap | Total |
|---|---|---|---|---|---|
| P0 | 0 | 0 | 0 | 0 | 0 |
| P1 | 0 | 0 | 0 | 0 | 0 |
| P2 | 9 | 2 | 0 | 1 | 12 |
| P3 | 5 | 8 | 4 | 0 | 17 |

## P2

### CW-01 A header drag of a column after a hidden column reorders it by itself
- Severity: P2. Category: Bug
- Where: `grid-header.byn:144-168` `uiGridSlot` (`if gap < best`), used by `uiGridHeadMove` and `uiGridHeadRelease` (`:170`)
- Description: A hidden column has width 0, so the slots on both sides of it have the same start. The strict `<` keeps the earlier slot. With display order [0, 1 hidden, 2, 3] and 80 pt columns, dragging column 2 just past the drag distance gives slot 1, not 2. The order becomes [0, 2, 1, 3] although no shown column was passed, and the release posts `columnMove` with x 2 and y 1, a hidden column. The file's header says "Hidden columns take no slot".
- Proposed fix: On equal gaps prefer the current slot `d`. When choosing `other` in `uiGridHeadRelease`, skip columns that are not shown, and post nothing when no shown column was passed.
- Regression test: in `control-grid-header.test.byn`, hide column 1, drag column 2 by 10 pt and release; order stays `0123` and nothing is posted. The existing T18/R10 test drags column 0 across only. Mutation: change the tie rule back to first-wins; the test must fail.
- Lesson: Zero-size items make equal positions; a nearest-slot search needs a tie rule that favours "no move".

### CW-02 Shift+arrow after a column or row header click breaks up the selection
- Severity: P2. Category: Bug
- Where: `grid-select.byn:210-240` (`column`, `row`), `grid-select.byn:117-129` (`extend`)
- Description: `column` selects all rows but sets the anchor to row 0 and keeps the old active row. `extend` then replaces the block from anchor to active. Example: active row 5, click header 2, Shift+Right: rows 0 to 5 are cut and re-added over columns 2 to 3, while rows 6 on stay in column 2 alone. With no earlier active cell only row 0 extends. `row` has the same fault with columns.
- Proposed fix: Remember that the anchor block is a whole column or row, and have `extend` build a block of the same full extent. Putting `active` at the far edge is smaller, but moves the active cell and may scroll it into view.
- Regression test: `column(2)` then Shift+Right gives one range, rows 0..<n, columns 2..<4; the same for `row(7)` then Shift+Down. Mutation: drop the full-extent flag in `extend`.
- Lesson: The anchor-to-active block must equal the block last selected, whatever selected it.

### CW-03 The selection model test never mixes header selection with extension
- Severity: P2. Category: Test-Gap
- Where: `tests/control-grid-select.test.byn:504` (L038); the only header test is at line 190
- Description: The 400-seed model has `extend` steps, but the search found no `column(` or `row(` step in that part of the file. This is why CW-02 is not caught.
- Proposed fix: Add header and gutter steps (plain, shift, cmd) to the generator and the reference set.
- Regression test: the extended L038 itself. Mutation: make `column` use the active row as the end row; L038 must fail.
- Lesson: A model test must generate every public operation that writes the state it checks.

### CW-04 A key pressed while the slider thumb is held changes the value with no `settle`
- Severity: P2. Category: Bug
- Where: `slider.byn:117-129` (`uiSliderKeyed`), `slider.byn:236-246` (`uiSliderDropped`)
- Description: During a hold the key path sets no `due`, leaving the settle to the release, but it does not set `sliderHold.changed`. Press the thumb without moving, press Right, release: `change` is posted and `settle` never is. An app that saves on `settle` loses the value.
- Proposed fix: When `uiSliderGo` returns true and a hold is active for that slider, set `changed = true` in the hold. If another slider is held, use `due` as usual.
- Regression test: in `control-slider.test.byn`, mouseDown on the thumb, key right, mouseUp; expect `change 51; settle 51; `. R42 (line 98) tests keys and holds only one after the other. Mutation: remove the assignment.
- Lesson: Each `change` is owed exactly one later `settle`, whichever inputs overlap.

### CW-05 Events used by a text view skip the tidying of `Ui.handle`
- Severity: P2. Category: Bug
- Where: `textview-input.byn:39-43` and `:70-75`, compared with `ui.byn:6163-6169`
- Description: `uiHandle` returns as soon as the text view uses an event. `uiComboLeft`, `uiNumberLeft`, `uiDateLeft`, `uiSliderLeft` and `uiTipEvent` then do not run. A press in a text view that takes focus from a date field leaves the typed draft untaken until some later event reaches `ui.handle`; a slider's owed settle waits the same way, and a tip is not told of the press or key.
- Proposed fix: Move the five calls into one function and call it from `Ui.handle` and from both used paths of `uiHandle`.
- Regression test: a date field and a text view in one window; type a day, press in the text view, expect the field's `change` in that same event. No text view input test contains a date field. Mutation: remove the call from one `uiHandle` overload; run the test for both.
- Lesson: A second event entry point must share the first one's epilogue.

### CW-06 `lastInputByKey` is stale after input the text view used
- Severity: P2. Category: Bug
- Where: `textview-input.byn:39-43, 70-75`; the flag is written in `ui.byn:6186-6190` and read at `ui.byn:4411` (`enterFirst`)
- Description: Tab into a text view (flag true), then right-press in it. The text view uses the press, so the flag stays true. A `.menu` overlay the app opens for that `contextMenu` is treated as opened by key and enters its first item. The opposite also holds: click a button, type in the view, and a menu opened from the key is treated as opened by pointer.
- Proposed fix: Set the flag in the shared code of CW-05, before the event is offered to the text view.
- Regression test: tab to a text view, right-press, open a `.menu` overlay; no item has the focus highlight. Mutation: move the assignment back into `handleEvent`.
- Lesson: Input modality is a fact of the event, not of the control that used it.

### CW-07 A command added after the menu bar was built does not reach its menu item
- Severity: P2. Category: Bug
- Where: `command.byn:60-71` (`Commands.add`); consumers `ui.byn:2550-2566` and `:2572`
- Description: Re-adding an id sets `changed` and `retitled`; adding a new id sets neither. `menu-bar.byn:47` documents that an item for a command not added yet shows its id, disabled. After the command is added, the item stays like that until another change of a title or the menus.
- Proposed fix: Set `changed = true` and `retitled = true` on the append path too. Setup normally adds many commands before the first frame, so this costs one rebuild.
- Regression test: in `control-menu-bar.test.byn`, set menus naming `x.late`, draw, add `x.late`, draw; the platform's item has the title and is enabled. Mutation: remove `retitled` from the append path.
- Lesson: Every mutator of an observed registry marks it changed, insertion included.

### CW-08 Composed text cannot start a cell edit and is lost while an editor opens
- Severity: P2. Category: Bug
- Where: `grid-edit.byn:174` (`types` needs `.text`), `grid-edit.byn:274-275` (`uiGridEditWait` holds only `.key` and `.text`), `grid-input.byn:118`
- Description: On a `.cells` grid typing a letter begins an edit, but `.marked` and `.commit` do not. Input methods for Japanese, Chinese and similar scripts therefore need Return or F2 first. Input method events between the edit request and the editor opening are not held, unlike keys.
- Proposed fix: Let a non-empty `.marked` or `.commit` ask for the edit, and hold both kinds in `uiGridEditWait` for replay in order.
- Regression test: on a selected cell send `.marked "か"`, `.commit "か"`; after `beginEdit` the editor holds "か". The only input method test (`control-grid-edit.test.byn:314`) begins with an open editor. Mutation: drop `.marked` from the wait filter.
- Lesson: Wherever `.text` starts or queues something, decide `.marked` and `.commit` explicitly.

### CW-09 The accessible selection does not match the accessible value during composition
- Severity: P2. Category: Bug
- Where: `field.byn:443-448` (`uiAxText`), `act.byn:122-135` (`uiFieldAxRange`)
- Description: While composing, `value` is `shownText`, which includes the marked text, but the range comes from `source.field.axSelection()`, which counts in the committed text. A screen reader is told a caret at the wrong place. A range set by the assistive app is likewise mapped through `source.content`.
- Proposed fix: While `ime.composing`, compute the UTF-16 range from `shownSelectionStart` and its end counterpart over `shownText`. For `uiFieldAxRange`, refuse the act while composing.
- Regression test: content "ab", caret at 2, `.marked "かな"` with the caret at its end; the published range is 4..4 and never exceeds the value's length. No matching test was found in the access tests searched. Mutation: use `axSelection()` again.
- Lesson: Values published together must come from the same snapshot.

### CW-10 Control-click on macOS opens a context menu everywhere except in a text view
- Severity: P2. Category: Inconsistency
- Where: `textview-input.byn:228-234`, compared with `ui.byn:6468` (grids, lists) and the tab bar (`tests/control-tab-bar.test.byn:468`)
- Description: The text view posts `contextMenu` only for button 1. Button 0 with ctrl on macOS places the caret.
- Proposed fix: Use the same condition as `ui.byn:6468`: button 1, or button 0 with ctrl under `.mac`.
- Regression test: ctrl-press in a text view under each convention: `.mac` posts `contextMenu` and keeps the caret; the others move the caret. Mutation: drop the convention check.
- Lesson: "Is this a context press" should be one shared predicate.

### CW-11 Type-ahead follows different rules in a closed popup, an open popup and a menu
- Severity: P2. Category: Inconsistency
- Where: `popup.byn:219-230` (closed), `popup.byn:255-262` (open), `ui.byn:5414-5428` (menu, out of scope cause), `grid-select.byn:370-373` (`typed`)
- Description: Closed: one letter at a time, starting after the picked item, so "s", "s" goes to the second S item; several letters never form a prefix. Open and menus: letters form a prefix within one second and the search starts at the top, so "s", "s" looks for "ss" and stays. The same control changes behaviour when it opens.
- Proposed fix: One function (prefix, items, current) used by all three: append within the second, and when the prefix is one repeated letter, step to the next match. `typed` itself should stay as it is, because grids post the prefix to the app.
- Regression test: items Salt, Sand, Silk; "s","s" gives the second match and "s","i" gives Silk, in all three places. `control-menu.test.byn:217` has no repeated letter. Mutation: remove the repeated-letter case.
- Lesson: A keyboard rule shared by controls needs one implementation and one table-driven test.

### CW-29 Ctrl+O in a multi-line field on macOS inserts two newlines
- Severity: P2. Category: Bug
- Where: `control/field.byn:289-327` (`handleKey`), `edit/field.byn:431-442`, `edit/bindings.byn:42`
- Description: The chord is bound to `insertNewlineIgnoringFieldEditor + moveBackward`. `handleKey` runs the first command through `source`, which inserts one newline. For the second it takes the `default:` branch, which gives the whole event to `source.field.handle`; that looks the chord up again and runs both commands. The result is two newlines, with the caret moved back once.
- Proposed fix: In the `default:` branch run only command `c` (the field's own `run(c, to:)`), not the event.
- Regression test: a `textArea` with "ab", caret at 1, ctrl-o under `.mac` gives "a\nb" with the caret at 1, and one undo restores "ab". `edit-mac.test.byn:324` tests the bare edit field and `control-textview-input.test.byn:196` the text view; no ctrl-o test for a text area was found. Mutation: pass the event again.
- Lesson: A loop over a chord's commands must never hand the chord itself on.

## P3

### CW-12 Window blur ends some pointer holds and not others
- Severity: P3. Category: Inconsistency
- Where: `ui.byn:6450-6460` against `ui.byn:8498-8542` (out of scope cause); affects slider, tab bar, split, scroll bar, field drag
- Description: Blur cancels grid, header, toggle and repeat. `cancelPointer` also ends `tabDrag`, `sliderHold`, bar `dragging`, `splitDrag`, `editing` and `armed`. If the release is lost outside the window, those drags go on at the next move.
- Proposed fix: Decide the rule once. Either blur calls `cancelPointer`, or the list of holds that survive is documented with its reason. Check first that native hosts do deliver a release after blur.
- Regression test: table over slider, tab, split, bar, button: press, focus out, move; value and place do not change. Slider and tab bar tests have no focus-out step. Mutation: remove one cancel from the list.
- Lesson: Each new hold state is added to every path that ends holds.

### CW-13 A column drag ended by blur keeps its new place and tells nobody
- Severity: P3. Category: Inconsistency
- Where: `grid-header.byn:197` `uiGridHeadCancel`, called from `ui.byn:6455`
- Description: The order or width already changed live, but neither `columnMove` nor `columnResize` is posted. `cancelPointer` documents this ("What a drag already did stays"); for a plain window switch it is not documented, and an app that saves on those events keeps a stale layout.
- Proposed fix: On blur finish the drag as a release does, or restore `gridHeadFrom` and `gridResizeFrom`. Keep `cancelPointer` as documented.
- Regression test: drag a column past its neighbour, focus out; the order is the old one, or one `columnMove` was posted. `control-grid-header.test.byn:352` checks only the hover fill. Mutation: call `uiGridHeadCancel` directly.
- Lesson: State shown to the user and state reported to the app must not part without an event.

### CW-14 `uiTextClipboard` runs while an input method composes
- Severity: P3. Category: Bug
- Where: `textview-transfer.byn:25-41`, compared with `uiTextCommand` in the same file (`return false if ... ime.composing`)
- Description: The public clipboard function has no composing check, so an app's own Cut or Paste item can change text under marked text, while the same command through `uiTextCommand` is refused.
- Proposed fix: Return false for cut and paste while composing; decide whether copy is allowed.
- Regression test: `.marked "ka"`, then `uiTextClipboard(.paste)`: false, and no edit asked. The test at `control-textview-transfer.test.byn:170` covers the chords' equivalence only. Mutation: remove the guard.
- Lesson: Two public doors to one action need the same guard.

### CW-15 Pasting a list with an empty line leaves that editor's selected text
- Severity: P3. Category: Bug
- Where: `grid-edit.byn:651` (`continue if texts[i] == ""`)
- Description: With several editors open, each takes one line. An empty line is skipped, so the selected text in that editor is kept and the rows no longer match what was pasted.
- Proposed fix: For an empty line delete the selection when there is one.
- Regression test: three editors with all text selected, paste "a\n\nc"; results are "a", "", "c". Mutation: restore the `continue`.
- Lesson: An empty value is a value.

### CW-16 A number field filters typed characters but not committed ones
- Severity: P3. Category: Bug
- Where: `number.byn:246-263` (`return false if e.kind != .text`)
- Description: R51 says only what a number is written with can be typed. A `.commit` goes on unfiltered, so letters can enter the draft; the draft is then refused and reverts when taken.
- Proposed fix: Apply the same filter to `.commit`.
- Regression test: `.commit "12x"` gives the draft "12". `control-number.test.byn:129` is the matching typed test. Mutation: limit the filter to `.text` again.
- Lesson: Filter at the insertion, not at one of its sources.

### CW-17 The calendar's chooser row can be left behind
- Severity: P3. Category: Bug
- Where: `calendar.byn:438-450` (`uiCalendarChoose`)
- Description: The row and the month choice are created before two `?? return` exits; `chooser` is stored only after them. If `Calendars.shown` gives null for a limit, the row stays, and each press adds another. Whether null is reachable with held limits was not established.
- Proposed fix: Compute `low` and `high` before creating the row.
- Regression test: for each calendar kind at its extreme limits, open and close the chooser; the child count returns to its start. Mutation: move the row creation back up.
- Lesson: Do what can fail before building nodes.

### CW-18 With no active tab, the Tab stop is the first tab even when it is disabled
- Severity: P3. Category: Bug
- Where: `tab-bar.byn:50-60` (`uiTabStops`), `:64-74` (`uiTabStop`); `GroupItems.entry` (`group.byn:63-66`) does choose an open item
- Description: The fallback index is 0 without a disabled check, and all other tabs are made non-focusable. The bar cannot then be reached by Tab.
- Proposed fix: Fall back to the first tab that is not disabled.
- Regression test: three tabs, none active, the first disabled; Tab focuses the second. `control-tab-bar.test.byn:301` covers the shown tab only. Mutation: fall back to 0.
- Lesson: A roving stop must be an item that can take focus.

### CW-19 Grid Esc is used even when it changes nothing
- Severity: P3. Category: Inconsistency
- Where: `grid-select.byn:267-271`
- Description: `handled` is true whenever a row is active, also when it is already the only one selected. An app's own Esc action is never reached from a focused grid. A date field lets the second Esc go on (`control-date.test.byn:204`).
- Proposed fix: `handled = changed`. Check that no test relies on the old result.
- Regression test: with two rows selected, the first Esc is used and the second is not. Mutation: restore `handled = active.row >= 0`.
- Lesson: A key that did nothing is passed on.

### CW-20 An arrow at the grid's edge is passed on only in cursor mode
- Severity: P3. Category: Inconsistency
- Where: `grid-input.byn:132-134` and `:290-292`
- Description: With `setArrowsSelect(false)` an arrow on the last row returns false, so a scroll view around the grid may move. In the normal mode the grid keeps the key.
- Proposed fix: Return true when the cursor key was the grid's, moved or not.
- Regression test: a grid on its last row in a scroll view; Down leaves the outer offset alone in both modes. Mutation: return false when unchanged.
- Lesson: Edge behaviour belongs to the widget, not to a mode of it.

### CW-21 The palette's matching ignores some direction marks and non-ASCII word breaks
- Severity: P3. Category: Inconsistency
- Where: `palette.byn:92-100` (`uiPaletteLetters`), `:112` (`uiPaletteBreaks`)
- Description: U+200E, U+200F and U+2066 to U+2069 are removed, but not U+061C (Arabic letter mark) nor U+202A to U+202E. A word start counts only after an ASCII character, so a word after an Arabic comma or a no-break space ranks as "anywhere".
- Proposed fix: Add the two missing mark ranges. Treat Unicode spaces and punctuation as breaks, with an existing property function if the kit has one (not checked).
- Regression test: extend `palette.test.byn:127` with U+061C and U+202B inside a title, and a title with U+060C before the matched word. Mutation: remove one range.
- Lesson: Use one list of direction marks for the whole kit.

### CW-22 A palette refresh moves the highlight to the first row
- Severity: P3. Category: Inconsistency
- Where: `palette.byn:189-200, 268-276` (`refresh`, `filter`)
- Description: A refresh while the palette is open resets the highlighted row to 0. If the user has moved down, Return then runs another command than the one just highlighted.
- Proposed fix: Keep the highlight on the same command id when it is still listed; go to row 0 only when the query changed.
- Regression test: open, Down twice, add a command, refresh; the highlighted id is unchanged. `palette.test.byn:253` checks only that the change shows. Mutation: reset to 0.
- Lesson: Keep a highlight by identity, not by index.

### CW-23 Return as "\r" text submits some controls and not a field
- Severity: P3. Category: Inconsistency
- Where: `field.byn:437-441` (`uiSubmitKey`); "\r" is accepted in `grid-input.byn:104`, `command.byn:142`, `popup.byn:43, 70`, `group.byn:73`
- Description: `uiSubmitKey` takes only "\n". On a host that sends "\r", a field does not submit while a grid activates. Whether a current host sends "\r" was not checked.
- Proposed fix: One `uiIsReturn(e)` used by all.
- Regression test: table over field, grid, group and popup with "\n", "\r" and the key `return`. Mutation: drop "\r" from the function.
- Lesson: Normalise a key once, at the edge.

### CW-24 Page Up and Page Down do three different things in lists of choices
- Severity: P3. Category: Inconsistency
- Where: `popup.byn:79-80` (used, no move), `combo.byn:69-70` (passed on), `list.byn:113, 202` (pages)
- Description: In an open popup the keys are dead; in an open combo they go to the window and may scroll what is behind.
- Proposed fix: Page within the open list in both.
- Regression test: 30 items, Page Down in an open popup and combo moves by the visible rows and the page behind does not scroll. Mutation: return `.goesOn` in combo.
- Lesson: Same as CW-11.

### CW-25 Range arguments have different labels at creation and when set
- Severity: P3. Category: API-Shape
- Where: `ui.byn:2053` (`slider ... from:until:`), `:2080` (`numberField ... from:until:`), `:2311` (`setRange from:to:`), `:2249` (`setDays from:to:`)
- Description: The same inclusive range is `until` in one place and `to` in the other. Elsewhere in the kit `until` is an exclusive end (for example `selectRange`).
- Proposed fix: Use `from:to:` for inclusive ranges, keeping the old labels for one release.
- Regression test: an API-list check that inclusive value ranges use `to`. Mutation: rename one label back.
- Lesson: `until` excludes, `to` includes.

### CW-26 Boolean setters have four shapes
- Severity: P3. Category: API-Shape
- Where: `ui.byn:3934` `setTicked(_, to:)`; `:7089` `setWrap(_, on)`, `:7101` `setFollowEnd(_, on)`, `:7269` `setLineNumbers(_, on)`; `:1167` `setGridHeader(_, shown)`, `:1355` `setColumnHidden(_, at:, hidden)`; `:3225` `setSplitSidebar(_, as:)`
- Description: The value is labelled `to`, `as` or not at all, and one setter is in the negative.
- Proposed fix: `setX(node, to: bool)` throughout.
- Regression test: an API-list check over public `set*` methods whose last parameter is `bool`. Mutation: remove a label.
- Lesson: One label for the new value of a setter.

### CW-27 `scrollTo` means points in one overload and a text offset in the other
- Severity: P3. Category: API-Shape
- Where: `ui.byn:3863` (`at f64 left, by f64 y`), `ui.byn:7035` (`at i64 offset, as align`)
- Description: Both take `view` and `at:`; only the number type and the next label tell them apart.
- Proposed fix: Name the text one for what it does, such as `revealOffset` (proposed name; not in the code now).
- Regression test: compile-only use of both names. A mutation test does not apply.
- Lesson: Overloads share a meaning, not only a name.

### CW-28 The status bar is made by free functions
- Severity: P3. Category: API-Shape
- Where: `status.byn:10` (`statusBar(ref ui, to:, as:)`), `:21` (`setStatus(ref ui, for:, to:)`)
- Description: Other controls are made and set by `Ui` methods, with the name first and then the parent.
- Proposed fix: Add `Ui.statusBar` and `Ui.setStatus`, and keep the free functions as forwards for one release.
- Regression test: both forms give the same tree and access output. Mutation: make the forward drop the text.
- Lesson: One way to create a control.

## Checked and not reported as faults
- The eight findings of `tmp/audit-ui-controls-report.md` appear fixed in the current source, by reading only.
- Two transitions on one node do not overwrite each other: `Styler.show` writes the intermediate values back, and the next one starts from them.
- Toggle and segment animations restart from the current value.
- Focus from a closed tab does not go to a disabled tab: `liveFocus` checks `takesFocus` (`ui.byn:4967-4972`).
- Events a text view holds are posted to the platform again (`uiTextResume`), so unused ones reach `ui.handle`.

## Open, not established
- `act.byn:341-360`: a menu button's `menu` and `press` acts do not look at `.expanded`.
- `menu-bar.byn:55, 182`: an item's `icon` is not copied by `resolved`.
- `tooltip.byn:162-175`: whether `tipNode` can outlive its node.
- `calendar.byn:294-308`: new limits move the key place; focus may stay on another cell.
