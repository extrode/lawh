# 009 — Text field engine
Status: draft
Created: 2026-12-11

## Problem

`kit.ui.edit` (`field.byn`, `layout.byn`, `view.byn`, `commands.byn`) edits a form field well, and it passes 945
tests. It cannot grow into the editor Midad needs, for these reasons, all found by two independent reviews of the code:

- The document is one `string`. Every edit copies it, and undo stores a full copy of text, caret and anchor per step.
- `handle` and `keyed` snapshot the content and compare it on every event, ticks and mouse moves included.
- Shaping is written three times (`FieldLayout.make`, `FieldView.draw`, `PlatformMeasurer.shape`). `replace()` drops the
  real layout for a fake uniform one, so the layout is wrong between an edit and the next redraw.
- Lookups scan: `lineOf`, `slotOf`, hit testing, `utf16At` (from byte 0, per accessibility query).
- A line and a paragraph are the same thing. `moveToBeginningOfLine` and `moveToBeginningOfParagraph` share one case arm,
  as do the delete pair. Once lines wrap, Home and Cmd-Left would act on the paragraph.
- A byte offset cannot say which side of a soft wrap the caret is on.
- There is no marked text (IME preedit), and nothing limits work to the visible part of a large document.

## Goals

- One engine in Lawh serves a 20-byte form field and a multi-megabyte document. Widgets (`TextField`, `TextArea`)
  are thin shells over it.
- Editing and layout cost follows the size of the edit and of the visible part, not the size of the document.
- Undo stores changes, not copies.
- Soft wrap, caret affinity, viewport virtualization and marked text are supported by the design, and land in steps.
- Every step keeps every existing test and the caret demo passing.
- The buffer is chosen with evidence and sits behind an interface, so the choice can change.

## Non-goals

- Rich text, and font or size changes inside a paragraph. No styling API in this spec: the colour-run interface for Midad is deferred until Midad starts.
- Multi-cursor, find and replace, folding, syntax highlighting, file I/O, encodings, line endings (Midad).
- Collaborative editing, background-thread layout, persistent anchors in the buffer, undo trees, mmap loading.
- Reshaping at break points, hyphenation, justification (spec 008 builds the line-breaking and justification features).
- Writing-direction commands (deferred in doc 005).
- Full accessibility text-range queries for large documents, and the focused-field accessibility fix. Both depend on
  Bayān callbacks and are not this spec.

## User stories

- As an app author on Lawh, I want a text field and a text area that wrap, scroll and take IME input, so that I need
  no private editor.
- As the Midad author, I want to open a multi-megabyte file and type in it without lag, so that the editor is usable.
- As a Lawh maintainer, I want the engine to change in steps with the tests green, so that no step is a rewrite.
- As a user typing Japanese, Chinese or Korean, I want the composition shown at the caret, so that I see what I type.

## Requirements

Division of work:

- R1 The engine lives in Lawh: buffer, edit history, paragraph index, layout cache, caret model, commands, bindings,
  conventions, mouse and blink behaviour, marked text. `TextField` and `TextArea` are widgets over it.
- R2 Midad owns document features: file load and save, encodings and line endings, syntax highlighting (the engine has no
  styling API yet; see Decisions), multi-cursor, find and replace, folding, gutter, indentation and pairing, its
  own keymap over `EditCommand`, long-line policy, persistent undo. Lawh offers no flags for them.

Buffer and history:

- R3 Text lives in a buffer behind one interface (`ITextBuffer`; the piece table first, the rope able to swap in): length, read a range, replace a range returning the edit (position,
  bytes removed, bytes inserted), and offset lookups (byte to paragraph, paragraph to byte, byte to UTF-16 unit). The
  rest of the engine uses only this interface.
- R4 The buffer hands out one paragraph at a time as contiguous bytes, so the Unicode algorithms in `kit.ui.text`
  (graphemes, words, bidi, line breaking, which never cross a hard break) run unchanged. A paragraph guard of 16 to
  32 KB applies (see Decisions).
- R5 Undo and redo store changes: position, removed text, inserted text, and the selection before and after. Typing
  still joins one step as today. No event copies the document.
