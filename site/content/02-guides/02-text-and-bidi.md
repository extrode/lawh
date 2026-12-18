# Text, RTL and BiDi

Lawh was built for Arabic from the start, so right-to-left text is not a mode you switch on. Every label, field and area handles English, Arabic, Hebrew and any mix of them.

## Mixed text keeps its order

Text runs through the Unicode Bidirectional Algorithm (UAX #9) and is shaped by the OS (CoreText on macOS), so Arabic letters join and a line such as "mixed text such as مرحبا بالعالم keeps its order" reads correctly. Labels wrap when the window narrows.

## The caret moves the way you read

In a text field, the arrow keys move the caret visually: Right goes right, even inside an Arabic run in an English line. Backspace and Delete remove a whole character as the user sees it (a grapheme cluster), never half an emoji or a flag. Run the caret demo to feel it:

```sh
bash scripts/demo-macos.sh
```

![The caret inside an Arabic run in English text](../../../docs/assets/screens/bidi-caret.png)

## Editing behaves like the platform

A text field takes its keys, mouse and selection behavior from the OS it runs on: one table per OS, macOS, Windows and GTK, 174 rows from the platforms' own documentation. That gives word, line and paragraph moves by Unicode's word rules, double- and triple-click selection, drag to select by word, drag-and-drop of a selection, the Emacs kill and yank keys on a Mac, undo and redo, and the clipboard.

On a Mac, typing goes through the system's text input, so dead keys (<kbd>⌥E</kbd> then <kbd>E</kbd>), press-and-hold accents, the emoji picker (<kbd>⌃⌘Space</kbd>) and input methods all work.

## Right-to-left layout

When the language is Arabic or another right-to-left language, the whole window mirrors: rows run right to left, a split view's first pane is on the right, scroll bars move to the left. Lawh's stylesheets use logical properties only (`padding-inline-start`, never `padding-left`), which is what makes the mirror exact. See [Layout and styles](01-layout-and-styles.md).

Icons that point along the reading direction (back and forward arrows, chevrons) flip too, if you say so:

```swift
let back = IconPath { width: 24.0, height: 24.0, commands: move commands, mirrors: true }
```

Leave `mirrors` off for media and brand icons.

## User text inside translated text

A message argument, such as a file name inside "Saved { $name }", is isolated (wrapped in FSI and PDI), so an Arabic file name in an English sentence, or the reverse, cannot scramble the words around it. You get this for free when you use catalog messages; see [Localization](03-localization.md).

## Not there yet

Fields and areas take their base direction from their text. A per-field override (auto, left to right, right to left), the macOS Edit › Writing Direction menu and a menu to insert BiDi control characters are planned.
