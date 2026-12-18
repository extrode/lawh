# The laws, explained

For the owner. Every law L001–L056 in plain words, with a status and a recommendation.

## Summary

1. 56 numbers: **27 enacted**, **2 retired** (L004, L006), **27 proposed**: 14 have files in `docs/laws/` (L023–L026, L034–L043), 13 exist only in specs 017/018 (L044–L056).
2. Three proposed laws already have tagged tests that pass today: **L036, L037, L043** (`bayan test --only L036 --only L037 --only L043` → 4 passed).
3. Merge six overlapping laws (same claim for another control): L015 into L021, L034 and L044 into L025, L051 into L035, L050 into L040, L041 into L055, L053 into L036.
4. Reword seven that are too broad to test or phrased around code: L023, L024, L031, L038, L046, L053, L054. Lighter touch-ups: L001 (lead with what you see), L033 (name the build error).
5. Internal laws (not user promises, keep as guards): L005, L014, L018. Mark them so; don't count them as user guarantees.
6. Weakest enacted law: **L031**. It is timing-based, and its seeded test "cannot fail on clean code" (its own proof notes). What it really proves is "a slow handler fails the test, by name". Reword to that.
7. **Enact first:** L036, L037, L043 (proofs exist). Then L042, L056, L038 (grid, highly visible, small proofs), then L026, L024 (dialogs and lists are already shipped).
8. Text view laws (L044–L053): wait until spec 018 code exists. When it does, L047 (IME commits once) is the first to enact.
9. Retired L004, L006 stay retired: they duplicated L001 and spec 003 R20.
10. Responsiveness laws L031–L033 sit under "Text and input", since they're about input staying snappy.

Terms used below:
- **Frame**: one redraw of the window.
- **Damage**: the parts of the window marked as needing a redraw in a frame.
- **Grapheme cluster**: what a reader sees as one character, e.g. 👩‍💻 or é built from e + accent.
- **AX**: the accessibility tree that screen readers like VoiceOver read.
- **RTL**: right-to-left, e.g. Arabic.
- **Virtualized**: only the visible rows exist as UI. The rest are built on demand.

Proofs are `path:line` of the first tagged test (`rg -n '"L0NN' tests src`).

---

## Text and input

| Law | Rule | Why a user cares | Example | Status, proof | Recommend |
|---|---|---|---|---|---|
| L015 | Word moves, word selections and word deletes never cut a character in half. | Deleting a word never leaves a broken emoji behind. | `"ab👩‍💻 cd"`, ⌥⌫ after 👩: before the fix, a lone joiner was left; now 👩‍💻 goes whole. | Enacted, `tests/laws-edit.test.byn:92` | **Merge** into L021, which already covers word moves and deletes. |
| L016 | n undos after n edits give back the exact text and selection you started with. | Undo really undoes, selection included. | Select "bc" in "abcd", type x, ⌘Z → "abcd" with "bc" selected again. | Enacted, `tests/laws-edit.test.byn:136` | Keep. |
| L017 | A double or triple click always selects a range that includes the clicked spot, and a double click on a word is never empty. | Double-clicking Arabic or mixed text selects something, in the right place. | Double-click inside "مرحبا" in "Hello مرحبا" → the Arabic word, not an empty caret. | Enacted, `tests/laws-edit.test.byn:221` | Keep. |
| L018 | The test driver clicks only after every readiness check (visible, enabled, not moving…) held on one and the same frame. | UI tests don't click a button that was disabled or moving a moment ago, so they aren't flaky. | `press("Save")` waits for a frame where Save is enabled *and* still, not just enabled on one frame and still on another. | Enacted, `tests/driver-laws.test.byn:188` | Keep (internal: protects test authors, not end users). |
| L020 | Every text function accepts any bytes, even broken UTF-8, without crashing, and its pieces cover the input exactly once. | Pasting garbage never crashes the app. | `segment([0x80, 'a'])` → boundaries 0, 1, 2. No panic. | Enacted, `tests/laws-text.test.byn:283` | Keep. |
| L021 | However you move the caret and edit, the text stays valid and the caret never lands inside a character. | No half-characters or mojibake after editing. | "e" + accent + "x": ⌫ then ← leaves the caret before "é", never between "e" and its accent. | Enacted, `tests/laws-text.test.byn:348`, `tests/torture-edit.test.byn:90` | Keep, absorb L015 (add "boundaries of the text before the command" for deletes). |
| L022 | Laying out a paragraph takes time proportional to its length: double the text, at most double the work. | A huge line, like a minified file, doesn't freeze the app. | 10,000 joiners take about 2× the steps of 5,000, not 4×. | Enacted, `tests/laws-text.test.byn:464` | Keep. |
| L031 | A kit handler (input, layout, draw) that runs over its time budget fails the test and is reported with its name and duration. | Slow code shows up in CI before it shows up as jank. | Press handler takes 500 ms → test fails with `budget save button 500ms handler`. | Enacted, `tests/laws-responsive.test.byn:47` | **Reword.** It's stated as "every handler is within budget", which depends on wall-clock time and the machine. The proof shows the reporting works. State that instead. |
| L032 | The result of a background job that was replaced, cancelled or whose view closed is never applied. | A search box never flashes results for an older query. | Type "abc" fast: the results for "ab" never appear, not even for one frame. | Enacted, `tests/laws-responsive.test.byn:616` | Keep. |
| L033 | Only the UI thread may change the UI. Other threads are refused, and nothing changes. | No random crashes from background threads touching widgets. | `worker { label.setText("x") }` → rejected (`offThread`), label unchanged. | Enacted, `tests/laws-responsive.test.byn:268` | Keep. Minor reword: "at build time where Bayān can tell" is vague. Name the compile error (BYN6024). |

