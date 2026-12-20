Source: https://doc.qt.io/qt-6/qlineedit.html
Title: QLineEdit Class | Qt Widgets | Qt 6.12.1
Fetched: 2026-12-19T06:52:20.647Z

On this page

# QLineEdit Class

The QLineEdit widget is a one-line text editor. More...

| Header: | #include |
| --- | --- |
| CMake: | find_package(Qt6 REQUIRED COMPONENTS Widgets) target_link_libraries(mytarget PRIVATE Qt6::Widgets) |
| qmake: | QT += widgets |
| Inherits: | QWidget |

- [List of all members, including inherited members](https://doc.qt.io/qt-6/qlineedit-members.html)

## Public Types

| enum | ActionPosition { LeadingPosition, TrailingPosition } |
| --- | --- |
| enum | EchoMode { Normal, NoEcho, Password, PasswordEchoOnEdit } |

## Properties

| acceptableInput : bool alignment : Qt::Alignment clearButtonEnabled : bool cursorMoveStyle : Qt::CursorMoveStyle cursorPosition : int displayText : QString dragEnabled : bool echoMode : EchoMode frame : bool hasSelectedText : bool | inputMask : QString maxLength : int modified : bool placeholderText : QString readOnly : bool redoAvailable : bool selectedText : QString text : QString undoAvailable : bool |
| --- | --- |

## Public Functions

| | QLineEdit(QWidget *parent = nullptr) |
| --- | --- |
| | QLineEdit(const QString &contents, QWidget *parent = nullptr) |
| virtual | ~QLineEdit() |
| void | addAction(QAction *action, QLineEdit::ActionPosition position) |
| QAction * | addAction(const QIcon &icon, QLineEdit::ActionPosition position) |
| Qt::Alignment | alignment() const |
| void | backspace() |
| QCompleter * | completer() const |
| QMenu * | createStandardContextMenu() |
| void | cursorBackward(bool mark, int steps = 1) |
| void | cursorForward(bool mark, int steps = 1) |
| Qt::CursorMoveStyle | cursorMoveStyle() const |
| int | cursorPosition() const |
| int | cursorPositionAt(const QPoint &pos) |
| void | cursorWordBackward(bool mark) |
| void | cursorWordForward(bool mark) |
| void | del() |
| void | deselect() |
| QString | displayText() const |
| bool | dragEnabled() const |
| QLineEdit::EchoMode | echoMode() const |
| void | end(bool mark) |
| bool | hasAcceptableInput() const |
| bool | hasFrame() const |
| bool | hasSelectedText() const |
| void | home(bool mark) |
| QString | inputMask() const |
| void | insert(const QString &newText) |
| bool | isClearButtonEnabled() const |
| bool | isModified() const |
| bool | isReadOnly() const |
| bool | isRedoAvailable() const |
| bool | isUndoAvailable() const |
| int | maxLength() const |
| QString | placeholderText() const |
| QString | selectedText() const |
| int | selectionEnd() const |
| int | selectionLength() const |
| int | selectionStart() const |
| void | setAlignment(Qt::Alignment flag) |
| void | setClearButtonEnabled(bool enable) |
| void | setCompleter(QCompleter *c) |
| void | setCursorMoveStyle(Qt::CursorMoveStyle style) |
| void | setCursorPosition(int) |
| void | setDragEnabled(bool b) |
| void | setEchoMode(QLineEdit::EchoMode) |
| void | setFrame(bool) |
| void | setInputMask(const QString &inputMask) |
| void | setMaxLength(int) |
| void | setModified(bool) |
| void | setPlaceholderText(const QString &) |
| void | setReadOnly(bool) |
| void | setSelection(int start, int length) |
| void | setTextMargins(const QMargins &margins) |
| void | setTextMargins(int left, int top, int right, int bottom) |
| void | setValidator(const QValidator *v) |
| QString | text() const |
| QMargins | textMargins() const |
| const QValidator * | validator() const |

## Reimplemented Public Functions

| virtual bool | event(QEvent *e) override |
| --- | --- |
| virtual QVariant | inputMethodQuery(Qt::InputMethodQuery property) const override |
| virtual QSize | minimumSizeHint() const override |
| virtual QSize | sizeHint() const override |
| virtual void | timerEvent(QTimerEvent *e) override |

## Public Slots

| void | clear() |
| --- | --- |
| void | copy() const |
| void | cut() |
| void | paste() |
| void | redo() |
| void | selectAll() |
| void | setText(const QString &) |
| void | undo() |

## Signals

| void | cursorPositionChanged(int oldPos, int newPos) |
| --- | --- |
| void | editingFinished() |
| void | inputRejected() |
| void | returnPressed() |
| void | selectionChanged() |
| void | textChanged(const QString &text) |
| void | textEdited(const QString &text) |

## Protected Functions

| QRect | cursorRect() const |
| --- | --- |
| virtual void | initStyleOption(QStyleOptionFrame *option) const |

## Reimplemented Protected Functions

| virtual void | changeEvent(QEvent *ev) override |
| --- | --- |
| virtual void | contextMenuEvent(QContextMenuEvent *event) override |
| virtual void | dragEnterEvent(QDragEnterEvent *e) override |
| virtual void | dragLeaveEvent(QDragLeaveEvent *e) override |
| virtual void | dragMoveEvent(QDragMoveEvent *e) override |
| virtual void | dropEvent(QDropEvent *e) override |
| virtual void | focusInEvent(QFocusEvent *e) override |
| virtual void | focusOutEvent(QFocusEvent *e) override |
| virtual void | inputMethodEvent(QInputMethodEvent *e) override |
| virtual void | keyPressEvent(QKeyEvent *event) override |
| virtual void | keyReleaseEvent(QKeyEvent *e) override |
| virtual void | mouseDoubleClickEvent(QMouseEvent *e) override |
| virtual void | mouseMoveEvent(QMouseEvent *e) override |
| virtual void | mousePressEvent(QMouseEvent *e) override |
| virtual void | mouseReleaseEvent(QMouseEvent *e) override |
| virtual void | paintEvent(QPaintEvent *) override |

## Detailed Description

A line edit allows users to enter and edit a single line of plain text with useful editing functions, including undo and redo, cut and paste, and drag and drop.

By changing the [echoMode](https://doc.qt.io/qt-6/qlineedit.html#echoMode-prop)() of a line edit, it can also be used as a write-only field for inputs such as passwords.

[QTextEdit](https://doc.qt.io/qt-6/qtextedit.html) is a related class that allows multi-line, rich text editing.

### Constraining Text

Use [maxLength](https://doc.qt.io/qt-6/qlineedit.html#maxLength-prop) to define the maximum permitted length of a text. You can use a [inputMask](https://doc.qt.io/qt-6/qlineedit.html#inputMask-prop) and [setValidator](https://doc.qt.io/qt-6/qlineedit.html#setValidator)() to further constrain the text content.

### Editing Text

You can change the text with [setText](https://doc.qt.io/qt-6/qlineedit.html#text-prop)() or [insert](https://doc.qt.io/qt-6/qlineedit.html#insert)(). Use [text](https://doc.qt.io/qt-6/qlineedit.html#text-prop)() to retrieve the text and [displayText](https://doc.qt.io/qt-6/qlineedit.html#displayText-prop)() to retrieve the displayed text (which may be different, see [EchoMode](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum)). You can select the text with [setSelection](https://doc.qt.io/qt-6/qlineedit.html#setSelection)() or [selectAll](https://doc.qt.io/qt-6/qlineedit.html#selectAll)(), and you can [cut](https://doc.qt.io/qt-6/qlineedit.html#cut)(), [copy](https://doc.qt.io/qt-6/qlineedit.html#copy)(), and [paste](https://doc.qt.io/qt-6/qlineedit.html#paste)() the selection. To align the text, use [setAlignment](https://doc.qt.io/qt-6/qlineedit.html#alignment-prop)().

When the text changes, the [textChanged](https://doc.qt.io/qt-6/qlineedit.html#textChanged)() signal is emitted. When the text changes in some other way than by calling [setText](https://doc.qt.io/qt-6/qlineedit.html#text-prop)(), the [textEdited](https://doc.qt.io/qt-6/qlineedit.html#textEdited)() signal is emitted. When the cursor is moved, the [cursorPositionChanged](https://doc.qt.io/qt-6/qlineedit.html#cursorPositionChanged)() signal is emitted. And when the Return or Enter key is selected, the [returnPressed](https://doc.qt.io/qt-6/qlineedit.html#returnPressed)() signal is emitted.

When text editing is finished, either because the line edit lost focus or Return/Enter was selected, the [editingFinished](https://doc.qt.io/qt-6/qlineedit.html#editingFinished)() signal is emitted.

If the line edit focus is lost without any text changes, the [editingFinished](https://doc.qt.io/qt-6/qlineedit.html#editingFinished)() signal won't be emitted.

If there is a validator set on the line edit, the [returnPressed](https://doc.qt.io/qt-6/qlineedit.html#returnPressed)()/[editingFinished](https://doc.qt.io/qt-6/qlineedit.html#editingFinished)() signals will only be emitted if the validator returns [QValidator::Acceptable](https://doc.qt.io/qt-6/qvalidator.html#State-enum).

For more information on the many ways that QLineEdit can be used, see [Line Edits Example](https://doc.qt.io/qt-6/qtwidgets-widgets-lineedits-example.html), which also provides a selection of line edit examples that show the effects of various properties and validators on the input and output supplied by the user.

### Setting a Frame

By default, QLineEdits have a frame as specified in the platform style guides. You can turn the frame off by calling [setFrame](https://doc.qt.io/qt-6/qlineedit.html#frame-prop)(false).

### Default Key Bindings

The table below describes the default key bindings.

**Note:**The line edit also provides a context menu (usually invoked by a right-click) that presents some of the editing options listed below.

| Keystroke | Action |
| --- | --- |
| Left Arrow | Moves the cursor one character to the left. |
| Shift+Left Arrow | Moves and selects text one character to the left. |
| Right Arrow | Moves the cursor one character to the right. |
| Shift+Right Arrow | Moves and selects text one character to the right. |
| Home | Moves the cursor to the beginning of the line. |
| End | Moves the cursor to the end of the line. |
| Backspace | Deletes the character to the left of the cursor. |
| Ctrl+Backspace | Deletes the word to the left of the cursor. |
| Delete | Deletes the character to the right of the cursor. |
| Ctrl+Delete | Deletes the word to the right of the cursor. |
| Ctrl+A | Selects all. |
| Ctrl+C | Copies the selected text to the clipboard. |
| Ctrl+Insert | Copies the selected text to the clipboard. |
| Ctrl+K | Deletes to the end of the line. |
| Ctrl+V | Pastes the clipboard text into line edit. |
| Shift+Insert | Pastes the clipboard text into line edit. |
| Ctrl+X | Deletes the selected text and copies it to the clipboard. |
| Shift+Delete | Deletes the selected text and copies it to the clipboard. |
| Ctrl+Z | Undoes the last operation. |
| Ctrl+Y | Redoes the last undone operation. |

Any other keystroke that represents a valid character, will cause the character to be inserted into the line edit.

**See also**[QTextEdit](https://doc.qt.io/qt-6/qtextedit.html), [QLabel](https://doc.qt.io/qt-6/qlabel.html), [QComboBox](https://doc.qt.io/qt-6/qcombobox.html), and [Line Edits Example](https://doc.qt.io/qt-6/qtwidgets-widgets-lineedits-example.html).

## Member Type Documentation

### enum QLineEdit::ActionPosition

This enum type describes how a line edit should display the action widgets to be added.

| Constant | Value | Description |
| --- | --- | --- |
| QLineEdit::LeadingPosition | 0 | The widget is displayed to the left of the text when using layout direction Qt::LeftToRight or to the right when using Qt::RightToLeft, respectively. |
| QLineEdit::TrailingPosition | 1 | The widget is displayed to the right of the text when using layout direction Qt::LeftToRight or to the left when using Qt::RightToLeft, respectively. |

**See also**[addAction](https://doc.qt.io/qt-6/qlineedit.html#addAction)(), [removeAction](https://doc.qt.io/qt-6/qwidget.html#removeAction)(), and [QWidget::layoutDirection](https://doc.qt.io/qt-6/qwidget.html#layoutDirection-prop).

### enum QLineEdit::EchoMode

This enum type describes how a line edit should display its contents.

| Constant | Value | Description |
| --- | --- | --- |
| QLineEdit::Normal | 0 | Display characters as they are entered. This is the default. |
| QLineEdit::NoEcho | 1 | Do not display anything. This may be appropriate for passwords where even the length of the password should be kept secret. |
| QLineEdit::Password | 2 | Display platform-dependent password mask characters instead of the characters actually entered. |
| QLineEdit::PasswordEchoOnEdit | 3 | Display characters only while they are entered. Otherwise, display characters as with Password. |

**See also**[setEchoMode](https://doc.qt.io/qt-6/qlineedit.html#echoMode-prop)() and [echoMode](https://doc.qt.io/qt-6/qlineedit.html#echoMode-prop)().

## Property Documentation

### [read-only] acceptableInput : bool

This property holds whether the input satisfies the [inputMask](https://doc.qt.io/qt-6/qlineedit.html#inputMask-prop) and the validator.

By default, this property is `true`.

**Access functions:**

| bool | hasAcceptableInput() const |
| --- | --- |

**See also**[setInputMask](https://doc.qt.io/qt-6/qlineedit.html#inputMask-prop)() and [setValidator](https://doc.qt.io/qt-6/qlineedit.html#setValidator)().

### alignment : Qt::Alignment

This property holds the alignment of the line edit.

Both horizontal and vertical alignment is allowed here, [Qt::AlignJustify](https://doc.qt.io/qt-6/qt.html#AlignmentFlag-enum) will map to [Qt::AlignLeft](https://doc.qt.io/qt-6/qt.html#AlignmentFlag-enum).

By default, this property contains a combination of [Qt::AlignLeft](https://doc.qt.io/qt-6/qt.html#AlignmentFlag-enum) and [Qt::AlignVCenter](https://doc.qt.io/qt-6/qt.html#AlignmentFlag-enum).

**Access functions:**

| Qt::Alignment | alignment() const |
| --- | --- |
| void | setAlignment(Qt::Alignment flag) |

**See also**[Qt::Alignment](https://doc.qt.io/qt-6/qt.html#AlignmentFlag-enum).

### clearButtonEnabled : bool

This property holds whether the line edit displays a clear button when it is not empty.

If enabled, the line edit displays a trailing **clear** button when it contains some text. Otherwise, the line edit does not show a **clear** button (the default).

**Access functions:**

| bool | isClearButtonEnabled() const |
| --- | --- |
| void | setClearButtonEnabled(bool enable) |

**See also**[addAction](https://doc.qt.io/qt-6/qlineedit.html#addAction)() and [removeAction](https://doc.qt.io/qt-6/qwidget.html#removeAction)().

### cursorMoveStyle : Qt::CursorMoveStyle

This property holds the movement style of the cursor in this line edit.

When this property is set to [Qt::VisualMoveStyle](https://doc.qt.io/qt-6/qt.html#CursorMoveStyle-enum), the line edit will use a visual movement style. Using the left arrow key will always cause the cursor to move left, regardless of the text's writing direction. The same behavior applies to the right arrow key.

When the property is set to [Qt::LogicalMoveStyle](https://doc.qt.io/qt-6/qt.html#CursorMoveStyle-enum) (the default), within a left-to-right (LTR) text block, using the left arrow key will increase the cursor position, whereas using the right arrow key will decrease the cursor position. If the text block is right-to-left (RTL), the opposite behavior applies.

**Access functions:**

| Qt::CursorMoveStyle | cursorMoveStyle() const |
| --- | --- |
| void | setCursorMoveStyle(Qt::CursorMoveStyle style) |

### cursorPosition : int

This property holds the current cursor position for this line edit.

Setting the cursor position causes a repaint when appropriate.

By default, this property contains a value of 0.

**Access functions:**

| int | cursorPosition() const |
| --- | --- |
| void | setCursorPosition(int) |

### [read-only] displayText : QString

This property holds the displayed text.

If [echoMode](https://doc.qt.io/qt-6/qlineedit.html#echoMode-prop) is [Normal](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum), this returns the same as [text](https://doc.qt.io/qt-6/qlineedit.html#text-prop)(). If [EchoMode](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum) is [Password](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum) or [PasswordEchoOnEdit](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum), it returns a string of platform-dependent password mask characters (e.g. "******"). If [EchoMode](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum) is [NoEcho](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum), it returns an empty string.

By default, this property contains an empty string.

**Access functions:**

| QString | displayText() const |
| --- | --- |

**See also**[setEchoMode](https://doc.qt.io/qt-6/qlineedit.html#echoMode-prop)(), [text](https://doc.qt.io/qt-6/qlineedit.html#text-prop)(), and [EchoMode](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum).

### dragEnabled : bool

This property holds whether the line edit starts a drag if the user presses and moves the mouse on some selected text.

Dragging is disabled by default.

**Access functions:**

| bool | dragEnabled() const |
| --- | --- |
| void | setDragEnabled(bool b) |

### echoMode : EchoMode

This property holds the line edit's echo mode.

The echo mode determines how the text entered in the line edit is displayed (or echoed) to the user.

The most common setting is [Normal](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum), in which the text entered by the user is displayed verbatim. [QLineEdit](https://doc.qt.io/qt-6/qlineedit.html) also supports modes that allow the entered text to be suppressed or obscured: these include [NoEcho](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum), [Password](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum) and [PasswordEchoOnEdit](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum).

The widget's display and the ability to copy or drag the text is affected by this setting.

By default, this property is set to [Normal](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum).

**Access functions:**

| QLineEdit::EchoMode | echoMode() const |
| --- | --- |
| void | setEchoMode(QLineEdit::EchoMode) |

**See also**[EchoMode](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum) and [displayText](https://doc.qt.io/qt-6/qlineedit.html#displayText-prop)().

### frame : bool

This property holds whether the line edit draws itself with a frame.

If enabled (the default), the line edit draws itself inside a frame. Otherwise, the line edit draws itself without any frame.

**Access functions:**

| bool | hasFrame() const |
| --- | --- |
| void | setFrame(bool) |

### [read-only] hasSelectedText : bool

This property holds whether there is any text selected.

hasSelectedText() returns `true` if some or all of the text has been selected by the user. Otherwise, it returns `false`.

By default, this property is `false`.

**Access functions:**

| bool | hasSelectedText() const |
| --- | --- |

**See also**[selectedText](https://doc.qt.io/qt-6/qlineedit.html#selectedText-prop)().

### inputMask : QString

This property holds the validation input mask.

Sets the [QLineEdit](https://doc.qt.io/qt-6/qlineedit.html)'s validation mask. Validators can be used instead of, or in conjunction with masks; see [setValidator](https://doc.qt.io/qt-6/qlineedit.html#setValidator)(). The default is an empty string, which means that no input mask is used.

To unset the mask and return to normal [QLineEdit](https://doc.qt.io/qt-6/qlineedit.html) operation, pass an empty string.

The input mask is an input template string. It can contain the following elements:

| Mask Characters | Defines the Category of input characters that are considered valid in this position. |
| --- | --- |
| Meta Characters | Various special meanings (see details below). |
| Separators | All other characters are regarded as immutable separators. |

The following table shows the mask and meta characters that can be used in an input mask.

| Mask Character | Meaning |
| --- | --- |
| A | Character of the Letter category required, such as A-Z, a-z. |
| a | Character of the Letter category permitted but not required. |
| N | Character of the Letter or Number category required, such as A-Z, a-z, 0-9. |
| n | Character of the Letter or Number category permitted but not required. |
| X | Any non-blank character required. |
| x | Any non-blank character permitted but not required. |
| 9 | Character of the Number category required, such as 0-9. |
| 0 | Character of the Number category permitted but not required. |
| D | Character of the Number category and larger than zero required, such as 1-9. |
| d | Character of the Number category and larger than zero permitted but not required, such as 1-9. |
| # | Character of the Number category, or plus/minus sign permitted but not required. |
| H | Hexadecimal character required. A-F, a-f, 0-9. |
| h | Hexadecimal character permitted but not required. |
| B | Binary character required. 0-1. |
| b | Binary character permitted but not required. |
| Meta Character | Meaning |
| > | All following alphabetic characters are uppercased. |
| blank character (by default, a `space`).

When an input mask is set, the [text](https://doc.qt.io/qt-6/qlineedit.html#text-prop)() method returns a modified copy of the line edit content where all the blank characters have been removed. The unmodified content can be read using [displayText](https://doc.qt.io/qt-6/qlineedit.html#displayText-prop)().

The [hasAcceptableInput](https://doc.qt.io/qt-6/qlineedit.html#acceptableInput-prop)() method returns false if the current content of the line edit does not fulfill the requirements of the input mask.

Examples:

| Mask | Notes |
| --- | --- |
| 000.000.000.000;_ | IP address; blanks are _. |
| HH:HH:HH:HH:HH:HH;_ | MAC address |
| 0000-00-00 | ISO Date; blanks are space |
| >AAAAA-AAAAA-AAAAA-AAAAA-AAAAA;# | License number; blanks are # and all (alphabetic) characters are converted to uppercase. |

To get range control (e.g., for an IP address) use masks together with [validators](https://doc.qt.io/qt-6/qlineedit.html#setValidator).

**Access functions:**

| QString | inputMask() const |
| --- | --- |
| void | setInputMask(const QString &inputMask) |

**See also**[maxLength](https://doc.qt.io/qt-6/qlineedit.html#maxLength-prop), [QChar::isLetter](https://doc.qt.io/qt-6/qchar.html#isLetter)(), [QChar::isNumber](https://doc.qt.io/qt-6/qchar.html#isNumber)(), and [QChar::digitValue](https://doc.qt.io/qt-6/qchar.html#digitValue)().

### maxLength : int

This property holds the maximum permitted length of the text.

If the text is too long, it is truncated at the limit.

If truncation occurs, any selected text will be unselected, the cursor position is set to 0, and the first part of the string is shown.

If the line edit has an input mask, the mask defines the maximum string length.

By default, this property contains a value of 32767.

**Access functions:**

| int | maxLength() const |
| --- | --- |
| void | setMaxLength(int) |

**See also**[inputMask](https://doc.qt.io/qt-6/qlineedit.html#inputMask-prop).

### modified : bool

This property holds whether the line edit's contents has been modified by the user.

The modified flag is never read by [QLineEdit](https://doc.qt.io/qt-6/qlineedit.html); it has a default value of false and is changed to true whenever the user changes the line edit's contents.

This is useful for things that need to provide a default value but do not start out knowing what the default should be (for example, it depends on other fields on the form). Start the line edit without the best default, and when the default is known, if modified() returns `false` (the user hasn't entered any text), insert the default value.

Calling [setText](https://doc.qt.io/qt-6/qlineedit.html#text-prop)() resets the modified flag to false.

**Access functions:**

| bool | isModified() const |
| --- | --- |
| void | setModified(bool) |

### placeholderText : QString

This property holds the line edit's placeholder text.

Setting this property makes the line edit display a grayed-out placeholder text as long as the line edit is empty.

Normally, an empty line edit shows the placeholder text even when it has focus. However, if the content is horizontally centered, the placeholder text is not displayed under the cursor when the line edit has focus.

By default, this property contains an empty string.

**Access functions:**

| QString | placeholderText() const |
| --- | --- |
| void | setPlaceholderText(const QString &) |

**See also**[text](https://doc.qt.io/qt-6/qlineedit.html#text-prop)().

### readOnly : bool

This property holds whether the line edit is read-only.

In read-only mode, the user can still copy the text to the clipboard, or drag and drop the text (if [echoMode](https://doc.qt.io/qt-6/qlineedit.html#echoMode-prop)() is [Normal](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum)), but cannot edit it.

[QLineEdit](https://doc.qt.io/qt-6/qlineedit.html) does not show a cursor in read-only mode.

By default, this property is `false`.

**Access functions:**

| bool | isReadOnly() const |
| --- | --- |
| void | setReadOnly(bool) |

**See also**[setEnabled](https://doc.qt.io/qt-6/qwidget.html#enabled-prop)().

### [read-only] redoAvailable : bool

This property holds whether redo is available.

Redo becomes available once the user has performed one or more undo operations on the text in the line edit.

By default, this property is `false`.

**Access functions:**

| bool | isRedoAvailable() const |
| --- | --- |

### [read-only] selectedText : QString

This property holds the selected text.

If there is no selected text, this property's value is an empty string.

By default, this property contains an empty string.

**Access functions:**

| QString | selectedText() const |
| --- | --- |

**See also**[hasSelectedText](https://doc.qt.io/qt-6/qlineedit.html#hasSelectedText-prop)().

### text : QString

This property holds the line edit's text.

Setting this property clears the selection, clears the undo/redo history, moves the cursor to the end of the line, and resets the [modified](https://doc.qt.io/qt-6/qlineedit.html#modified-prop) property to false. The text is not validated when inserted with setText().

The text is truncated to [maxLength](https://doc.qt.io/qt-6/qlineedit.html#maxLength-prop)() length.

By default, this property contains an empty string.

**Access functions:**

| QString | text() const |
| --- | --- |
| void | setText(const QString &) |

**Notifier signal:**

| void | textChanged(const QString &text) |
| --- | --- |

**See also**[insert](https://doc.qt.io/qt-6/qlineedit.html#insert)() and [clear](https://doc.qt.io/qt-6/qlineedit.html#clear)().

### [read-only] undoAvailable : bool

This property holds whether undo is available.

Undo becomes available once the user has modified the text in the line edit.

By default, this property is `false`.

**Access functions:**

| bool | isUndoAvailable() const |
| --- | --- |

## Member Function Documentation

### [explicit] QLineEdit::QLineEdit(QWidget *parent = nullptr)

Constructs a line edit with no text.

The maximum text length is set to 32767 characters.

The parent argument is sent to the [QWidget](https://doc.qt.io/qt-6/qwidget.html) constructor.

**See also**[setText](https://doc.qt.io/qt-6/qlineedit.html#text-prop)() and [setMaxLength](https://doc.qt.io/qt-6/qlineedit.html#maxLength-prop)().

### [explicit] QLineEdit::QLineEdit(const QString &contents, QWidget *parent = nullptr)

Constructs a line edit containing the text contents as a child of parent.

The cursor position is set to the end of the line and the maximum text length to 32767 characters.

**See also**[text](https://doc.qt.io/qt-6/qlineedit.html#text-prop)() and [setMaxLength](https://doc.qt.io/qt-6/qlineedit.html#maxLength-prop)().

### [virtual noexcept] QLineEdit::~QLineEdit()

Destroys the line edit.

### void QLineEdit::addAction(QAction *action, QLineEdit::ActionPosition position)

Adds the action to the list of actions at the position.

### QAction *QLineEdit::addAction(const QIcon &icon, QLineEdit::ActionPosition position)

Creates a new action with the given icon at the position.

This is an overloaded function.

### void QLineEdit::backspace()

If no text is selected, deletes the character to the left of the text cursor, and moves the cursor one position to the left. If any text is selected, the cursor is moved to the beginning of the selected text, and the selected text is deleted.

**See also**[del](https://doc.qt.io/qt-6/qlineedit.html#del)().

### [override virtual protected] void QLineEdit::changeEvent(QEvent *ev)

Reimplements: [QWidget::changeEvent](https://doc.qt.io/qt-6/qwidget.html#changeEvent)(QEvent *event).

### [slot] void QLineEdit::clear()

Clears the contents of the line edit.

**See also**[setText](https://doc.qt.io/qt-6/qlineedit.html#text-prop)() and [insert](https://doc.qt.io/qt-6/qlineedit.html#insert)().

### QCompleter *QLineEdit::completer() const

Returns the current [QCompleter](https://doc.qt.io/qt-6/qcompleter.html) that provides completions.

**See also**[setCompleter](https://doc.qt.io/qt-6/qlineedit.html#setCompleter)().

### [override virtual protected] void QLineEdit::contextMenuEvent(QContextMenuEvent *event)

Reimplements: [QWidget::contextMenuEvent](https://doc.qt.io/qt-6/qwidget.html#contextMenuEvent)(QContextMenuEvent *event).

Shows the standard context menu created with [createStandardContextMenu](https://doc.qt.io/qt-6/qlineedit.html#createStandardContextMenu)().

If you do not want the line edit to have a context menu, you can set its [contextMenuPolicy](https://doc.qt.io/qt-6/qwidget.html#contextMenuPolicy-prop) to [Qt::NoContextMenu](https://doc.qt.io/qt-6/qt.html#ContextMenuPolicy-enum). To customize the context menu, reimplement this function. To extend the standard context menu, reimplement this function, call [createStandardContextMenu](https://doc.qt.io/qt-6/qlineedit.html#createStandardContextMenu)(), and extend the menu returned.

```
void LineEdit::contextMenuEvent(QContextMenuEvent *event)
{
QMenu *menu = createStandardContextMenu();
menu->addAction(tr("My Menu Item"));
//...
menu->exec(event->globalPos());
delete menu;
}
```

The event parameter is used to obtain the position where the mouse cursor was when the event was generated.

**See also**[setContextMenuPolicy](https://doc.qt.io/qt-6/qwidget.html#contextMenuPolicy-prop)().

### [slot] void QLineEdit::copy() const

Copies the selected text to the clipboard, if there is any, and if [echoMode](https://doc.qt.io/qt-6/qlineedit.html#echoMode-prop)() is [Normal](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum).

**See also**[cut](https://doc.qt.io/qt-6/qlineedit.html#cut)() and [paste](https://doc.qt.io/qt-6/qlineedit.html#paste)().

### QMenu *QLineEdit::createStandardContextMenu()

Creates the standard context menu, which is shown when the user clicks on the line edit with the right mouse button. It is called from the default [contextMenuEvent](https://doc.qt.io/qt-6/qlineedit.html#contextMenuEvent)() handler. The popup menu's ownership is transferred to the caller.

### void QLineEdit::cursorBackward(bool mark, int steps = 1)

Moves the cursor back steps characters. If mark is true, each character moved over is added to the selection. If mark is false, the selection is cleared.

**See also**[cursorForward](https://doc.qt.io/qt-6/qlineedit.html#cursorForward)().

### void QLineEdit::cursorForward(bool mark, int steps = 1)

Moves the cursor forward steps characters. If mark is true, each character moved over is added to the selection. If mark is false, the selection is cleared.

**See also**[cursorBackward](https://doc.qt.io/qt-6/qlineedit.html#cursorBackward)().

### int QLineEdit::cursorPositionAt(const QPoint &pos)

Returns the cursor position under the point pos.

### [signal] void QLineEdit::cursorPositionChanged(int oldPos, int newPos)

This signal is emitted whenever the cursor moves. The previous position is given by oldPos, and the new position by newPos.

**See also**[setCursorPosition](https://doc.qt.io/qt-6/qlineedit.html#cursorPosition-prop)() and [cursorPosition](https://doc.qt.io/qt-6/qlineedit.html#cursorPosition-prop)().

### [protected] QRect QLineEdit::cursorRect() const

Returns a rectangle that includes the line edit cursor.

### void QLineEdit::cursorWordBackward(bool mark)

Moves the cursor one word backward. If mark is true, the word is also selected.

**See also**[cursorWordForward](https://doc.qt.io/qt-6/qlineedit.html#cursorWordForward)().

### void QLineEdit::cursorWordForward(bool mark)

Moves the cursor one word forward. If mark is true, the word is also selected.

**See also**[cursorWordBackward](https://doc.qt.io/qt-6/qlineedit.html#cursorWordBackward)().

### [slot] void QLineEdit::cut()

Copies the selected text to the clipboard and deletes it, if there is any, and if [echoMode](https://doc.qt.io/qt-6/qlineedit.html#echoMode-prop)() is [Normal](https://doc.qt.io/qt-6/qlineedit.html#EchoMode-enum).

If the current validator disallows deleting the selected text, cut() will copy without deleting.

**See also**[copy](https://doc.qt.io/qt-6/qlineedit.html#copy)(), [paste](https://doc.qt.io/qt-6/qlineedit.html#paste)(), and [setValidator](https://doc.qt.io/qt-6/qlineedit.html#setValidator)().

### void QLineEdit::del()

If no text is selected, deletes the character to the right of the text cursor. If any text is selected, the cursor is moved to the beginning of the selected text, and the selected text is deleted.

**See also**[backspace](https://doc.qt.io/qt-6/qlineedit.html#backspace)().

### void QLineEdit::deselect()

Deselects any selected text.

**See also**[setSelection](https://doc.qt.io/qt-6/qlineedit.html#setSelection)() and [selectAll](https://doc.qt.io/qt-6/qlineedit.html#selectAll)().

### [override virtual protected] void QLineEdit::dragEnterEvent(QDragEnterEvent *e)

Reimplements: [QWidget::dragEnterEvent](https://doc.qt.io/qt-6/qwidget.html#dragEnterEvent)(QDragEnterEvent *event).

### [override virtual protected] void QLineEdit::dragLeaveEvent(QDragLeaveEvent *e)

Reimplements: [QWidget::dragLeaveEvent](https://doc.qt.io/qt-6/qwidget.html#dragLeaveEvent)(QDragLeaveEvent *event).

### [override virtual protected] void QLineEdit::dragMoveEvent(QDragMoveEvent *e)

Reimplements: [QWidget::dragMoveEvent](https://doc.qt.io/qt-6/qwidget.html#dragMoveEvent)(QDragMoveEvent *event).

### [override virtual protected] void QLineEdit::dropEvent(QDropEvent *e)

Reimplements: [QWidget::dropEvent](https://doc.qt.io/qt-6/qwidget.html#dropEvent)(QDropEvent *event).

### [signal] void QLineEdit::editingFinished()

This signal is emitted when the Return or Enter key is used, or if the line edit loses focus and its contents have changed since the last time this signal was emitted.

**Note:**If there is a [validator](https://doc.qt.io/qt-6/qlineedit.html#validator)() or [inputMask](https://doc.qt.io/qt-6/qlineedit.html#inputMask-prop)() set on the line edit and enter/return is used, the editingFinished() signal will only be emitted if the input follows the [inputMask](https://doc.qt.io/qt-6/qlineedit.html#inputMask-prop)() and the [validator](https://doc.qt.io/qt-6/qlineedit.html#validator)() returns [QValidator::Acceptable](https://doc.qt.io/qt-6/qvalidator.html#State-enum).

### void QLineEdit::end(bool mark)

Moves the text cursor to the end of the line unless it is already there. If mark is true, text is selected towards the last position. Otherwise, any selected text is unselected if the cursor is moved.

**See also**[home](https://doc.qt.io/qt-6/qlineedit.html#home)().

### [override virtual] bool QLineEdit::event(QEvent *e)

Reimplements: [QWidget::event](https://doc.qt.io/qt-6/qwidget.html#event)(QEvent *event).

### [override virtual protected] void QLineEdit::focusInEvent(QFocusEvent *e)

Reimplements: [QWidget::focusInEvent](https://doc.qt.io/qt-6/qwidget.html#focusInEvent)(QFocusEvent *event).

### [override virtual protected] void QLineEdit::focusOutEvent(QFocusEvent *e)

Reimplements: [QWidget::focusOutEvent](https://doc.qt.io/qt-6/qwidget.html#focusOutEvent)(QFocusEvent *event).

### void QLineEdit::home(bool mark)

Moves the text cursor to the beginning of the line unless it is already there. If mark is true, text is selected towards the first position. Otherwise, any selected text is unselected if the cursor is moved.

**See also**[end](https://doc.qt.io/qt-6/qlineedit.html#end)().

### [virtual protected] void QLineEdit::initStyleOption(QStyleOptionFrame *option) const

Initialize option with the values from this [QLineEdit](https://doc.qt.io/qt-6/qlineedit.html). This method is useful for subclasses when they need a [QStyleOptionFrame](https://doc.qt.io/qt-6/qstyleoptionframe.html), but don't want to fill in all the information themselves.

**See also**[QStyleOption::initFrom](https://doc.qt.io/qt-6/qstyleoption.html#initFrom)().

### [override virtual protected] void QLineEdit::inputMethodEvent(QInputMethodEvent *e)

Reimplements: [QWidget::inputMethodEvent](https://doc.qt.io/qt-6/qwidget.html#inputMethodEvent)(QInputMethodEvent *event).

### [override virtual] QVariant QLineEdit::inputMethodQuery(Qt::InputMethodQuery property) const

Reimplements: [QWidget::inputMethodQuery](https://doc.qt.io/qt-6/qwidget.html#inputMethodQuery)(Qt::InputMethodQuery query) const.

### [signal] void QLineEdit::inputRejected()

This signal is emitted when the user uses a key that is not considered to be valid input. For example, if using a key results in a validator's [validate](https://doc.qt.io/qt-6/qvalidator.html#validate)() call to return [Invalid](https://doc.qt.io/qt-6/qvalidator.html#State-enum). Another case is when trying to enter more characters beyond the maximum length of the line edit.

**Note:**This signal will still be emitted when only a part of the text is accepted. For example, if there is a maximum length set and the clipboard text is longer than the maximum length when it is pasted.

### void QLineEdit::insert(const QString &newText)

Deletes any selected text, inserts newText, and validates the result. If it is valid, it sets the new text as the new contents of the line edit.

**See also**[setText](https://doc.qt.io/qt-6/qlineedit.html#text-prop)() and [clear](https://doc.qt.io/qt-6/qlineedit.html#clear)().

### [override virtual protected] void QLineEdit::keyPressEvent(QKeyEvent *event)

Reimplements: [QWidget::keyPressEvent](https://doc.qt.io/qt-6/qwidget.html#keyPressEvent)(QKeyEvent *event).

Converts the given key press event into a line edit action.

If Return or Enter is used and the current text is valid (or can be [made valid](https://doc.qt.io/qt-6/qvalidator.html#fixup) by the validator), the signal [returnPressed](https://doc.qt.io/qt-6/qlineedit.html#returnPressed)() is emitted.

**See also**[Default Key Bindings](https://doc.qt.io/qt-6/qlineedit.html#default-key-bindings).

### [override virtual protected] void QLineEdit::keyReleaseEvent(QKeyEvent *e)

Reimplements: [QWidget::keyReleaseEvent](https://doc.qt.io/qt-6/qwidget.html#keyReleaseEvent)(QKeyEvent *event).

### [override virtual] QSize QLineEdit::minimumSizeHint() const

Reimplements an access function for property: [QWidget::minimumSizeHint](https://doc.qt.io/qt-6/qwidget.html#minimumSizeHint-prop).

Returns a minimum size for the line edit.

The width returned is usually enough for at least one character.

### [override virtual protected] void QLineEdit::mouseDoubleClickEvent(QMouseEvent *e)

Reimplements: [QWidget::mouseDoubleClickEvent](https://doc.qt.io/qt-6/qwidget.html#mouseDoubleClickEvent)(QMouseEvent *event).

### [override virtual protected] void QLineEdit::mouseMoveEvent(QMouseEvent *e)

Reimplements: [QWidget::mouseMoveEvent](https://doc.qt.io/qt-6/qwidget.html#mouseMoveEvent)(QMouseEvent *event).

### [override virtual protected] void QLineEdit::mousePressEvent(QMouseEvent *e)

Reimplements: [QWidget::mousePressEvent](https://doc.qt.io/qt-6/qwidget.html#mousePressEvent)(QMouseEvent *event).

### [override virtual protected] void QLineEdit::mouseReleaseEvent(QMouseEvent *e)

Reimplements: [QWidget::mouseReleaseEvent](https://doc.qt.io/qt-6/qwidget.html#mouseReleaseEvent)(QMouseEvent *event).

### [override virtual protected] void QLineEdit::paintEvent(QPaintEvent *)

Reimplements: [QWidget::paintEvent](https://doc.qt.io/qt-6/qwidget.html#paintEvent)(QPaintEvent *event).

### [slot] void QLineEdit::paste()

Inserts the clipboard's text at the cursor position, deleting any selected text, providing the line edit is not [read-only](https://doc.qt.io/qt-6/qlineedit.html#readOnly-prop).

If the end result would be invalid to the current [validator](https://doc.qt.io/qt-6/qlineedit.html#setValidator), nothing happens.

**See also**[copy](https://doc.qt.io/qt-6/qlineedit.html#copy)() and [cut](https://doc.qt.io/qt-6/qlineedit.html#cut)().

### [slot] void QLineEdit::redo()

Redoes the last operation if redo is [available](https://doc.qt.io/qt-6/qlineedit.html#redoAvailable-prop).

### [signal] void QLineEdit::returnPressed()

This signal is emitted when the Return or Enter key is used.

**Note:**If there is a [validator](https://doc.qt.io/qt-6/qlineedit.html#validator)() or [inputMask](https://doc.qt.io/qt-6/qlineedit.html#inputMask-prop)() set on the line edit, the returnPressed() signal will only be emitted if the input follows the [inputMask](https://doc.qt.io/qt-6/qlineedit.html#inputMask-prop)() and the [validator](https://doc.qt.io/qt-6/qlineedit.html#validator)() returns [QValidator::Acceptable](https://doc.qt.io/qt-6/qvalidator.html#State-enum).

### [slot] void QLineEdit::selectAll()

Selects all the text (highlights it) and moves the cursor to the end.

**Note:**This is useful when a default value has been inserted because if the user types before clicking on the widget, the selected text will be deleted.

**See also**[setSelection](https://doc.qt.io/qt-6/qlineedit.html#setSelection)() and [deselect](https://doc.qt.io/qt-6/qlineedit.html#deselect)().

### [signal] void QLineEdit::selectionChanged()

This signal is emitted whenever the selection changes.

**See also**[hasSelectedText](https://doc.qt.io/qt-6/qlineedit.html#hasSelectedText-prop)() and [selectedText](https://doc.qt.io/qt-6/qlineedit.html#selectedText-prop)().

### int QLineEdit::selectionEnd() const

Returns the index of the character directly after the selection in the line edit (or -1 if no text is selected).

**See also**[selectedText](https://doc.qt.io/qt-6/qlineedit.html#selectedText-prop)(), [selectionStart](https://doc.qt.io/qt-6/qlineedit.html#selectionStart)(), and [selectionLength](https://doc.qt.io/qt-6/qlineedit.html#selectionLength)().

### int QLineEdit::selectionLength() const

Returns the length of the selection.

**See also**[selectedText](https://doc.qt.io/qt-6/qlineedit.html#selectedText-prop)(), [selectionStart](https://doc.qt.io/qt-6/qlineedit.html#selectionStart)(), and [selectionEnd](https://doc.qt.io/qt-6/qlineedit.html#selectionEnd)().

### int QLineEdit::selectionStart() const

Returns the index of the first selected character in the line edit (or -1 if no text is selected).

**See also**[selectedText](https://doc.qt.io/qt-6/qlineedit.html#selectedText-prop)(), [selectionEnd](https://doc.qt.io/qt-6/qlineedit.html#selectionEnd)(), and [selectionLength](https://doc.qt.io/qt-6/qlineedit.html#selectionLength)().

### void QLineEdit::setCompleter(QCompleter *c)

Sets this line edit to provide auto completions from the completer, c. The completion mode is set using [QCompleter::setCompletionMode](https://doc.qt.io/qt-6/qcompleter.html#completionMode-prop)().

To use a [QCompleter](https://doc.qt.io/qt-6/qcompleter.html) with a [QValidator](https://doc.qt.io/qt-6/qvalidator.html) or [QLineEdit::inputMask](https://doc.qt.io/qt-6/qlineedit.html#inputMask-prop), you need to ensure that the model provided to [QCompleter](https://doc.qt.io/qt-6/qcompleter.html) contains valid entries. You can use the [QSortFilterProxyModel](https://doc.qt.io/qt-6/qsortfilterproxymodel.html) to ensure that the [QCompleter](https://doc.qt.io/qt-6/qcompleter.html)'s model contains only valid entries.

To remove the completer and disable auto-completion, pass a `nullptr`.

**See also**[completer](https://doc.qt.io/qt-6/qlineedit.html#completer)() and [QCompleter](https://doc.qt.io/qt-6/qcompleter.html).

### void QLineEdit::setSelection(int start, int length)

Selects text from position start and for length characters. Negative lengths are allowed.

**See also**[deselect](https://doc.qt.io/qt-6/qlineedit.html#deselect)(), [selectAll](https://doc.qt.io/qt-6/qlineedit.html#selectAll)(), and [selectedText](https://doc.qt.io/qt-6/qlineedit.html#selectedText-prop)().

### void QLineEdit::setTextMargins(const QMargins &margins)

Sets the margins around the text inside the frame.

**See also**[textMargins](https://doc.qt.io/qt-6/qlineedit.html#textMargins)().

### void QLineEdit::setTextMargins(int left, int top, int right, int bottom)

Sets the margins around the text inside the frame to have the sizes left, top, right, and bottom.

**See also**[textMargins](https://doc.qt.io/qt-6/qlineedit.html#textMargins)().

### void QLineEdit::setValidator(const QValidator *v)

Sets the validator for values of line edit to v.

The line edit's [returnPressed](https://doc.qt.io/qt-6/qlineedit.html#returnPressed)() and [editingFinished](https://doc.qt.io/qt-6/qlineedit.html#editingFinished)() signals will only be emitted if v validates the line edit's content as [Acceptable](https://doc.qt.io/qt-6/qvalidator.html#State-enum). The user may change the content to any [Intermediate](https://doc.qt.io/qt-6/qvalidator.html#State-enum) value during editing, but will be prevented from editing the text to a value that v validates as [Invalid](https://doc.qt.io/qt-6/qvalidator.html#State-enum).

This allows you to constrain the text that will be stored when editing is done while leaving users with enough freedom to edit the text from one valid state to another.

To remove the current input validator, pass `nullptr`. The initial setting is to have no input validator (any input is accepted up to [maxLength](https://doc.qt.io/qt-6/qlineedit.html#maxLength-prop)()).

**See also**[validator](https://doc.qt.io/qt-6/qlineedit.html#validator)(), [hasAcceptableInput](https://doc.qt.io/qt-6/qlineedit.html#acceptableInput-prop)(), [QIntValidator](https://doc.qt.io/qt-6/qintvalidator.html), [QDoubleValidator](https://doc.qt.io/qt-6/qdoublevalidator.html), and [QRegularExpressionValidator](https://doc.qt.io/qt-6/qregularexpressionvalidator.html).

### [override virtual] QSize QLineEdit::sizeHint() const

Reimplements an access function for property: [QWidget::sizeHint](https://doc.qt.io/qt-6/qwidget.html#sizeHint-prop).

Returns a recommended size for the widget.

The width returned, in pixels, is usually enough for about 15 to 20 characters.

### [signal] void QLineEdit::textChanged(const QString &text)

This signal is emitted whenever the text changes. The text argument is the new text.

Unlike [textEdited](https://doc.qt.io/qt-6/qlineedit.html#textEdited)(), this signal is also emitted when the text is changed programmatically, for example, by calling [setText](https://doc.qt.io/qt-6/qlineedit.html#text-prop)().

**Note:**Notifier signal for property [text](https://doc.qt.io/qt-6/qlineedit.html#text-prop).

### [signal] void QLineEdit::textEdited(const QString &text)

This signal is emitted whenever the text is edited. The text argument is the new text.

Unlike [textChanged](https://doc.qt.io/qt-6/qlineedit.html#textChanged)(), this signal is not emitted when the text is changed programmatically, for example, by calling [setText](https://doc.qt.io/qt-6/qlineedit.html#text-prop)().

### QMargins QLineEdit::textMargins() const

Returns the widget's text margins.

**See also**[setTextMargins](https://doc.qt.io/qt-6/qlineedit.html#setTextMargins)().

### [override virtual] void QLineEdit::timerEvent(QTimerEvent *e)

Reimplements: [QObject::timerEvent](https://doc.qt.io/qt-6/qobject.html#timerEvent)(QTimerEvent *event).

### [slot] void QLineEdit::undo()

Undoes the last operation if undo is [available](https://doc.qt.io/qt-6/qlineedit.html#undoAvailable-prop). Deselects any current selection, and updates the selection start to the current cursor position.

### const QValidator *QLineEdit::validator() const

Returns a pointer to the current input validator, or `nullptr` if no validator has been set.

**See also**[setValidator](https://doc.qt.io/qt-6/qlineedit.html#setValidator)().

© 2026 The Qt Company Ltd.
Documentation contributions included herein are the copyrights of
their respective owners. The documentation provided herein is licensed under the terms of the [GNU Free Documentation License version 1.3](http://www.gnu.org/licenses/fdl.html) as published by the Free Software Foundation. Qt and respective logos are [trademarks](https://doc.qt.io/qt/trademarks.html) of The Qt Company Ltd. in Finland and/or other countries
worldwide. All other trademarks are property of their respective owners.