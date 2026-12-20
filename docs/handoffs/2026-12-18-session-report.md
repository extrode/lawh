# Session report, 2026-12-18 (afternoon to 22:00)

For the owner, and for the next agent session. It covers what was done, what the numbers say and how far to trust
them, how Lawh, Midad and Dalil can improve, and three new questions: a TUI, a small local LLM, and layout controls.

**Read first: the screen was contested.** From about 17:00 to 22:00, workers drove the mouse and keyboard while you
were trying to use the machine. The benchmark reports show your apps (Firefox, a GitHub app, Ghostty) taking the front
in 4 of 9 IME runs and 5 of 11 in another session, and your keystrokes (`染め`, `indou`, `urss f`) landing in test
editors. The probes' front-window guard stopped their own keys from going elsewhere, but it could not stop yours from
reaching the editors. See "Trust in the numbers" for what that does to the results. It was a mistake to hold the
screen for hours without asking; the lesson is in `docs/lessons/for-ai.md`.

## 1. What shipped today

Everything below is on `dev` and pushed.

| Area | Result |
|---|---|
| Live resize, fast drags | Root cause: the window frame was shown before its content. Fixed with one Core Animation transaction per drag step and a screen-edge clamp. Midad: 1–7 lag frames (blank strips up to 149 pt) went to **0**. New on-screen gate catches a regression (`driver-resize-macos.sh`). |
| Idle CPU | 13.3 → **0.4 ms** per 5 idle seconds (AppKit 0.4–0.6). |
| Accessibility tree | Items only Lawh exposed: 19 → **2**. Text area is one `AXTextArea`, buttons have no stray title child, scroll bars are labeled. |
| Typing | 4.69 → **1.38 ms** per key, now faster than AppKit (2.40) and SwiftUI (9.63). Damage-only redraw, a smaller hidden input view, the pointer hidden once per typing burst. |
| Event run (3,103 scripted events) | 2,076 → **1,601 ms** (A/B, same machine and load). Still about 1.3× AppKit (~1,200). |
| Redraw safety net | `LAWH_DAMAGE_CHECK=1` redraws each frame in full and compares pixels. It runs inside `ui-check`. A deliberately broken build was caught. |
| Benchmark ledger | Every number is in `benchmarks/runs/*.jsonl` (parity, editor, grid, perf, resize). Compare runs with `node scripts/bench-compare.mjs <suite>`. |
| Editor research, round 2 | 9 editors, release builds, Menlo 13: open, typing, scrolling, find, replace-all, 904 cursors, undo, memory, bidi, ZWJ, CRLF, IME, accessibility. `benchmarks/reports/2026-12-18-editor-r2.md`. |
| Data grid research | Build our own. A CoreText prototype at 1M rows: 0 dropped frames on drag, sort 168 ms, filter 11 ms. `docs/architecture/015-data-grid-research.md`. |
| Native parity, macOS | AppKit and SwiftUI twins, harness and numbers (spec 016). |
| Pages | DNS resolves (`lawh.extrode.com → extrode.github.io`). GitHub hasn't issued the certificate yet; a check at 23:09 turns on Enforce HTTPS once it has. |

### Lawh against AppKit, latest (run `2026-12-18T20:40-pbvs`, load 3.6)

| Metric | Lawh | AppKit | SwiftUI | Verdict |
|---|---|---|---|---|
| Launch to first frame | 300 ms | 296 ms | 317 ms | par |
| Peak memory, event run | **27.9 MB** | 42.3 MB | 44.5 MB | best |
| Typing, per key | **1.38 ms** | 2.40 ms | 9.63 ms | best |
| Event run | 1,726 ms | **1,279 ms** | 1,601 ms | behind (A/B median 1,601) |
| Scripted resize, per size | **2.68 ms** | 6.81 ms | 8.43 ms | best |
| Live resize, drag to frame | **4.4 ms** | 14.7 ms | 14.2 ms | best |
| Idle CPU, 5 s | 0.4 ms | 0.4 ms | 0.4 ms | par |
| Scrolling | not valid yet | | | AppKit scrolls after the timing point; needs a screen-timed probe |

### Code editors (round 2): where Midad stands

