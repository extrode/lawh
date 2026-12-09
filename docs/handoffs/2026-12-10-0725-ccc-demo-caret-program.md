# Brief (ccc): demo D1 + D2, visual caret stops and the demo program

**Branch:** `feat/demo-caret`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

**Push a WIP commit within 30 minutes of starting, and again after each task (D1, D2).** A session with no push
after 45 minutes is relaunched. A WIP commit may have failing tests; say so in its message (`wip: …`).

## Goal
Today's goal is a macOS demo: one line of mixed Arabic and English in correct BiDi order, and arrow keys move the
caret across the direction change. Bayān 0.4.4 has no FFI, so a Swift host (built on the Mac, not by you) owns the
window and runs a Lawh program per key press. You build the Lawh half: D1 and D2 in `work/tasklist.md`, section
"Today (2026-12-10)". The protocol there is fixed; the Swift host is being written against it in parallel, so do
not change it. If it cannot be done as written, stop and say why in the report.

### D1: `src/kit/ui/text/caret.byn` (part of module `kit.ui.text`)
Public API, names are yours (Bayān 0.4.4 particle rules apply; see `docs/lessons/for-ai.md`):
- The grapheme clusters of a `BidiLine` in **visual** order, each with its byte range `[start, until)` in the
  paragraph and its level. Walk `line.runs` (already left to right); inside a run, clusters in logical order for an
  even level, reversed for an odd level. Clusters from `graphemeEnd(text, from:)`. If a cluster would cross a run
  boundary, it belongs to the run holding its first byte (write this down as a decision).
- Slots: `0..n` for `n` clusters; slot `k` is the caret between visual clusters `k-1` and `k`.
- Slot to logical insertion byte: slot `k > 0` is the **right edge** of cluster `k-1` (even level: its `until`; odd:
  its `start`); slot 0 is the **left edge** of cluster 0 (even: `start`; odd: `until`); an empty line gives 0.
- Moves: `right` = min(k+1, n), `left` = max(k-1, 0), `home` = 0, `end` = n.
Tests in `tests/caret.test.byn` (helper names file-specific, see lessons), named after D1: LTR only, RTL only (base
rtl), mixed with LTR base (`"abc مرحبا def"`), mixed with RTL base (`"مرحبا abc"`), and both slots on each side of
every direction change (they map to different bytes). Write expected values by hand from the rules above, not from
the code's output.

### D2: `demo/bidi-caret/main.byn`
- A `#!/usr/bin/env bayan` program. It imports the library through a symlink `demo/bidi-caret/kit -> ../../src/kit`
  (Bayān 0.4.4 has no path deps; modules resolve next to the entry file; verified on 0.4.4 on macOS). Commit the
  symlink.
- Text constant: `Hello مرحبا بالعالم world`. Base: `BidiBase.detect`.
- Args: `--slot <k>` (default 0) and `--key <left|right|home|end|none>` (default `none`); bad args exit 2 with a
  message on stderr.
- stdout, exactly, one per line: `text <line>`, `base <0|1>`, `run <start> <until> <level>` per run in visual order,
  `cluster <start> <until>` per cluster in visual order, last `caret <slot> <byte>` after applying the key. Nothing
  else on stdout (check where Bayān warnings go; stdout must parse).
- `scripts/demo-check.sh`: runs the program for a fixed sequence from slot 0 (`end`, `home`, then `right` until the
  caret has crossed both direction changes, then `left` back), chaining the slot, and diffs the concatenated output
  with `testdata/demo/caret-walk.txt`. Exit 0 on match. Write the golden from the rules, check it by hand for the
  two boundaries, and say in the report which slots are on each side of each boundary.
- Also check `bayan build demo/bidi-caret/main.byn` and report the exact path of the built binary (the Mac host
  runs the binary, not `bayan run`).

## How
1. Read `docs/handoffs/2026-12-09-1830-ccc-common.md` (toolchain, rules), `AGENTS.md`, `docs/lessons/for-ai.md`,
   `src/kit/ui/text/bidi.byn` (`BidiLine`, `BidiRun`), `src/kit/ui/text/graphemes.byn`.
2. `"$bayan" test` passes before and after; check the `kit` symlink does not make `bayan test` compile the demo or
   duplicate the module. Break-check D1: swap the odd-level edge rule; see the boundary tests fail; restore.
3. Do not edit `work/tasklist.md`, `work/status/`, `README.md` or `AGENTS.md` (other sessions edit them). Add any
   Bayān gap to `work/todo.md` as one line. Grammar words for BYN5014 go in `package.byn`.
4. Commits: `feat:` source, `test:` tests, conventional prefixes, no AI attribution. Push.

## Report (last message)
Per the common file, plus: the built binary's path, the slots on each side of each direction change with their
bytes, and the exact `scripts/demo-check.sh` output.
