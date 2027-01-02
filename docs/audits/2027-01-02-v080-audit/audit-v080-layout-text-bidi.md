# Audit v0.8.0: layout, text, shape, edit (BiDi)

- Tree: dev at 3ee06e83. Scope: `src/kit/ui/{layout,text,shape,edit}/`, plus their callers in `src/kit/ui/control/`.
- Method: code reading only. No build or test was run, so every "actual" result below is derived from the code, not observed.
- Paths without a prefix are under `src/kit/ui/`.
- Not read: the generated Unicode tables, and the full bodies of tests outside the files cited.

| Severity | Count | IDs |
|---|---|---|
| P0 | 0 | |
| P1 | 1 | LTB-01 |
| P2 | 8 | LTB-02 to LTB-09 |
| P3 | 12 | LTB-10 to LTB-21 |

## P1

### LTB-01: A label with "\n" resolves its lines as one BiDi paragraph, so numbers can read reversed
- **Severity / Category:** P1, Bug
- **Where:** `shape/shape.byn:188-196`; `text/bidi.byn:947-957`, `1030-1039`, `1098-1120`
- **Description:** `shape` splits BiDi paragraphs only at U+2029. LF, CR, CRLF and NEL also end a line there, but stay inside one `Bidi.resolve` call, whose contract is one paragraph. In the resolver, class B resets the explicit stack (X8) but not the isolating run sequence, so W1-W7, N0 and N1 read across the break. UAX #9 P1 requires separate paragraphs.
  - `"سلام\n5-3"`, base `detect`: the last strong type on line 1 is AL, so W2 turns 5 and 3 into AN. The "-" then fails W4, becomes neutral and takes level 1. Line 2 is drawn `3-5`. Resolved alone at level 1 it is EN ES EN, all level 2, drawn `5-3`.
  - Neutrals at the start of a line, and bracket pairs, can also take their direction from the line before.
  - `FieldLayout` resolves each "\n" line alone (`edit/layout.byn:224-226`), so the same text can differ between a label and an area.
- **Proposed fix:** In `shape`, end a part after every class B character (LF, CR, CRLF as one, NEL, U+2029). Keep the base of the first part for the later ones, so label alignment does not change; per-line base direction is a separate choice. Leave `Bidi.resolve` as it is, since the conformance cases run through it.
- **Regression / mutation test:** Next to B183 in `tests/torture-b8-encoding.test.byn`: place `"\u{633}\n5-3"` and assert line 2 has 5, -, 3 from left to right; repeat with `\r\n` and U+0085. Mutation: restore the U+2029-only condition; the test must fail.
- **Lesson:** A function documented as taking one paragraph needs its caller to split at every paragraph separator, not only the one a test names.

## P2

### LTB-02: Transpose splits CRLF and crosses line starts
- **Severity / Category:** P2, Bug
- **Where:** `edit/field.byn:936-947`
- **Description:** The line-end test is `content.bytes[mid] == 10`, which misses "\r\n".
  - `"ab\r\n"`, caret 2: the clusters `b` and `\r\n` swap, giving `"a\r\nb"`.
  - `"a\n\nb"`, caret 2, gives `"\na\nb"`. `"a\nb"`, caret 2, gives `"ab\n"`.
  - The text view refuses to cross a line start or break (`control/textview-edit.byn:400-418`, test "T7 transpose never crosses a line start or onto a line break"). The CRLF case is an open check at `work/todo.md:334`.
- **Proposed fix:** Take `lineStart` and `lineEnd` of `layout.lineOf(caret)`. Step back when `mid == lineEnd`; return unless `lineStart < mid < lineEnd`.
- **Regression / mutation test:** In `tests/edit-mac.test.byn`: `"ab\r\n"` at 2 gives `"ba\r\n"`; `"a\n\nb"` at 2 and `"a\nb"` at 2 change nothing and add no undo step. Mutation: put back `== 10`.
- **Lesson:** Use the layout's line bounds for line logic; raw byte 10 tests miss CRLF.

### LTB-03: Isolating a multi-line selection leaves orphaned marks
- **Severity / Category:** P2, Bug
- **Where:** `edit/field.byn:550-553`, `557-587`
- **Description:** `wrapIsolate` puts LRI or RLI before the whole selection and PDI after it. An isolate ends at its paragraph's end, so for `"abc\ndef"` only the first line is isolated, the last holds a stray PDI, and middle lines get nothing. `isolates` counts depth across "\n", so Natural treats the two orphans as one pair.
  Reached through `makeTextWritingDirectionLeftToRight` and `RightToLeft` (`edit/field.byn:535-536`). No `wrapIsolate` caller or writing-direction key binding was found in the bindings, control or macOS files.