| Test | Midad | Best rival | Verdict |
|---|---|---|---|
| Typing to screen, 100 KB | 32.8 ms | TextEdit 32.8, VS Code 37.7, Zed 40.5 | tied best (Midad has no highlighting: flatters it) |
| Typing, 200 MB | 32.8 ms | TextEdit 33.1, rhun 38.0, Zed 39.6 | best |
| Find in 200 MB | 27–30 ms | Sublime 32 | best |
| Replace-all in 200 MB | next frame, verified | CotEditor, Zed, VS Code verified, untimed | only Midad timed |
| 904 cursors, first frame | 66.7 ms | Zed 52.8 | behind Zed |
| Undo ~10k edits | 76 ms, 1 press | Sublime 248 ms, 2 presses | best |
| Memory after 2 min editing | 22 MB | TextEdit 141, rhun 154, Zed 915, VS Code 3,493 | best |
| Fling scroll, dropped frames | 5 / 2 | Zed 0 / 1, rhun 0 / 0 | behind |
| Scrollbar drag | 0 / 0 | Sublime 0 / 0 | tied best |
| 1 MB single line | 1.46 s, 321 MB | rhun 0.69 s, 153 MB | behind rhun |
| Bidi caret walk | visual, like TextEdit | — | correct (checked by eye, `docs/assets/research/bidi-caret-walk-2026-12-18.png`) |
| Japanese IME | marked kana show; the commit didn't reach the saved file | TextEdit, CotEditor | gap, check by hand |
| VoiceOver text | empty value | TextEdit: full text | gap |

**Assessment:** "grow Midad" holds. Midad leads on scale (big files, memory, find, undo) because its buffer is good.
It is behind on everything above the buffer: highlighting, IME commit, accessibility, fling smoothness, long lines.
That matches the research: the work is in the layers above the buffer, not a rewrite.

## 2. Trust in the numbers

The rule is that a comparison that flatters us is a bug. Here is what flatters us or may be wrong:

