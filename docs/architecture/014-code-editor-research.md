# 014 — Code editor research: how Lawh gets a Monaco/Zed-class editor

2026-12-18. Measured on an M1 Max (10 cores, 64 GB), macOS 26. Everything lives in `~/Developer/extrode.com/research/editors/`
(sources in `<name>/src`, test files in `files/`, results in `bench/results/`, screenshots in `bench/shots/`). The bench
scripts are in `scripts/research/editor-bench/` (index: `scripts/INDEX.md`). `~/Developer/extrode.com/research/editors/play.sh
[file] [editor…]` opens one file in every candidate side by side.

## Verdict

Grow Midad. Write the editor in Bayān on Lawh. Port the data structures and algorithms from permissive sources, and take
the design from Zed and VS Code without taking their code. None of the candidates can be dropped in, and the one that
matters to Lawh, correct mixed Arabic/English editing, is something only Midad, VS Code/CM6 (through the browser) and
TextKit do right. Midad's buffer is already in the same class as ropey and xi-rope. What's missing sits above the buffer:
syntax, LSP, folding, IME, a minimap and diff. All of it can be built from MIT/Apache parts.

## Round 2 (2026-12-18, run `2026-12-18-r2`)

Report: `benchmarks/reports/2026-12-18-editor-r2.md`. New this round: the official Zed 1.33 release, Lapce 0.4.6,
CotEditor 7.2.1, Helix 25.07.1 (all release binaries), rhun 0.20.1 and Xcode, and Midad on Lawh's dev. Cold run
kept, then 3 warm runs (median, p95). Monaco on its own (npm at ~6 KB/s) and xi-editor (no front end built) did not
run. Six sessions measured open, typing, scrolling, find and replace, cursors, undo, memory and part of the correctness checks.

| Metric (ts-100k unless said) | Best product, number | Midad | Midad vs best |
|---|---|---|---|
| Warm open, first window | Midad 196 ms (Lapce 313, rhun 336, Zed 413) | 196 ms | best |
| Warm open, settled | Midad 499 ms (rhun 677, TextEdit 848–1762, Sublime 1329) | 499 ms | best |
| Footprint after open | Midad 19 MB (TextEdit 37, CotEditor 96, rhun 152) | 19 MB | best |
| Idle CPU | Midad, TextEdit, CotEditor 0% | 0% | tied best |
| big-200m open, footprint | see the report (partial) | 386 ms cold, 227 MB | see report |
| Typing to screen, ts-100k (median, 60 Hz display) | Midad and TextEdit 32.8 ms (VS Code 37.7, rhun 37.8, Zed 40.5, Lapce 40.8, CotEditor 42.0, Sublime 45.9, Helix in Ghostty 46.7) | 32.8 ms, p95 38.5 | tied best |
| Typing to screen, large file | Midad 32.6 ms in ts-10m (highlighted rivals: rhun 37.9, VS Code 34.7 with a 996 ms max, CotEditor 63.0, Lapce 89.1); big-200m (plain text): Midad 32.8, TextEdit 33.1, rhun 38.0, Zed 39.6, Sublime 43.9, CotEditor 411.8; VS Code's 765 is likely a probe error (report) | 32.6–32.8 ms | best; Midad doesn't highlight, so this favors it |
| Scroll fling, dropped frames in ~1.8 s at 60 Hz (ts-100k / big-200m) | Zed 0 / 1, rhun 0 / 0, CotEditor 1 / 0 (Sublime 12 / 1, VS Code 30 / 0) | 5 / 2 | close; behind Zed and rhun on the small file |
| Scrollbar drag, dropped frames | Midad and Sublime 0 / 0 (rhun 2 / 3, VS Code 35 / 8, TextEdit 88 / 87; Zed and CotEditor not measured, probe missed the thumb) | 0 / 0 | tied best |
| 904 cursors (all `items` in ts-100k), type one key: first frame | Zed 52.8 ms (904), rhun 59.8 ms (512 cursors, its cap), Midad 66.7 ms (904), Sublime 72.3 ms (904; last frame 1372 ms), VS Code 78.3 ms (904; last 862 ms), CotEditor 341.9 ms (904) | 66.7 ms, last frame the same | behind Zed by 14 ms on the first frame; Midad is the only one whose last frame is also its first (Zed and rhun repaint, so their last frame is unknown) |
| Undo ~10k edits (904 cursors × 11 keys) to the original | Midad 1 press, 76 ms; Sublime 2 presses, 248 ms (Zed and CotEditor not restored in 4 presses; VS Code interrupted) | 76 ms | best measured |
| Find `WARN` in 200 MB (Return to last frame) and replace all | Midad: find 30 ms, replace shown in the next frame, saved file verified. Verified rivals: CotEditor (1554 ms to last frame; panel says 462,689 replaced), Zed and VS Code (no `WARN` left in the bar, saved file verified; times not caught). Sublime unverified (its replace never ran in the probe; times void); TextEdit no effect seen | find 30 ms, replace within 1 frame | best measured; the only one with a time and a verified result |
| Memory after 2 min of scripted editing (ts-100k), before → after | Midad 19 → 22 MB (rhun 151 → 154, TextEdit 146 → 141, Sublime 165 → 195, CotEditor 1602 → 703, Zed 815 → 915, VS Code 3136 → 3493) | 19 → 22 MB | best, by 6× or more |
| Bidi caret, ZWJ, CRLF, IME, VoiceOver (Midad, Zed, Sublime, TextEdit, part of CotEditor and VS Code) | Bidi: visual walk in Midad, TextEdit, CotEditor (macOS native); logical in Zed and VS Code; Sublime lays Arabic out wrong (strip: `docs/assets/research/bidi-caret-walk-2026-12-18.png`). ZWJ one cluster: Midad, Zed, TextEdit, CotEditor (Sublime ⌫ splits it). CRLF kept: Midad, Zed, Sublime, CotEditor (TextEdit inserts LF for Return in a CRLF file; re-run confirmed). AX text: TextEdit (full value); not Midad, Zed or Sublime. IME (Kotoeri, `nihon` ⏎): TextEdit and CotEditor compose and commit; Sublime and VS Code compose (commit not seen); rhun has none; Zed not measured | visual walk (correct), ZWJ ok, CRLF ok, AX text area with empty value; IME marked text shows, commit not in the saved file | tied best on bidi, ZWJ, CRLF; behind TextEdit on AX and on IME commit (to confirm by hand) |