- **Proposed fix:** Build one replacement string that wraps each non-empty line of the selection, and apply it through `replaceMarks`, so it stays one undo step. Strip per line in the same way.
- **Regression / mutation test:** In `tests/bidi-input.test.byn`: select `"abc\n\nשלום"`, run RightToLeft; assert each non-empty line starts with RLI and ends with PDI, the empty line is unchanged, one undo restores the text, and Natural strips all pairs. Mutation: wrap the whole selection once.
- **Lesson:** BiDi controls are scoped to a paragraph, so any command that inserts them must work per paragraph.

### LTB-04: Flex base size is not floored at padding plus border
- **Severity / Category:** P2, Bug
- **Where:** `layout/flex.byn:109-110`, `135`, `428-430`
- **Description:** A definite border-box `flex-basis` smaller than padding plus border should give an inner size of 0 and an outer size of padding plus border. Lawh keeps the raw basis and only clamps the hypothetical size.
  Two `flex: 1 1 0` items in 100 px, with inline padding sums 20 and 0: CSS gives 60 and 40; the code shares all 100 px from base 0 and gives 50 and 50.
- **Proposed fix:** Move `pb` above `basis` and use `let basis = bigger(base ?? content, to: pb)`.
- **Regression / mutation test:** In `tests/layout-flex.test.byn`: the case above expects `0+60 60+40`. Mutation: remove the floor. Existing basis tests use 150 and 200 points or a zero basis, and the ones found do not assert this split. Goldens with zero-basis padded items may move; check them in a browser.
- **Lesson:** Clamping the hypothetical size does not fix the base size that free space is shared from.

### LTB-05: Pasting many lines costs quadratic time
- **Severity / Category:** P2, Bug
- **Where:** `edit/layout.byn:215-217`, `131-134`, `249-254`
- **Description:** `splice` lays out every inserted line. Each `lay` scans `cache` linearly and then adds to it, so n pasted lines cost about n²/2 comparisons, plus BiDi and caret stops for every line, seen or not. `StringTextSource.applyText` uses this path for every single edit (`control/string-source.byn:413-417`). `keepOnly` and the removal loop (`207-214`, `233-246`) also shift the list once per removal. `tests/edit-long-text.test.byn` covers single-line edits, not a many-line insert.
- **Proposed fix:** Lay out only the first and last touched lines (`a` and `a + n`). The others are laid out when read or drawn.
- **Regression / mutation test:** In `tests/edit-long-text.test.byn`: paste 20,000 lines into an empty field and assert the cache holds at most 2 lines, and that `lineCount` and `caretX` match a fresh layout. Mutation: restore the full loop.
- **Lesson:** A lazy cache stays lazy only if bulk edits do not fill it.

### LTB-06: `TextField` public edits during a composition leave stale mark offsets
- **Severity / Category:** P2, API-Shape
- **Where:** `edit/field.byn:446`, `541`, `550`, `613`, `216`; consumed at `345-355`; `splice` at `1024-1042`
- **Description:** `run`, `insertControl`, `wrapIsolate`, `selectBytes` and `afterExternalEdit` neither drop the composition nor move `markStart` and `markEnd`. If one of them changes the text, the next `.marked` event splices a stale range: wrong text, a cut UTF-8 sequence, or a range past the end. `run(.undo)` also applies offsets recorded without the marked text.
  Kit fields do not reach this. `UiField` holds its composition outside `TextField` (`control/field.byn:199-229`) and cancels it in `selectRange` and `refill`. Direct users of `TextField`, such as the caret and accept demos, are exposed only if they call these methods while composing.
- **Proposed fix:** Call `dropMarked()` at the start of `run`, `insertControl` and `wrapIsolate` when `hasMarked`, as `handle` does for keys.
- **Regression / mutation test:** In `tests/bidi-input.test.byn`: mark "か" in `"ab"`, call `insertControl(.rlm)`, then send another `.marked` and a commit; assert the exact text and that one undo per step restores it. Mutation: remove the drop from `insertControl`.
- **Lesson:** State guarded only in the event handler is unguarded for every other public method.

