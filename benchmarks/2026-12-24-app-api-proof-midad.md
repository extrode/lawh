# The proof gate, Midad's port (spec 019)

Method: `docs/specs/019-app-api/019-spec.md`, "The proof gate", unchanged. Written before any code: this section.

## What is ported

Midad `fe85d83` (branch `dev`), read with `git show`, never edited.

- **The spec says "Midad's find bar".** At that commit the find prompt (⌘F) is text in Midad's own status bar:
  `src/window/window.byn:4260` builds a prompt line and `src/window/textview_window.byn:1928` puts it in the bar's
  label. It has no field, button or list of its own, so it says nothing about an API for controls.
- **Ported instead: find in files (⇧⌘F)**, the find screen made of kit controls. `src/window/folder-find.byn` (642
  lines): a dialog with a field, four option buttons, a pool of 18 result rows under file headings, an empty line and a
  tally.
- Its driver, `handleFinder` (`textview_window.byn:1193`), and the option logic, `isFindOption` and `toggleFind`
  (`window.byn:4372`, `4375`).
- Left out: `patternProblem` (`window.byn:4346`), which only the status bar's prompt uses (the dialog has its own line
  for a broken pattern); `soughtText`, which reads the editor's selection; the other panels of Midad's window.

## Result for this port

| Test of the gate | Asked | Found | |
|---|---|---|---|
| Same behavior | one key script, same log, same last picture | 82 steps, the three logs equal byte for byte, every picture too | pass |
| Lines | L2 at least 30% fewer than L1 | L1 263, L2 216: **17.9% fewer**; 30% is 184 or less | **fail** |
| Allocations, 1,000 keystrokes | L1 and lowered equal | 6,865,082 and 6,865,082 | pass |
| Allocations, 1,000 idle frames | L1 and lowered equal | 47,000 and 47,000 | pass |
| Bug classes | two compile errors | done with Dalil's port | |

The gate wants all of it on both ports, "or L1 is the API". On this port the lines alone decide it.

## Programs