- R6 Every stored position (caret, anchor, press range, marked range, scroll anchor, selections in undo) is moved
  through each edit: unchanged before it, shifted after it, and inside it clamped by a left or right bias and
  snapped to a grapheme boundary.
- R7 Events that change nothing do no per-event work proportional to the document. Change detection uses a revision
  counter, not a content compare.

Layout:

- R8 A paragraph index answers byte to paragraph, paragraph to byte, y to paragraph and paragraph to y, without a scan
  of every paragraph. Paragraphs not yet laid out carry an estimated height that is corrected when they are laid out.
- R9 Layout is cached per paragraph in two tiers. The width-independent tier (bidi, shaped runs, break opportunities,
  cluster advances) is invalidated by a text or font change. The width-dependent tier (visual lines, caret stops,
  line geometry) is invalidated by a width change. A resize never reshapes. An edit invalidates only the paragraphs it
  touches.
- R10 One paragraph shaper serves the field, its view and the platform measurer, built on `kit.ui.shape`. The shaper
  is injected: a uniform one (every cluster 10 wide) for headless tests and the default, a platform one for windows.
  The layout is never fake between an edit and a redraw.
- R11 Only paragraphs in or near the viewport, and the caret's paragraph when a query needs it, are shaped. Scrolling
  and caret blink shape nothing. The scroll position is an anchor (paragraph, line, offset), never an absolute y.
- R12 The cache is bounded and evicts the least recently used paragraph beyond the viewport and its overscan.

Caret and commands:

- R13 The caret is a byte offset on a grapheme boundary plus an affinity (upstream or downstream), so a soft wrap
  boundary has two distinct caret positions. End stays on the wrapped line it was pressed on.
- R14 Line commands and paragraph commands are separate. Home, End, Cmd-Left, Cmd-Right and the matching deletes act on
  the visual line; the paragraph commands act on the paragraph. With no wrapping they give the same results as today.
- R15 Wrap width defaults to infinite, so nothing wraps until a field asks.
- R16 Marked text (IME preedit) is a range, its text and an inner caret held by the model. It is laid out inline in its
  paragraph, wraps and reorders like committed text, and is never in the buffer or the undo history. Commit replaces
  it with one undoable edit. Its platform event waits on Bayān callbacks on macOS; press-and-hold (`type(s, back)`)
  keeps working meanwhile.

Compatibility and migration:

- R17 `f.caret`, `f.anchor` and `f.content` stay public, readable and writable, with today's meaning. The tests read
  them 265, 204 and 113 times and write one of `caret`, `anchor`, `layout` or `content` 77 times. `f.layout.lines`
  (7 reads) stays as a compatibility view.
- R18 Migration is in steps, in the order below. After each step every existing test and the caret demo pass, and the
  step ships alone.
- R19 Rendering goes through display-list primitives (selection rectangles, glyph runs, marked-text underline, caret
  rectangle). `kit.ui.edit` makes no direct `Platform` call once the last step lands. Caret blink and selection
  changes dirty paint only; text edits dirty layout.

Migration order (R18):

1. A revision counter replaces the content compares in `handle` and `keyed`.
2. Every `content.bytes` read in `field.byn` goes through a few accessors (paragraph bytes plus base offset), still
   string-backed.
3. One paragraph-shaping function replaces the three copies; the shaper is injected.
4. Undo becomes change records, still over strings. Tests observe only `undoCount`.
5. The piece table lands behind the interface (reusing `clear()`ed scratch lists, see Decisions), differential-fuzzed against a string model; `content` becomes a getter.
6. The paragraph index and per-paragraph cache replace `List<FieldLine>`.
7. Caret affinity and soft wrap; line and paragraph commands split; doc 005's "with no wrap" updated. This step
   does not wait on spec 008; it ships a simple break first and takes UAX #14 when spec 008 lands.
8. The field becomes a node that measures and emits a display list; `FieldView.draw` stays as an adapter until the
   caret demo moves over, then goes.
9. Viewport virtualization with the scroll view.
10. Marked text.

## Buffer options evaluated

