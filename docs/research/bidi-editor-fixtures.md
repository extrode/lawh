# Bidi editor test fixtures

Companion to [bidi-editor-failures.md](bidi-editor-failures.md). Date: 2026-12-19.

## Conventions

- `text` is the exact string. `\u{XXXX}` is the code point; printable Arabic/Hebrew are shown as escapes so the file is unambiguous. Lawh tests should build the string from the escapes, not from copied glyphs.
- Positions are **logical boundaries**: boundary k is before code point index k. Text length N gives boundaries 0..N.
- "Visual" = arrows move one visual slot. "Logical" = arrows move one boundary in storage order. Expected results are given for both where they differ. Visual slots that map to two boundaries are written `{a|b}`; the affinity decides which.
- `Divergence` notes where engines disagree. Engine defaults are from [failures §1.1](bidi-editor-failures.md#11-logical-vs-visual-vs-hybrid).
- Expected results marked *(model)* are derived from UAX #9 rules and the Mozilla/IBM model [1][4], not observed in a browser. Verify with a harness before relying on them.

Shared strings:

- `T1` = `ab\u{05E9}\u{05DC}\u{05D5}\u{05DD}cd` — Latin, Hebrew shin-lamed-vav-final-mem, Latin. N = 8. Display (LTR paragraph): `a b` + `םולש` (Hebrew run reversed) + `c d`.
- `T1` visual slots (model, left to right): `|a` 0, `a|b` 1, `b|ם` {2|6}, `ם|ו` 5, `ו|ל` 4, `ל|ש` 3, `ש|c` {2|6}, `c|d` 7, `d|` 8.

---

## 1. Caret movement (C-series)

**C-01 — visual Right over a run boundary (Mozilla example)**
- text: `T1`; start boundary 0; key: Right ×8.
- Expected visual: 0, 1, {2|6}, 5, 4, 3, {2|6}, 7, 8 *(model)*.
- Expected logical: 0, 1, 2, 3, 4, 5, 6, 7, 8.
- Divergence: Firefox default (hybrid) and Chromium/Qt default (logical) → logical; Firefox value 1 and CodeMirror → visual [5][6][11][15][18]. Visual movement must visit the Hebrew run from its right end first, so it does not repeat boundaries except at the two affinity slots.

**C-02 — visual Left, reverse of C-01**
- text: `T1`; start boundary 8; key: Left ×8.
- Expected visual: 8, 7, {2|6}, 3, 4, 5, {2|6}, 1, 0 *(model)*.

**C-03 — paragraph boundary, no bounce (W3C #553 invariant)**
- text: `ab\n12\n\u{05E9}\u{05DC}` (`\n` = U+000A). Indices: a0 b1 LF2 '1'3 '2'4 LF5 ש6 ל7. N = 8.
- start: boundary 0; key: Right ×8 (or until end).
- Expected: boundaries 0→1→2→3→4→5→6→7→8, each visited once, no oscillation between paragraphs.
- Divergence: Chrome and Firefox bounce between lines across digit-only and blank `unicode-bidi: plaintext` paragraphs; Safari 26.6.2 bounces on an empty plaintext paragraph [16].

**C-04 — empty paragraph in the middle**
- text: `ab\n\n\u{05E9}` (a0 b1 LF2 LF3 ש4), N = 5.
- start 0; key Right ×5. Expected 0,1,2,3,4,5 with no revisit of 2 or 3 in a loop.
- Divergence: see C-03; empty plaintext paragraph bounces in Safari [16].

**C-05 — digit run in Arabic sentence**
- text: `\u{0633}\u{0646}\u{0629} 2025` (س0 ن1 ة2 SP3 '2'4 '0'5 '2'6 '5'7), N = 8.
- start 3 (before the space); key: Right ×5.
- Expected logical: 3→4→5→6→7→8 (one press per digit; digits are not grouped). Visual: the digits move LTR; the space and Arabic letters are to the left, so the visual path goes 3 → 4 → 5 → 6 → 7 → 8 (no skipping). *(model)*.

**C-06 — Arabic-Indic digits in LTR paragraph**
- text: `ab \u{0661}\u{0662}\u{0663}` (a0 b1 SP2 ١3 ٢4 ٣5), N = 6.
- start 2; key Right ×4. Expected: 2→3→4→5→6. Digits display `١٢٣` in logical order (AN keeps order in LTR paragraph) *(model, UAX #9 AN rules [1])*.

**C-07 — soft wrap inside a mixed line**
- text: `Hello \u{0645}\u{0631}\u{062D}\u{0628}\u{0627} world` (H0 e1 l2 l3 o4 SP5 م6 ر7 ح8 ب9 ا10 SP11 w12 o13 r14 l15 d16), N = 17.
- Layout: wrap after the Arabic word so line 1 is `Hello مرحبا ` and line 2 is `world`.
- start boundary 12 with trailing affinity (end of line 1); key Right.
- Expected: one press moves to boundary 12 with leading affinity (start of line 2), no skip, no duplicate character. Boundary 12 is one logical position with two visual positions [4].
- Divergence: Mozilla's hint mechanism was designed for this [4]; Chrome requires a second press in some bidi layouts (unverified).

**C-08 — Right then Left returns (affinity preserved)**
- text: `T1`; start boundary 2 with trailing affinity; keys: Right, Left.
- Expected: after Right then Left, the caret is at boundary 2 with the same affinity it started with [16 invariant].
- Divergence: Mozilla's hint can differ after visual moves; check that Left returns to the original slot.

## 2. Selection (S-series)

**S-01 — logical Shift+Right across a run**
- text: `T1`; start boundary 1; key: Shift+Right ×6.
- Expected logical selection: [1, 7) = `b` + `\u{05E9}\u{05DC}\u{05D5}\u{05DD}` + `c`. Highlighted as one logical range, drawn as 3 visual pieces (`b`, the Hebrew run, `c`).
- Divergence: Firefox default and Chromium/Qt use logical extension [5][15][18]; visual-Shift mode (not default) would select the Hebrew run as a visual block. A MozillaZine snippet reports that Shift+Right over Farsi selects the contiguous Farsi text "except the last character" in a legacy mode [6 snippet].

**S-02 — Shift+Arrow reversal shrinks to collapse**
- text: `T1`; start boundary 4; keys: Shift+Right, Shift+Left.
- Expected: anchor stays 4; selection collapses back to 4 (no inversion).
- Divergence: W3C #553 requires this for both visual and logical Shift+Arrow [16].

**S-03 — mouse drag ending inside a run**
- text: `T1`; press at the left edge of `ם` (visual slot b|ם) and drag to the right edge of `ש` (slot ש|c).
- Expected logical selection: [2, 6), covering exactly the Hebrew code points `\u{05E9}\u{05DC}\u{05D5}\u{05DD}`, with no extra `b` or `c`. *(model)*.
- Divergence: engines disagree on which logical end the hit-test returns on RTL run edges (not verified against a specific engine).

**S-04 — double-click on a token inside Arabic text**
- text: `\u{0633}\u{0646}\u{0629} example.com \u{0645}` (ASCII word `example.com` between Arabic). Double-click on `e` in `example`.
- Expected: selects `example` (UAX #29 word boundary at `.`), or `example.com` if the product chooses URL tokens. The selection must not include the surrounding spaces. *(model; requirement, not a sourced behavior)*.

## 3. Deletion (D-series)

**D-01 — Backspace at the visual slot b|ם**
- text: `T1`; caret at visual slot `b|ם` drawn with trailing affinity of `b` (logical 2); key: Backspace.
- Expected (visually-adjacent rule): delete `b` (index 1) → `a\u{05E9}\u{05DC}\u{05D5}\u{05DD}cd` (N = 7).
- Logical-only rule would also delete `b` here; the trap is D-02.
- Divergence: Mozilla's current implementation does not delete at boundary-ambiguous positions; it moves the caret to the other slot [4].

**D-02 — Backspace at the visual slot ש|c**
- text: `T1`; caret at visual slot `ש|c` (right edge of the Hebrew run). Two logical boundaries are possible: 2 (before ש) or 6 (before c).
- Expected: delete `ש` (index 2) → `ab\u{05DC}\u{05D5}\u{05DD}cd` (N = 7). This requires the caret to be treated as boundary 3 for deletion purposes, not 2 (which would delete `b`).
- Divergence: a logical-only Backspace at boundary 2 removes `b` (index 1), which is far from the visible caret [4]. A logical-only Backspace at boundary 6 removes `ם` (index 5).

**D-03 — Backspace over a harakat cluster**
- text: `\u{0628}\u{064E}\u{0651}\u{0627}` (ب0 َ1 ّ2 ا3), N = 4; caret at boundary 3 (after shadda, before alef).
- Expected: one Backspace deletes indices 0..2 (`بَّ`, one user-perceived character) → `\u{0627}`, N = 1. Caret at 0.
- Divergence: editors that delete per code point leave a stray `\u{064E}`; Delete per code point leaves `\u{0651}` on alef (grapheme cluster rule; UAX #29 not fetched in this session).

**D-04 — Backspace over lam-alef**
- text: `\u{0644}\u{0627}` (ل0 ا1), N = 2; caret at boundary 2.
- Expected: one Backspace deletes `\u{0627}` only (one code point), leaving `\u{0644}`, N = 1. The lam-alef ligature is a shaping result, not a stored character.
- Divergence: editors that delete by shaped glyph may remove the whole ligature; check the font Lawh ships.

**D-05 — caret over an RLM**
- text: `a\u{200F}b` (a0 RLM1 b2), N = 3.
- Start 3; key Left, then Backspace from boundary 2.
- Expected: Left goes to boundary 2 (between RLM and b) or skips to 1 (atomic control). Choose one and test; the caret must not stick. Backspace at boundary 2 deletes the RLM → `ab` (N = 2). Backspace at boundary 3 deletes `b`.
- Divergence: Chrome/Firefox treat zero-width controls differently (not verified).

**D-06 — Delete forward over an RLO**
- text: `\u{202E}abc\u{202C}` (RLO0 a1 b2 c3 PDF4), N = 5; caret at 0; key Delete.
- Expected: removes `\u{202E}` → `abc\u{202C}` (N = 4). Display changes from reversed `cba` to `abc`. The editor should show the control as a visible marker when not deleting it.
- Security: see W-01.

## 4. Line start/end and paragraph direction (P-series)

**P-01 — auto direction, empty field then Arabic**
- text: `` (empty); direction auto; typed: `\u{0628}` (ب).
- Expected: first strong R → paragraph becomes RTL; text is right-aligned; caret is at the right edge after the letter. Caret position in logical order: 1.
- Divergence: Mac uses the first typed character [20]; VS Code/Monaco has no paragraph direction (feature request [13]).

**P-02 — digits first then Arabic**
- text: `123` typed, then `\u{0645}` appended. Start direction auto.
- Expected: before the letter, paragraph is LTR (no strong). After appending the letter, first strong is R → paragraph flips to RTL (P2/P3 [1]); digits stay in logical order.
- Divergence: whether the field flips while typing or only on commit varies; test both.

**P-03 — Home/End in a mixed line**
- text: `ab\u{05E9}\u{05DC}cd` in an LTR paragraph, caret at boundary 4.
- Expected: Home moves to boundary 0 (logical line start). End moves to boundary 6. Visual Home/End (edge of the visual line) gives the same result in an LTR paragraph. In an RTL paragraph, Home moves to the right edge.
- Divergence: no primary source for Home/End in mixed text (gap).

## 5. Digits, neutrals, and structured tokens (N-, U-, M-series)

**N-01 — trailing period after Hebrew in LTR paragraph**
- text: `hello \u{05E9}\u{05DC}\u{05D5}\u{05DD}.` (h0 e1 l2 l3 o4 SP5 ש6 ל7 ו8 ם9 .10), N = 11.
- Expected display (UAX #9 N1: NI between R and eos L → embedding L): `hello םולש.` with the period at the far right.
- Test: Right from boundary 10 goes to 11; the period is not skipped.

**N-02 — trailing period in RTL paragraph**
- text: `\u{05E9}\u{05DC}\u{05D5}\u{05DD} hello.` (ש0 ל1 ו2 ם3 SP4 h5 e6 l7 l8 o9 .10), N = 11; paragraph direction RTL.
- Expected display: `.hello םולש` (period at the far left, after `hello`), by UAX #9 N1/N2 with embedding R.
- Divergence: this is the "trailing punctuation on the wrong side" case; CodeMirror's bidi isolation example is the same family [11].

**N-03 — brackets in LTR paragraph around RTL**
- text: `(\u{05E9}\u{05DC}\u{05D5}\u{05DD})` (`(`0 ש1 ל2 ו3 ם4 `)`5), N = 6; LTR paragraph.
- Expected: N0 c.2 → brackets resolve to L (sos is L) → `(` at the far left and `)` at the far right; Hebrew run reversed between them.
- Divergence: simple editors draw `)(` by mirroring brackets in the Hebrew run's direction.

**N-04 — brackets in RTL paragraph around LTR**
- text: `\u{0645}\u{0631}\u{062D}\u{0628}\u{0627} (abc)` (م0 ر1 ح2 ب3 ا4 SP5 `(`6 a7 b8 c9 `)`10), N = 11; RTL paragraph.
- Expected: N0 → brackets resolve to R (preceding strong context is R, opposite to the enclosed L) → `(` and `)` sit outside `abc` in RTL order. Glyph mirroring: bracket chars are Bidi_Mirrored and displayed mirrored at odd levels [1 BD14–BD16, N0].
- Divergence: most editors that do not implement N0 display `abc` with brackets reversed.

**U-01 — URL with Arabic path**
- text: `https://example.com/\u{0645}\u{0631}\u{062D}\u{0628}\u{0627}` in an RTL paragraph; copy the whole string.
- Expected: plain copy returns the exact bytes; caret traversal of `/` and `.` is logical; the `/` display resolves to embedding R by N1 (`.com` L, Arabic R).
- Divergence: plain-text copy is the reference; some editors add marks on rich copy [failures §10].

**U-02 — email with Arabic local part**
- text: `\u{0645}\u{0631}\u{062D}\u{0628}\u{0627}@example.com` (م0 ر1 ح2 ب3 ا4 `@`5 e6 x7 a8 m9 p10 l11 e12 .13 c14 o15 m16), N = 17.
- Expected: `@` at index 5 is ON (neutral) between R and L → resolves to embedding R; caret step through `@` is one press; Backspace at boundary 6 deletes `@`.

**U-03 — phone number in RTL paragraph**
- text: `\u{0631}\u{0642}\u{0645}: +966 50 123 4567` (ر0 ق1 م2 :3 SP4 +5 9(6) 6(7) 6(8) SP9 5(10) 0(11) SP12 1(13) 2(14) 3(15) SP16 4(17) 5(18) 6(19) 7(20)), N = 21.
- Expected: digits stay in logical order and LTR inside the number; the `+` and spaces are neutrals; copy returns the exact bytes. Select the whole number with a double-click or Shift+arrows: the highlight must cover one contiguous visual block.
- Divergence: no primary source on phone number display in bidi editors; treat as a requirement.

**M-01 — math expression in Arabic sentence**
- text: `\u{0645}\u{0627} 5-3` (م0 ا1 SP2 '5'3 `-`4 '3'5), N = 6.
- Expected: `-` is ES between EN and EN → EN (W4) → one run `5-3` in LTR; Left arrow moves one digit at a time, no skip.

## 6. Invisible controls and security (W-series)

**W-01 — bidi override in a comment (Trojan Source)**
- text: `x = 1; //\u{202E} allowed\u{202C}` (a fixture modeled on the Trojan Source technique [8][9]).
- Expected: the editor shows the RLO and PDF as visible markers (or a warning), and the rendered comment is not silently reordered. Compilers read logical order; the editor should not hide the control.
- Divergence: UTS #55 §4.2.2 suggests visible representation for directional formatting characters [2]; CVE-2021-42574 is the CVE for this class [8].

**W-02 — LRM and ALM insertion**
- text: `\u{0627}\u{061C}1` (ا0 ALM1 '1'2), N = 3.
- Expected: ALM is zero-width, AL type; it changes how `1` resolves (EN after AL → AN by W2 [1]); Backspace at boundary 2 deletes ALM and changes the digit's rendering.
- Copy-paste: the ALM must be copied as U+061C, not stripped.

## 7. Wrap, up/down, IME, layout, copy/paste (X-series)

**X-01 — up/down goal-x across mixed runs**
- text: two lines: line 1 `ab\u{05E9}\u{05DC}cd`, line 2 `\u{0645}\u{0631}\u{062D}\u{0628}\u{0627}` (both in one paragraph or separate, LTR paragraph).
- Start: caret at visual x just right of `d` on line 1; key Down.
- Expected: caret moves to the visual position nearest the same x on line 2 (hit-test by x), not the same logical index. Store goal-x in pixels [4][19].

**X-02 — keyboard layout switch does not move caret**
- text: `T1`, caret at boundary 2 (visual slot `b|ם`), layout English. Switch to Hebrew layout, type `\u{05D0}` (א).
- Expected: the typed letter appears at the caret (the visual slot `b|ם`), i.e., inserted at logical 2 with the caret affinity changed to match the next character [4].
- Divergence: Mozilla does not implement the keyboard-language coupling (bug 162242 cited in [4]); the caret moves in some engines.

**X-03 — IME composition inside an RTL run**
- text: `\u{0645}\u{0631}\u{062D}\u{0628}\u{0627}` (RTL); caret at boundary 2; compose Latin `ab` via IME (marked text), then commit.
- Expected: marked text is inserted at boundary 2 with its own direction; caret ends at boundary 4 after commit; no character from the surrounding text is displaced.
- Divergence: no primary source on marked text inside bidi runs; test Chrome, Firefox, macOS, Windows.

**X-04 — copy plain vs rich**
- text: `ab\u{05E9}\u{05DC}cd` selected whole; copy as plain text, paste into an LTR paragraph and an RTL paragraph.
- Expected plain: the same six code points arrive; resulting display depends on the target paragraph direction. No LRM/RLM added.
- Divergence: rich copy may insert embeddings or `dir` attributes; check the output with a hex dump.

## 8. Tabs and code (K-series)

**K-01 — code string with RTL content**
- text: `x = "\u{0645}\u{0631}\u{062D}\u{0628}\u{0627}"; // c` (basic-ordering code view).
- Expected (UTS #55 basic ordering [2]): atoms are displayed in one direction for the whole line, so the string and comment do not reverse each other. Comments are not auto-directioned.
- Divergence: VS Code issue #86667 reports reversed display in comments with RTL text [13].

**K-02 — tab inside a mixed line**
- text: `\u{05E9}\t\u{05DC}` (ש0 TAB1 ל2), RTL line.
- Expected: tab advances to the next tab stop measured from the right edge; caret step over the tab is one press. *(model; not sourced)*.

## 9. Test coverage map

| Category (failures §) | Fixtures |
|---|---|
| 1 caret | C-01…C-08 |
| 2 selection | S-01…S-04 |
| 3 deletion | D-01…D-06 |
| 4 line start/paragraph | P-01…P-03 |
| 5 digits/neutrals/tokens | N-01…N-04, U-01…U-03, M-01 |
| 6 brackets | N-03, N-04 |
| 7 controls/security | D-05, D-06, W-01, W-02 |
| 8 wrap/up-down | C-07, X-01 |
| 9 IME/layout | X-02, X-03 |
| 10 copy/paste | X-04 |
| 11 code/tabs | K-01, K-02 |

## 10. Sources

Source numbers refer to the list in [bidi-editor-failures.md §14](bidi-editor-failures.md#14-sources).
[1] UAX #9 rev. 52. [2] UTS #55 rev. 5. [4] Mozilla wiki, Uri Bernstein, "Bidi editing". [5] Mozilla bug 167288. [6] MozillaZine KB (snippet). [8] trojansource.codes. [9] arXiv:2111.00169. [11] CodeMirror bidi example. [13] VS Code #86667. [15] Blink-dev intent 2026-05-05. [16] W3C editing #553. [18] Qt QLineEdit. [19] Pango move_cursor_visually. [20] Apple Mac Help.
