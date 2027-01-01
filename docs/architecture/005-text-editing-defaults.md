# 005 — Text-editing defaults per OS

The catalogue spec 006 R1 asks for: every default behavior of a plain-text field on macOS, Windows and Linux
(GTK 4), each row with its primary source. `src/kit/ui/edit/bindings.byn` holds the `implemented` key rows as data,
and `tests/edit-catalogue.test.byn` keeps the two equal.

- **implemented:** built and tested headless for that OS (R12).
- **unsourced:** no primary source states it, so it is not built (R1).
- **deferred:** sourced, but it needs machinery another spec owns: scrolling, menus, focus chains, rich text, the
  OS's input-method or emoji panels. Named here so nothing is silently dropped.

Chords are written as kit.platform names them: `[ctrl-][alt-][shift-][cmd-]<key>`. On a Mac `ctrl` is ⌃, `alt`
is ⌥ and `cmd` is ⌘. Commands use the AppKit `NSStandardKeyBinding` selector names, without the colon, for all
three OSes. A row with two commands runs them in order.

The key tables have a fixed form that `tests/edit-catalogue.test.byn` reads (through a generated copy, since tests
read no files): sections headed `## <OS> — keys`, one chord per row, `| \`chord\` | command[ + command] | sources
| status |`. A row whose status starts with `implemented` must be in the bindings for that OS with the same
commands, and every binding must have such a row.

## Sources

| Id | Source |
|---|---|
| D | `/System/Library/Frameworks/AppKit.framework/Resources/StandardKeyBinding.dict`, macOS 26 (Darwin 25.6). The system's own key-binding table, which NSTextView reads. Read with `plutil -convert json -o - <dict>`; private-use keys are NSEvent.h function-key codes |
| A | Apple, Mac keyboard shortcuts, https://support.apple.com/en-us/102650 (text-editing and "Cut, copy, paste" sections) |
| H | macOS SDK headers: `NSTextView.h` `NSSelectionGranularity` (character, word, paragraph); `NSEvent.h` `doubleClickInterval` ("the time in which a second click must occur…"; a system value); `NSTextInsertionIndicator.h` (the caret blinks and stops during typing) |
| M | Measured on macOS 26: a native NSTextView probe driven with posted mouse events (`scripts/ui-check-macos.sh`, case `nstextview-probe`, T14). The OS's behavior itself is the source where Apple's pages state none |
| S1 | Microsoft, Keyboard shortcuts in Windows, https://support.microsoft.com/en-us/windows/keyboard-shortcuts-in-windows-dcc61a57-8ff0-cffe-9796-cb9706c75eec (text-editing table) |
| S2 | Microsoft, About Edit Controls, https://learn.microsoft.com/en-us/windows/win32/controls/about-edit-controls |
| S3 | Microsoft, About Rich Edit Controls, https://learn.microsoft.com/en-us/windows/win32/controls/about-rich-edit-controls |
| S4 | GetDoubleClickTime, https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getdoubleclicktime |
| S5 | GetCaretBlinkTime, https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getcaretblinktime |
| S6 | GetSystemMetrics (SM_CXDOUBLECLK, SM_CYDOUBLECLK, SM_CXDRAG), https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getsystemmetrics |
| S8 | Windows UX guide, Mouse and pointers, https://learn.microsoft.com/en-us/windows/win32/uxguide/inter-mouse |
| G1 | GTK 4 `gtk/gtktextview.c`, `gtk_text_view_class_init` key bindings, https://gitlab.gnome.org/GNOME/gtk/-/blob/main/gtk/gtktextview.c |
| G2 | GTK 4 `gtk/gtktext.c` (GtkText, the single-line entry), https://gitlab.gnome.org/GNOME/gtk/-/blob/main/gtk/gtktext.c |
| G3 | GtkSettings: gtk-double-click-time (400), gtk-double-click-distance (5), gtk-cursor-blink (TRUE), gtk-cursor-blink-time (1200), gtk-cursor-blink-timeout (10), https://docs.gtk.org/gtk4/class.Settings.html |

## macOS — keys

Every binding of the system dict except `noop`. `implemented` rows are in `bindings.byn`.

