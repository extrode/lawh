# 006 — Plan
Spec: ./006-spec.md

## Approach

The platform reports what the hardware did: a key press is a **chord** (modifiers plus a key name), a press carries
its button and click count, and new event kinds report a timer tick and the window's key state. The platform does
not decide what a chord means. A new kit module, `kit.ui.edit`, holds:

- the per-OS **binding tables**, which map chords to named **commands** (the NSStandardKeyBinding selector
  vocabulary, the most complete of the three: `moveWordLeft`, `deleteToEndOfParagraph`, `yank`, …);
- a multi-line **TextField**, which runs commands, mouse gestures, clipboard, undo, blink and focus.

The caret demo becomes a thin consumer of the field (R11). The active convention is `Convention.running()` (from the
compile target), and every test passes one explicitly (R2).

Rejected:

- **Mapping in the platform back end.** The mapping must be testable for Windows and GTK on a Mac, and the back end
  only exists per OS.
- **Native NSTextView editing for macOS.** It would give one OS for free and leave the other two and the headless
  tests with nothing, and Lawh owns its text layout (bidi, caret stops) already.

The catalogue is two artifacts that a test keeps equal:

- `docs/architecture/005-text-editing-defaults.md`: one table per OS, a row per behavior, each with a source URL, or
  `unsourced` (not implemented), or `deferred` (catalogued, needs machinery from another spec).
- `src/kit/ui/edit/bindings.byn`: the implemented rows as data. `tests/edit-catalogue.test.byn` parses the doc's
  tables and checks that every implemented doc row has a binding and every binding a doc row (R1, open question 3).

## Resolved open questions

1. **Multi-line.** The field is multi-line with hard line breaks (`\n`) and no soft wrap. Line, paragraph and page
   rows are tested on multi-line text; with no wrap a display line is a paragraph, so the two kinds of move only
   differ in their end rule (macOS `moveToEndOfParagraph` vs `moveToRightEndOfLine`). A page is the field's visible
   line count. The demo stays one line by passing `singleLine: true`, which makes Return type nothing as today.
2. **Dragging a selection inside the field** is in scope: press inside a selection, drag past the threshold, release
   inserts it there and removes the source (one undo step). Sources:
   - GTK: `GDK_ACTION_COPY|MOVE`, source deleted on MOVE (gtktextview.c).
   - Windows: Rich Edit "drag-and-drop editing is supported", Esc stops it (S3).
   - macOS: TextEdit behavior, row needs a source (see Risks).

   Copying with a modifier is `unsourced` on all three and is not built. Drag to another app is a non-goal.
3. **The catalogue's form**: the two artifacts above.

## Conflicts resolved (Windows)

| Chord | Sources disagree | Chosen | Why |
|---|---|---|---|
| Ctrl+↑/↓ | S1 paragraph, S3 line (Rich Edit) | paragraph | S1 is the Windows-wide table; with no wrap the two only differ in where the caret lands, and GTK agrees on paragraph |
| Ctrl+Shift+←/→ | S1 select word, S3 font size | select word | font size is rich text, a non-goal |
| Ctrl+Delete | S1/S3 next word, S2 `WM_CLEAR` to line end | next word | S2 describes a message, not the key |
| Ctrl+Shift+Z | not in any page | not bound | unsourced; Ctrl+Y is redo |

## Tech / dependencies

- Bayān land compiler `tmp/bayan-land-bin/bayan-stage1`, pin `v0.5.1`. No new dependency.
- **Unicode 18.0.0** `auxiliary/WordBreakProperty.txt` and `auxiliary/WordBreakTest.txt`, added to
  `scripts/fetch-unicode.sh` and vendored with their SHA256SUMS like the grapheme data. **Downloading them needs the
  user's yes** (task T7).
- AppKit, through the existing extern pattern in `appkit.byn`:
  - `NSEvent clickCount`, `+[NSEvent doubleClickInterval]`, `modifierFlags`, `buttonNumber`;
  - `NSPasteboard generalPasteboard` with `clearContents`, `setString:forType:` and `stringForType:` (type
    `public.utf8-plain-text`);
  - `NSCursor IBeamCursor/arrowCursor set`, and `NSWindow isKeyWindow`.

## Changes by area

**Platform event model, `src/kit/platform/platform.byn`, `options.byn`, `appkit.byn` (R2, R3, R4, R6, R9)**