## Layout

| Law | Rule | Why a user cares | Example | Status, proof | Recommend |
|---|---|---|---|---|---|
| L007 | Flip a layout to RTL and every box is the mirror image of the LTR one, odd widths included. | Arabic UIs line up exactly, with no 1 px seams. | Width 301, thirds: LTR x = 0, 100, 201 → RTL x = 201, 100, 0, widths kept. | Enacted, `tests/laws-layout.test.byn:10` | Keep. |
| L008 | Laying out again with nothing changed measures nothing. | An idle window costs no CPU. | A second `Layout.run` on an unchanged 10,000-node tree → 0 measured. | Enacted, `tests/laws-layout.test.byn:43` | Keep. |
| L009 | Clicks always hit what is drawn now, never where a widget used to be. | You never click a button that moved away. | A sibling grows and pushes B right; a click at B's old spot hits the sibling. | Enacted, `tests/laws-layout.test.byn:67` | Keep. Partly implied by L010, but hit testing has its own cache. |
| L010 | After any edits, an updated layout equals a layout computed from scratch. | Incremental speed-ups never leave things in the wrong place. | Change `flexGrow` 1 → 3: the next sibling moves exactly as on a fresh layout. | Enacted, `tests/layout-incremental.test.byn:356` | Keep. |

## Styling

| Law | Rule | Why a user cares | Example | Status, proof | Recommend |
|---|---|---|---|---|---|
| L011 | Restyling with nothing changed does no work. | Hovering and then idling costs nothing. | Toggle `:hover`, run the styler twice → the second run resolves 0 nodes. | Enacted, `tests/laws-style.test.byn:35` | Keep. |
| L012 | Every CSS line either takes effect or gives an error at its line and column. | Typos are never silently ignored. | `.a { colr: red; }` → an error at line 1, column 6 about `colr`. | Enacted, `tests/laws-css.test.byn:24` | Keep. |
| L013 | Physical CSS (`left`, `margin-left`…) is rejected and the logical name is suggested; `width`/`height` warn and map to `inline-size`/`block-size`. | Styles work in RTL without a second stylesheet. | `margin-left: 4px` → an error naming `margin-inline-start`. | Enacted, `tests/laws-css.test.byn:99` | Keep. |
| L023 | A restyled control behaves exactly as before: the same events, focus order and accessibility. | Theming can't break keyboard use or VoiceOver. | Hide a checkbox's box part: Space still toggles it, Tab still reaches it. | Proposed, no proof | **Reword.** "Any style sheet" can't be tested. Name a finite set of hostile sheets (hide each part, zero size, reorder parts). Then enact. |