| Folder | What |
|---|---|
| `examples/proof-find-today/` | `folder-find.byn` is Midad's file, unchanged. `find-driver.byn` is the window's code around it; each cut or changed place says so. The rest are stand-ins |
| `examples/proof-find-l1/` | the screen on L1: `find-panel.byn`. `window.byn` and `main.byn` stand for Midad's window |
| `examples/proof-find-l2/find-panel.l2.txt` | the paper version |
| `examples/proof-find-lowered/` | the paper version lowered by hand; the same screen code, then the generated part |
| `examples/proof-find-shared/` | the folder in memory, the simple search, the model (`model.byn`: options, results, a row's words), the dump, the part of Midad's sheet that styles the dialog |

`bash scripts/proof-find.sh` builds the three, runs the keys (`testdata/demo/proof-find-keys.txt`) and compares each log
with `testdata/demo/proof-find.txt`. After every step the log has each control with its box, words, state, selection and
focus, and a hash of all the calls that draw a full frame (each glyph's place, each fill and color).

**Left out of the log: the accessible names of the dialog and its rows.** Midad's are empty: it calls
`Table.setNameText` alone (`folder-find.byn:113`, `526`, `539`), which records where a name came from and sets none
(`src/kit/ui/node/node.byn:588`). VoiceOver gets no name for the dialog or any row. The ports name them. A bug to report
to Midad.

**Not the same underneath:** Midad searches in slices of a few milliseconds between events; the ports use `Jobs`, three
files to a job, so matches still come in as they are found. The log is taken when the search is over, so it doesn't
compare the moments between ("searching…", the older list kept until the new one has a match). Both programs have that
code; only a slow search would show it. In the examples the job runs on the window's thread (`run.serve`), for counts
that repeat; an app would use `run.serveCompute`.

## Lines

`bash scripts/proof-lines.sh <files>`, after `bayan format` on L1:

| File | Lines | Counted |
|---|---|---|
| `proof-find-l1/find-panel.byn` | 263 | yes: the port's own file, all of the screen |
| `proof-find-l2/find-panel.l2.txt` | 216 | yes: the same screen |
| `proof-find-shared/model.byn` | 270 | no: the same in both, names no control |
| `proof-find-l1/window.byn`, `main.byn` | 84, 81 | no: stand-ins for Midad's window |
| `proof-find-today/folder-find.byn` | 530 | for scale; its results, row words and tally are in `model.byn` in the ports |

Where the 47 lines are:

| Part | L1 | L2 |
|---|---|---|
| Making and showing the controls (`buildFind` + `refresh`; `render`) | 71 | 26 |
| Opening (`aim`; `open`, which has the height too) | 7 | 12 |
| What the user does and the search brings (`act`, `asked`, `search`, `take`, `choose`, …) | 125 | 129 |
| Imports, constants, action types, state and handles | 60 | 49 |

L2 cuts the part it is about by almost two thirds. That part is a quarter of the file.

**How far the number moves with choices that were mine:**

| Counted otherwise | L1 | L2 | Fewer |
|---|---|---|---|
| With the shared model in | 533 | 486 | 9% |
| As counted | 263 | 216 | 18% |
| L1 with the missing parameters below (3 and 5: about 18 lines) | ~245 | 216 | ~12% |
| Search bookkeeping moved to the model (`search`, `ask`, `take`, `forget`) | 218 | 171 | 22% |
| That, and the list's selection and scrolling (`choose`, `scroll`, `lay`) | 194 | 147 | 24% |

None reaches 30%. The saving is a fixed 47 lines or so: L1's file would have to be 157 lines or fewer for that to be
30%.

## What the paper version assumes

Doc 023 §4 doesn't cover these; each is decided in L2's favor:

- Every setter of `Ui` this screen needs is an attribute: `placement:`, `placeholder:`, `truncate:`, `spans:`,
  `isFocusable:`, and a `class:` list whose entries may be null.
- `focus: .selected` focuses a field and selects its text once its region is built. In `act` the handle is still null.
- `Button command:` shows a command given by its value (§7.3), and a button may hold labels of its own.
- A `Dialog` in an `if` region opens with it and closes when it drops. Esc has closed it before the region knows.
- An element line too long for 120 characters goes on in the next line, once. `bayan format` on a call would give each
  argument a line.
- A binding can't allocate, and `Text.verbatim` of a string does (`uses alloc`), so the words are `Text` fields made in
  `act`. The model would hold `Text` too.
- A task belongs to its element, not to a region in it. This element outlives its dialog (it keeps what was found), so
  closing has to cancel the search itself: one line more than L1, where the job belongs to the dialog.

## Allocations

`bash scripts/alloc-count.sh tmp/proof/<l1|lowered>-fast --count`, `fast` builds, one run each, load 56 to 76 (other
workers were building; a count doesn't depend on it). A keystroke is one key of "needle" typed and taken back, over and
over, with all that comes of it: the search (three jobs), `act`, `refresh` or `sync`, the frame. An idle frame is a
`wake` event and a frame. 100 keystrokes before the count.

| | 1,000 keystrokes | 1,000 idle frames |
|---|---|---|
| L1 | 6,865,082 | 47,000 |
| Lowered | 6,865,082 | 47,000 |

Equal to the last one. That is less than it sounds: the lowered program calls the same setters for the same bindings,
since the method has L1 update where `sync` would, so the test finds a slip in either and little else. The totals are
high because they hold everything: the search and its strings, `act` making 18 rows' words, layout, text, and the fake
platform's lines. I didn't split them. The 47 of an idle frame come from the kit and the loop, as neither `refresh` nor
`sync` runs then.

## Where L1 was awkward

Worst first. None stopped the port, so nothing in `src/kit/ui/view/` was changed.

1. **`Rows` can't show this list, which it was made for (R16b).** The port keeps Midad's pool of 18 buttons and its own
   selection and scrolling (about 40 lines). What was missing:
   - One click opens a row in Midad. `Rows` opens on Return or a double click (`src/kit/ui/control/ui.byn:4989`),
     `View.rows` has no action for a click, and a click on a heading does nothing (Midad opens the file's first match).
   - After a new search row 3 is another match, but a row is asked for again only when its index changes
     (`ui.byn:5130`). The one way out is `rowsChanged` by minus all, then plus all.
   - `setRow` is held to the count of the last frame (`focusRow`, `ui.byn:1905`), so right after new results it lands on
     the wrong row; and in a dialog just built it can't scroll to the row, as nothing is laid out, and a second `setRow`
     returns early.
   - The arrows stop at the ends and `ctrl-n`/`ctrl-p` don't lead (`list.byn:99`); Midad's wrap and do. No way to show a
     heading with its first row. No way to be as tall as the rows: `Ui.setSize` does nothing for a list (`ui.byn:1472`,
     canvases only; the call in `tests/view-rows.test.byn:49` has no effect).

   Wished:
   ```
   p.list = v.rows(said("Matches"), by: 28pt, for: .open, press: .open, most: 18)
   c.setRows(p.list, to: results.length)      // counts now, asks for every row in view again
   c.setLead(p.list, by: p.field, wraps: true)
   ```
2. **A row's content is `Ui` code.** `IRows.bind` gets a `NodeId` and a `ref Ui`, so a list's rows leave L1 for
   `firstChild`, `setText` and hand-kept children. Wished: `void bind(ref Controls c, for ref FindRow row, at i64
   index)`, with rows made once by the app.
3. **No class, or anything else, where a control is made.** 16 of `buildFind`'s 48 lines set one constant thing on what
   the line above made. Wished: `v.label(said(""), class: "findText", truncate: .end)`, `v.button(…, class: "pick",
   focusable: false)`, `v.field(…, placeholder: hint)`, `v.beginDialog(…, at: .top)`. This alone is worth a third of
   what L2 saves.
4. **An action that holds an `Arc` can't be wrapped by a parent.** `Jobs` tells you to return lists in an `Arc`;
   `FindAct.found(Arc<…>)` is then unique, and `x => WindowAct.find(x)` is BYN2780. A function type can't take its
   argument by `move` (BYN1001). So the search's results come beside the actions (`FindPanel.take`), not through `act`.
   Wished: `by: (move x) => WindowAct.find(move x)`, a Bayān ask; until then the docs of `Jobs` should say it.
5. **A button with more than a title.** `v.reopen(Box { node: row.node })`, and `firstChild` for its own label. Wished:
   `v.beginButton(for: .press(k))` … `v.end(row)`.
6. **Setters that don't compare.** `Ui.setName` and `setSpans` do their work every time, so `refresh` has to remember
   what each row had (`FindRow.was`). Wished: `c.setName(row, to:)` and `c.setSpans(words, to:)`, which compare as
   `setText` does. `c.setText` on a button also overwrites its name, so the order of the two calls matters, silently.
7. **Keys and presses the panel wants before the focused control.** The field takes Up and Down, so the panel looks at
   raw events first (`asked`, 18 lines); so does a press outside. Wished: `v.keys(p.dialog, "down", for: .step(1))` and
   `beginDialog(…, dismissOutside: true)`.
8. **Left on `c.ui` with a `.node`:** `selectAll`, `box`, `setOverlayPlacement`, a focus with no ring (`c.focus` always
   shows it). There is no way to ask whether a dialog is still open, hence `isOpen`.
9. **Small:** a field whose changes don't matter still needs an action (`WindowAct.typed`).

What was good: typed actions replaced `finder.index(from: e)` and `finder.option(from: e)`; a job that belongs to the
dialog needs no cancel; the command buttons took one line; and the port ran right against Midad's log at the first full
comparison, but for faults in the stand-ins.

## Not covered

- No window was opened: the picture is the fake platform's calls, one glyph per character. Light mode only.
- Midad's rows for files with unsaved text, a folder still being read, and the counts of capped, large and unreadable
  files are not in the ports; the stand-in never has them. They'd be lines in the model, not in the panel.
- `Rows` in place of the pool, once it fits, would shorten both versions. Not counted: there is no code to count.