- **Key names become chords**, `[ctrl-][alt-][shift-][cmd-]<key>`. The key is one of `left right up down home end
  pageup pagedown backspace delete return tab escape insert f10 menu`, or a printable character from the key's
  unmodified characters (`cmd-z`, `ctrl-a`, `ctrl-/`). On a Mac ⌃ is `ctrl`, ⌥ is `alt`, ⌘ is `cmd`.
- The old names migrate: `row-left` → `cmd-left`, `row-right` → `cmd-right`, `undo` → `cmd-z`, `redo` →
  `shift-cmd-z`.
- A key that types text with no ⌘ or ⌃ stays a `text` event (⌥E and ⌥letters compose on a Mac). With ⌃ or ⌘ it is a
  chord.
- `Native.keyEvent` and `keyFor` gain ⌥, ⌃, Page Up/Down, Tab, Escape, Forward Delete (117), and return as a key
  when modified.
- `PlatformEvent` gains:
  - `clicks: i64 = 1` and `button: i64 = 0` (0 primary, 1 secondary, 2 middle), with event lines
    `mouse down X Y [shift] [clicks N] [button B]`;
  - kinds `.tick` (line `tick T`, T in seconds since start) and `.focus` (`focus in` / `focus out`).
- Native:
  - clicks from `clickCount`;
  - a tick on each idle wake;
  - focus from `isKeyWindow` changes;
  - a driven window reports `focus in` at start, since it never becomes key (prohibited policy).
- Script names: `click:XxY*N` (N clicks), `middle-click:XxY`, `wait:<ms>` (ticks), `focus:out`/`focus:in`, chords.
  Both `--keys` (fake) and `--ui-script` (native) take them.
- `Platform` gains three calls, with a fake that records them:
  - `clipboard(primary: bool) -> string` and `setClipboard(string, primary: bool)`. The fake keeps both in memory.
    On a Mac `primary` is a no-op that reads "" (macOS has no PRIMARY).
  - `setPointer(PointerShape)` with `.arrow` and `.text`.
  - `settings() -> PlatformSettings` with `doubleClickInterval` (s), `doubleClickDistance` (pt), `blinkOn`/`blinkOff`
    (s, 0 = no blink) and `blinkTimeout` (s, 0 = never). On a Mac they come from `+[NSEvent doubleClickInterval]`;
    the fake returns the convention's documented defaults.
- `docs/architecture/001-platform-boundary.md` records the new calls and events.

**Word boundaries, `tools/unicode/gen-words.byn`, `src/kit/ui/text/word-tables.byn`, `src/kit/ui/text/words.byn`
(R5, R10)**

- Generate the Word_Break property table the way `gen-graphemes.byn` does.
- `Words.isBoundary(text, at:)` and `next`/`previous` implement the UAX #29 rules WB1–WB999. Each boundary is
  snapped to a grapheme boundary, which is L-a by construction.
- `Words.isWordLike(text, from:, until:)` tells a word from a run of spaces or punctuation (the ICU "word-like"
  notion that `moveWordRight` and Ctrl+→ skip over).
- Tested against `WordBreakTest.txt`, all cases.

**Conventions and bindings, `src/kit/ui/edit/convention.byn`, `commands.byn`, `bindings.byn` (R1, R2, R6, R8)**

- `enum Convention { mac, windows, gtk }`, plus `Convention.running()`.
- `enum EditCommand` with the vocabulary:
  - **moves:** `moveLeft/Right/Up/Down`, `moveWordLeft/Right`, `moveToBeginning/EndOfLine`,
    `moveToBeginning/EndOfParagraph`, `moveParagraphBackward/Forward`, `moveToBeginning/EndOfDocument`,
    `pageUp/Down`;
  - **selecting:** each move's `…AndModifySelection`, `selectAll`, `unselect`;
  - **deleting:** `deleteBackward/Forward`, `deleteWordBackward/Forward`, `deleteToBeginningOfLine`,
    `deleteToEndOfParagraph`, `deleteToBeginningOfParagraph`;
  - **editing:** `cut/copy/paste`, `yank`, `transpose`, `undo/redo`, `insertNewline`, `insertLineBreak`,
    `insertTab`, `toggleOverwrite` (deferred), `contextMenu` (deferred), `emojiPicker` (deferred),
    `centerSelection` (deferred: no scrolling yet).