## Lists

| Law | Rule | Why a user cares | Example | Status, proof | Recommend |
|---|---|---|---|---|---|
| L024 | When rows are inserted, removed or scrolled, a visible item keeps its row, its focus and its field's text and caret. | Typing in a list row isn't lost when new rows arrive. | Focus on item 7, caret at 3; insert a row at 2 → still item 7, caret 3. | Proposed, no proof (virtual list ships: `src/kit/ui/control/list.byn`) | **Reword:** drop the future "IME joins once forwarded" clause, then enact. |
| L025 | A list's work per frame depends on what's visible, not on how many rows exist. | A million rows scroll as smoothly as a thousand. | Page-down on 1,000 and on 1,000,000 rows → same bind and draw counts. | Proposed, no proof | **Enact**, widened to "every virtualized view" so it absorbs L034 and L044. |

## Accessibility

| Law | Rule | Why a user cares | Example | Status, proof | Recommend |
|---|---|---|---|---|---|
| L019 | The accessibility tree always matches the UI: one element per visible node, with the same name, value, state and position. | VoiceOver reads what is actually on screen. | Edit a field "ab" → "abc": VoiceOver reads "abc", not "ab". | Enacted, `tests/laws-ax.test.byn:348` | Keep. |
| L026 | Closing the last dialog puts focus back where it was before. While a dialog is open, Tab stays inside it. | Keyboard users don't get lost after a dialog. | Field focused → open A → open B → close B → close A → focus is on the field. | Proposed, no proof | **Enact.** Clear and user-visible. |

## Localization

| Law | Rule | Why a user cares | Example | Status, proof | Recommend |
|---|---|---|---|---|---|
| L027 | Every shown or announced text comes from the translation catalog, or is explicitly marked "don't translate". | No English left behind in a translated app. | Under the pseudo-locale, `"Cancel"` written as a literal shows untransformed → test fails. | Enacted, `tests/laws-locale.test.byn:843` | Keep. Note: it only covers screens the UI tests visit. |
| L028 | Looking up a message never gives an empty string, whatever the locale list. | No blank buttons for missing translations. | Locale `xx-ZZ` lacks `file-count` → falls back to the English message. | Enacted, `tests/laws-locale.test.byn:54` | Keep. |
| L029 | A translation may only use the placeholders the source message declares. Otherwise it doesn't compile. | No `{$folder}` showing up literally in German. | `de.ftl` uses `$folder`, the source doesn't declare it → compile error naming the file and message. | Enacted, `tests/laws-locale.test.byn:168` | Keep. |
| L030 | Switching language while running looks exactly like starting fresh in that language, and your focus, selection and typing are kept. | Switching to Arabic and back leaves no Arabic remnants. | en → ar → en: every label is English and the layout is LTR; the typed text stays. | Enacted, `tests/laws-locale.test.byn:616` | Keep. |

## Rendering

