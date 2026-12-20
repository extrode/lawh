# Arrow keys in mixed-direction text: Chromium, Firefox, WebKit, Lawh (2026-12-19)

Why: the owner held → in the editor playground and the caret looped between two lines forever. Decision 010 had
copied Chromium's rule. This compares the engines on the same texts.

**Setup.** `tools/caret-compare/browser-probe.py`, headless, macOS arm64, a pre-wrap `contenteditable` with
`dir=auto` and `unicode-bidi: plaintext` (each paragraph takes its own direction), 28 px system font. Chromium
headless shell 1255; Firefox (Playwright build) with `bidi.edit.caret_movement_style` default (2), 0 and 1; WebKit
26.5 (Playwright build 2311). Every engine at its defaults otherwise, no extensions. Data: `testdata/caret/` (see its
README). Lawh: dev after this fix, `TextField` and the text view, checked by `tests/caret-walk.test.byn`.

**Test.** Hold → from the start and ← from the end. A good walk visits every grapheme position once, in one
direction, and stops at an end.

## Results

| Engine | Rule for → | One-direction text | Paragraphs of mixed direction (`ab سلام cd\nسلام`, playground) |
|---|---|---|---|
| Chromium | logical; forward in an LTR paragraph, backward in an RTL one | ok | **loops** (bytes 14 ↔ 15 forever) |
| Firefox, default (2, hybrid) | visual (logical only with ⇧) | jumps within runs, reaches the end | **loops** (14 ↔ 15) |
| Firefox, 1 (visual) | visual | same as default | **loops** |
| Firefox, 0 (logical) | **forward always**, whatever the direction | ok | **ok**, every case |
| WebKit (Playwright) | visual | jumps within runs | **hangs** the page inside a key press (`para-ltr-rtl`, `playground`: all three runs); `empty` (`سلام\n`) loops 9 ↔ 8 |
| Lawh, before | Chromium's | ok | **loops** (the owner's bug) |
| Lawh, now | logical; forward in LTR **text**, backward in RTL text (first strong character of the whole text) | ok | **ok**, every case, field and view, arrows and ⌥-arrows |

Notes:

- Chromium and Firefox in an RTL paragraph: → from byte 0 stays at 0 (it is the paragraph's visual right end).
- Firefox 0 moves → forward even in all-Arabic text, so the caret goes left on screen. Lawh moves it backward there
  (rightward), which reads naturally in Arabic text; the two agree on any text whose first strong letter is Latin.
- The WebKit hang is in Playwright's WebKit build; whether Safari hangs too is not yet checked. Try it with
  `tools/caret-compare/caret-test.html` in Safari.
- No engine but Firefox 0 meets the walk rule. Lawh now does too.

## Open for the owner

1. RTL text: keep → backward (Lawh now), or → forward always (Firefox 0)?
2. Hands-on: open `tools/caret-compare/caret-test.html` in Firefox (`open -a Firefox …`) and Safari, hold the arrows
   in each box, try `about:config` → `bidi.edit.caret_movement_style` 0/1/2 (reload after a change). The page marks a
   held arrow that turns back. Then the same in the playground: `bash scripts/demo-macos.sh --demo editor`.