### LTB-07: While composing, a field reports marked text with a selection measured on the committed text
- **Severity / Category:** P2, Inconsistency
- **Where:** `control/field.byn:444-448`; `edit/field.byn:193-196`
- **Description:** `uiAxText` sends `shownText`, which includes the marked text, but takes the selection from `source.field.axSelection()`, which counts in the committed content. With `"ab"`, caret 1, composing "kana", the value is `"akanab"` but the caret is reported at 1 instead of at the composition caret. Replacing a selection is worse: the reported range covers other characters.
- **Proposed fix:** Report one text. Either send `source.content` with `axSelection()`, or compute both ends with `utf16At` from `shownText`, `shownSelectionStart` and `shownSelectionEnd`.
- **Regression / mutation test:** In `tests/control-textview-preedit.test.byn`, next to the text field case: compose over a selection and assert that `axTexts` gives a range valid in its own value and at the shown caret. Mutation: switch the range back to `axSelection()`.
- **Lesson:** A text value and its offsets must come from the same string.

### LTB-08: Delete-by-decomposing splits a CRLF
- **Severity / Category:** P2, Bug
- **Where:** `text/decomposition.byn:28-38`; `edit/field.byn:876-883`
- **Description:** `Decomposition.before` takes one scalar. After "\r\n" that is "\n", so Control-Backspace on `"ab\r\ncd"` at 4 gives `"ab\rcd"`: the lines join and a hidden "\r" stays. CRLF is one caret stop everywhere else (test "L021 caret: a CR LF is one cluster"). The doc comment says the text view shares this function.
- **Proposed fix:** In `before`, when the last two bytes are 13 and 10, return `start: caret - 2, text: ""`. AppKit's own behaviour here is unverified.
- **Regression / mutation test:** Field and view: `"ab\r\ncd"` at 4 gives `"abcd"`, caret 2, one undo step. Mutation: remove the CRLF branch.
- **Lesson:** An edit that works below cluster level still has to keep CRLF whole.

### LTB-09: The spec 015 R10 suite is incomplete
- **Severity / Category:** P2, Test-Gap
- **Where:** `docs/specs/015-bidi-input/015-spec.md:148-156`, `165`; `tests/bidi-input.test.byn`
- **Description:** The spec names `tests/bidi-ui-live.test.byn`; no such file exists in the repo. `bidi-fixtures.test.byn` and `text-bidi.test.byn` already cover digits, N0 brackets, Home/End and resolver depth past 125. By test titles, these remain uncovered:
  - Editing through 125- and 126-deep isolates (caret walk, Backspace, undo), not just resolving them.
  - Writing-direction commands over several lines (LTB-03).
  - Inserting a control while composing (LTB-06).
  - Home/End and Cmd-arrows in mixed paragraphs under a forced `ltr` or `rtl`.
  - A label and an area giving the same levels for the same "\n" text (LTB-01).
- **Proposed fix:** Add these cases to `tests/bidi-input.test.byn`, and either add the live file or amend the spec to name the files that replaced it.
- **Regression / mutation test:** The listed cases are the tests. Mutation for the forced-direction case: make `FieldLayout.resolve` ignore `base`.
- **Lesson:** When a spec names a test file, check that it exists before marking the phase done.

## P3

### LTB-10: The up/down goal x survives changes that invalidate it
- **Severity / Category:** P3, Bug
- **Where:** `edit/field.byn:1055-1061`, `171-186`, `264-272`
- **Description:** A GTK middle press returns before `hasGoal = false` and `killing = false`. `setPath`, `setDirection` and `setLayout` also keep the goal. The next Up or Down aims at an x from the old caret or the old alignment.
- **Proposed fix:** Clear both flags in the middle-press branch. Clear `hasGoal` in `setPath` and `setDirection` after their early return. Leave plain `setLayout` alone, since every frame may call it.
- **Regression / mutation test:** In `tests/edit-gtk.test.byn`: Down, middle press at another x, Down; assert the column follows the press. Mutation: drop the reset.
- **Lesson:** Early returns skip the shared reset code below them.

### LTB-11: `FieldLayout.make` ignores path and direction
- **Severity / Category:** P3, API-Shape
- **Where:** `edit/layout.byn:287-304`, compare `309-323`
- **Description:** `make` shapes runs with `.detect` and has no `path` or `direction` parameter, unlike `shaped`. Passed to `setLayout` on a forced or path field, its cached lines are dropped and laid out again at the uniform advance. Callers found: one test and two probes in `tools/caret-compare/`.
- **Proposed fix:** Add the two parameters with the same defaults, set them on `l`, and resolve with `l.resolve(text)`.
- **Regression / mutation test:** In `tests/edit-layout.test.byn`: `make("abc", direction: .rtl)` has base level 1 and keeps its shaped advances through `setLayout`. Mutation: hardcode `.detect`.
- **Lesson:** Sibling constructors should accept the same options.