| Chord | Command | Source | Status |
|---|---|---|---|
| `alt-backspace` | deleteWordBackward | [D] | implemented |
| `alt-cmd-space` | cycleToNextInputKeyboardLayout | [D] | deferred |
| `alt-delete` | deleteWordForward | [D] | implemented |
| `alt-down` | moveForward + moveToEndOfParagraph | [D] | implemented |
| `alt-escape` | complete | [D] | deferred |
| `alt-left` | moveWordLeft | [D] | implemented |
| `alt-pagedown` | pageDown | [D] | implemented |
| `alt-pageup` | pageUp | [D] | implemented |
| `alt-return` | insertNewlineIgnoringFieldEditor | [D] | implemented |
| `alt-right` | moveWordRight | [D] | implemented |
| `alt-shift-down` | moveParagraphForwardAndModifySelection | [D] | implemented |
| `alt-shift-left` | moveWordLeftAndModifySelection | [D] | implemented |
| `alt-shift-right` | moveWordRightAndModifySelection | [D] | implemented |
| `alt-shift-up` | moveParagraphBackwardAndModifySelection | [D] | implemented |
| `alt-tab` | insertTabIgnoringFieldEditor | [D] | implemented |
| `alt-up` | moveBackward + moveToBeginningOfParagraph | [D] | implemented |
| `backspace` | deleteBackward | [D] | implemented |
| `clear` | delete | [D] | deferred |
| `cmd-.` | cancelOperation | [D] | deferred |
| `cmd-backspace` | deleteToBeginningOfLine | [D] | implemented |
| `cmd-down` | moveToEndOfDocument | [D] | implemented |
| `cmd-left` | moveToLeftEndOfLine | [D] | implemented |
| `cmd-right` | moveToRightEndOfLine | [D] | implemented |
| `cmd-space` | cycleToNextInputScript | [D] | deferred |
| `cmd-up` | moveToBeginningOfDocument | [D] | implemented |
| `ctrl-'` | insertSingleQuoteIgnoringSubstitution | [D] | implemented |
| `ctrl-/` | insertRightToLeftSlash | [D] | implemented |
| `ctrl-a` | moveToBeginningOfParagraph | [D] | implemented |
| `ctrl-alt-b` | moveWordBackward | [D] | implemented |
| `ctrl-alt-backspace` | deleteWordBackward | [D] | implemented |
| `ctrl-alt-cmd-down` | makeTextWritingDirectionNatural | [D] | deferred |
| `ctrl-alt-cmd-left` | makeTextWritingDirectionRightToLeft | [D] | deferred |
| `ctrl-alt-cmd-right` | makeTextWritingDirectionLeftToRight | [D] | deferred |
| `ctrl-alt-f` | moveWordForward | [D] | implemented |
| `ctrl-alt-shift-b` | moveWordBackwardAndModifySelection | [D] | implemented |
| `ctrl-alt-shift-f` | moveWordForwardAndModifySelection | [D] | implemented |
| `ctrl-b` | moveBackward | [D] | implemented |
| `ctrl-backspace` | deleteBackwardByDecomposingPreviousCharacter | [D] | implemented |
| `ctrl-cmd-down` | makeBaseWritingDirectionNatural | [D] | deferred |
| `ctrl-cmd-left` | makeBaseWritingDirectionRightToLeft | [D] | deferred |
| `ctrl-cmd-right` | makeBaseWritingDirectionLeftToRight | [D] | deferred |
| `ctrl-cmd-space` | togglePlatformInputSystem | [D] | deferred |
| `ctrl-d` | deleteForward | [D] | implemented |
| `ctrl-down` | scrollPageDown | [D] | deferred |
| `ctrl-e` | moveToEndOfParagraph | [D] | implemented |
| `ctrl-f` | moveForward | [D] | implemented |
| `ctrl-h` | deleteBackward | [D] | implemented |
| `ctrl-k` | deleteToEndOfParagraph | [D] | implemented |
| `ctrl-l` | centerSelectionInVisibleArea | [D] | deferred |
| `ctrl-left` | moveToLeftEndOfLine | [D] | implemented |
| `ctrl-n` | moveDown | [D] | implemented |
| `ctrl-o` | insertNewlineIgnoringFieldEditor + moveBackward | [D] | implemented |
| `ctrl-p` | moveUp | [D] | implemented |
| `ctrl-return` | insertLineBreak | [D] | implemented |
| `ctrl-right` | moveToRightEndOfLine | [D] | implemented |
| `ctrl-shift-"` | insertDoubleQuoteIgnoringSubstitution | [D] | implemented |
| `ctrl-shift-a` | moveToBeginningOfParagraphAndModifySelection | [D] | implemented |
| `ctrl-shift-b` | moveBackwardAndModifySelection | [D] | implemented |
| `ctrl-shift-e` | moveToEndOfParagraphAndModifySelection | [D] | implemented |
| `ctrl-shift-f` | moveForwardAndModifySelection | [D] | implemented |
| `ctrl-shift-left` | moveToLeftEndOfLineAndModifySelection | [D] | implemented |
| `ctrl-shift-n` | moveDownAndModifySelection | [D] | implemented |
| `ctrl-shift-p` | moveUpAndModifySelection | [D] | implemented |
| `ctrl-shift-right` | moveToRightEndOfLineAndModifySelection | [D] | implemented |
| `ctrl-shift-tab` | selectPreviousKeyView | [D] | deferred |
| `ctrl-shift-v` | pageDownAndModifySelection | [D] | implemented |
| `ctrl-t` | transpose | [D] | implemented |
| `ctrl-tab` | selectNextKeyView | [D] | deferred |
| `ctrl-up` | scrollPageUp | [D] | deferred |
| `ctrl-v` | pageDown | [D] | implemented |
| `ctrl-y` | yank | [D] | implemented |
| `delete` | deleteForward | [D] | implemented |
| `down` | moveDown | [D] | implemented |
| `end` | scrollToEndOfDocument | [D] | deferred |
| `escape` | cancelOperation | [D] | deferred |
| `f5` | complete | [D] | deferred |
| `home` | scrollToBeginningOfDocument | [D] | deferred |
| `left` | moveLeft | [D] | implemented |
| `pagedown` | scrollPageDown | [D] | deferred |
| `pageup` | scrollPageUp | [D] | deferred |
| `return` | insertNewline | [D] | implemented |
| `right` | moveRight | [D] | implemented |
| `shift-cmd-down` | moveToEndOfDocumentAndModifySelection | [D] | implemented |
| `shift-cmd-left` | moveToLeftEndOfLineAndModifySelection | [D] | implemented |
| `shift-cmd-right` | moveToRightEndOfLineAndModifySelection | [D] | implemented |
| `shift-cmd-up` | moveToBeginningOfDocumentAndModifySelection | [D] | implemented |
| `shift-down` | moveDownAndModifySelection | [D] | implemented |
| `shift-end` | moveToEndOfDocumentAndModifySelection | [D] | implemented |
| `shift-home` | moveToBeginningOfDocumentAndModifySelection | [D] | implemented |
| `shift-left` | moveLeftAndModifySelection | [D] | implemented |
| `shift-pagedown` | pageDownAndModifySelection | [D] | implemented |
| `shift-pageup` | pageUpAndModifySelection | [D] | implemented |
| `shift-right` | moveRightAndModifySelection | [D] | implemented |
| `shift-tab` | insertBacktab | [D] | deferred |
| `shift-up` | moveUpAndModifySelection | [D] | implemented |
| `tab` | insertTab | [D] | implemented |
| `up` | moveUp | [D] | implemented |
| `cmd-a` | selectAll | [A] | implemented |
| `cmd-x` | cut | [A] | implemented |
| `cmd-c` | copy | [A] | implemented |
| `cmd-v` | paste | [A] | implemented |
| `cmd-z` | undo | [A] | implemented |
| `shift-cmd-z` | redo | [A] | implemented |

