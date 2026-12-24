# The proof gate on Dalil's batch rename

2026-12-24, Lawh `47ad3873`, Bayān 0.5.8, M1 Max. The method is `docs/specs/019-app-api/019-spec.md`, "The proof gate",
unchanged. Source, named before work started: Dalil `a137d7d`, `src/window/batch-rename.byn`.

## Result

**This port does not pass the gate.** Markup (L2) saves 12% of the lines; the gate asks for 30%.

| Test | Needed | Found | |
|---|---|---|---|
| Lines, L2 against L1 | at least 30% fewer (221 or less) | 280 against 317: 11.7% fewer | fails |
| A binding that allocates | compile error in L2 | compile error by §4.2 | passes |
| A stale handle into a dropped region | compile error in L2 | the declaration is, the stale read isn't | fails as I read it |
| Allocations, L1 against lowered | equal | equal | passes |

By the spec's last rule ("all three, on both ports, or L1 is the API") the line count alone decides, whichever way the
handle rule is read.

## The programs

| | Path under `examples/` | Counted file | Lines |
|---|---|---|---|
| today | `proof-batch-rename-today/` | `src/window/batch-rename.byn` | 379 |
| L1 | `proof-batch-rename-l1/` | `src/window/batch-rename.byn` | 317 |
| L2, on paper | `proof-batch-rename-l2/` | `batch-rename.l2.txt` | 280 |
| lowered, by hand | `proof-batch-rename-l2/` | `src/window/batch-rename.byn` | not counted (it is the compiler's work) |

- **Counted:** the one file with the panel: its state, controls, actions, words, opening, and what Apply starts. All three
  hold the same things, as Dalil's does.
- **Not counted:** `rename/plan.byn` (Dalil's planner, unchanged), and the stand-ins: `folder/`, `ops/`, `proof/` (sheet and
  log) and `window/window.byn` and `parts.byn`. One copy serves all three, but for `window.byn`.
- Dalil's file is byte for byte the one at `a137d7d`. Its 379 is taken on a formatted copy (`bayan format` changes no count
  there, only columns), and only for context: the gate compares L2 with L1.
- The code in the L2 file outside its `markup` block was run through `bayan format`. The block follows the doc's examples.

## Same behavior

`bash scripts/proof-batch-rename.sh` runs one key script (`testdata/demo/proof-batch-rename-keys.txt`) on all three and
compares each log with `testdata/demo/proof-batch-rename.txt`, written by the original. All three match. The log holds every
event, the accessibility tree after each (roles, names, values, states, places), the renames, and at 13 points every draw
call of a whole frame, which is the picture. It covers the four modes, typing, a duplicate, a name already there, an invalid
name, a bad pattern, all case modes, Return with Apply off and on, Apply, Cancel, Esc, the pointer, and fifteen files.

Two differences are left out of the log on purpose:

- Dalil's dialog has no accessible name. `v.beginDialog` makes you give one, so L1 and lowered have it.
- After Esc, Dalil shows "Batch rename cancelled" in that event's frame. L1 hears of it by the `dismiss` event after, one turn
  later. The log shows the window once an event's own control events are done.

## Lines

`bash scripts/proof-lines.sh <file>…` counts lines that are neither blank nor only a comment.

Where L1's extra 37 net lines go:

| Part | L1 | L2 |
|---|---|---|
| Handles kept in the struct | 19 | 7 |
| `refresh` | 26 | 0 |
| Making the controls, with helpers (L1), `render` (L2) | 64 | 58 |
| The rest: state, actions, rule, plan, words, opening, Apply | 208 | 215 |

- The interface part alone goes from 109 to 65 lines, **40% fewer**. That is what markup really gives.
- Two thirds of the file is logic that markup doesn't touch: the rule for each mode, the summary, the words of six case
  modes, the start of the rename. It is seven lines longer in L2, as pure bindings need the title, the "… and 3 more" line
  and "is open" as fields.
- A `Row {` … `}` is as long as `v.beginRow()` … `v.end(row)`. Markup saves the handle and the setter, not the structure.

How far the count could move:

| If | L1 | L2 | Fewer |
|---|---|---|---|
| as counted | 317 | 280 | 11.7% |
| one-child blocks go on one line (`bayan-views.md` V5) | 317 | 276 | 12.9% |
| the window's `if batch.isOpen { … }`, 3 lines, against L1's one `batch.refresh(ref c)`, is counted too | 318 | 283 | 11.0% |
| L1's makers take a class (see below; estimated, 12 lines) | 305 | 280 | 8.2% |

None comes near 30%.

## Bug classes

`examples/proof-bug-classes/main.byn` makes both mistakes on L1; `bugs.l2.txt` beside it has them in markup.

| Mistake | L1 today | L2 by doc 023 |
|---|---|---|
| `c.close(dialog)`, then `c.text(name)` | Compiles. Reads null, never another control; `?? "nobody"` hides it: prints `Hello, nobody` | `Field name` for a handle set inside a region is a compile error (§4.1), `Field?` isn't. `v.text` takes a `Field?` and gives a `string?` (§4), so the read after the region dropped **compiles** and gives null, as in L1 |
| `c.setText(count, to: Text.verbatim($"{files} files"))` in `refresh` | Compiles. 1,000 refreshes that change nothing: 1,000 allocations | **Compile error:** a binding may use no effect (§4.2), and an interpolated string uses `alloc` |