The two reviews agree on everything in this spec except the buffer. Neon picks a rope (a B-tree of about 1 KB UTF-8
chunks, each node summing byte length, UTF-16 length and newline count). Fable picks a piece table (two append-only
byte buffers and a sorted piece list) with a separate paragraph index (blocks of about 512 entries with sums). Both
accept a gap buffer as a first implementation behind the same interface. A plain string is the baseline today.

N is the document size, p the number of pieces, k the edit size, c the chunk size.

| Criterion | Rope (Neon) | Piece table (Fable) | Gap buffer | Plain string |
|---|---|---|---|---|
| Insert or delete at the caret | O(log N) | O(1) amortized when typing extends the last piece; a new piece otherwise | O(k) | O(N) copy |
| Insert or delete far from the caret | O(log N) | O(log p) with a tree, O(p) with the flat list (last-lookup cache helps) | O(N) to move the gap | O(N) |
| Load a large file | Build leaves, O(N) | O(1): the file is the original buffer | O(N) copy | O(N) copy |
| Memory overhead | Chunk slack and node headers, about 1 KB leaves | Pieces plus the add buffer, which only grows; no compaction | Gap size | None, but a full copy per edit and per undo step |
| Undo integration | Store removed and inserted text as strings | Change records point into the two buffers: no text copied (Fable) | Undo copies the removed text (Fable) | Full snapshots |
| Byte to line and paragraph; byte to UTF-16 | O(log N) from newline and UTF-16 counts in the nodes, no second structure to keep in sync (Neon) | Needs the separate paragraph index, O(blocks + block size); UTF-16 needs its own sums | Separate index needed | Linear scan (`utf16At`, `lineOf` today) |
| Grapheme, word, UAX #14 scan over chunk or piece boundaries | A paragraph may span chunks, so it is stitched | A typing session leaves many small pieces, so stitching is frequent (Neon's objection) | Contiguous except across the gap | Contiguous |
| Snapshot for render while editing | Cheap with shared subtrees, but needs shared ownership | None: reads see the live buffer; a paragraph is copied into the layout cache (Fable) | None | A copy |
| Multi-cursor, preedit | Many edits are each O(log N); Neon keeps preedit in the buffer | Many edits grow the piece list; preedit stays out of the buffer (Fable) | Costly: the gap moves between cursors | Costly |
| Size in Bayān | Largest: tree nodes, splits, merges and rebalancing in a language with value semantics and no mutable module state (`docs/lessons/for-ai.md`); Fable doubts shared subtrees fit without shared ownership; nobody checked | Small: two byte lists and a list of `{buffer, start, length}` records, all plain values | Smallest: one byte list and two indices | Zero |
| Testability against a string model | Fuzzable; invariants include balance and the summed counts | Fuzzable; the piece list is flat and easy to check; `edit-fuzz` and `testkit/edits` exist | Trivial | It is the model |

Neon's arguments for the rope: one structure answers byte, UTF-16 and paragraph lookups; a form field is one leaf;
a piece table fragments while typing and forces stitching for shaping and bidi; a gap buffer fails on large edits
far from the caret. Fable's arguments for the piece table: undo needs no copies and no snapshots; the rope's gains
(shared subtrees, concurrent readers) need shared ownership and serve goals not on the list; Unicode code already
wants one paragraph as a span, so stitching one paragraph into a copy is the same cost for both; the flat piece list
upgrades to a tree only if profiling shows piece counts.

The costs are not symmetric. Fable's design needs the paragraph index in any case (R8, shared with the rope for
heights), so the rope's one-structure advantage is smaller than it looks. The rope's snapshot and concurrency
advantages serve no stated goal. Piece-table fragmentation is bounded by coalescing adjacent pieces and by copying a
paragraph into the layout cache. The size in Bayān is the largest gap in the evidence: neither review built or probed
either structure.

Decided (owner, 2026-12-11): a piece table behind the buffer interface of R3, with the paragraph index of R8 kept separate, and a
gap buffer as the step-5 stand-in if the piece table is late (the recommendation, now adopted). The flat piece list becomes a tree only when profiles
show piece counts.

What would flip it: Bayān gains cheap shared ownership and Midad needs concurrent readers or render snapshots (rope);
or Midad is decided never to open files above a few MB and never to need snapshots (gap buffer); or fuzzing and a
Midad-sized trace show the piece list's cost or fragmentation costs more than a rope's stitching (rope).

