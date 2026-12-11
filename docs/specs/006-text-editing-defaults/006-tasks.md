# 006 — Tasks
Plan: ./006-plan.md

- [x] T1 Catalogue doc — files: docs/architecture/005-text-editing-defaults.md — covers: R1 — done when: one table
  per OS (mac, windows, gtk), a row per behavior with key/gesture, command, source URL, and status
  (`implemented` / `unsourced` / `deferred`); the conflicts are resolved as in the plan
- [x] T2 Chord key events — files: src/kit/platform/{platform,appkit,options}.byn, demo, tests, scripts — covers:
  R6 — done when: chords `[ctrl-][alt-][shift-][cmd-]key` come from `Native.keyEvent`/`keyFor` and `--keys`; the old
  names are migrated; the bayan tests, demo-check and ui-check pass
- [x] T3 Clicks, buttons, tick, focus events — files: platform.byn, appkit.byn, options.byn — covers: R3, R4,
  R9 — done when: `clicks`/`button` and the `.tick`/`.focus` kinds round-trip through event lines; the native
  backend sends `clickCount`, ticks and focus; the scripts `click:XxY*N`, `middle-click:`, `wait:`, `focus:` work
- [x] T4 Platform calls: clipboard, pointer, settings — files: platform.byn, appkit.byn, 001-platform-boundary.md —
  covers: R4, R7, R9 — done when: the fake records them and holds the clipboard in memory; on a Mac they use
  NSPasteboard, NSCursor and `+[NSEvent doubleClickInterval]`; tests cover both
- [x] T5 Conventions, commands, bindings — files: src/kit/ui/edit/{convention,commands,bindings}.byn,
  tests/edit-catalogue.test.byn — covers: R1, R2, R6, R8 — done when: `Bindings.lookup` returns each implemented
  catalogue row, and the catalogue test holds both ways
- [x] T6 ClickCounter — files: src/kit/ui/edit/clicks.byn, tests/clicks.test.byn — covers: R4 — done when: the
  interval and distance cases pass, the spec's 0.3 s/0.4 s case included
- [x] T7 UAX #29 word boundaries — files: scripts/fetch-unicode.sh, testdata/unicode/18.0.0/auxiliary/Word*.txt,
  tools/unicode/gen-words.byn, src/kit/ui/text/{word-tables,words}.byn, tests/words.test.byn — covers: R5, R10 —
  done when: every WordBreakTest.txt case passes. Needs the user's yes to download two files from unicode.org
- [x] T8 FieldLayout — files: src/kit/ui/edit/layout.byn, tests/edit-layout.test.byn — covers: R6, R10 — done
  when: multi-line hit-testing, caret point, up/down with a goal x, and page moves are tested
- [x] T9 TextField keyboard — files: src/kit/ui/edit/field.byn, tests/edit-{mac,windows,gtk}.test.byn — covers:
  R6, R8, R10 — done when: every implemented key row of each OS has a passing test; the spec's Ctrl+Backspace and
  ⌃K/⌃Y criteria pass
- [x] T10 TextField mouse — files: field.byn, tests/edit-mouse.test.byn — covers: R3 — done when: double/triple
  click, drag by granularity, shift-click, selection drag-move and middle-click are tested per convention; the spec's
  double-click and drag criterion passes
- [x] T11 Clipboard and PRIMARY — files: field.byn, tests — covers: R7 — done when: cut/copy/paste/yank are tested
  on the fake; on gtk a selection sets PRIMARY and a middle click pastes it (the spec criterion)
- [x] T12 Blink, focus, pointer — files: field.byn, tests — covers: R9 — done when: ticks toggle the caret at the
  convention's rate, keys reset the blink, focus out hides the caret, and the pointer is the I-beam over text
- [ ] T13 FieldView and the demo on TextField — files: src/kit/ui/edit/view.byn, src/demos/caret/caret.byn, the old
  caret tests moved — covers: R11 — done when: the demo has no editing logic, demo-check and the goldens pass, and
  any golden change is explained in its commit
- [ ] T14 Native macOS checks — files: scripts/ui-check-macos.sh, testdata/native/*.png — covers: R7, R12 — done
  when: the chord, multi-click, drag and pasteboard scripts pass natively, and the pasteboard is restored after
- [x] T15 Draft laws L-a, L-b, L-c — files: docs/laws/015-017-*.md — done when: written as `proposed` via
  `/laws new`
- [x] T16 enact L015 word ops on cluster boundaries — done when: the user sets `status: enacted`
- [ ] T17 prove L015 via /prove — depends on T7, T9, T16 — done when: laws-check holds
- [x] T18 enact L016 edits plus undos restore the state — done when: the user sets `status: enacted`
- [ ] T19 prove L016 via /prove — depends on T9, T18 — done when: laws-check holds
- [x] T20 enact L017 a multi-click selection covers the clicked position — done when: the user sets
  `status: enacted`
- [ ] T21 prove L017 via /prove — depends on T10, T20 — done when: laws-check holds
- [ ] T22 Docs and close — files: 004-ui-testing.md, CHANGELOG.md, work/tasklist.md, lessons; spec Status — done
  when: the spec's acceptance criteria are re-read and met, and the full review passes