### LTB-12: `contentRoom` does not check that the node is alive
- **Severity / Category:** P3, Inconsistency
- **Where:** `layout/layout.byn:901-907`, compare `883-897`
- **Description:** It checks only the slot range, so a removed, reused or hidden id returns a stale size. `exactHeight` and the box accessors check the node first. Callers: `control/ui.byn:3683`, `10088`, `10174`; none was shown to pass a dead id.
- **Proposed fix:** Take `ref Table table` and return 0 unless `hasBox`, as `exactHeight` does.
- **Regression / mutation test:** In `tests/layout-output.test.byn`: lay out, remove the node, assert 0. Mutation: remove the guard.
- **Lesson:** Every accessor by node id needs the same validity check.

### LTB-13: `reshape` revives a released paragraph handle
- **Severity / Category:** P3, API-Shape
- **Where:** `shape/shape.byn:162-180`
- **Description:** `reshape` on a released handle clears `released` but leaves the handle in `spare`. The next `paragraph` returns the same handle and overwrites the text. This breaks the documented "must not be used again" rule silently. No such caller was found.
- **Proposed fix:** Panic in `reshape` when `released` is set.
- **Regression / mutation test:** In `tests/shape.test.byn`: release, then reshape, expect the panic. Mutation: remove the check.
- **Lesson:** Enforce handle lifetime where the handle is written, not only in the comment.

### LTB-14: Ellipsis cutting has no rounding slack
- **Severity / Category:** P3, Inconsistency
- **Where:** `text/linefill.byn:256`, `267`
- **Description:** The "does it fit" test allows `fillSlack`; the cut loop does not. A prefix plus ellipsis that equals the width except for f64 rounding loses one cluster too many.
- **Proposed fix:** Compare with `width + fillSlack` at line 267.
- **Regression / mutation test:** In `tests/text-line-fill.test.byn`: advances of 0.1 whose sum passes the width only by rounding keep the last fitting cluster. Mutation: remove the slack.
- **Lesson:** Use one fit rule for measuring and cutting.

### LTB-15: Justification counts spaces that get no extra width
- **Severity / Category:** P3, Bug
- **Where:** `text/linefill.byn:240-247`; `shape/shape.byn:526`
- **Description:** `justified` divides the room by every U+0020 byte, but placing widens only glyphs whose cluster starts at a space. If a font ligates a space into the glyph before it, the line ends short while `width` says it is full.
- **Proposed fix:** Count only spaces with their own glyph (`glyphFirst[k] >= 0`).
- **Regression / mutation test:** In `tests/shape.test.byn`, with a fake run that merges one space: the last glyph ends at the box edge. Mutation: count bytes again. This needs a fake platform that can merge clusters; none was confirmed.
- **Lesson:** Share room among the glyphs that will take it, not among bytes.

### LTB-16: Cmd-Left and Cmd-Right use the caret's line, other line moves the selection's edge
- **Severity / Category:** P3, Inconsistency
- **Where:** `edit/field.byn:706-709`
- **Description:** `visualEdge` always uses `caret`. `moveToBeginningOfLine` and `moveToEndOfLine` use `origin(back:)`. With a selection over several lines, Home and Cmd-Left can land on different lines. The native behaviour was not checked.
- **Proposed fix:** Confirm with the AppKit probe first; if it uses the selection's edge, pass `origin` to `visualEdge` when not extending.
- **Regression / mutation test:** In `tests/edit-mac.test.byn`: a two-line selection made forward and backward, then Cmd-Left; assert the probed line. Mutation: use `caret`.
- **Lesson:** Moves that differ only in name should share the same origin rule.