- **Contested input (17:00–22:00).** Your use of the machine:
  - Pushes latency and dropped-frame numbers up for every app, not Lawh in particular. Medians of 20 keys resist
    one or two stray events; p95 and max values do not. **Treat the p95 and max columns from today as upper bounds.**
  - Explains most "app took the front" failures, the stray text in TextEdit, and the unmeasured cells (IME on Zed,
    Sublime's IME commit).
  - May explain `look-check` failing on `dev` three times in a row after the last merge (`b995ede`): the Tab walk saw
    the window, not the Cancel button, at step 1, which is what happens when the app isn't frontmost. The worker
    couldn't reproduce it when the screen was quiet. **It must be re-run on an idle screen before 0.2.0.** If it still
    fails, the first suspect is the `resetInput` early return in `src/kit/platform/macos/appkit.byn`.
- **Machine load.** Many runs had load averages of 3–30 from parallel workers. Rows with load1 > 8 are flagged
  `noisy` by `bench-compare`. Only A/B runs (old and new interleaved) support "faster" claims; today's are the
  event run (2,076 → 1,601 ms) and typing.
- **Midad has no highlighting.** Its typing numbers are against editors doing more work.
- **Backfilled rows** (`run: 2026-12-18-backfill`) carry the wrong commit (`eb40589`) and an estimated load.
- **Void numbers.** Earlier replace-all times for VS Code, Zed and Sublime and VS Code's 765 ms big-file typing were
  probe errors. They stay in the ledger, and the report marks them void.

**Re-run on an idle, quiet machine** (one session, you away): parity (`scripts/parity-check-macos.sh`), editor
typing p95, look-check, and the IME and replace-all cells. That's about 40 minutes of screen time. I'll ask before
starting it.

## 3. How to improve Lawh

In order of value:

1. **Layout** (section 6): CSS Grid first. Lawh has block, flex, relative/absolute position, gap, inset, z-index and
   overflow, but no grid, so an application shell like VS Code's can't be built cleanly.
2. **Scrolling:** a real frame-timed scroll metric, then make fling scrolling smooth (Midad drops 5 frames in a fling
   where Zed drops 0).
3. **Event handling:** the event run is still 1.3× AppKit. What's left is the hidden input `NSTextView`'s layout on each
   display cycle (~20% of main-thread time) and the kit's own frame (~17%).
4. **A shared text view.** Midad renders text inside its own 2.9k-line `window.byn`. A Lawh text view (rope snapshot,
   display map, IME, AX text) would serve Midad, Dalil's cell editor and every app. This is the biggest decision
   pending from you.
5. **Accessibility:** a text area's `AXValue`, selection and line ranges (TextEdit is the bar); the 2 remaining
   Lawh-only items.
6. **Native parity, other platforms:** GTK 4 / Qt 6 twins on Linux, Win32 + Direct2D/DirectWrite twin on Windows
   (spec 016 phases 3–4).
7. **Live resize polish:** Option-drag from the center, Shift for aspect, edge snapping, top-edge clamp under the menu
   bar. These are AppKit behaviors we replaced.
8. **Bayān pins:** 0.5.7 when tagged, then 0.5.8 (Arena and temporaries fixes) with the leak probes re-run.
9. Small todos: off-screen ⌘2/⌘3 stays English, the driver's `type` drops tab and newline, `gen-torture --check`
   CRLF, gallery notarization.

## 4. How to improve Midad

From the benchmarks, in order:

1. **IME commit:** the marked kana show but the committed text did not reach the saved file. Check by hand first.
2. **Accessibility:** VoiceOver gets an empty text area. Expose the text, selection, line ranges and insertion point.
3. **Syntax highlighting:** tree-sitter or Lezer, decided by a spike. Until then its typing numbers flatter it.
4. **Long lines:** 1.46 s and 321 MB for a 1 MB line, against rhun's 0.69 s and 153 MB. Needs a display map with
   soft-wrap chunks, not per-line layout.
5. **Fling scrolling:** 5 dropped frames where Zed and rhun drop 0.
6. **Multi-cursor:** 66.7 ms against Zed's 52.8 ms for 904 cursors.
7. **Architecture** (doc 016): rope snapshots (port Zed's Apache `sum_tree`), an undo tree instead of a linear one, a
   command, keymap and palette system, a diff (port VS Code's MIT diff), and LSP.
8. **Move its Lawh pin** to current `dev`. It is on 280f14c, which lacks today's long-run shaping, fast-drag, idle CPU
   and typing fixes. The board line and the handoff bundle are in
   `~/Developer/ikhbat.org/handoff/midad-lawh-2026-12-18/`.

## 5. How to improve Dalil

1. **The data grid (spec 017):** build our own. Canvas style: cells drawn from a `text(row, col)` callback, no node per
   cell. Budgets from the research: 0 dropped frames, ≤ 8 ms per screen, sort ≤ 200 ms and filter ≤ 20 ms at 1M rows,
   ≤ 32 MB beyond the data. Glide (0.15 s first paint, 0 dropped) is the web bar; the prototype already meets most
   of it.
2. **Grid features, in order:** virtual rows and columns, frozen header and columns, column resize and reorder,
   selection ranges, copy as TSV, sort and filter off the main thread, a cell editor (the shared text view), RTL
   mirroring, keyboard navigation, accessibility as a table (`AXTable` rows and cells for the visible window).
3. **Move its Lawh pin** and use the controls listed in `handoff/dalil-lawh-2026-12-18/README.md`.
4. A local LLM for natural-language filters (section 8).

## 6. Layout controls: the path to VS Code-class apps

Lawh is CSS-first: layout is styling, not a widget tree. Keep that, and add **layout containers as controls** too,
since they read well in code. Both map to the same engine. Step by step, most important first:

| Step | What | Why first |
|---|---|---|
| 1 | **CSS Grid**: `grid-template-rows/columns`, `fr`, `minmax()`, `repeat(auto-fill/auto-fit)`, `gap`, `grid-area` and named areas, placement by line | Every app shell (title bar, sidebar, editor, panel, status bar) is a grid. Largest gap today |
| 2 | **Container controls**: `Row`, `Column`, `Grid`, `Stack` (layers), `Wrap`, `Spacer`, `Center`, `Align` | Sugar over flex, grid and position. Easy to learn, no CSS needed |
| 3 | **Split and dock**: resizable splits (Lawh has `split.byn`), nested, with min sizes, collapse and saved state | The VS Code sidebar, panel and editor groups |
| 4 | **Scroll containers and virtualization**: sticky headers, virtual lists and trees, scroll anchoring | Explorer, outline, search results, the grid |
| 5 | **Sizing**: `aspect-ratio`, `clamp()`, `min()`/`max()`, `fit-content`, intrinsic sizes in grid | Responsive panes |
| 6 | **Container queries** and breakpoints | A pane that changes layout when narrow |
| 7 | **Tabs and a dock manager**: drag a tab to split or dock, layout persistence | The full workbench |
| 8 | **Inline formatting**: inline boxes in text (chips, icons in a line) | Rich labels, completion items |
| 9 | Subgrid, masonry, table layout | Later, if needed. Dalil's grid is canvas, not table layout |

Each step comes with laws (RTL mirrors LTR, idle passes do no work), goldens, and a comparison against Chrome's
layout of the same CSS. Chrome is the reference implementation for CSS, so it is the bar.

## 7. A TUI: scope, limits, Bayān asks, name

**Recommendation:** worth doing after 0.2.0, as a second host for Lawh's core, not a separate library. Lawh's node
tree, CSS, flex layout, text segmentation, bidi, l10n, accessibility tree and test driver are host-neutral. The host
interface (`IPlatformHost` in `src/kit/platform/platform.byn`) is ~50 methods: shape, draw, fill, clip, next event,
clipboard, pointer and settings. A terminal host implements those over a cell grid.

**Prior art to compare against:** Textual (Python; CSS, DOM, flex and grid in cells, the closest design),
ratatui (Rust; immediate-mode, fastest), Bubble Tea (Go), Ink (React), notcurses (C; graphics). The parity bar is
Textual for features and ratatui for speed.

**Work, rough (agent-weeks):**

| Part | Size |
|---|---|
| Terminal layer: raw mode, size and resize, alternate screen, restore on exit and crash | 1 |
| Input: key decoding (legacy, kitty keyboard protocol), bracketed paste, SGR mouse, focus events | 1 |
| Renderer: cell buffer, diff against the last frame, synchronized output (DEC 2026), truecolor and fallbacks | 1 |
| Cell measurer: East Asian width, emoji presentation, grapheme clusters (Lawh has clusters; add width tables) | 0.5 |
| Layout in cells: snap the existing flex and block layout to integers; borders as box-drawing characters | 1 |
| Controls: field, list, button, checkbox, scroll, split, status, menu, dialog | 1–2 |
| Driver and tests: headless cell-grid goldens, a pty-driven driver | 1 |
| Windows (ConPTY, `SetConsoleMode`, VT input) | 1–2 |
| **MVP on macOS and Linux** | **about 6–8 weeks** |
| Parity with Textual | about 3 months more |

**What can't be done, or done well, in a terminal:**
- **Arabic.** Most terminals don't shape Arabic or run bidi correctly, and they disagree with each other. Some do
  their own reordering (VTE/GNOME Terminal, Konsole, iTerm2 optionally); most don't. Lawh would reorder lines itself
  and use presentation forms. That looks acceptable in some terminals and wrong in others. **This is the biggest
  limit, given Lawh's Arabic-first goal.** Test it before committing to the TUI.
- **Accessibility:** no accessibility tree. Screen readers read the terminal's text linearly. A TUI is less accessible
  than the native app, by design.
- **IME:** the terminal owns composition. The app sees only committed text and can only place the cursor so the
  candidate window lands right.
- **Graphics:** no pixels, fonts, sizes, rounded corners or smooth scrolling. Images only through kitty graphics or
  sixel, in some terminals.
- **Keys:** without the kitty protocol, Ctrl+I is Tab, Esc is ambiguous, and Ctrl+Shift combinations are lost.
- **Clipboard:** OSC 52 only, and some terminals block reading it.

**What Bayān needs to provide**, from Bayān's own research (`bayan/docs/research/2026-12-17-coding-harness-in-bayan.md`):
- **Must have:**
  - A hook that runs on panic and exit, so the terminal is restored (raw mode off, alternate screen left) even on a
    crash. Without it, every crash leaves the user's shell broken.
  - Reading stdin with a timeout or as an evented source, so input, ticks and resize share one loop.
  - A signal API: `SIGWINCH` (resize), `SIGTSTP`/`SIGCONT` (Ctrl+Z, suspend and resume), `SIGINT`/`SIGTERM` (restore).
- **Lawh can do itself, with `extern c`:**
  - `termios`/`tcsetattr`, `ioctl(TIOCGWINSZ)`, `isatty`, and the Windows console calls.
  - Width tables, generated like the grapheme tables.
- **Nice to have:** `std.text` graphemes and width in the standard library, so Bayān tools share them.

**Name.** Lawh (tablet), Midad (ink), Bayān (clear speech). Candidates in the same family:
- **Satr** (سطر, "a line of writing; a row"): a terminal is rows of text. Short and easy to type. **My pick.**
- **Harf** (حرف, "letter"): one terminal cell holds one letter.
- **Raqm** (رقم, "writing, inscription").

## 8. A small local LLM for Lawh apps

From my own knowledge (cutoff mid-2026), not verified today. Check versions and licenses before choosing.

**First choice, on each OS: use the system's model, which is free, private and needs no download.**
- **macOS 26:** Apple's Foundation Models framework, an on-device ~3B model, with guided generation (typed output) and
  tool calls. Swift API, so Lawh needs a thin bridge.
- **Windows:** Phi Silica on Copilot+ PCs only.
- **Linux:** none, so the fallback below.

**Fallback, an optional download** run through **llama.cpp** (MIT, a C API Bayān can call through `extern c`; Metal,
Vulkan, CUDA and CPU), as GGUF files at 4-bit:

| Model | Size at Q4 | Licence | Good for |
|---|---|---|---|
| Qwen3 0.6B / 1.7B / 4B | 0.4 / 1.1 / 2.5 GB | Apache 2.0 | general, 100+ languages including Arabic, tool calls |
| Qwen2.5-Coder 0.5B / 1.5B | 0.4 / 1.0 GB | Apache 2.0 | code completion with fill-in-the-middle (for Midad) |
| Gemma 3 1B / 4B, Gemma 3n | 0.7 / 2.5 GB | Gemma terms (not OSI) | multilingual, strong for size |
| Phi-4-mini 3.8B | 2.3 GB | MIT | reasoning, English-first |
| SmolLM3 3B, Granite | ~1.9 GB | Apache 2.0 | open training data (SmolLM) |
| Embeddings: multilingual-e5-small, EmbeddingGemma 300M | 0.1–0.3 GB | MIT / Gemma | semantic search |

**Speed on consumer machines, roughly:**
- 1–2B at Q4: 40–100 tokens/s on Apple M-series; 15–30 tokens/s on a recent 4–8 core laptop CPU without a GPU.
- 4B: about half that.
- **Pick the default at 1.7B.** It's useful and fast enough on most machines. Offer 4B for machines with 16 GB or more.

**Licensing fit:** prefer Apache 2.0 or MIT models (Qwen3, Qwen2.5-Coder, Phi-4-mini, SmolLM3). They sit cleanly
with Lawh's ethics-rooted license. Gemma's terms carry their own use restrictions; review them first.

**What it can do for users:**
- **Midad:**
  - inline code completion (fill-in-the-middle, 1.5B coder model);
  - explain a selection; draft a commit message from the diff;
  - turn a description into a regex for find and replace;
  - rename suggestions;
  - translate comments between Arabic and English;
  - summarize a log file.
- **Dalil:**
  - natural-language filters and sorts ("orders over 100 last month, newest first") turned into a typed query the
    grid runs, so the model never touches the data directly;
  - column type and unit detection, cleaning suggestions (dates, numbers, Arabic digits);
  - a summary of a selection.
- **Any Lawh app:**
  - a command palette that understands intent, not just fuzzy names;
  - first drafts of translations for the l10n catalogs, for a human to review;
  - descriptions of images for accessibility (with a small vision model: SmolVLM, Apache 2.0, 256M–2B);
  - semantic search over documents with embeddings.

**Rules for using it:**
- Offline by default.
- Always optional, with a visible download size.
- The model proposes, the user applies.
- Structured output (grammar-constrained JSON in llama.cpp, guided generation on macOS), so the app validates the
  result instead of trusting free text.

**Work:**
- A `kit.ai` module with one interface over both back ends (system model, llama.cpp): about 2–3 weeks.
- The model download and verification (hash, resume; the network here is slow): about 1 week.
- Then each feature is small.

**Bayān needs:**
- `extern c` (has it);
- background threads, or fibers that can block in C, so a model call doesn't freeze the UI;
- `mmap` for model files, or let llama.cpp map them itself.

## 9. Open items, by owner

**You:**
- Decide on a shared Lawh text view and a sum tree (I recommend yes).
- Decide whether to start spec 017 for the grid.
- Choose a TUI name.
- Pick the LLM direction: the system model first, then a llama.cpp fallback.
- Allow a quiet ~40-minute screen window for the re-runs in section 2.

**Next agent session:**
1. Ask before any screen use. Run the idle-machine re-runs once you agree.
2. look-check on `dev` (section 2).
3. A screen-timed scroll metric for the parity harness.
4. Midad's IME commit and accessibility value, as patches in the Midad handoff.
5. Turn on Enforce HTTPS once the certificate is issued (scheduled).
6. CSS Grid spec (section 6, step 1).

**Where everything is:**
- Ledger: `benchmarks/runs/`; reports: `benchmarks/reports/`.
- Editor research: `docs/architecture/014-code-editor-research.md` and `016-best-code-editor.md`.
- Grid research: `docs/architecture/015-data-grid-research.md`.
- Parity: `docs/specs/016-native-parity/`.
- Midad and Dalil handoffs: `~/Developer/ikhbat.org/handoff/`.

## Addendum, 22:30: owner's answers and Neon's review

- **Decisions:**
  - The TUI is **Harf** (decision 007).
  - Spec 017 (the data grid) is started, writing only. Neon reviews it before any building.
  - LLM research: built-in OS model against our own, in progress.
  - Re-runs: when the owner is away. **Dim the displays; don't switch them off**, because a monitor that's off can
    disappear from macOS and move windows. MonitorControl (MIT) can set external displays to 0 brightness.
- **Corrections to this report:**
  - Lawh already has East Asian width tables (`src/kit/ui/text/width.byn`) and a full UAX #9 (`bidi.byn`), so the
    TUI's "cell measurer" work is smaller than estimated.
  - **Accessibility:** Lawh's controls do have an accessibility tree, and VoiceOver reads them. The gaps named above
    are elsewhere:
    - Midad's editor draws its own text, so VoiceOver sees an empty text area (an app gap, fixed by a shared text
      view);
    - 2 items still differ from AppKit;
    - a terminal has no accessibility tree at all.
- **Neon's review** (full text in the session log), the points taken:
  - **Layout:** move splits and virtualized scrolling, and intrinsic sizing (`min()`, `max()`, `clamp()`,
    `fit-content`), ahead of full Grid. Then ship Grid as an "app-shell subset" first: explicit tracks, `fr`, `auto`,
    `minmax`, `gap`, named areas, no auto-placement corner cases. Add anchored popovers with collision flipping,
    baseline alignment and `position: sticky` to the list. A dock manager is a state-machine and serialization
    problem, not a layout one.
  - **Shared text view:** yes, but thin. Lawh owns the viewport, line cache, bidi drawing, caret and selection
    geometry, scrolling, IME and accessibility. The app owns storage (a string or a rope), folds, inlays, style spans
    and edit commands, behind an `ITextViewSource`.
  - **LLM:**
    - split the interface by capability (chat and structured output, fill-in-the-middle, embeddings), since Apple's
      model can't do fill-in-the-middle or embeddings;
    - run llama.cpp in a helper process, not in the app;
    - check Apple's Arabic quality;
    - after layout, the text view and the grid in priority.
  - **Benchmark fairness:**
    - feature-matched tiers;
    - time to frame presented, not to handler return;
    - abort, not just flag, when load1 > 2 or the front app changes;
    - log refresh rate, power and thermal state;
    - separate cold from warm runs;
    - at least 5 interleaved A/B runs, with the IQR reported.