## Acceptance criteria

- R1, R2: a listing of `kit.ui.edit` shows no file I/O, encoding, highlighting, multi-cursor or find code.
- R3, R4: the buffer interface has at least two implementations (string-backed and the chosen one), and one test
  suite runs against both. A fuzz run applies random edits to the chosen buffer and a string model and compares
  contents, paragraph spans and UTF-16 offsets after every edit.
- R5: a test types 10,000 characters and counts bytes copied by undo records; the count is proportional to the text
  typed, not to its square. All existing undo tests pass.
- R6: a test edits before, inside and after each stored position and checks the result against the rule, with both biases.
- R7: a test sends 10,000 ticks and mouse moves to a field holding 1 MB and measures work below a stored budget,
  independent of the size.
- R8, R9: tests edit a paragraph in a 100,000-paragraph document and count paragraphs re-laid out (only the touched
  ones); a width change counts zero reshapes.
- R10: one function shapes paragraphs; a grep finds no second copy of the shaping loop.
- R11, R12: a test scrolls through a large document and counts shaped paragraphs: bounded by viewport plus overscan;
  blink and scroll alone shape none.
- R13, R14: tests at a soft wrap boundary check both affinities, End on a wrapped line, and that the line and
  paragraph commands differ when wrapped and agree when not.
- R15: with default width, the 945 existing tests give their present results.
- R16: tests compose text with marked text, wrap and bidi, commit, and check one undo step and an unchanged buffer
  during composition.
- R17: the 945 tests pass with no edit to a test that reads or writes `caret`, `anchor` or `content`.
- R18: at each of the ten steps a run of all tests and the caret demo is green.
- R19: after the last step a grep finds no `Platform` call in `kit.ui.edit`.

## Law candidates

- For every sequence of edits, the buffer's contents equal the string model's (from R3, the buffer fuzz).
- After any sequence of edits, undo to the start restores the original text, and redo restores the final text, with
  caret and anchor on grapheme boundaries (from R5, R6).
- For every edit, only the paragraphs it touches change their layout (from R9).
- For every caret position at a soft wrap boundary, its two affinities draw at two different places (from R13).
- Marked text never changes the buffer or the undo count until commit (from R16).

## Decisions (owner, 2026-12-11)

The owner went with where Claude and Neon agree.

1. **Buffer.** Piece table now, behind `ITextBuffer` so the rope can swap in. The piece table must reuse `clear()`ed
   scratch lists, because Bayān v0.5.1 frees no heap storage: the spike measured 3.28 GB after 10k edits at 10 MB
   without the fix, against 345 MB for the rope. Bayān confirmed a compiler bug and is building the fix (branch
   `feat/list-drop`). Re-measure memory when it lands. The spike before step 5 ran on the owner's "do rope spike first" (`009-spike.md`).
2. **Spec shape.** R1 and R2 stay separate: `TextField` and `TextArea` over one engine in Lawh, and Midad's document
   features in Midad, with no flags for them in Lawh.
3. **Line breaking.** Step 7 does not wait on spec 008 (see the migration order).
4. **Colour runs.** The styling API is deferred until Midad starts. Neither interface is added now.
5. **Large single paragraphs.** A guard of 16 to 32 KB per paragraph (R4). The exact value in that range and the
   behaviour above it are set when the guard is written.
6. **Preedit placement.** Marked text stays outside the buffer until committed, as R16 says.

## Open questions

Questions 1 to 6 of the first draft are answered under Decisions. The numbers below are kept from that draft.

7. **Accessibility.** The reviews' second question (focused-field accessibility until callbacks land) is out of scope
   here. They disagree on the interim fix: Neon wants a small Objective-C shim or hiding the hidden `NSTextView`;
   Fable wants the field's element kept in the tree and doc 002's no-shim rule kept. Which spec owns it? Also, the
   `IAxSink.mirror` doc comment and `007-plan.md:244` still describe mirroring the code dropped.
8. **Multi-MB accessibility.** The accessibility value is a full copy and is compared on every publish. Midad's node
   needs a revision stamp and a capped value (Fable). Does this spec own that, or Midad?
