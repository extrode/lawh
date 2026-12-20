# Night digest, 2026-12-19

The grid can select and sort, and the text view has its core engine. All of it is headless; nothing is on screen yet.
Tests: 2,325 pass. Paid workers cost about $65 of the $80 budget.

## What landed (all on `dev`, pushed)

**Data grid, spec 017**
- **Selection (T6):** click, ⇧, ⌘, drag, ⌘A and right click. Law L038.
- **Sorting (T8, T8a, T8b):**
  - `GridOrder`, with ICU sort keys through macOS's own `libicucore` (byte order on other OSes for now).
  - Cached orders per column.
  - Laws L041, L054 and L055.
- **Visible-first sort (T8d, decision 009):** Neon gave GO after two review rounds.
- **1M rows, one thread:**

  | Case | Time | Target |
  |---|---|---|
  | Re-sort a cached column | 3.1 ms | ≤ 16.7 ✓ |
  | Reverse | 1.4 ms | ≤ 16.7 ✓ |
  | First sort: numbers / codes | 60 / 18 ms | ≤ 100 ✓ |
  | First sort: text, nearly every row tied | 117–137 ms (was 349) | ≤ 150 ✓ |
  | First screen: numbers / codes / text | 3.6 / 4.8 / 5.3 ms | ≤ 16.7, ≤ 33 ✓ |
  | First screen: text with a 24-byte shared prefix | 48 ms | ≤ 33 ✗ |

- **10M misses the first-screen target:** 23–53 ms, and 472 ms for shared prefixes, against ≤ 33 ms. The likely fix is
  using every core (T9a). If that can't reach it, the 10M target is yours to revisit. It's in `work/todo.md`.

**Text view, spec 018**
- **Multiple selections (T6):** every 006 move per caret, the bidi visual walk, ⌥-click and column drag. Law L045.
- **Edit requests (T7):** one request per action, and the app sees each key first. Law L046.
- **Line cache and window (T5):** a still screen on 200 MB reads nothing, and scrolling costs the same at 100 KB and
  200 MB. Laws L044, L050 and L051.
- **Soft wrap (T8):** UAX #14 breaks; resizing doesn't re-shape. Home, End and ↑↓ on wrapped rows.
- **Long lines (T9, part):** 16 KB chunks with a lazy width sum; opening a 1 MB line shapes ≤ 3 chunks. It isn't wired
  into the window yet.

**Renderer, shared by the grid and the text view (017 T10b, 018 T2b)**
- One text node per band: a grid frame records in 11 µs (was 3 ms) and presents in 45 µs.
- No list copies per frame.
- **Bug fixed:** a border wider than its box drew outside it, so damage-only redraws left a stale row. It now has a
  regression test under L043.

**Off-screen watching mode:** `scripts/with-screen.sh --watching`
- A guard sampled about 17,000 times and saw no window on screen and no focus taken.
- **Stopping a run:** `bash scripts/screen-stop.sh`.
- **Gates that can't run off-screen:** look-check, resize, parity and live drag. driver-check runs off-screen but with
  occasional timeouts.
- The gate table is in `docs/conventions.md`.

**Screen gates on dev** (run while you were away): look-check, ui-check (25 scripts, damage check on) and driver-check
all pass. The suspected look-check regression isn't there.

**Also**
- Version 0.2.0-dev: dev builds show the Lawh version and build in the title.
- Your crime-data sample is set up at `docs/samples/`. It's git-ignored, because GitHub rejects files over 100 MB.
- Bayān's 0.5.8 particles: Lawh has 213 `through:` labels that mean "by way of". I asked Bayān on the board for an
  automatic fix-it so Lawh can migrate in one commit, and asked whether `ref` services become `with:` or `into:`.

## Waiting on you

1. **API option (a):** you're reading doc 021.
2. **Laws:** the merges and rewordings in `docs/handoffs/2026-12-18-laws-explained.md`.
3. **The grid at 10M:** is ≤ 33 ms for the first screen a firm target, or is the 10M case allowed to be slower if the pool can't reach it?
4. **ICU, and `orderCacheMb` at 10M:** the 10M run peaked at 4.2 GB.
5. **Text view choices:**
   - a tab on a wrapped row keeps its unwrapped width;
   - copying several selections joins them with newlines;
   - ⌥⌫ deletes a whole character, not only its accent.
6. **Watching mode:** is it OK to run correctness gates while you're at the machine?

## Not done

- **Timed runs:** the speed gates, launch, typing p95, idle CPU and Flat on the real 255 MB file. The machine never got
  quiet tonight: Bayān's workers kept the load at 3–6.
- **Grid:** T8c (merging appended rows in; it rebuilds for now), the Swift parity report, and T9a (the pool).
- **Text view:**
  - T9: wiring long lines into the window, and the 3.5 ms per key measurement;
  - T10 onward: IME, paint, the control itself.
- **Broken script:** driver-field's own script expects two changes from one typed string and uses a key name that
  doesn't exist.
