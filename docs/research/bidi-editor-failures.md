# How mixed-direction (bidi) text breaks editors

Research for Lawh's single-line field and multi-line text view. Date of research: 2026-12-19.
Companion file: [bidi-editor-fixtures.md](bidi-editor-fixtures.md) (concrete test strings and key sequences).
Saved page texts: `sources/` (numbers below match the source list at the end).

Notation: `\u{XXXX}` = code point. Logical positions are code-point indices (0-based) or *boundaries* (k = between index k-1 and index k). Lowercase Latin = LTR, Hebrew/Arabic letters = RTL.

## 0. Core model (read first)

- Text is stored in **logical** order (typing order). Display is **visual**. The mapping is defined by UAX #9 [1]: each character has a bidi class; strong types (L, R, AL) set direction, weak (EN, AN, ES, ET, CS, NSM, BN) and neutral (NI: spaces, most punctuation) types are resolved by rules W1–W7, N0–N2, then reordered by levels; L1 resets trailing whitespace and segment/paragraph separators to the paragraph level [1].
- A **logical boundary** can map to **two visual slots** and a **visual slot** can map to two boundaries. The Mozilla design note illustrates this with `latinHEBREWmore` (shown `latinWERBEHmore`): the logical boundary between `n` and the first Hebrew letter sits both right of `n` and left of `m` visually [4]. Every rule below is a consequence of this ambiguity.
- Editors therefore carry, besides the logical offset, an **affinity / hint** (Mozilla: a boolean choosing the leading or trailing side [4]; CodeMirror: `textDirectionAt`, `bidiIsolates`, `bidiIsolatedRanges` [11]; Pango: `strong`, `old_trailing` and `new_trailing` in `move_cursor_visually` [19]).
- Recommendation for Lawh: model the caret as `(logicalOffset, affinity/level)`, never as a bare integer, and derive visual x from it. Move, delete, select and hit-test through one shared function (logical offset ↔ visual slot), so that all actions agree.

## 1. Caret movement with arrow keys

### 1.1 Logical vs visual vs hybrid

Platform and engine defaults disagree:

| Engine / toolkit | Left/Right default | Source |
|---|---|---|
| Firefox | Pref `bidi.edit.caret_movement_style`: 0 = logical, 1 = visual, 2 = hybrid (visual arrows, logical Shift+arrow). Default is 2 per MozillaZine. | [6] (snippet only), [5] comment on hybrid |
| Chromium | Logical (DOM offsets by paragraph base direction); a visual mode is proposed behind a flag, `BidiVisualOrderCaretMovement`, default off | [14], [15], [16] |
| Safari/WebKit | Visual (per Chromium intent: "Firefox and Safari already default to visual") | [15]; WebKit bugs 333410/333411 cited in [16] |
| Windows (Win32, Word) | Logical | [5] (comment 3, user claim); [17] (search snippet: arrow keys move logically through Latin then Hebrew text) |
| macOS (AppKit/TextKit) | Visual (per Mozilla wiki); "logical on Mac OS X" claim is contradictory, see open questions | [4], [15] |
| GTK/Pango | Visual: `move_cursor_visually` moves one *position* visually; "jumps" at run ends are documented | [19] |
| Qt QLineEdit | Default `Qt::LogicalMoveStyle`; `VisualMoveStyle` opt-in | [18] |
| CodeMirror 6 | Visual by default; Backspace/Delete are logical | [11] |
| Monaco/VS Code | Not stated in the sources I could read; VS Code RTL support is an open feature request (2016) | [13] |

