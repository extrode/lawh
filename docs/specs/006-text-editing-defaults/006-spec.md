# 006 — Platform text-editing defaults
Status: draft
Created: 2026-12-11

## Problem

A person who types into a Lawh text field brings habits from their OS. They expect to double-click a word,
triple-click a line, ⌥← or Ctrl+← over words, ⌘⌫ or Ctrl+Backspace to delete back, and ⌃A/⌃E on a Mac. Today the
caret demo has only single-character moves, Home/End, a click, a drag and shift-click. Every missing default reads
as a broken app. The editing logic also lives in a demo, so no Lawh app can reuse it.

## Goals

- Every default caret, keyboard, mouse and pointer behavior of a plain-text field matches the OS the app runs on:
  macOS, Windows or Linux (GTK/GNOME). Each behavior is a row in a catalogue with its primary source.
- Any Lawh app gets them by using the kit's text field. A demo is only one consumer.
- Each catalogue row is tested headless on every OS's convention, and natively in a macOS window.

## Non-goals

- Rich text, styles, spell check, autocorrect, find/replace and services menus.
- The OS UI driver and accessibility tree. That is spec 007, built next; it later re-covers these behaviors
  through the OS.
- Native windows on Windows and Linux. Their conventions are implemented and tested headless now, and checked
  natively when those backends land.
- User-remapped bindings (macOS `DefaultKeyBinding.dict`, custom GTK key themes). Only system defaults are in
  scope.
- Drag-and-drop of a selection to another app. A drag inside the field is in scope (see open question 2).

## User stories

- As a Mac user, I want ⌥-arrows, ⌘-arrows, Emacs ⌃ keys, and double/triple-click to work as in TextEdit, so that
  my hands don't have to learn the app.
- As a Windows user, I want Ctrl+arrows, Ctrl+Backspace, Ctrl+Y redo and double/triple-click as in Notepad.
- As a Linux user, I want the GTK defaults, including middle-click to paste the primary selection.
- As a Lawh app developer, I want these behaviors from the kit's text field with no code of my own, and a test
  that proves each one.
- As a right-to-left writer, I want word and line moves to behave in mixed Arabic/Latin text as my OS behaves.

## Requirements

- R1 A behavior catalogue lists, per OS, every default for a plain-text field and cites a primary source for each
  row. It covers:
  - the mouse: click counts, drag after a multi-click, shift-click, modifier-drag, the middle click on Linux and
    the context menu;
  - caret movement by character, word, line, paragraph, page and document;
  - each of those movements with shift, which extends the selection, and select all;
  - deletion by character, word and line in both directions;
  - the clipboard, including PRIMARY on Linux;
  - undo, redo and how typing coalesces into undo steps;
  - the caret: blink, width, and the I-beam pointer;
  - word boundaries.

  A row with no primary source is marked unsourced and is not implemented until it has one.
- R2 The running OS selects the active convention. A test can select any of the three on any machine.
- R3 A double-click selects the word under the pointer. A triple-click selects the line, or the paragraph where
  that OS does. Dragging after a double-click or triple-click extends by whole words or lines. Shift with a click
  extends at the granularity the OS uses.
- R4 The OS's double-click interval and drag distance decide what counts as a multi-click. The values come from
  the system setting where the OS has one.
- R5 Word boundaries follow the rule the OS documents. Where that is UAX #29, they follow UAX #29, Arabic and
  mixed scripts included.
- R6 Keyboard movement, selection and deletion follow the catalogue for the active OS, including the Emacs
  bindings on macOS.
- R7 Cut, copy and paste use the system clipboard in the native window. On Linux a selection also sets PRIMARY,
  and a middle click pastes it.
- R8 Undo and redo use the OS's keys. Typing coalesces into undo steps the way the OS does.
- R9 The caret blinks at the system rate, stops blinking while keys are pressed, and is hidden when the window is
  not key. The pointer over text is the I-beam.
- R10 In bidirectional text, arrow keys move visually or logically as each OS does. A word move never splits a
  cluster.
- R11 The behaviors live in the kit's text field. The caret demo uses that field and keeps no editing logic of its
  own.
- R12 Every catalogue row has a headless test for each OS whose column is not "none". Every macOS row that the
  native window can reach also has a native check.

## Acceptance criteria

- Given the catalogue, when a row is picked at random, then it names a primary source URL or is marked unsourced
  and unimplemented.
- Given the macOS convention and the text "Hello world", when the user double-clicks inside "world", then
  "world" is selected. When they then drag left into "Hello", then both words are selected whole.
- Given the Windows convention and the caret after "foo bar", when the user presses Ctrl+Backspace, then "bar" is
  deleted.
- Given the macOS convention and the caret mid-line, when the user presses ⌃K then ⌃Y, then the rest of the line
  is cut and then yanked back.
- Given the Linux convention and a selection, when the user middle-clicks elsewhere in the field, then the
  selection is inserted there.
- Given a system double-click interval of 0.3 s, when two clicks arrive 0.4 s apart, then they are two single
  clicks.
- Given mixed Arabic/Latin text, when the user word-moves across a direction change, then the caret lands on a
  word boundary and never inside a cluster.
- Given the caret demo, when the shared field's behavior changes, then the demo follows with no change of its own.

## Law candidates

- L-a For every text and every caret position, a word move, a word selection or a word deletion starts and ends on
  a cluster boundary. It never splits a grapheme cluster.
- L-b For every sequence of edits followed by as many undos, the text and the selection return to their initial
  state.
- L-c For every multi-click selection, the selection covers the clicked position. A double-click inside a word
  never selects an empty range.

## Open questions

- 1 Single-line or multi-line: the caret demo is one line today. Inference: the field is multi-line-capable, and
  line, paragraph and page rows are tested on multi-line text. The demo stays one line. For `/plan` to confirm.
- 2 Dragging a selection to move it inside the field: TextEdit, Notepad and GTK all do it. In scope (R1 catalogues
  it) unless `/plan` finds it needs drag-and-drop machinery that belongs to 007.
- 3 Where the catalogue lives and in what form, so that tests can read it: for `/plan`.