`home`, `end`, `pageup` and `pagedown` scroll a Mac text view and do not move the caret ([D], [A]). Lawh fields do
not scroll yet, so those rows are deferred: the keys do nothing, as on a Mac the caret stays put.

## macOS — mouse, caret, settings

| Behavior | Rule | Source | Status |
|---|---|---|---|
| Click | puts the caret at the nearest caret stop | [M] | implemented |
| Double-click | selects the word under the pointer (granularity word) | [H] [M] | implemented |
| Triple-click | selects the paragraph (granularity paragraph; with no wrap, the text between line breaks) | [H] [M] | implemented |
| Drag after a double- or triple-click | extends by whole words or paragraphs | [H] [M] | implemented |
| Shift-click | extends the selection to the click, at the current granularity | [M] | implemented |
| Drag a selection | moves the text inside the field, one undo step | [M] | implemented |
| ⌥-drag a selection | copies instead of moves | none | unsourced |
| Double-click interval | `+[NSEvent doubleClickInterval]`, the system value | [H] | implemented |
| Caret blink | shown 0.65 s, hidden 0.35 s, with a short fade; steady while typing. Measured from NSTextView's caret layer, macOS 26.6 (2026-12-24); the defaults `NSTextInsertionPointBlinkPeriodOn`/`Off` (ms) override it | [H] | implemented, without the fade; "Prefer non-blinking cursor" keeps it steady |
| Kill buffer | ⌃K cuts to the end of the paragraph into a buffer private to the app; ⌃Y inserts it | [A] | implemented |
| Typing undo coalescing | a run of typing is one undo step | none | unsourced: Lawh's rule, kept from the demo |
| Pointer over text | I-beam | [M] | implemented |
| Context menu, emoji & symbols panel | | | deferred |