- **The handle.** §4.1's rule catches a wrong type, not a stale use. The spec says "a stale handle into a dropped region …
  compile error", and one that is read after its region dropped isn't. If the owner counts the declaration, it passes. §4.1
  also misses a case this port has: the region (`if batch.isOpen`) is in the window and the handles are in the panel, whose
  own markup has no region, so nothing asks for `Field?`. Nor can code outside an element null fields that aren't optional.
- **The binding.** Bayān can do this check now: a public function without `uses alloc` that makes `$"{files} files"` is
  BYN6002 on 0.5.8; for a private one the compiler infers the effect. L1 can't use it, as every setter is `uses alloc`, so
  `refresh` is too. What L1 has is a test: `scripts/alloc-count.sh`.

## Allocations

`fast` build, one run each; the panel is open on two files, "a", "b" and two backspaces are typed in Find over and over. 100
keys to warm up, 1,000 counted, 100 idle frames, 1,000 counted (`wait:16`, a 16 ms tick).

| | L1 | lowered |
|---|---|---|
| 1,000 keystrokes, whole turns | 2,380,756 | 2,380,756 |
| of these, the app (`action`, `act`, `refresh` or `sync`) | 18,500 | 18,500 |
| 1,000 idle frames, whole turns | 43,000 | 43,000 |
| of these, the app | 0 | 0 |

- Equal, as the method asks. They were bound to be: both set the same controls through the same setters, and both make their
  words in `act`. It shows that L1 written this way costs no more than L2 would, not that L2 is faster or slower.
- "Whole turns" includes the kit's layout, text and accessibility tree, and the fake platform, which writes every call down as
  text. Don't quote the 2,380 a keystroke or the 43 a frame as the kit's cost.
- The app's 18.5 a keystroke is the planner and the new words, over two turns (the key, then its `change`).

## What doc 023 leaves open

The paper version had to assume these; none is in §4:

1. Focus when a region is built: `isFocused: true`. The handles don't exist when `act` opens the panel, so `act` can't focus.
2. More than one class, and one that depends on state: `class: [.dialogLine, lineLook(…)]`.
3. An element kept in a field of its parent (`batch for: .batch(it)`), and how it tells the parent it ended. I used L1's way,
   a union returned by `act`.
4. `isVisible:` is only in a table of §3. A `switch` over the modes, the doc's idiom, would drop the fields and lose what was
   typed, which Dalil keeps, so every row has `isVisible:` in place of a region.

## L1 in this port

It held up: the port gave Dalil's log and pictures on its first run, with no node ids, no event sources and no forgotten
setter. What was awkward, most costly first:

1. **No class when a control is made.** Each needs a second line, and a `var` to pass as `dyn ref`:

   ```csharp
   var more = v.label(said(words))                          // today
   v.controls.setClass(more, as: "dialog-line", to: true)
   let _ = v.label(said(words), class: "dialog-line")       // wished
   ```

   About 12 of the 317 lines. Not done here: it changes every maker in `view.byn`, so it is for the owner to decide.
2. **A field and its row are two handles.** To hide a labeled field you need its row, so the port has a `NamedField` struct
   and a helper. `Ui` finds it by `table.parent`. Wished: `let f = v.field(said("Find"), label: said("Find"), …)`, whose
   `c.setShown` hides both.
3. **Commands run under an open dialog.** ⇧⌘B with the panel open asks for it again, and the app must refuse. There was no
   call to ask whether a dialog is open; `c.isOpen(dialog)` is **added**, with a test in `tests/view-parts.test.byn`. Still
   easy to forget: a modal dialog could hold back commands made outside it.
4. **Esc is heard one turn late** (above). Harmless, but the window shows one frame with the dialog gone and the state as it
   was.
5. **Words that change are written twice or made empty first.** `v.button(said(""), …)`, then `refresh` gives the words. It
   works, but a forgotten `setText` shows an empty button.
6. **No choice among a few.** The modes are four buttons, a list of handles and a loop of `setSelected`. R5 names a `Choice`;
   `View` has none.
7. **Misleading:** `refresh` runs after each action, so planning there looks natural, and `examples/api-l1` does it. That
   allocates each time. R14 only holds if `act` does the work, as here.

## Run it again

```bash
bash scripts/proof-batch-rename.sh                  # the three logs; DEBUG=1 builds faster
bash scripts/proof-lines.sh examples/proof-batch-rename-l1/src/window/batch-rename.byn \
  examples/proof-batch-rename-l2/batch-rename.l2.txt
bash scripts/proof-batch-rename.sh --count          # allocations, macOS
bayan build --mode fast examples/proof-bug-classes/main.byn -o tmp/proof/bugs && bash scripts/alloc-count.sh tmp/proof/bugs
```

The logs were compared in `debug` builds, the counts taken in `fast` ones. The machine was busy (load 23 to 56); a count
doesn't depend on it, and no time was measured. Raw numbers: `benchmarks/runs/2026-12-24-app-api-proof.jsonl`.