- `Bindings.lookup(chord, for: Convention) -> EditCommand?`, a table per OS:
  - **mac** from `StandardKeyBinding.dict` (decoded in `tmp/text-defaults/mac-bindings.txt`), the rows whose
    selector is in the vocabulary;
  - **gtk** from `gtktextview.c` `class_init`;
  - **windows** from S1/S3, with the conflicts above.
- `Conventions.multiClick(Convention)`: what a triple click selects (line on mac and GTK, paragraph on Windows per
  S8; with no wrap both are the text between line breaks) and whether shift-click extends by the current granularity
  (GTK `extend_selection`, Windows shift+double-click S2).

**Click counting, `src/kit/ui/edit/clicks.byn` (R4)**

- `ClickCounter.press(x, y, at time, interval, distance) -> i64` counts clicks for back ends without a native count.
- The fake and the native back end pass the OS's count through. The counter is tested on the acceptance numbers:
  interval 0.3 s, presses 0.4 s apart → 1, 1.

**Field layout, `src/kit/ui/edit/layout.byn` (R6, R10)**

- `FieldLayout.make(content, measure)` splits on `\n` and per line keeps `CaretStops` and `LineGeometry` (from
  `kit.ui.text`), the line's top, and its byte range.
- `hit(x, y) -> byte`, `caretPoint(byte) -> (x, line)`, and `lineOf(byte)` give up/down with a goal x that persists
  across vertical moves, and page = visible lines.
- Visual left/right uses each line's caret stops, as the demo does now. GTK `VISUAL_POSITIONS`, macOS `moveLeft:`
  and Windows S3 ("depends on text direction") are all visual; the row cites each.