## Windows — keys

Conflicts are resolved as in `docs/specs/006-text-editing-defaults/006-plan.md`.

| Chord | Command | Source | Status |
|---|---|---|---|
| `left` | moveLeft | [S1] [S3] | implemented |
| `shift-left` | moveLeftAndModifySelection | [S1] | implemented |
| `right` | moveRight | [S1] [S3] | implemented |
| `shift-right` | moveRightAndModifySelection | [S1] | implemented |
| `up` | moveUp | [S1] | implemented |
| `shift-up` | moveUpAndModifySelection | [S1] | implemented |
| `down` | moveDown | [S1] | implemented |
| `shift-down` | moveDownAndModifySelection | [S1] | implemented |
| `ctrl-left` | moveWordLeft | [S1] [S3] | implemented |
| `ctrl-shift-left` | moveWordLeftAndModifySelection | [S1] | implemented |
| `ctrl-right` | moveWordRight | [S1] [S3] | implemented |
| `ctrl-shift-right` | moveWordRightAndModifySelection | [S1] | implemented |
| `ctrl-up` | moveParagraphBackward | [S1] | implemented |
| `ctrl-shift-up` | moveParagraphBackwardAndModifySelection | [S1] | implemented |
| `ctrl-down` | moveParagraphForward | [S1] | implemented |
| `ctrl-shift-down` | moveParagraphForwardAndModifySelection | [S1] | implemented |
| `home` | moveToBeginningOfLine | [S1] | implemented |
| `shift-home` | moveToBeginningOfLineAndModifySelection | [S1] | implemented |
| `end` | moveToEndOfLine | [S1] | implemented |
| `shift-end` | moveToEndOfLineAndModifySelection | [S1] | implemented |
| `ctrl-home` | moveToBeginningOfDocument | [S1] [S3] | implemented |
| `ctrl-shift-home` | moveToBeginningOfDocumentAndModifySelection | [S1] | implemented |
| `ctrl-end` | moveToEndOfDocument | [S1] [S3] | implemented |
| `ctrl-shift-end` | moveToEndOfDocumentAndModifySelection | [S1] | implemented |
| `pageup` | pageUp | [S1] | implemented |
| `shift-pageup` | pageUpAndModifySelection | [S1] | implemented |
| `pagedown` | pageDown | [S1] | implemented |
| `shift-pagedown` | pageDownAndModifySelection | [S1] | implemented |
| `backspace` | deleteBackward | [S1] [S3] | implemented |
| `delete` | deleteForward | [S1] | implemented |
| `ctrl-backspace` | deleteWordBackward | [S1] [S3] | implemented |
| `ctrl-delete` | deleteWordForward | [S1] [S3] | implemented |
| `ctrl-a` | selectAll | [S1] [S3] | implemented |
| `ctrl-c` | copy | [S1] [S3] | implemented |
| `ctrl-insert` | copy | [S1] [S3] | implemented |
| `ctrl-x` | cut | [S1] [S3] | implemented |
| `shift-delete` | cut | [S2] [S3] | implemented |
| `ctrl-v` | paste | [S1] [S3] | implemented |
| `shift-insert` | paste | [S1] [S3] | implemented |
| `ctrl-z` | undo | [S1] [S3] | implemented |
| `alt-backspace` | undo | [S2] | implemented |
| `ctrl-y` | redo | [S1] [S3] | implemented |
| `return` | insertNewline | [S2] | implemented |
| `tab` | insertTab | [S2] | implemented |
| `ctrl-shift-z` |  | none | unsourced |
| `insert` | toggleOverwrite | [S3] | deferred |
| `shift-f10` | contextMenu | [S1] | deferred |
| `menu` | contextMenu | [S1] | deferred |

