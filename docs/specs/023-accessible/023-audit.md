# 023 audit — what Lawh's controls tell assistive apps
Created: 2026-12-24. Read in the code at 972ede63; `file:line` are at the end of this branch. Spec `023-spec.md`.

**How.** Every control's code was read, with the publisher and the macOS sink. AppKit's side was measured by two Swift
programs on macOS 26 (window never ordered in, activation policy `.prohibited`), called **[P]**; 020's research
(`docs/research/native-controls-2026-12-24.md`, on `integrate/worker-handoff-2026-12-24`) is **[N]**. Constants are from
the macOS 26 SDK's `NSAccessibilityConstants.h`, **[S]**. **WCAG** is 2.2 (w3.org/TR/WCAG22).
**Nothing here was heard**: no VoiceOver was run. Lines that rest on what it says are marked *(unheard)*.

Severity: **blocks** (the task can't be done), **high** (done only with help or luck), **medium**, **low**.

## Fixed on this branch

| # | What a user met | Where | Severity |
|---|---|---|---|
| A1 | Blind: a ticked menu item ("Word Wrap") said nothing of its tick; only the picture of one showed | `Ui.setTicked`, `ui.byn:2655` | high |
| A2 | Blind: no tab said it was the active one: the flag was set, the capability was not | `Ui.addTab`, `ui.byn:2807` | high |
| A3 | Blind: a field's placeholder ("Type a name") was dropped from the tree and put nowhere else | `field.byn:126`, `node.byn` `axTree` | medium |
| A4 | Blind: a spinner was a group holding three nameless groups. Now AXBusyIndicator, as AppKit's [P] | `Ui.axTree`, `Ui.isSpinner` | medium |
| A5 | Blind: each separator line was a nameless "splitter" stop. AppKit's separator is no element [P] | `Ui.isLine` | medium |
| A6 | Tremor, or anyone who rests on a control before clicking: the click that closed its tooltip was swallowed, so the button needed a second one | `Ui.handle` | high |
| A7 | Keyboard: Tab went to controls scrolled out of view and nothing moved, so the focus could not be seen (WCAG 2.4.7, 2.4.11) | `Ui.bringInView`, `ui.byn:2700` | high |
| A8 | Blind: rows and cells of a disabled grid, and rows of a disabled list, said they were enabled; selecting a cell by VoiceOver worked in a disabled grid and behind an open dialog | `grid-access.byn`, `Ui.disableListRows` | medium |
| A9 | Blind: of buttons that act as a choice (`c.setSelected`), one never chosen didn't say it was not | `view/controls.byn` `setSelected` | low |

Each has a test that fails without the fix (`tests/control-access.test.byn`; A8 also `control-grid-access`, A9
`view-controls`).

## Open, by control
"AppKit" is what its own control publishes. R numbers are the spec's.

| # | Control | What is published, against AppKit | Who meets what | Severity | Fix |
|---|---|---|---|---|---|
| B1 | **All but grid cells and text views** | No action reaches the app: `route` takes `ax` events for grids only (`ui.byn:3959`), and elements are plain `NSAccessibilityElement`s (`macos/ax.byn:275`). AppKit: AXPress, AXIncrement, AXShowMenu [N] | VoiceOver, Voice Control, Switch Control and Full Keyboard Access can find a button and not press it but by a synthetic click *(unheard)*. The plain element even answers that it can press, and does nothing [P] | **blocks** | 020 R17 (T5); R1 to R4 here for tabs, rows, headers, dividers |
| B2 | Menu item | AXButton in an AXMenu (`node/ax.byn:195`; `menuItem` makes a button, `ui.byn:447`). AppKit: AXMenuItem with its key equivalent and mark | "Button" in a menu, no shortcut said: it is a child, and a button's children are left out (`ui.byn:6762`) | high | R5 |
| B3 | Menu | Opening one posts nothing but a layout change, highlights nothing and leaves the focus on the button (`overlay`, `ui.byn:2881`) | A blind user presses "Edit menu" and hears nothing; must guess ↓ | high | R14, R20 |
| B4 | Dialog | AXGroup/AXDialog, named by `v.beginDialog`. Opening it takes the focus from everything (`unfocus`, `ui.byn:2898`) and gives it to nothing. No AXModal | VoiceOver is told the window has the focus; the dialog's name and question go unheard until Tab | **high** | R20; 020 R74 does sheets only |
| B5 | Tab bar | Named AXTabGroup possible, not required; tabs AXRadioButton/AXTabButton with AXSelected (A2), where AppKit gives AXValue 1 and 0 [P]. No key reaches it (`ui.byn:2807` attaches no behavior); the × is out of the tree and its name is English in the code (`ui.byn:2819`) | Keyboard, blind, switch: tabs can't be changed, closed or moved | **blocks** | 020 R78, R79 (T32); R2, R6 here |
| B6 | One-line field, text area | Value, selection, placeholder. Not AXStringForRange, AXBoundsForRange, AXLineForIndex: only a node with `area` gets the text class (`field.byn:126`, `macos/ax.byn:274`) | VoiceOver can read a field whole; by letter, word or line it has nothing to ask *(unheard)*. whether Zoom follows the caret was not tried | **high** | R8; ends with 018 T24, T25 |
| B7 | Label | AXStaticText with the text as its *label* (`node/ax.byn:194`, `macos/ax.byn:343`). AppKit: as its **value** [P] | A tool that reads values finds an empty text; selection of its text by VoiceOver has nothing to work on | medium | R7 |
| B8 | Heading | A label of class `heading`, as any other text (`view.byn:173`). macOS 26 has AXHeading and AXHeadingLevel [S] | The rotor's Headings list is empty; no way to jump between sections | high | R9 |
| B9 | Window's areas | No landmark, no toolbar call; status bar is an AXGroup (`node/ax.byn:216`), named | No jumping between sidebar, content and status bar | medium | R10 |
| B10 | Status bar, results | A change of a label sets AXLabel and posts nothing (`ax.byn:389`). `Platform.announce` exists, always at high priority (`appkit.byn:3480`); the kit calls it once, for a change of language (`ui.byn:2344`); `View` has no call | "12 files moved", "No results", "Saved" are never heard (WCAG 4.1.3) | **high** | R17 to R19 |
| B11 | Error in a field | A red border: class `invalid` (`controls.css:305`). Nothing in the tree | Blind: a refused value looks accepted. Color-blind: hue alone (WCAG 1.4.1) | high | R11 |
| B12 | Busy control | `loading` flag (`ui.byn:2024`) is not in the tree; the spinner inside a button is left out | "Save" that is saving sounds idle, and is pressed again | medium | R12 |
| B13 | Grid header | AXCell (`grid-access.byn:77`). AppKit: AXButton/AXSortButton with AXSortDirection and AXPress [P] | Which column sorts, and which way, is not said | high | R13 |
| B14 | Grid, by keyboard | Sort, resize and move a column come from the pointer only (`grid-header.byn:56, 172, 187`) | Keyboard and switch users can't sort (WCAG 2.1.1, 2.5.7) | **high** | R23 |
| B15 | Grid rows | AXRow, no subrole. AppKit: AXTableRow, AXOutlineRow [P]. A tree row says AXExpanded (`macos/ax.byn:328`); AppKit's says AXDisclosing, AXDisclosedByRow, AXDisclosedRows [P] | VoiceOver opens an outline row by setting AXDisclosing *(unheard)*: it can't here | high | R13, R2 |
| B16 | Grid selection | An assistive app can only select one row alone (`macos/ax.byn:111`: `on` only) | No picking of several files by VoiceOver | medium | R2 |
| B17 | Grid columns | AXColumn with no header, index or name (`grid-access.byn:85`). AppKit: AXHeader, AXIndex, AXRows [P] | Column navigation has no names to say | low | R13 |
| B18 | List | AXList of AXGroups (`node/ax.byn:199-200`), rows with place and AXSelected. No AXSelectedChildren, no action | A row can't be selected or opened but by the keyboard; "group" is said | high | R2, R13 |
| B19 | List's section heading | An ordinary row, counted in the place (`setRowSkips`, `ui.byn:1787`) | "Favorites, 1 of 9" though it can't be chosen | medium | R9 |
| B20 | Split divider | AXSplitter with a range, no name (`ui.byn:2088`); no increment | "Splitter", which one? (AppKit's has no name either [P]) | medium | R3, R6 |
| B21 | Scroll view | Always a Tab stop with no name (`scrollable`, `ui.byn:1729`), also when all of it fits | An extra silent stop on each page | medium | R21 |
| B22 | Focused control disabled | Keeps the focus (`setEnabled`, `ui.byn:2665`); 019 R25 calls that a broken app | Keys do nothing, and nothing is said: the "Next" button that dims on press | high | R22 |
| B23 | Menu's opener gone | After "Delete" the focus goes back only if the opener lives (`ui.byn:3074`), else nowhere; a dialog looks for the next control | Keyboard user starts from the window's top | medium | R22 |
| B24 | `c.focus`, `focus` from an assistive app | Scrolls nothing (`ui.byn:2676`); A7 is for Tab only | "Fix this field" put out of view | medium | R21 |
| B25 | Canvas | AXImage (`node/ax.byn:226`), also when it takes keys and focus; with no name it stays in the tree, nameless | A drawn control sounds like a picture | medium | R6, R7 |
| B26 | Image with no name | Left out without a word (`access.byn:19`), whether decorative or forgotten | The forgotten one is never noticed | low | X5 |
| B27 | Label beside a control | `labelledBy` can only be given by `Ui.setAccess`; `View` has no call | A label and its field are two strangers; clicking the label does nothing | medium | R6 |
| B28 | Help | Only from a tooltip, and `View` has none yet (020 R81) | | low | 020 T14 |
| B29 | Notifications | `AxNote` is value, focus, layout, selection (`ax.byn:201`). A tick of selection or expansion posts AXValueChanged on the row. Never posted: AXRowExpanded and Collapsed, AXRowCountChanged, AXSelectedCellsChanged, AXSelectedChildrenChanged, AXTitleChanged, AXUIElementDestroyed (`drop`, `macos/ax.byn:404`). 017 R42 asks for two of them | Changes go unheard, or are said twice; a client may hold a dead element | high | R15 |
| B30 | Whether a client is on | `axActive` asks for VoiceOver and Switch Control (`appkit.byn:869`) | With Voice Control or Zoom a grid's cell tips are missing; a text view is empty until first asked | medium | R16 |
| B31 | Checkbox, progress, image, icon, scroll bar | As AppKit, but for B1. The switch role is AXCheckBox/AXSwitch, AppKit's AXButton/AXSwitch [N] | | low | 020 R39 |
| B32 | Language of a text | None. macOS 26 has AXLanguage for an element, older ones a text attribute [S] | Arabic names read by an English voice, if VoiceOver doesn't guess *(unheard)* | low | R7 |

## Keyboard
- Kept: every control with a behavior is a Tab stop whatever macOS's "Keyboard navigation" setting is; Tab order is the
  tree's (`focus.byn`); it stays in the top dialog; closing a dialog gives the focus back (L026); a list or grid is one
  stop; Tab types a tab only in a text view, which gives ⌃⇥ out.
- A disabled control is no stop, as in AppKit.
- Not reachable: tabs (B5), sorting and column widths (B14), a tooltip's text (AppKit shows none by keyboard either;
  assistive apps get it as help).
- Drag has another way for: scroll bars (keys, wheel), dividers (arrows), selection (Shift and arrows). None for moving a
  tab or a column, or for a drop on a list; the app must give a command (WCAG 2.5.7).

## Sizes (WCAG 2.5.8 asks for 24 by 24, or as much room around)

| Target | Size | Passes |
|---|---|---|
| Button, field | 28 high, 24 compact | yes |
| Checkbox | 20 high (18 compact), its label part of it | with 4 (6 compact) of room to the next; the default gap is 8 |
| Menu item | 22 high, no gap (`tokens.css:119`) | **no**; AppKit's are not larger, and the arrows do the same |
| Tab's × | 16 by 16 (`controls.css:489`), inside the tab, which is a target too | **no** |
| Tag dot | 14 by 14, 6 apart (`controls.css:592`), so 20 from center to center | **no** |
| Split divider | 7 across (`split.byn:13`) | **no**; the arrows do the same |
| Scroll thumb | 6 across, 10 under the pointer (`controls.css:238`) | **no**; the wheel and keys do the same |

"The same by another way" is WCAG's *equivalent* exception only when that way is itself a control on the page, so keys
alone don't meet it. The owner decides (question 2).

## Text size
Sizes are fixed points: body 13, small 12, caption 11 (`tokens.css:73-76`). No setting is read (`PlatformSettings`,
`platform.byn:343`), though 011 R13 promises the system's text size, and `View` has no zoom. WCAG 1.4.4 asks for 200% with
nothing lost. Medium vision loss: Lawh apps stay small, or the whole screen is zoomed. **High** (R26).

## Motion, transparency, color
- Reduced motion stops the progress segment and the spinner's dots (`ui.byn` `moves`; `progress.byn`). There is no
  other motion. Good. The busy grid cell too (`grid.byn:962`).
- Reduced transparency is not read. Materials are NSVisualEffectViews; that macOS makes
  them opaque itself was not checked. The scrim is a
  flat color. Text on a material is over an unknown color. Low; to be looked at (R28).
- "Differentiate without color" is not read. Shown by hue or shade alone: an invalid field (B11), the selected row and tab
  (below), added, changed and removed lines (`mark-*`). A disabled row's text is only dimmer, as everywhere.

## Contrast
`node scripts/contrast-check.mjs` computes each pair `controls.css` draws from the tokens, under all 8 accents; `--all`
lists every one. **All text on the window, controls, menus, tabs and grids passes 4.5** in the four sets, as do focus ring,
control edges, progress fill and scroll thumbs at 3. 70 pairs don't pass:

| Pair | Needs | light | dark | hc-light | hc-dark |
|---|---|---|---|---|---|
| Code colors on selected text (worst: added, comment) | 4.5 | 3.43 | 3.34 | 3.43 | 3.34 |
| Code colors on a search match | 4.5 | 4.11 | 3.20 | 4.11 | 3.20 |
| Code colors on the **current** match | 4.5 | 2.87 | 2.33 | 2.87 | 2.33 |
| Code colors on another occurrence | 4.5 | 3.99 | 4.15 | 3.99 | 4.15 |
| Code colors on a selection in a window without focus | 4.5 | 3.73 | 3.98 | 3.73 | 3.98 |
| Selected row's fill against the list, focused | 3 | 1.11 (yellow; blue 1.19) | 1.44 | 1.37 | 2.03 |
| The same, not focused | 3 | 1.25 | 1.54 | 1.41 | 1.84 |
| Selected grid row against the rest, focused | 3 | 5.42 | 2.73 | 5.42 | 2.73 |
| Active tab against the bar | 3 | 1.13 | 1.22 | 1.24 | 1.48 |
| Selected text against the page | 3 | 1.49 | 1.83 | 1.49 | 2.37 |
| Tag dots on the menu (worst: yellow) | 3 | 1.43 | 4.72 | 1.43 | 7.02 |
| Progress track against the window | 3 | 1.13 | 1.43 | 1.41 | 1.48 |

Two things behind it:
- **Increased contrast doesn't reach grids and text views.** The `prefers-contrast` blocks (`tokens.css:205, 239`) set no
  `--grid-*`, `--view-*`, `--token-*`, `--mark-*` or `--tab-hover`, so those columns repeat light and dark. **High**: the
  person who asked for it gets none in the two largest controls.
- A fill under 3:1 as the only sign of selection is debatable under WCAG 1.4.11, and AppKit does it too; a list's focused
  row has its ring besides. It is a real loss in increased contrast, where the user asked for more.

Proposed colors, with their numbers, are in the spec (R25). None was changed.