- Word moves are logical (UAX #29) then snapped to a stop. A word move across a direction change lands on a word
  boundary, which is the acceptance criterion.

**TextField, `src/kit/ui/edit/field.byn` (R3, R6, R7, R8, R9, R11)**

- The state is `content`, `caret`, `anchor`, a `granularity` (char, word, line) for drags and shift-click, a goal x,
  the undo and redo stacks, a `killBuffer` (mac ⌃K/⌃Y, `yank`), `focused`, and the blink phase.
- `handle(event, ref Platform) -> bool`, true when it needs a redraw:
  - A chord looks up its binding and runs the command.
  - A `text` event types, keeping the `back` handling from the demo. The control-character filter stays.
  - A press with `clicks` 1/2/3 places the caret, or selects the word, or selects the line. Shift extends at the
    current granularity.
  - A move while pressed extends by granularity, or drags the selection when the press was inside it.
  - A middle press (gtk) pastes `clipboard(primary: true)` at the press point.
  - A tick advances the blink. Focus out hides the caret.
  - Pointer moves over the text call `setPointer(.text)`. A key press hides the pointer on Windows (S8) through
    `setPointer(.hidden)`; `.hidden` is in the enum for that.
- Undo coalescing is the demo's rule, kept: a run of typing is one step, and any move, click or deletion ends it.
  The catalogue marks the per-OS coalescing rows unsourced until a primary source is found.
- Linux: every selection change sets PRIMARY.
- Kill buffer: ⌃K appends to the buffer when it follows another ⌃K (StandardKeyBinding semantics, the row cites the
  dict); ⌃Y inserts it.
- `FieldView.draw(field, layout, to: ref Platform, at origin, style)` draws the selection (one rect per on-screen
  stretch, as the demo does), the glyphs, and the caret when visible. It gives the layout back for hit-testing.

**Caret demo, `src/demos/caret/caret.byn` (R11)**

- `CaretEditor` goes. The run loop builds a `TextField(singleLine: true, convention: .running())`, forwards every
  event to `handle`, and draws with `FieldView` plus its own run bands and info line.
- The goldens may change only where the field draws differently. Each regenerated golden is explained in its commit,
  as the gate requires.
- The existing caret tests move to `tests/edit-*.test.byn` against the field, and keep their assertions.

**Tests (R12)**

- `tests/edit-catalogue.test.byn`: the doc ↔ table equality.
- `tests/edit-mac.test.byn`, `edit-windows.test.byn` and `edit-gtk.test.byn`: one test per implemented row, driven
  through `TextField.handle` with the fake platform. Every acceptance criterion of the spec is one of them, word for
  word.
- `tests/edit-mouse.test.byn`: multi-click, drag by granularity, shift-click, drag-move, middle-click.
- `tests/words.test.byn`: the generated `WordBreakTest` cases, plus mixed Arabic/Latin word moves.
- `tests/clicks.test.byn`.
- Native: `scripts/ui-check-macos.sh` gains scripts for ⌥←/⌥⇧→, ⌘⌫, ⌃K⌃Y, `click:*2`/`*3`, drag after a
  double-click, and ⌘C/⌘V through the real pasteboard. The pasteboard is saved before and restored after, so the
  user's clipboard survives. A frame golden is added for each in `testdata/native/`.
- Laws: L-a, L-b and L-c are drafted as `proposed` with `/laws new`. They are proven only after the user enacts them.

**Docs**

- `docs/architecture/005-text-editing-defaults.md` (the catalogue).
- `001-platform-boundary.md` (new calls and events).
- `004-ui-testing.md` (new script names).
- CHANGELOG, `work/tasklist.md`, and lessons.

## Data / interfaces

```
PlatformEvent { kind, key /* chord */, text, x, y, back, shift, clicks = 1, button = 0 }
EventKind += .tick (x = seconds), .focus (key = "in" | "out")
Platform.clipboard(primary: bool) -> string;  Platform.setClipboard(string, primary: bool)
Platform.setPointer(PointerShape .arrow | .text | .hidden)
Platform.settings() -> PlatformSettings { doubleClickInterval, doubleClickDistance, blinkOn, blinkOff, blinkTimeout }
Bindings.lookup(string chord, for Convention) -> EditCommand?
TextField.make(string, convention, singleLine) ; field.handle(PlatformEvent, ref Platform) -> bool
FieldView.draw(...) -> FieldLayout
```

## Risks & mitigations

- **The pasteboard is the user's data.** Native checks save the pasteboard's string, then restore it after the run.
  A check that cannot restore it fails loudly. No other app is touched: events are posted to the app's own queue as
  in 004.
- **macOS rows with no primary page.** These are the blink rate, drag-move of a selection, triple-click = paragraph
  vs line, and undo coalescing. StandardKeyBinding.dict is a primary source for keys. The mouse and blink rows get a
  research pass (T1). Whatever stays unsourced is marked and not built, so R9's blink on macOS may end up
  unimplemented. That is reported, not invented.
- **Windows defaults with no stated value** (500 ms, 530 ms, drag box). The fake returns `unsourced` values only for
  the tests that pass them explicitly. The Windows back end will read the APIs (S4–S7) when it lands.
- **Deferred rows** need machinery other specs own: the context menu (menus), the emoji picker (an OS panel),
  overwrite mode, `centerSelection` (scrolling) and focus moves (Ctrl+Tab, which needs a focus chain). They are
  catalogued as `deferred` and named in the summary.
- **Chord migration.** `row-left`/`undo` appear in scripts, traces and goldens. The migration is one task with
  demo-check and ui-check rerun. The traces change only in those event lines.
- **Bayān limits** (no callbacks, no constants across modules, named bool args): the field is a struct with a
  `handle` method, the same shape as the demo, which is proven.

## Coverage check

| Req | Covered by |
|---|---|
| R1 | catalogue doc + bindings table + `edit-catalogue` test |
| R2 | `Convention.running()`; tests pass a convention |
| R3 | TextField multi-click, granularity, shift-click; `edit-mouse` tests |
| R4 | `clicks`/`clickCount`, `ClickCounter`, `settings()` |
| R5 | `gen-words` + `Words` (UAX #29), WordBreakTest |
| R6 | chord events + bindings + commands, multi-line layout |
| R7 | `clipboard`/`setClipboard`, PRIMARY, middle click; native pasteboard check |
| R8 | `cmd-z`/`ctrl-z`/`ctrl-y`/`shift-cmd-z` bindings; coalescing kept, marked unsourced |
| R9 | tick + focus events, blink, `setPointer(.text)`; the macOS rate may stay unsourced (Risks) |
| R10 | visual stops per line, word moves snapped to stops, mixed-text test |
| R11 | the demo on `TextField` |
| R12 | per-OS test files, native scripts |