Semantics per OS: the command names are shared, but on Windows they mean what S1 and S3 say, not what AppKit says.

- moveWordRight/Forward (and their AndModifySelection forms) go to the start of the next word, past the space after
  the current one ("Move to start of next word", [S1] [S3]); mac and GTK go to the end of the word.
- deleteWordForward deletes to that same next-word start; mac and GTK delete to the end of the word.
- moveParagraphForward goes to the start of the next paragraph ([S1]); mac and GTK go to the end of the paragraph,
  or of the next one.

## Windows — mouse, caret, settings

| Behavior | Rule | Source | Status |
|---|---|---|---|
| Click | sets the insertion point | [S2] [S8] | implemented |
| Double-click | selects the word under the pointer | [S2] [S8] | implemented |
| Triple-click | selects the paragraph (S8: sentence or paragraph) | [S8] [S3] | implemented |
| Shift-click | extends the selection to the click | [S2] [S8] | implemented |
| Shift+double-click | extends the selection by word | [S2] | implemented |
| Drag | selects while the button is held | [S2] | implemented |
| Drag after a double-click extends by word | | none | unsourced: a drag after a multi-click extends by character on Windows |
| Drag a selection | moves the text (Rich Edit drag-and-drop editing); Esc cancels | [S3] | implemented |
| Pointer hidden while typing | | [S8] | implemented |
| Double-click time and rectangle | `GetDoubleClickTime`, `SM_CXDOUBLECLK`/`SM_CYDOUBLECLK` | [S4] [S6] | implemented through `Platform.settings()`; the defaults are unsourced, so the Windows back end reads the APIs |
| Caret blink | `GetCaretBlinkTime` | [S5] | implemented through `Platform.settings()` |
| Word boundaries | | none | unsourced: UAX #29 is used, the same as GTK |
| Typing undo coalescing | | none | unsourced: Lawh's rule |
| ← and → in mixed-direction text | not recorded from an Edit control yet (decision 012; spec 022, Hands-on 3) | none | unsourced: visual, as on macOS (`Conventions.arrowStyle`) |

## Linux (GTK 4) — keys

From GtkTextView (multi-line, [G1]). GtkText ([G2]) has the same rows minus up/down/page and adds `ctrl-u`.