Failing example (Mozilla's own text [4]): `ab\u{05E9}\u{05DC}\u{05D5}\u{05DD}cd` (shown `ab` + `םולש` + `cd`). Pressing Right repeatedly under visual movement visits boundaries 0,1,{2|6},5,4,3,{2|6},7,8; under logical movement it visits 0..8 in order. Users read "Right moves right" (visual) but expect Right to go "forward through the typed text" when typing Hebrew (logical). Neither is wrong; the bug is switching silently between them.

### 1.2 Loops, skipped positions, and paragraph boundaries

- **Bouncing/trapping**: W3C editing #553 lists observed traps: pressing one arrow repeatedly bounces between two lines across blank, digit-only, or opposite-script `unicode-bidi: plaintext` paragraphs in Chrome and Firefox; Safari 26.6.2 bounces only on an empty plaintext paragraph; entering `contenteditable="false"` inline spans; ArrowLeft at the start of an RTL line inside LTR plaintext hangs WebDriver [16].
- Proposed invariants from [16]: caret never enters non-editable content from editable content; repeated presses make progress to the edge without stopping early, skipping runs, or looping; Left then Right returns to start; Shift+Arrow keeps the anchor fixed. **Adopt these as Lawh's acceptance tests** (see fixtures C-series).
- Chromium: "pressing Right while inside the Hebrew run moves the caret visually leftward" for `<p dir="ltr">Hello שלום world</p>` [15].
- Qt documents the logical-style effect: in LTR text Left increases the position; in RTL the opposite [18].
- Pango: "there may be jumps when the cursor is moved off of the end of a run" [19].

### 1.3 Split caret and affinity

- Mozilla bug 330175 (search snippet only) is titled "Bidi: Visual caret movement during (logical) selection is..."; its snippet says OS X reverts to logical movement while Shift is held, and treats the mismatch as a separate issue [7], [5 comment 3].
- The W3C HTML requirements draft (2011, editors Lanin/Google and contributors incl. Allouche/IBM and Esfahbod/GNOME) argues the bidi editing model needs explicit "set direction" and direction-remembering of inputs [3].
- W3C edit-context issue #132 (search snippet only, not fetched) reports that a DOM selection offset 4 in `abאבcd` is ambiguous (before or after `ב`), so the caret side cannot be expressed through the DOM offset alone [27]..
- Recommendation: draw the caret at the position implied by affinity; after a logical operation (typing, deletion), set affinity to the side that makes the next typed character land at the caret.

### 1.4 Keyboard-layout coupling (IBM/Mozilla)

Allouche's IBM guideline (cited in [4]) sets the keyboard language to match the caret's visual side and moves the caret when the layout changes. Mozilla notes this is not implemented (bug 162242, cited in [4]). Wrong result: typing Hebrew after arrowing into a Latin run inserts it at the logical position, away from the visible caret [4].

## 2. Selection

- **Logical selection looks discontiguous.** Under logical extension, Shift+Right across `ab\u{05E9}\u{05DC}\u{05D5}\u{05DD}cd` from boundary 1 selects `b`, then the Hebrew run, which is drawn as a block at the visual right edge, then `c`. The highlight jumps to two ends of the run. Mozilla's wiki states: "selecting English text using Shift+Right Arrow and coming across Farsi will result in all the contiguous Farsi text being selected at once except the last character" [6, snippet].
- **Visual selection + logical caret** (Mozilla hybrid): Shift+Right does not follow the caret's visual motion [5 comment 3: OS X "reverts to logical movement when the shift key is down"; bug 330175 snippet].
- W3C #553 requires Shift+Arrow to keep the anchor fixed and to shrink back when reversed, "compatible with both visual Shift+Arrow and Firefox's default logical Shift+Arrow" [16].
- **Mouse drag** across runs: the drag start and end must be hit-tested to boundaries with affinity. Hit-testing a point on a Hebrew glyph returns either end of the run; the choice must be the one nearest the pointer, not the logical start [19 implied; unverified against a specific engine].
- **Double/triple click on mixed words**: word boundaries follow UAX #29 word breaking plus neutrals. `2025` inside an Arabic word, or `example.com` inside a Hebrew sentence, should select as one token. Not verified against a primary source in this session; treat as a test requirement.
- Recommendation: selection is a pair of logical offsets (anchor, focus); render it as one highlight polygon per visual run, not one rectangle per logical range. Select in logical order by default (Shift+Arrow moves focus logically), and keep a clearly defined rule for visual Shift+Arrow if you offer it.

## 3. Deletion

- **Caret not adjacent to the character deleted.** Mozilla's current implementation, when the caret sits at a run boundary, does not delete: it moves the caret to the other visual position of the same logical boundary [4]. The user expects the glyph next to the caret to vanish. Mozilla itself lists this as a problem [4].
- Example: `ab\u{05E9}\u{05DC}\u{05D5}\u{05DD}cd`, caret at visual slot `b|ם`. This slot is boundary 2 or boundary 6 depending on affinity. Backspace removes `b` (index 1) or `ם` (index 5). Lawh should delete the character visually adjacent to the caret on the side of the key, and document which one.
- **Logical deletion**: CodeMirror: "Backspace deletes before the cursor, which is to the left in left-to-right text, and to the right in right-to-left text" [11]. Note that this sentence is about the text direction, not about the visual side. Choose one definition and test it.
- **Harakat / combining marks**: `\u{0628}\u{064E}\u{0651}` (ba + fatha + shadda) is one user-perceived character. Expected: one Backspace removes all three code points. Editors that delete by code point leave a stray `\u{064E}` (or `\u{0651}`) on the base letter. (Grapheme rule from UAX #29, not fetched in this session; unverified per engine.) Recommendation: delete by extended grapheme cluster, with a safe fallback for orphan marks.
- **Lam-alef**: `\u{0644}\u{0627}` (lam + alef) renders as the lam-alef ligature in most fonts. The ligature is a rendering result; storage stays two letters. Backspace after the alef deletes only `\u{0627}`, and the ligature changes shape. Users see "delete the ligature" if the editor delete-by-glyph. Recommendation: map caret positions to clusters that are shaped, not only to characters; verify with the font Lawh ships.
- **Invisible controls**: deleting `\u{200F}` (RLM) or `\u{202E}` (RLO) can change the display of the whole line. Editors should treat isolate and embedding controls as zero-width atoms that the caret can step over, and Backspace should delete the control only when it is adjacent (see section 7).

## 4. Line start/end, paragraph direction

- **Home/End in mixed lines**: Home/End are visual in some toolkits and logical in others; no primary source in this session. Recommendation: Home goes to the logical start of the visual line (for RTL paragraphs, the right edge), End the opposite, and both must not cross a soft wrap.
- **Cmd+arrow on macOS** (line move) and **Ctrl+arrow** (word move): keep the same logical/visual model as plain arrows. Not verified for AppKit.
- **Paragraph direction detection**: UAX #9 P2/P3 use the first strong character (L, or R/AL) skipping isolates; no strong character means LTR [1]. Microsoft describes the same rule for display: "If the first strong character is RTL, reading order is right to left and text is right aligned" [17].
- **Empty paragraph**: auto direction has no strong character, so it defaults to LTR (or the explicit `dir`). When the user types `\u{0628}` into an auto-direction empty field, the paragraph flips to RTL on the first strong letter. Expected: the caret jumps to the other side of the field (the whole line realigns), which surprises users who typed digits first. Recommendation: lock direction once the user explicitly chooses, and keep auto for the initial guess only.
- **Auto direction while typing**: Mac: "The first character you enter determines the default direction for a paragraph" [20]. VS Code's IBM request asks for "contextual (or auto)" direction and per-comment auto direction [13].
- **Digit-only and neutral-only first line**: `123 \u{0645}` — first strong is the Arabic letter, so the paragraph is RTL; `123` displays at the right with LTR internal order. Users type numbers first and find the line right-aligned.

## 5. Digits, neutrals, weak characters, and structured tokens

### 5.1 Digits (EN vs AN)

- European digits are EN; Arabic-Indic digits (`\u{0661}`–`\u{0669}`) are AN. EN after AL becomes AN by W2 and then follows R-like rules; EN after L stays L (W7) [1].
- Failing example: `\u{0633}\u{0646}\u{0629} 2025` (`سنة 2025`, "year 2025") — the numerals stay LTR internally but sit at the left of the Arabic word, which is correct display for the logical text. The problem appears when the user types `2025` and expects the caret to stay after the year. Recommendation: test EN, AN and mixed strings in both base directions.
- Microsoft's public example: `one two ثلاثة 4 خمسة` puts `4` inside the RTL run, while `one two ثلاثة four خمسة` splits runs [17].

### 5.2 Neutrals at boundaries

- N1/N2: a neutral sequence between two strong types of the same direction takes that direction; otherwise the embedding direction applies [1]. Spaces and punctuation between an L and an R run go to the paragraph direction. Microsoft: "it assumes the overall directionality of the whole paragraph or context" [17].
- Failing example (LTR paragraph): `hello \u{05E9}\u{05DC}\u{05D5}\u{05DD}.` The period goes to the paragraph (LTR) side, so it appears after the Hebrew word at the left; the user writing RTL expects it at the left of the Hebrew end. Expected: trailing punctuation belongs to the sentence it closes; use isolate or RLM to force the side.
- Failing example (RTL paragraph): `\u{0645}\u{0631}\u{062D}\u{0628}\u{0627} (hello)`. Brackets are paired (N0); the English word inside is L, the brackets resolve to the paragraph direction, and the bracket pair can visually jump. CodeMirror's HTML example shows the same failure with `">` [11].
- Recommendation: insert isolates (LRI/RLI … PDI) around embedded LTR tokens in RTL paragraphs, or use RLM/LRM in the stored text only when the user types them. Never silently mutate stored text.

### 5.3 URLs, paths, emails, phone numbers, math

- `https://example.com/\u{0645}\u{0631}\u{062D}\u{0628}\u{0627}`: the path mixes ASCII punctuation (ES/ET/CS/neutral) with an AL run. The slash after `com` may resolve to the RTL side. Expected: the URL is copied and pasted as a single LTR token; caret moves across `/` in logical order.
- Email: `\u{0645}\u{0631}\u{062D}\u{0628}\u{0627}@example.com` — `@` is ON (neutral); the left side is RTL and the right side L. Expected: `@` sits between the two tokens in logical order.
- Phone: `+966 50 123 4567` with Arabic surrounding text. `+` is ES, digits EN; in an RTL run the phone number may read reversed in some editors. Expected: phone numbers are LTR tokens (wrap with LRI/PDI for display).
- Math: `x = 5 - 3` in an Arabic sentence; `-` is ES/ET depending on context. Expected: each operator stays between its operands.
- Recommendation: classify input fields by purpose (URL, email, number) in the API; apply isolates only in multi-line content.

## 6. Mirrored brackets and N0

- UAX #9 BD14–BD16 and N0 pair brackets only when the bracket pair is identified in logical order, and resolve them to the direction of the enclosed content if it matches the embedding; otherwise to the context; EN and AN count as R inside N0 [1].
- Failing example: `(\u{05E9}\u{05DC}\u{05D5}\u{05DD})` in an LTR paragraph. The pair encloses only R, so N0 resolves brackets to R, which is the reverse of what many users expect for a parenthetical. Expected display follows N0; the glyph must be mirrored (Bidi_Mirrored) when the resolved level is odd.
- Failing example: `\u{0645}\u{0631}\u{062D}\u{0628}\u{0627} (\u{0061}\u{0062}\u{0063})` in an RTL paragraph: the English content inside brackets is L, the context is R, so brackets resolve to R and the pair can appear to "wrap" the English text.
- Editors that do not implement N0 display `(` and `)` in logical direction, causing reversed brackets in RTL text. This is the common bug in simple text editors.
- Recommendation: implement N0; mirror glyphs for odd levels; for code editors, use UTS #55's basic ordering (below).

## 7. LRM / RLM / ALM, embeddings, isolates; invisible controls and security

- Marks: LRM `U+200E`, RLM `U+200F`, ALM `U+061C` [1 (implicit directional formatting characters table; ALM is zero-width, AL-type); 17 lists LRM/RLM]. Use them to fix neutral placement; they carry strong type and are zero-width.
- Embeddings: LRE `U+202A`, RLE `U+202B`, PDF `U+202C`, LRO `U+202D`, RLO `U+202E` [17 lists the controls; UAX #9 section 2.1–2.2 defines them [1]].
- Isolates: LRI `U+2066`, RLI `U+2067`, FSI `U+2068`, PDI `U+2069` (UAX #9 section 2.4–2.5 [1]). Isolates are preferred over embeddings: they do not change the level of surrounding text and, with auto direction, the first strong char is taken inside the isolate [1].
- **Caret over invisible controls**: a control has no width; the caret must skip it in both logical and visual movement, but must keep the control's position for Backspace (so Backspace deletes it). Failing example: `a\u{200F}b` — the caret can appear to stick at the RLM.
- **Copy/paste**: pasting `\u{202E}` or LRM into a plain-text editor preserves it; pasting from rich text may insert `\u{200F}` or `\u{202B}`. Expected: plain-text editors should keep the bytes but show a marker (UTS #55 suggests visible representations for directional controls) [2].
- **Trojan Source**: CVE-2021-42574 uses bidi overrides in comments and string literals to make code look different from what a compiler reads (e.g., a commented-out `if` shown as code) [8][9]. The authors' defenses say editors should make bidi controls and confusables visible [8]. UTS #55 section 4.2.2 gives suggested visible representations [2].
- Recommendation: (a) never strip controls silently, (b) render them as visible glyphs (e.g., `‹LRI›`) in a "show hidden" mode, (c) warn on unterminated controls in code editors, (d) in Lawh text fields keep them but do not style them.

## 8. Wrap boundaries, goal-x and up/down

- A soft wrap at a space in a mixed line gives one logical offset two visual positions (the end of line N and the start of line N+1). Mozilla's hint was originally designed for this [4]. Expected: Right at the end of the first line moves to the start of the second without skipping a character.
- Failing example: `Hello \u{0645}\u{0631}\u{062D}\u{0628}\u{0627} world` wrapped after the Arabic word. The trailing space is at paragraph level (L1) and the line ends with L text; pressing Right can require two presses to cross the wrap.
- Up/down: "goal x" must be stored as a visual x, not a logical index. Mozilla: "moving up/down, or positioning the caret using the mouse, are visual in nature even when logical caret movement is used" [4]. Pango's "jumps when moved off the end of a run" applies [19].
- Recommendation: store goal-x in visual pixels; resolve up/down by hit-testing the target line at that x; keep affinity when the target is a wrap point.

## 9. IME and input methods

- Arabic/Hebrew keyboards insert RLM-like behavior only in some OS IMEs; the inserted character's direction depends on the caret's side of the boundary (section 1.4) [4].
- **Marked text inside RTL runs**: composition underlines a temporary string whose direction may differ from the surrounding text. Chrome and Firefox differ; no primary source in this session. Recommendation: test composing a Latin word inside an RTL sentence, a Hebrew word inside LTR, and committing mid-composition.
- **Keyboard layout switch**: the caret can move because the mapping flips (Mozilla bug 300004 [4]). Expected: switching layout must not move the caret; the next typed character lands at the caret.
- Recommendation: do not change the caret when the layout changes; instead, change the affinity of the caret so that the next character goes where the user sees it.

## 10. Copy and paste

- **Plain text** loses direction context: copying `ab\u{05E9}cd` as plain text gives the same code points, so pasting elsewhere re-resolves direction. Rich copy adds embeddings or `dir` attributes and may differ by app.
- **Paste into a different-direction paragraph**: pasting `\u{05E9}\u{05DC}` into an LTR paragraph keeps its bidi class; the surrounding neutrals may reflow. Expected: paste keeps the bytes; do not add marks unless the user asks.
- **Adding marks**: some copy implementations insert LRM/RLM to keep order when pasted. Lawh should not add marks silently.
- Recommendation: preserve bytes; offer a "paste with direction" option that wraps in isolates.

## 11. Tabs, alignment, monospace and code editors

- UTS #55 section 4.1.2: "Basic Ordering": atoms on each line are ordered in one direction (LTR or RTL) for the whole document, so the display order of atoms does not follow the paragraph direction [2]. Implementation note: HTML can implement basic ordering with `dir` on atoms [2 §4.1.2.1].
- Failing example (code): `x = "\u{0645}\u{0631}\u{062D}\u{0628}\u{0627}"; // comment`. The string reads RTL, then the `;` and comment get placed by N1/N2; the assignment may read backwards visually.
- VS Code's IBM request shows `a = b + c; // hello world` displayed reversed when the comment is RTL, and proposes auto direction for comments only [13].
- Tabs: tab stops in RTL lines are measured from the right; a tab inside a bidi run may move the next character to the other side. Not verified against a source in this session.
- Recommendation: Lawh's text view should use logical order per line for code; keep `dir` on strings only if the view is documentation-like. Use UTS #55 display: visible hidden characters, isolate-wrapped literals.

## 12. Recommended behavior (summary)

1. Model caret and selection as logical offsets plus affinity; derive visual positions from one shared layout function.
2. Default arrows to visual movement with logical Shift+arrow (Firefox hybrid [6]) or logical arrows (Chromium today [15]); choose one and document. Mac/GTK/Firefox behavior is visual; Windows/Qt logical [5][18].
3. Adopt the traps-free invariants from W3C #553 as tests [16].
4. Delete the grapheme visually adjacent to the caret; never "move instead of delete".
5. Implement UAX #9 with N0, L1, W2–W7, isolates; use first-strong auto direction only for initial guess.
6. Render invisible controls visibly in "show hidden" mode, never silently strip or add.
7. Keep goal-x visual; make wrap points affinity-aware.
8. Keep the caret stable across keyboard layout changes.
9. Preserve pasted bytes.

## 13. Open questions and gaps

- Mozilla's MozillaZine KB page (values 0/1/2 and default) was blocked by an anti-bot proxy; values are from search snippets [6] and must be checked. A 2015 comment in [5] says only value 2 worked in Firefox 39; this is outdated.
- macOS: [4] says visual; [5] comment says Mac uses logical while Shift is down; the Chromium intent [15] says macOS TextKit is visual. Verify on a Mac.
- Chromium's own issue page (499819853) was not accessible (sign-in); its content is from the blink-dev intent [15].
- CVE-2021-42574 NVD page did not render; the CVE ID is cited via [8] and [9].
- Behdad Esfahbod: no bidi-editing article found; his papers list is at [26] (not read). Aharon Lanin and Matitiahu Allouche: contributors to [3], and Allouche's IBM guideline [24] is not reachable (URL from [4]).
- Android EditText, Notepad++, Microsoft Dynamics bidi page: only search snippets [21][22][23].
- Monaco/VS Code current behavior: only a 2016 feature request [13]; a 2025+ fix may exist.
- No primary source for Home/End, Cmd+arrow, IME marked text, tab stops, or double-click word selection in mixed text.

## 14. Sources

1. Unicode Standard Annex #9, Unicode Bidirectional Algorithm, rev. 52 (Unicode 18.0.0), 2026-09-01. https://www.unicode.org/reports/tr9/ — saved `sources/02-uax9.md`. Rules P2–P3, W2–W7, N0–N2, L1, BD14–BD16, sections 2.1–2.5.
2. Unicode Technical Standard #55, Unicode Source Code Handling, rev. 5, 2024-01-29. https://www.unicode.org/reports/tr55/ — saved `sources/08-uts55.md`. Section 4 (display, basic ordering, directional controls), section 5.1.6.
3. W. (Ed.) Lanin et al., "Additional Requirements for Bidi in HTML", W3C i18n editor's draft (dated 2011-02-10 in the document). https://www.w3.org/International/docs/html-bidi-requirements/ — `sources/03-w3c-html-bidi-requirements.md`. Contributors include Lanin, Akhgari, Allouche, Esfahbod, Montagu. Requirements for bidi input and textarea.
4. Uri Bernstein, "User:Uri/Bidi editing", MozillaWiki (draft; undated, c. 2008). https://wiki.mozilla.org/User:Uri/Bidi_editing — `sources/04-mozilla-uri-bidi-editing.md`. Logical/visual mapping, hint, deletion, keyboard layout problems.
5. Mozilla Bugzilla 167288, "Caret movement should match platform convention" (opened 2002, closed as duplicate of 1638240 in 2020). https://bugzilla.mozilla.org/show_bug.cgi?id=167288 — `sources/05-mozilla-bug-167288.md`. History, platform defaults, pref values, OS X Shift behavior, outdated 2015 comment.
6. MozillaZine Knowledge Base, "Bidi.edit.caret_movement_style". https://kb.mozillazine.org/Bidi.edit.caret_movement_style — search snippet only (page blocked; not saved). Pref values 0/1/2; default 2 (hybrid).
7. Mozilla Bugzilla 330175, "Bidi: Visual caret movement during (logical) selection is...". https://bugzilla.mozilla.org/show_bug.cgi?id=330175 — search snippet only.
8. Nicholas Boucher et al., "Trojan Source attacks", project site. https://trojansource.codes/ — `sources/07-trojansource-codes.md`. Examples, CVE-2021-42574, defenses for editors.
9. Nicholas Boucher and Ross Anderson, "Trojan Source: Invisible Vulnerabilities", arXiv:2111.00169v2 (USENIX Security 2023), revised 2023-03-08. https://arxiv.org/abs/2111.00169 — `sources/16-trojan-source-arxiv.md`. Abstract, scope, editor mitigations.
10. NIST NVD, CVE-2021-42574. https://nvd.nist.gov/vuln/detail/CVE-2021-42574 — page did not render; `sources/06-cve-2021-42574-nvd.md` is empty.
11. CodeMirror, "Example: Right-to-Left Text". https://codemirror.net/examples/bidi/ — `sources/09-codemirror-bidi-example.md`. Visual cursor motion, logical Backspace/Delete, bidi isolation.
12. codemirror/dev issue #397 (2021-02; repository archived 2026-04-15). https://github.com/codemirror/dev/issues/397 — `sources/10-codemirror-dev-397.md`. Cursor drawn in wrong place with scrollbar in RTL; fixed in view commit 87c6482.
13. microsoft/vscode issue #86667 (opened 2016-12-03, IBM Bidi Development Lab). https://github.com/microsoft/vscode/issues/86667 — `sources/11-vscode-86667.md`. Requirements for Monaco bidi: default direction, auto direction in comments, Notepad-like direction shortcuts.
14. Chromium issue 499819853 (tracking bug for visual caret). https://issues.chromium.org/issues/499819853 — sign-in page only; `sources/13-chromium-499819853.md`.
15. Chrome Blink "Intent to Prototype: Visual order caret movement for Bidirectional text", 2026-05-05. https://groups.google.com/a/chromium.org/g/blink-dev/c/GIg4Ll81BxQ — `sources/15-blink-dev-visual-caret.md`. Chromium is logical; Firefox and Safari visual; `Selection.modify` semantics.
16. W3C w3c/editing issue #553 "Specify basic bidirectional caret navigation invariants", opened 2026-11-29. https://github.com/w3c/editing/issues/553 — `sources/14-w3c-editing-553.md`. Caret traps observed in Chrome, Firefox, Safari; proposed invariants; WebKit bugs 333410/333411; Chromium 490801763.
17. Microsoft Learn, "Text directionality" (Globalization). https://learn.microsoft.com/en-us/globalization/fonts-layout/text-directionality — `sources/17-ms-text-directionality.md`. Strong/weak/neutral explanation, first-strong rule, explicit controls. Partly gated.
18. Qt 6.12.1 documentation, "QLineEdit Class", cursorMoveStyle. https://doc.qt.io/qt-6/qlineedit.html — `sources/18-qt-qlineedit.md`. Logical default; visual option.
19. GTK Pango, "pango_layout_move_cursor_visually". https://docs.gtk.org/Pango/method.Layout.move_cursor_visually.html — `sources/19-pango-move-cursor-visually.md`. Visual motion with jumps at run ends; trailing flag.
20. Apple Support, "Change the direction of text as you type on Mac". https://support.apple.com/guide/mac-help/change-direction-text-type-mac-mh21243/mac — `sources/20-apple-mac-text-direction.md`. First character sets paragraph direction.
21. Microsoft Dynamics 365 Finance & Operations, "Right-to-left language support and bidirectional text". https://learn.microsoft.com/en-us/dynamics365/fin-ops-core/dev-itpro/user-interface/bidirectional-support — search snippet only; Word examples of underscores/hyphens with numbers.
22. Notepad++ issue #18704, "Arabic (RTL) text editing remains broken in v8.9.9.1". https://github.com/notepad-plus-plus/notepad-plus-plus/issues/18704 — search snippet only; visual cursor not matching logical position.
23. Stack Overflow 48166856 (Android RTL EditText pointer split for number input). https://stackoverflow.com/questions/48166856/rtl-edittext-broken-pointer-issue-in-android — search snippet only; low-authority.
24. Matitiahu Allouche (IBM), "Guidelines of a Logical User Interface (UI) for Editing Bidirectional Text". http://www-306.ibm.com/software/globalization/topics/bidiui/index.jsp — cited by [4]; not fetched; URL likely stale.
25. W3C selection-api PR #357 (visual-order `Selection.modify`), cited by [14][15]. https://github.com/w3c/selection-api/pull/357 — not fetched.
26. Behdad Esfahbod, papers and talks archive. https://behdad.org/doc/ — search result only; no bidi editing article identified.
27. W3C edit-context issue #132, "BiDi input handling is difficult with DOM-based EditContext". https://github.com/w3c/edit-context/issues/132 — search snippet only, not fetched.