| Law | Rule | Why a user cares | Example | Status, proof | Recommend |
|---|---|---|---|---|---|
| L001 | Redrawing only what changed gives exactly the same pixels as redrawing everything. | No ghost trails or leftovers on screen. | Move a box 10 px: its old spot shows background, not old pixels. | Enacted, `tests/laws.test.byn:9` | Keep. Reword lightly: it names `Software.draw` and the service walk (code); lead with the visible claim. |
| L002 | A frame never touches pixels outside its damage. | Partial redraws stay cheap and can't corrupt other areas. | Damage (10,10,5,5): pixel (18,12) keeps its old value. | Enacted, `tests/laws.test.byn:52` | Keep. |
| L003 | A frame with nothing changed draws nothing. | An idle window uses no CPU or GPU. | `render` twice on an unchanged scene → 0 chunks, 0 pixels. | Enacted, `tests/laws.test.byn:82` | Keep. |
| L004 | Drawing a frame twice equals drawing it once. | — | — | Retired 2026-12-10 | Stay retired (duplicated L001; would forbid scroll-blit). |
| L005 | The pixel back end can't see the UI tree, only the draw list. | Indirect: future GPU and other-OS back ends stay swappable. | `import kit.ui.node` in `raster/` → check fails. | Enacted, `scripts/check-raster-imports.sh` | Keep (internal architecture guard, not user-visible). |
| L006 | Golden test images are valid, small PNGs. | — | — | Retired 2026-12-10 | Stay retired (duplicated spec 003 R20). |
| L014 | Only the renderer may collect "what changed" from the UI tree. | Indirect: no frame loses track of a removed widget (L001's bug class). | A second caller of `Table.service()` → check fails. | Enacted, `scripts/check-service-callers.sh` | Keep (internal). It names a function, so it's really a constitution rule with a script. |
| L043 | When a widget declares its own small damage areas, drawing only those equals drawing the whole frame. | Hover and selection in big views leave no stale highlights. | Hover moves from row 3 to 4: row 3's highlight is gone, as in a full redraw. | **Proposed**, test passes: `tests/render-damage.test.byn:72` | **Enact now.** It is L001 for declared damage; fold into L001 at its next revision. |

## Grid (spec 017)

| Law | Rule | Why a user cares | Example | Status, proof | Recommend |
|---|---|---|---|---|---|
| L034 | The grid's work per frame depends on the visible cells, not the row count. | A million-row table scrolls like a small one. | Page-down on 1k vs 1M rows → the same `text` calls. | Proposed, no proof | **Merge** into L025. |
| L035 | After any scrolling, selecting or resizing, the grid looks exactly like a fresh grid in the same state. | No leftover text from rows that scrolled away. | Fling, resize a column: no stale cell text. | Proposed, no proof | **Enact**, widened to absorb L051 (text view). |
| L036 | An RTL grid is the mirror image of the LTR grid: cells, dividers, selection. | Arabic tables read correctly from the right. | RTL: column 1 is at the right edge, dividers on the left of each column. | **Proposed**, test passes: `tests/grid-geometry.test.byn:83` | **Enact now.** Absorb L053. |
| L037 | Copy a block of cells and paste it back, and you get exactly the same cells, even with tabs, newlines, quotes, empty cells or Arabic. | Spreadsheet round trips never split or mangle cells. | Copy `[["a\tb", ""], ["\"q\"", "مرحبا"]]` → paste → identical. | **Proposed**, test passes: `tests/grid-tsv.test.byn:72` | **Enact now.** |
| L038 | Selection and the active cell always point at rows that exist, and the selection matches what you clicked. | No "row 1,005 of 1,000" after deleting rows. | Delete the last 10 rows while row 995 is active → the active cell moves into range. | Proposed, no proof | **Reword:** drop "row bitset" and "normalized" (code terms), keep "in range, removed rows not selected, same as a reference model". Then enact. |
| L039 | VoiceOver's table matches the grid: the true row count, the current cell values, and stable elements while a row stays in view. | Screen-reader users get correct, non-jittery tables. | Scroll by one row: VoiceOver says "row 2 of 1,000,000", not "of 40". | Proposed, no proof | Enact. |
| L040 | An idle grid doesn't ask the app for data and doesn't reshape text. | Idle tables cost nothing, even on a slow data source. | Scroll and stop → the next idle frame makes 0 `text` calls. | Proposed, no proof | **Enact**, widened to absorb L050 (text view). |
| L041 | Sorting and filtering return each row once; sort is stable; filter keeps exactly the matches. | Sorting never loses or duplicates a row. | Sort by "City": two "Paris" rows keep their order. | Proposed, no proof | **Merge** into L055, which says the same and more, for the rev. 2 sort. |
| L042 | Esc while editing a cell changes nothing: data, selection, scroll and focus are as before. | Esc is a safe "never mind". | Type "xyz" in B3, Esc → B3 unchanged, B3 still focused. | Proposed, no proof | **Enact** early: small and user-visible. |
| L054 | Sorting text orders it the way the OS does for that language: numbers by value, accents and case handled, with no ties between different strings. | "file2" sorts before "file10", the way Finder does it. | `[file10, file2, File1]` → `[File1, file2, file10]`. | Proposed (spec 017 only) | **Reword:** state it as visible order, and keep ICU `ucol_strcoll` as the proof's oracle, not as the rule. |
| L055 | However rows stream in and keys change, the shown order always equals a fresh sort of the current data. | Live data never ends up half-sorted. | Rows arrive in batches while sorted by size → always correctly sorted. | Proposed (spec 017 only) | **Enact** once built. Absorb L041. |
| L056 | A re-sort or filter keeps your selection, active row, open editor and scroll anchor on the same data rows. | Sorting doesn't make you lose your place or your typing. | Editing "Bob" mid-word, sort by name → still editing Bob, caret in place. | Proposed (spec 017 only) | **Enact** once built: highest user value of the grid laws. |

## Text view (spec 018, nothing built yet)

| Law | Rule | Why a user cares | Example | Status, proof | Recommend |
|---|---|---|---|---|---|
| L044 | The editor's work per frame depends on the visible lines, not the file size. | A 200 MB log opens and scrolls like a 100 KB file. | Same scroll script at 100 KB and 200 MB → same bytes read. | Proposed (spec only) | **Merge** into L025. |
| L045 | With multiple cursors, every caret and selection stays inside the text, on a character boundary, sorted and non-overlapping, with one primary. | Multi-cursor edits never corrupt text or cursors. | Two carets that meet merge into one, and the primary survives. | Proposed (spec only) | Enact. A sibling of L038 in other units; keep separate. |
| L046 | The view never changes the text itself; only edits the app applied do. | The app (Midad) stays the single owner of the document. | Type "a" → the view sends `edit(insert "a")`; the text changes only when the app applies it. | Proposed (spec only) | **Reword:** keep only the first sentence. The second, about shown text = source + decorations, repeats L048. |
| L047 | With an input method (Japanese, Chinese…), the document gets exactly the committed text, once, and never the in-progress text. | No doubled or stray characters when typing CJK. | Type "nihon" → 日本: the source gets "日本" once, never "nihon". | Proposed (spec only) | **Enact first** among text view laws: a classic bug class. |
| L048 | Decorations (ghost text, inlay hints, folds, colors) never change the text you copy, the cursor stops or what VoiceOver reads. | Copying code never includes the AI suggestion or type hints. | Line `let x` + inlay `: i64` → copy gives `let x`. | Proposed (spec only) | Enact. |
| L049 | Clicking the middle of any caret position puts the caret there. | Clicks land where you aim, in bidi text, wrapped lines and around inlays. | Click between "ab" and "مر" → the caret goes exactly there. | Proposed (spec only) | Enact. |
| L050 | An idle editor reads nothing and shapes nothing; a blinking caret redraws only the caret. | An open editor costs no battery. | Idle frame → 0 `read` calls, damage = caret rect. | Proposed (spec only) | **Merge** into L040 ("an idle view asks nothing"). |
| L051 | After any scrolling and editing, the editor looks exactly like a fresh one in the same state. | No stale lines after fast scrolls or edits. | Scroll, type, scroll back → identical to a freshly opened view. | Proposed (spec only) | **Merge** into L035. |
| L052 | VoiceOver's view of the text (length, ranges, lines, selection) matches the document. | Screen readers read and select the right text. | `AXStringForRange(0,5)` = the first 5 UTF-16 units of the source. | Proposed (spec only) | Enact. |
| L053 | In RTL the gutter, scroll bar and popups mirror, while each line keeps its own direction. | Arabic code editors look native. | RTL: line numbers on the right, scroll bar on the left. | Proposed (spec only) | **Reword and merge** into L036. "Line keeps its own bidi" can't be checked by a rect compare; L020/L021 already cover bidi text. |