| Chord | Command | Source | Status |
|---|---|---|---|
| `left` | moveLeft | [G1] | implemented |
| `shift-left` | moveLeftAndModifySelection | [G1] | implemented |
| `right` | moveRight | [G1] | implemented |
| `shift-right` | moveRightAndModifySelection | [G1] | implemented |
| `up` | moveUp | [G1] | implemented |
| `shift-up` | moveUpAndModifySelection | [G1] | implemented |
| `down` | moveDown | [G1] | implemented |
| `shift-down` | moveDownAndModifySelection | [G1] | implemented |
| `ctrl-left` | moveWordLeft | [G1] | implemented |
| `ctrl-shift-left` | moveWordLeftAndModifySelection | [G1] | implemented |
| `ctrl-right` | moveWordRight | [G1] | implemented |
| `ctrl-shift-right` | moveWordRightAndModifySelection | [G1] | implemented |
| `ctrl-up` | moveParagraphBackward | [G1] | implemented |
| `ctrl-shift-up` | moveParagraphBackwardAndModifySelection | [G1] | implemented |
| `ctrl-down` | moveParagraphForward | [G1] | implemented |
| `ctrl-shift-down` | moveParagraphForwardAndModifySelection | [G1] | implemented |
| `home` | moveToBeginningOfLine | [G1] | implemented |
| `shift-home` | moveToBeginningOfLineAndModifySelection | [G1] | implemented |
| `end` | moveToEndOfLine | [G1] | implemented |
| `shift-end` | moveToEndOfLineAndModifySelection | [G1] | implemented |
| `ctrl-home` | moveToBeginningOfDocument | [G1] | implemented |
| `ctrl-shift-home` | moveToBeginningOfDocumentAndModifySelection | [G1] | implemented |
| `ctrl-end` | moveToEndOfDocument | [G1] | implemented |
| `ctrl-shift-end` | moveToEndOfDocumentAndModifySelection | [G1] | implemented |
| `pageup` | pageUp | [G1] | implemented |
| `shift-pageup` | pageUpAndModifySelection | [G1] | implemented |
| `pagedown` | pageDown | [G1] | implemented |
| `shift-pagedown` | pageDownAndModifySelection | [G1] | implemented |
| `ctrl-pageup` | horizontal page | [G1] | deferred |
| `ctrl-pagedown` | horizontal page | [G1] | deferred |
| `ctrl-a` | selectAll | [G1] | implemented |
| `ctrl-/` | selectAll | [G1] | implemented |
| `ctrl-shift-a` | unselect | [G1] | implemented |
| `ctrl-\` | unselect | [G1] | implemented |
| `delete` | deleteForward | [G1] | implemented |
| `backspace` | deleteBackward | [G1] | implemented |
| `shift-backspace` | deleteBackward | [G1] | implemented |
| `ctrl-delete` | deleteWordForward | [G1] | implemented |
| `ctrl-backspace` | deleteWordBackward | [G1] | implemented |
| `ctrl-shift-delete` | deleteToEndOfParagraph | [G1] | implemented |
| `ctrl-shift-backspace` | deleteToBeginningOfParagraph | [G1] | implemented |
| `ctrl-u` | deleteToBeginningOfParagraph | [G2] | implemented (single-line field only) |
| `ctrl-x` | cut | [G1] | implemented |
| `shift-delete` | cut | [G1] | implemented |
| `ctrl-c` | copy | [G1] | implemented |
| `ctrl-insert` | copy | [G1] | implemented |
| `ctrl-v` | paste | [G1] | implemented |
| `shift-insert` | paste | [G1] | implemented |
| `ctrl-z` | undo | [G1] | implemented |
| `ctrl-y` | redo | [G1] | implemented |
| `ctrl-shift-z` | redo | [G1] | implemented |
| `return` | insertNewline | [G1] | implemented |
| `tab` | insertTab | [G1] | implemented |
| `insert` | toggleOverwrite | [G1] | deferred |
| `f7` | toggleCaretBrowsing | [G1] | deferred |
| `ctrl-.` | emojiPicker | [G1] | deferred |
| `ctrl-;` | emojiPicker | [G1] | deferred |
| `ctrl-tab` | selectNextKeyView | [G1] | deferred |
| `ctrl-shift-tab` | selectPreviousKeyView | [G1] | deferred |
| `shift-f10` | contextMenu | [G1] | deferred |
| `menu` | contextMenu | [G1] | deferred |
| `ctrl-shift-t` | toggleDirection | [G2] | deferred |

## Linux (GTK 4) — mouse, caret, settings

| Behavior | Rule | Source | Status |
|---|---|---|---|
| Double-click | selects words | [G1] [G2] | implemented |
| Triple-click | selects lines (with no wrap, the text between line breaks) | [G1] [G2] | implemented |
| Drag after a double- or triple-click | extends by word or line | [G1] [G2] | implemented |
| Shift-click | extends the selection at the current granularity | [G1] [G2] | implemented |
| Middle click | pastes PRIMARY at the pointer | [G2] | implemented |
| A selection sets PRIMARY | | [G2] | implemented |
| Drag a selection | moves it (COPY\|MOVE, source deleted on MOVE) | [G1] | implemented |
| Double-click time, distance | 400 ms, 5 px | [G3] | implemented |
| Caret blink | 1200 ms cycle, stops after 10 s idle | [G3] | implemented |
| Word boundaries | Pango log attributes (UAX #29) | [G1] [G2] | implemented with UAX #29 |