### LTB-17: Float to integer conversions have no range guard
- **Severity / Category:** P3, Bug (suspected)
- **Where:** `layout/output.byn:16-21`; `edit/layout.byn:101-107`; `shape/shape.byn:26-32`, `434`, `554-557`, `580`, `585-588`
- **Description:** NaN, infinite or very large values reach `i64`, `i32` or `u16` conversions unguarded: a zero or tiny `lineHeight` in `lineUnder`, a size over 65,535 device pixels, or a position past the 26.6 range of i32. `FontTable.index` has the same problem past 65,535 handles. Bayān's behaviour for these conversions was not established, so the effect may be a panic or a wrong number. B157 covers a NaN wrap width only.
- **Proposed fix:** Establish the conversion rule first. Then clamp in `snapEdge` and `fixed`, and return 0 from `lineUnder` when `lineHeight <= 0`.
- **Regression / mutation test:** In `tests/torture-b7-layout.test.byn`: sizes of 1e12, infinity and NaN, and line height 0, give finite boxes and no panic. Mutation: remove one clamp.
- **Lesson:** Clamp where floats become integers, because that is the last place a bad style value is visible.

### LTB-18: `TextField` marked text skips the single-line character filter
- **Severity / Category:** P3, Inconsistency
- **Where:** `edit/field.byn:335-365`
- **Description:** Typed and committed text is checked for control characters; marked text is not. A composition holding "\n" makes a single-line `TextField` two lines until it ends. `UiField` also shows marked text unfiltered but rejects it at commit.
- **Proposed fix:** Treat marked text that fails the typed-text filter as an empty composition.
- **Regression / mutation test:** Send `.marked` with `"a\nb"` to a single-line field; assert one line and unchanged content. Mutation: remove the filter.
- **Lesson:** Every way into the text needs the same filter.

### LTB-19: Flex sizing gaps against CSS
- **Severity / Category:** P3, Inconsistency
- **Where:** `layout/flex.byn:94-95`, `146`
- **Description:** Two cases:
  - A percentage `flex-basis` against an indefinite main size falls back to the item's own width or height; CSS uses `content`.
  - A wrapping column with auto height and a `max-height` never wraps, because wrapping needs `innerMain >= 0`.
  Spec 004 lists `flex-basis` but a search found no statement on either case.
- **Proposed fix:** Document both as unsupported in spec 004, or fix them when a screen needs them.
- **Regression / mutation test:** One golden per case, taken from a browser. Mutation: restore the fallback at line 95 for percentages.
- **Lesson:** Record known differences from CSS in the spec, so they are not found again as bugs.

### LTB-20: Overflowing `space-around` and `space-evenly` shift content off the start edge
- **Severity / Category:** P3, Inconsistency
- **Where:** `layout/flex.byn:250-263`, `288-301`
- **Description:** With negative free space both values use true centring. CSS Box Alignment falls back to safe centring, which starts at the start edge. `tests/layout-flex.test.byn` ("justify-content fallbacks when the items overflow") pins the current `-50+200 150+200` for `space-around`, so this may be a choice.
- **Proposed fix:** Decide. If CSS is the reference, use offset 0 when `free < 0` and update that test.
- **Regression / mutation test:** Extend that test to `space-evenly` and to `align-content`. Mutation: swap the fallback.
- **Lesson:** A test that pins a difference from the standard should say why.

### LTB-21: The `Ui` has no way to insert BiDi controls or isolate text
- **Severity / Category:** P3, API-Shape
- **Where:** `edit/field.byn:541`, `550`; `control/ui.byn:3609`
- **Description:** Spec 015 puts the model in Phase 1 and menus in Phase 2. `setFieldDirection` is public on `Ui`, but `insertControl` and `wrapIsolate` have no caller outside `edit/`. An app could reach them only through the inner field, which would also bypass `StringTextSource` undo.
- **Proposed fix:** When Phase 2 starts, add them through `UiField` and `source.absorbFieldEdit()`. Nothing is needed before that.
- **Regression / mutation test:** With Phase 2: insert RLM through `Ui`; assert one `change`, one undo step and correct source text. Mutation: skip the absorb call.
- **Lesson:** Edits must go through the source that owns undo, not the inner field.

## Checked, no finding
- `textRtl` and an unclosed isolate: `Bidi.firstStrong` resets its depth at a paragraph separator (`text/bidi.byn:422-423`).
- `Bidi` X1-X10, W1-W7, N0-N2, I1-I2 and L1-L2 for one paragraph, `resolvePath`, word boundaries, and line-break rules: no defect found by reading.
- Grapheme scan against `boundaryAt`, caret slot round trips on sample mixed lines, and layout cache invalidation (`dirtyUp`, `dropCache`, `absStale`).
- Logical arrows, no split caret, and LTR for neutral or empty paragraphs are owner decision 010, not bugs.

## Noticed in passing
- `order` uses an O(n²) insertion sort (`layout/flex.byn:79-84`, `layout/hit.byn:75-85`); it matters only for very large containers.