**Does "grow Midad" still hold?** Yes, on everything measured so far. Midad is best or tied best on open time,
footprint, idle CPU, typing to the screen, scrollbar drag, 200 MB find and replace (verified in the saved file; of
the rivals CotEditor, Zed and VS Code are verified, none with a time), undo of 10k edits, and memory after 2 minutes of editing
(19 → 22 MB against 141–3493 MB). It is close on fling scrolling and on the first frame with 904 cursors (66.7 ms
against Zed's 52.8 ms). Its bidi caret walk, checked by eye in session 7, is the platform's visual walk (as in
TextEdit and CotEditor), so that is not a gap. Two measured gaps: accessibility (VoiceOver gets an empty text
area from Midad, where TextEdit gives the full text) and the IME commit (Midad shows the marked kana, but the
committed text didn't reach the saved file in the one run; TextEdit and CotEditor commit). Both are Midad work, not
reasons to switch: rhun has no IME at all, and no rival but TextEdit gives VoiceOver the text. The caveat stays:
Midad does no highlighting, LSP or folding, so open, typing and memory are not like for like with Zed, rhun or VS Code.

**Still unmeasured:** IME on Zed (other apps took the front) and the commit step in Sublime and VS Code; the
correctness checks on rhun, Lapce, Xcode and most of VS Code and CotEditor; replace-all for Sublime and TextEdit, and rivals' replace times; undo to the original for Zed, CotEditor and VS Code; memory
after 10 minutes; Monaco alone and xi-editor; a highlighted Midad against highlighted rivals. rhun stays the bar for
round 3.

## Test files (`gen-files.sh`)

| File | Size | Stresses |
|---|---|---|
| `ts-100k.ts` | 100 KB | TypeScript highlighting |
| `log-10m.log` | 10 MB | open, scroll, search |
| `big-200m.txt` | 200 MB | buffer scale; `NEEDLE-AT-THE-END` on the last line for search |
| `one-line-1m.json` | 1 MB, 1 line | long-line layout |
| `bidi-ar-en.txt` | 30 KB | Arabic/Hebrew/English, digits, brackets, URL, harakat, lam-alef, RLM |
| `emoji.txt` | 50 KB | ZWJ, skin tones, flags, keycaps, VS15/16, CJK |

## Numbers

### Cold open, real windows (`open-bench.sh`)

"Window" is launch to the first on-screen window of at least 200×200. "Settled" is launch until the editor's process
tree burns less than 40 ms of CPU in a 250 ms window, three windows in a row (30 s cap). "Mem" is the summed
`footprint` of the process tree. VS Code's tree includes its GPU, renderer and extension-host helpers, and Sublime's its
plugin hosts. "Win" is the main window's title through AX, checked so each row shows the file really opened. One run per
cell. The Rust builds were paused (SIGSTOP) during the runs.

| Editor | ts-100k | log-10m | one-line-1m | bidi | emoji | big-200m |
|---|---|---|---|---|---|---|
| **Midad** (Lawh) | 199 / 537 ms, 19 MB | 190 / 523 ms, 30 MB | **crash** (see below) | 186 / 534 ms, 20 MB | 183 / 507 ms, 21 MB | 386 / 706 ms, 228 MB |
| **Zed** (Zed Mini.app 0.80, local build) | 354 / 1040 ms, 425 MB | 326 / 1393 ms, 431 MB | 331 / **>30 s busy**, 374 MB | 375 / 1009 ms, 415 MB | 320 / 975 ms, 582 MB | 366 / 10.7 s, **2374 MB** |
| **VS Code** 1.147 (Monaco core) | 670 / 9349 ms, 1919 MB | 635 / 11094 ms, 1957 MB | 588 / 10774 ms, 1781 MB | 561 / 9354 ms, 1768 MB | 629 / 9423 ms, 1784 MB | 587 / 9835 ms, 2020 MB |
| **Sublime Text** 4215 | 576 / 1389 ms, 309 MB | 513 / 1340 ms, 356 MB | 521 / 1331 ms, 371 MB | 550 / 1362 ms, 324 MB | 545 / 1327 ms, 335 MB | 468 / 6066 ms, 780 MB |
| **TextEdit** (TextKit 2) | 651 / 2358 ms, 29 MB | 426 / 741 ms, 40 MB | 875 / 6417 ms, 207 MB (peak 724) | 456 / 1826 ms, 33 MB | 488 / 1832 ms, 35 MB | 1237 / 1670 ms, 230 MB |

VS Code's "settled" times measure Electron's startup churn (extension host, file watcher, telemetry), not the editor.
It never drops below 40 ms per 250 ms for long, even with `--disable-extensions`. Its window shows at about 600 ms and
the text a moment later. Zed's 200 MB open costs 2.4 GB, roughly 12× the file. Midad's costs 228 MB, about 1.1×.

### Editor core, headless

`rope-bench.sh` (Rust, `--release`): the same workload on ropey 1.6 (Helix) and xi-rope (xi/Lapce). Midad's figures
come from its own `scripts/bench.sh` on a 100 MB file, so its numbers are for half the size.

| Buffer | File | Build | 10k random inserts | 100k line→offset | Scan for needle | Snapshot clone | RSS |
|---|---|---|---|---|---|---|---|
| ropey (MIT) | 200 MB | 212 ms | 34 ms | 221 ms | 21 ms | <1 µs | 238 MB |
| xi-rope (Apache-2.0) | 200 MB | 133 ms | 76 ms | 79 ms | 23 ms | <1 µs | 247 MB |
| ropey | 10 MB | 3.9 ms | 6.3 ms | 68 ms | 1.9 ms | <1 µs | 18 MB |
| xi-rope | 10 MB | 5.2 ms | 47 ms | 26 ms | 3.3 ms | <1 µs | 24 MB |
| **Midad rope** (Bayān) | 100 MB | 106 ms | 57 ms | 276 ms (100k conversions *and back*) | — | — | — |
| CM6 `Text` (in Chromium) | 200 MB | 183 ms to first frame | — | — | 93 ms | — | 281 MB JS heap |

Midad's bench also reports, all within budget: keystroke p99 (edit plus 16 queries) 0.04 ms, delete-all 79 ms, undo
97 ms, a 4 MB paste 4.1 ms, a key in a wrapped 2 KB paragraph 3.5 ms worst, and an 8000-word row 22 ms.

### CodeMirror 6, in a headed Chromium (`web-bench.mjs`)

| File | Open → 2nd frame | Search | Full TS parse | Type → next frame p50/p95 | 1000 cursors + type | Scroll frame p50/p99 (frames > 20 ms of 300) | JS heap |
|---|---|---|---|---|---|---|---|
| ts-100k | 34 ms | 0.7 ms | 42 ms | 16.7 / 17.2 ms | 124 ms | 16.7 / 20.6 ms (4) | 13 MB |
| log-10m | 27 ms | 5.8 ms | — | 16.7 / 17.5 ms | 97 ms | 16.7 / 18.0 ms (0) | 23 MB |
| one-line-1m | 23 ms | 0.1 ms | — | 16.6 / 17.4 ms | 18 ms | 16.7 / 17.6 ms (1) | 18 MB |
| bidi | 30 ms | 0.3 ms | — | 16.7 / 17.4 ms | 36 ms | 16.7 / 17.7 ms (0) | 7 MB |
| emoji | 60 ms | 0.3 ms | — | 16.7 / 17.3 ms | 53 ms | 16.7 / 17.8 ms (0) | 7 MB |
| big-200m | 183 ms | 93 ms | — | 16.7 / 17.6 ms | 101 ms | 16.7 / 23.0 ms (8) | 281 MB |

Typing is timed from the dispatch to the next `requestAnimationFrame`, so 16.7 ms means "drawn in the next 60 Hz
frame". That is the floor for the method, not latency to glass.

### Bidi (`bidi-shots.sh`, judged by eye from `bench/shots/`)

| Editor | Arabic joined | Run order (UBA) | Caret |
|---|---|---|---|
| Midad | yes | correct | **visual** (its purpose) |
| VS Code / Monaco | yes | correct (browser) | logical |
| CM6 | yes | correct (browser) | visual movement supported (`EditorView.moveByChar` respects bidi) |
| TextEdit / TextKit 2 | yes | correct | visual, the platform reference |
| Zed | yes, within a run | **wrong**: Arabic words laid out left to right in logical order (`السعر هو` shows unreversed) | logical |
| Sublime Text | **no**, letters isolated and reversed | wrong | logical |
| Helix, Lapce | terminal / no UBA reordering (known upstream gaps) | wrong | logical |

### What was not measured, and why

- **Typing latency to glass, for the native apps.** No pixel probe was written in the time box. What was measured:
  Lawh's own `scripts/driver-latency-macos.sh` (real posted input, event `timestamp` to frame commit) on a Lawh text
  field gives **key median 2.6 ms, p95 11.6 ms, max 15 ms** (n=30). Midad's keystroke work is 0.04 ms p99, so a
  Midad keystroke is bounded by the same commit path. Published
  numbers (Zed, Sublime: about 1 frame; VS Code: 1–2 frames) aren't repeated here as measurements.
  Next step: a CGEvent poster plus a ScreenCaptureKit probe on a 20×20 region at the caret.
- **Scroll frame times, for the native apps.** Use `xctrace record --template 'Animation Hitches' --attach <pid>`. There
  was no time for it here. CM6 was measured above.
- **Monaco on its own.** The npm registry ran at about 5 KB/s on 2026-12-18, so `monaco-editor` (20 MB) never arrived.
  VS Code is used as Monaco's stand-in: same piece tree, tokenizer and view model.
- **Zed from source, Helix and Lapce.** Cloned. The builds run in the background (`logs/*build*.log`) and `play.sh`
  picks them up once they finish. The installed Zed Mini (a local, unsigned build of Zed) was benchmarked instead.

## Features

| | LSP | Tree-sitter | Folding | Minimap | Diff view | IME | Accessibility |
|---|---|---|---|---|---|---|---|
| VS Code | yes | no, TextMate grammars | yes | yes | yes, inline and side by side | yes (hidden textarea) | best (screen-reader mode) |
| Monaco on its own | via monaco-languageclient | no | yes | yes | yes | yes | good |
| Zed | yes | yes | yes | yes | yes, git hunks and multibuffer | yes | weak (little of the editor in AX) |
| CM6 | community extension | no, Lezer | yes | community extension | `@codemirror/merge` | yes (contenteditable) | good |
| Lapce | yes | yes | partial | no | basic | yes | weak |
| Helix | yes | yes | no | no | gutter only | the terminal's | the terminal's |
| xi-editor | plugin, experimental | no (syntect) | no | no | no | front end's | front end's |
| Sublime | via package | no (sublime-syntax) | yes | yes | gutter (Merge is separate) | yes | weak |
| TextKit 2 | no | no | no | no | no | best | best |
| **Midad** | no | no | no | no | no | **no** (Lawh has no marked text) | Lawh AX tree exists |

## Candidates

License per component, from each repo's `Cargo.toml`, `LICENSE*` and `package.json`.

### Monaco / VS Code editor core

- License: MIT throughout `src/vs/editor` (piece tree, tokenization, view model, diff), so all of it can be ported.
- Pros: the reference for features and accessibility. The piece tree (`src/vs/editor/common/model/pieceTreeTextBuffer/`)
  is a red-black tree over append-only buffers: cheap loads, cheap undo snapshots. Its `diff` (`src/vs/base/common/diff/`)
  and `linesDiffComputer` are clean and easy to port. Its view model (wrapping, folding, decorations) is a good model of
  layering.
- Cons: tied to the DOM: rendering, IME and bidi all come from the browser. Startup and memory are Electron's (about
  1.8 GB in the tree). Tokenization is TextMate regex, which is slow and imprecise next to tree-sitter.
- Porting to Bayān: the piece tree is about 2k lines of TS, roughly 1–2 weeks, and Midad's rope already covers it.
  The diff algorithm is about 1 week. The view model's ideas are design work, not a port.

### Zed (rope/sum_tree, gpui, tree-sitter, multibuffer)

- License: **mixed.** The `editor`, `rope`, `text`, `multi_buffer`, `language`, `lsp` and `buffer_diff` crates are
  **GPL-3.0-or-later**, so none of them can be ported. `sum_tree` (now `gpui_sum_tree` in the gpui repo) and `gpui`
  are **Apache-2.0**. Tree-sitter is MIT.
- Pros: the fastest editor in the set on normal files (window in about 330 ms). Its design is the right one:
  a `SumTree` (B+ tree with monoid summaries) under a rope, *and* under the display map stack (inlays, folds, tabs,
  wraps, blocks), *and* under the multibuffer excerpts. Tree-sitter gives syntax, outline and text objects. The
  multibuffer makes search results, diagnostics and diffs editable in place.
- Cons: a 1 MB single line kept it busy for more than 30 s. 200 MB cost 2.4 GB and 10.7 s. Bidi is wrong. Little
  of the editor reaches accessibility. You can't use the editor without the GPL crates.
- Porting to Bayān: `sum_tree` is Apache and about 3k lines, roughly 2 weeks, and it's the one Zed piece worth
  porting literally. The display-map layering and multibuffer are design to rewrite. gpui isn't needed: Lawh is
  the UI layer.

### CodeMirror 6

- License: MIT (all `@codemirror/*` and Lezer).
- Pros: the best design in the set to copy. State is immutable, every change is a transaction, and extensions are
  facets. Its `Text` is a B-tree of line chunks, simple and fast: 200 MB to first frame in 183 ms. Viewport-only
  rendering, incremental Lezer parsing with time slicing (a full 100 KB TS parse takes 42 ms), and bidi with visual
  caret movement done properly. A thousand cursors plus a keystroke take about 100 ms on 10 MB.
- Cons: a browser component. Its LSP is community-maintained. Lezer isn't tree-sitter, though there are Lezer
  grammars for every major language.
- Porting to Bayān: the transaction/facet architecture is design. `Text` is about 600 lines, a few days, but Midad
  already has a rope. Lezer's LR runtime is about 2k lines and a candidate *instead of* tree-sitter, because it's pure
  code with no C. That's worth an experiment.

### Lapce / Floem

- License: Apache-2.0 (Lapce, Floem). It uses xi-rope (Apache) and tree-sitter.
- Pros: shows a whole Rust editor built from permissive parts: LSP, tree-sitter, a remote-dev split, and plugins over WASI.
- Cons: still pre-1.0 and slow-moving. Floem is a gpui/Druid-style UI that Lawh replaces. Bidi and accessibility are weak.
- Porting: its LSP client glue (`lapce-proxy`) is the useful reference, about 2 weeks as design. Not worth porting
  whole.

### Helix core

- License: **MPL-2.0**. That's file-level copyleft: a ported file has to stay MPL, so treat it as don't-port, design
  only. Ropey is MIT.
- Pros: `helix-core` is a compact model of selections-first editing (`Selection`/`Range`, `Transaction`/`ChangeSet`), plus
  tree-sitter text objects, indent queries and syntax-aware motions. ropey measured fastest on random inserts (34 ms
  for 10k on 200 MB).
- Cons: a terminal UI, no folding, no minimap, no bidi.
- Porting: ropey (MIT) could be ported, but Midad's rope is already in its class. Copy `ChangeSet` composition and
  the tree-sitter query layout (`runtime/queries/*/highlights.scm` are MPL too, so write our own or take the MIT
  originals from the grammar repos).

### xi-editor

- License: Apache-2.0. Archived in 2020.
- Pros: the ideas. A rope with generic metrics (`xi-rope`: fastest line lookup here, 79 ms for 100k on 200 MB), the
  core and front end as separate processes, an async-everything plugin protocol, CRDT-based edits, and Raph Levien's
  write-ups on why each choice did or didn't pay.
- Cons: the separate processes and the CRDT were judged too complex by the authors themselves. No tree-sitter.
- Porting: `rope/src/tree.rs` plus `breaks.rs` (the metrics tree) is about 1.5k lines. Read it next to `sum_tree`.

### Sublime Text (closed reference)

- Fast, small, and its minimap and multi-cursor UX are the standard. Opened 200 MB in 6 s with 780 MB. Arabic is
  broken: unjoined, reversed letters. Copy its UX (⌘D, column selection, goto-anything, minimap). Midad already
  copies the keys.

### NSTextView / TextKit 2

- License: the platform's.
- Pros: the reference for IME, accessibility, bidi and spelling. 200 MB opens in 1.7 s with 230 MB.
- Cons: a 1 MB line took 6.4 s and peaked at 724 MB. No code features. macOS only, while Lawh also targets Linux. Using
  it would mean giving up Lawh's own text stack.
- Use: as the oracle. `scripts/coretext-compare.sh` already compares Lawh's layout with CoreText. Do the same for caret
  and IME behavior.

### Midad (grow it)

- License: ours.
- Pros: the fastest window in the set (about 190 ms) and the smallest (19–30 MB on normal files, 228 MB for 200 MB).
  Visual bidi caret, find and regex, multi-cursor, soft wrap, hot exit. Its rope is on par with ropey and xi-rope.
- Cons: **crashes on a 1 MB single line**: `panic: kit.platform.shapeRun: no typesetter at appkit.byn:849`. That's the
  CoreText limit of about 10k UTF-16 units (`docs/lessons/for-ai.md`). Midad's pinned Lawh predates the fix: Lawh's
  HEAD already shapes long text in `shapeChunk` pieces (`src/kit/platform/macos/appkit.byn:1022`). It also has no
  syntax, LSP, folding, IME, minimap or diff.
- Cost: everything above the buffer, roughly 4–6 months for one engineer (plan below).

### Hybrid "Zed + Monaco"

That's the recommendation below, limited to permissive parts: Zed's *architecture* (sum-tree layering,
multibuffer), with code taken only from `sum_tree` (Apache). Monaco's *code* where it's MIT and self-contained
(diff, piece-tree ideas, bracket-pair colorization, the folding model). Tree-sitter's C runtime (MIT) behind
Bayān FFI, or Lezer ported.

## Recommendation

| Build ourselves (Bayān, on Lawh) | Port (permissive sources) | Copy as design only |
|---|---|---|
| Display map stack (fold → tab → wrap → block) over Lawh's shaping | `sum_tree` (Zed/gpui, Apache): one generic summarized B+ tree for the rope, display map, decorations and excerpts | Zed: the display-map layering, multibuffer, project-wide search into a multibuffer |
| Visual-order bidi caret and selection (exists) | VS Code diff (`src/vs/base/common/diff`, `linesDiffComputer`, MIT) | CM6: immutable state, transactions, facet extensions, viewport-only rendering, time-sliced parsing |
| IME (marked text) in Lawh's macOS and Linux hosts | Tree-sitter runtime (MIT) through FFI, *or* Lezer's LR runtime (MIT) ported | Helix: selection-first `ChangeSet` composition, tree-sitter text objects |
| LSP client (JSON-RPC over stdio) | VS Code bracket-pair colorization (an AST over the piece tree, MIT) | Monaco: decorations API, minimap rendering, accessibility mode |
| Minimap and gutter as Lawh views | xi-rope metrics (Apache), if Midad's rope needs more metrics | Sublime: multi-cursor UX, goto-anything |

**Never port:** anything from Zed's `editor`, `rope`, `text`, `multi_buffer`, `language`, `lsp` or `buffer_diff`
(GPL-3), or from Helix (MPL-2.0).

## Phased plan

0. **Make what exists unbreakable** (1–2 weeks). Move Midad's Lawh pin past the chunked `shapeRun`. Add a long-line test (1 MB, 10 MB) to Midad's bench. Get Zed under 30 s here as the bar to
   beat. Add IME (marked text) to Lawh's macOS host. Without IME no CJK user and no dead-key user can type.
1. **Sum tree** (2–3 weeks). Port `sum_tree` to Bayān as a generic `SumTree<Item, Summary>`. Re-base Midad's rope on it
   only if the port measures as fast as the current rope (106 ms open and 57 ms for 10k inserts on 100 MB).
   Otherwise keep the rope and use the sum tree for decorations and the display map.
2. **Syntax** (4–6 weeks). Spike both tree-sitter over FFI and a Lezer port on `ts-100k.ts`, aiming for a full parse
   under 50 ms (CM6 manages 42 ms) and an edit under 1 ms incremental. Keep the winner. Then highlighting, bracket matching,
   indentation and folding from the tree.
3. **Display map and folding** (3–4 weeks): fold, tab, wrap and block layers, each a sum tree over the one below.
4. **LSP** (4 weeks): client, diagnostics as decorations, completion, hover, go-to-definition.
5. **Multibuffer, diff, minimap** (6 weeks): excerpts over buffers, a diff view using the ported VS Code diff, and a minimap.
6. **Accessibility pass**: line-level AX text with ranges, VoiceOver's caret and selection, checked against TextKit.

**First concrete step:** ask Midad (on the coordination board) to move its Lawh pin to a commit with the chunked
`shapeRun` (`src/kit/platform/macos/appkit.byn:1022`). Then `FILES=one-line-1m.json open-bench.sh midad` must open
the file, where today it panics. Add that file to Midad's `scripts/bench.sh`. The next Lawh task after that is IME
(marked text) in the macOS host.

## Reproduce

```
scripts/research/editor-bench/gen-files.sh                     # test files
swiftc -O scripts/research/editor-bench/winwait.swift -o ~/Developer/extrode.com/research/editors/bench/bin/winwait
scripts/research/editor-bench/open-bench.sh midad zed vscode sublime textedit
scripts/research/editor-bench/rope-bench.sh                     # ropey vs xi-rope
NODE_PATH=<node_modules with @codemirror/*> scripts/research/editor-bench/web-build.sh
PW=<node_modules>/playwright-core node scripts/research/editor-bench/web-bench.mjs
scripts/research/editor-bench/bidi-shots.sh
scripts/research/editor-bench/play.sh --install                 # then ~/Developer/extrode.com/research/editors/play.sh <file>
(cd ~/Developer/extrode.com/midad && scripts/bench.sh)          # Midad's buffer bench
```

Caveats: each cell is one run. The machine was loaded (load average around 40 while the Rust builds ran, paused during
the GUI runs). Footprint figures are the whole process tree. VS Code had unsaved typing in two research files
(`et` in `bidi-ar-en.txt` and `ts-100k.ts`) from an unknown source during the shots. It doesn't affect the numbers.
