# 017 — Editor intelligence: word completion, syntax, LSP, local models, and fair benchmarks

Midad's round-2 wins on memory and typing (`benchmarks/reports/2026-12-18-editor-r2.md`) were taken with Midad doing
no highlighting, no completion and no language server, against rivals that do some of all three. This note says how
the rivals do that work, what it costs them, what it would cost Midad (measured headlessly), how Midad should build
it, and how to benchmark fairly. Companions: 014 (editor research), 016 (what makes the best editor; milestones
M3 and M5 are refined here).

Sources read: VS Code `src` at `900068fe` (MIT), Zed at `11f973c` (GPL-3, read only, nothing copied), Helix at
`ffcec2e` (MPL-2.0), all under `~/Developer/extrode.com/research/editors/`; Sublime Text 4215's `Default.sublime-package`
(closed; settings only); Bayān `v0.5.6` (`~/Developer/ikhbat.org/bayan`); Midad `41eeb3c` and the status-bar branch
at `/tmp/midad-statusbar` (`8749fd5`). Paths below are relative to each tree.

## 1. How the rivals do it

### VS Code

| Feature | How | Where |
|---|---|---|
| Word suggestions | **Per request, no index.** The completion provider sends the model URIs to the editor web worker; the worker walks every word of each model with the language's word regex into a `Set`, skips numbers and the word at the caret, and stops at **10 000** unique words. Ranking is the suggest widget's fuzzy score plus `wordDistance` | `src/vs/editor/browser/services/editorWorkerService.ts:304-360`, `src/vs/editor/common/services/editorWebWorker.ts:563-588` |
| Which documents | Default `offWithInlineSuggestions` (on unless an inline-completion provider exists); `currentDocument`, `matchingDocuments` (same language), `allDocuments` | `src/vs/editor/common/config/editorConfigurationSchema.ts:67-79` |
| Worker copy | Every model the worker uses is mirrored into it: a **second copy of the text** in the worker heap, kept in sync by edit events. Models over **50 MB** are never synced, so they get no word suggestions | `textModel.ts:188,368`; `canSyncModel`, `editorWorkerService.ts:50` |
| Syntax | TextMate grammars (vscode-textmate + Oniguruma WASM), **in a web worker** by default (`editor.experimental.asyncTokenization: true`), line by line with saved line states. Lines over **20 000** chars are not tokenized | `editorConfigurationSchema.ts:95-98,108-111`; `src/vs/workbench/services/textMate/browser/backgroundTokenization/` |
| Large files | Over **20 MB or 300k lines**: no tokenization, no syntax features ("large file optimizations"). Over 256 M chars: no heap-heavy operations | `textModel.ts:189-191,336-346` |
| Semantic tokens | From the language server, layered over TextMate (`editor.semanticHighlighting.enabled: configuredByTheme`) | `editorConfigurationSchema.ts:80-88`; 016 |
| Language servers | In the extension host (a Node process); TypeScript's is the built-in `typescript-language-features`, which runs `tsserver` (default heap cap 3072 MB) | `extensions/typescript-language-features/package.json:2563-2566` |
| `--disable-extensions` | **Disables user extensions only; built-ins stay on**, TypeScript included | `src/vs/workbench/services/extensionManagement/browser/extensionEnablementService.ts:523-525` |

### Sublime Text 4215 (closed; from its default settings)

- Buffer word completion is on (`auto_complete: true`), after `auto_complete_delay: 50` ms, and only in files up to
  `auto_complete_size_limit: 4194304` (4 MB). `auto_complete_use_index: true` adds words and symbols from the project
  index (`Preferences.sublime-settings:398-434`).
- Project symbol index: `index_files: true` parses every file in the sidebar with syntax definitions on
  `index_workers: 0` (one per core) background threads, excluding `.gitignore`d files and `*.log`
  (`:886-907`). It feeds Goto Definition and Goto Symbol in Project. A lone file (the bench's case) has no sidebar
  folder, so no project index ran in round 2.
- Syntax: its own sublime-syntax regex engine, incremental per line. No syntax detection above
  `syntax_detection_size_limit` 16 MiB (`:469`). LSP only through the third-party LSP package (not installed).
- Word separators: `./\()"'-:,.;<>~!@#$%^&*|+=[]{}`~?` (`:56`).

### Zed (GPL-3; read, not copied)

- Words: **per request, no index**, on a background thread over a buffer snapshot, scanning **±5 000 rows** around
  the caret into a `BTreeMap` (`crates/editor/src/completions.rs:415-428,489-503`;
  `crates/language/src/buffer.rs:5443`). Default `completions.words: "fallback"`: words only when the language
  server errors or times out; `words_min_length: 3` (`assets/settings/default.json:2445-2459`).
- Syntax: tree-sitter for highlighting, indentation, folding, outline, brackets and text objects, through queries.
  Parse is synchronous for at most **1 ms** per edit, then continues in the background
  (`crates/language/src/buffer.rs:1159-1162`); queries run on at most 16 KB at a time
  (`crates/language/src/syntax_map.rs:30`).
- LSP: several servers per buffer, downloaded on first use of a language (needs a network and Node for many).

### Helix (MPL-2.0)

- Has a real **incremental word index**: `HashMap<Word, u32>` counts over every open buffer, behind an
  `Arc<RwLock<…>>`, updated by a background task from document change events, debounced **1 s**, re-scanning only
  ±50 chars around each change; words of 3–50 graphemes (`helix-view/src/handlers/word_index.rs:1-4,100,164-179,
  217,415-430`). Word completion is on, triggered after **7** characters (`helix-view/src/editor.rs:1143-1147`).
- Syntax: tree-sitter (`helix-core/src/syntax`), queries per language. LSP built in, one client per server.

### What their measured memory is made of

Round-2 footprints (`2026-12-18-r2`, process tree, warm median):

| Editor | ts-100k | big-200m | one-line-1m | Reading |
|---|---|---|---|---|
| VS Code | 1413 MB | 1120 MB | 1155 MB | big-200m has **no** tokenization (>20 MB), **no** worker sync or word suggestions (>50 MB) and no tsserver, but holds 200 MB of text: about **900 MB is Electron + workbench + extension host**, whatever the file. ts-100k holds 0.1 MB of text, so the **≈ 500 MB difference is the language layer**: tsserver's Node process, the TextMate worker, the word-suggest worker's copy and semantic tokens |
| Zed | 237 MB | 723 MB | 258 MB | big-200m minus 200 MB text ≈ 520 MB is rope, line index and display map overhead on a plain file (no grammar for `.txt`). ts-100k at 237 MB includes tree-sitter TypeScript; whether its TS server was downloaded and running in the fresh profile was not recorded |
| Sublime | 337 MB | 855 MB | 335 MB | ts-100k includes the syntax engine and the plugin hosts (Python); big-200m has no syntax (>16 MB) and no autocomplete (>4 MB) |
| Midad | 19 MB | 227 MB | 321 MB | no syntax, no completion, no LSP |

So for VS Code, most of the gap to Midad is runtime (Electron ≈ 900 MB floor), not intelligence: a full Midad would
still be far below it. For Sublime and Zed the gap is mostly runtime and their own structures, with syntax a smaller
part (a tree-sitter tree for 100 KB of TS is a few MB). The one rival number that is largely intelligence is VS Code's
≈ 500 MB on ts-100k, and that is a separate server process Midad would also spawn (section 3.3).

## 2. Midad-side costs, measured

`scripts/research/editor-bench/word-index.sh` builds `word-index/word-index.c` (`cc -O2`) and runs it on the research
files. The C models the layout a Bayān port would use: one byte arena of unique words and an open-addressing table of
16-byte slots (offset, length, hash, count). Words are runs of non-separators, VS Code's default separators. An edit
types one letter into a random line; its cost is removing the old line's words and adding the new line's. Run
`2026-12-18T22:04-word-index`, load 4.3, median of 3 runs; rows are in `benchmarks/runs/2026-12-18-editor.jsonl`.

| File | Size | Unique words | Build | Index (table + arena) | Footprint grown | Edit p50 / p95 | Prefix scan, all words |
|---|---|---|---|---|---|---|---|
| ts-100k.ts | 0.1 MB | 1 095 | 0.2 ms | 0.04 MB | 0.1 MB | 0.25 / 0.42 µs | 0.013 ms |
| log-10m.log | 10 MB | 154 522 | 37.5 ms | 5.4 MB | 9.5 MB | 0.75 / 1.04 µs | 0.67 ms |
| big-200m.txt | 200 MB | 1 949 865 | 921 ms | 85.6 MB | 167 MB | 1.00 / 1.46 µs | 14.7 ms |

(ts-10m.ts, 100 copies of ts-100k: 1 095 words, 19 ms build.)

Reading:
- **Edits are free** (≈ 1 µs against a 3.5 ms keystroke budget). Building is not: 0.9 s on 200 MB must run off the UI
  fiber and in slices. Logs are the worst case (random ids: 1 unique word per 108 bytes).
- **Memory** is 0.4× the file on logs (8.6% for the struct alone with doubling slack, footprint peak 0.8× on 200 MB).
  Rivals spend none on big files: Sublime stops at 4 MB, VS Code at 50 MB, Zed scans ±5 000 rows. Midad should cap the
  same way (below), so a "full" Midad on big-200m adds ≈ 0 MB.
- **A full scan per request** is cheap below 10 MB (0.7 ms) and too slow at 2 M words (15 ms, a frame). Above a
  threshold the query wants a sorted prefix index or the Zed window.

**Midad's `WordTally` cannot feed completions.** It counts words, it does not know them: `wordCount` returns an
`i64` (`midad/src/editor/word-count.byn:63`) and `WordTally` keeps `revision, ranges, count` and is off above 1 MB
(`:100-110`). The status-bar branch makes it incremental: counts per ~16 KB piece cut at line starts, re-counting the
pieces `Buffer.touchedFrom` marks (`/tmp/midad-statusbar/src/editor/word-count.byn:99-120,169-233`). Reuse two things:
its UAX #29 word rule (`isCommonLetter`, `isBreakAfterLetter`, `:30-62`), so completion and the status bar agree on
what a word is in Arabic, and `touchedFrom`/`touchedUntil` as the invalidation range. The index itself is new.

## 3. Design for Midad

### 3.1 Word completion

- **Index:** per buffer, the C bench's layout in Bayān: a `List<u8>` arena plus a `List<i64>` open-addressing table
  (hash, offset|length, count), a zero count kept as a free slot to reuse. No `string` per word: Bayān 0.5.6 never
  frees a string or list made at run time (`docs/lessons/for-ai.md`, 2026-12-18 entry on `Rope.bytes`). Words of
  2–64 bytes; word rule from `word-count.byn`; numbers skipped (VS Code does).
- **Updates:** before an edit, take the words of the touched lines (old text); after it, the new lines' words; apply
  the difference. ≈ 1 µs, so inline on the UI fiber. No debounce needed (Helix debounces 1 s because it diffs ropes).
- **Build:** at open, on a compute worker over a rope snapshot (needs 016 M1 snapshots; until then, copy the bytes
  in 1 MB slices on the UI fiber between frames). Files over **16 MB**: no index; the request scans ±5 000 lines
  around the caret (Zed's bound), which on log lines is ≈ 0.5 MB, < 1 ms.
- **Ranking:** prefix filter first (bytes, case-folded ASCII), then fuzzy score (Lawh's palette matcher, 016 M6),
  then, on ties: proximity to the caret (nearest occurrence line, VS Code's `wordDistance`), then count, then
  recency (words typed this session). Show after 2 typed chars (VS Code shows from 1, Zed 3, Helix 7); cap 50 shown.
- **Multi-file:** one index per open buffer; a query merges same-language buffers (VS Code's default
  `matchingDocuments`), the active one first. Project files that are not open come from the symbol index (3.2), not
  the word index (Sublime's split).
- **Query cost target:** prefix query ≤ 1 ms on log-10m (measured 0.67 ms with a full scan; add a sorted array of
  slot ids, rebuilt off-thread, if a file goes past 2 M words).

### 3.2 Syntax: tree-sitter vs Lezer vs our own

| | tree-sitter (C, MIT) via `extern c` | Lezer (MIT) ported to Bayān | Own |
|---|---|---|---|
| Grammars | ~300 maintained, and the query files (highlights, indents, folds, locals, textobjects) from Helix, Neovim and Zed | ~40 official; port each grammar's generated tables | none |
| Incremental | yes, `ts_tree_edit` + reparse, error-tolerant | yes (fragment reuse) | to build |
| Cost to Midad | FFI only: link `libtree-sitter` and one static lib per grammar with `@link` (Bayān spec §18: `@link("lib")`, no C sources in a package, so build the libs with a script) | port the LR runtime (~4k lines of TS) and a table loader | years |
| Speed (014) | Zed: 1 ms sync budget | 42 ms full parse of 100 KB TS (CM6, measured) | — |
| Risk | C in-process: a grammar bug can crash Midad; trees are not Bayān values (copy captures out) | slower; fewer grammars | — |

**Choose tree-sitter.** One grammar gives highlighting (`highlights.scm`), folding (`folds.scm`), outline and symbols
(`tags.scm`/`locals.scm`), indentation (`indents.scm`, Helix's format) and structural selection. Run the parser on a
compute worker (`scope(workers: .compute)`, which Bayān has had since 0.5.3, `CHANGELOG.md` 0.5.3 entry) over a
snapshot; the UI keeps the last tree's highlights for unchanged rows and interpolates edits (Zed). Highlight
captures are queried only for visible rows plus a margin, 16 KB at a time (Zed's `MAX_BYTES_TO_QUERY`). Files over
16 MB, or lines over 20 000 bytes, get no parse (VS Code's and Sublime's limits). Symbols for files not open: a
project index on `index_workers` compute workers running `tags.scm` per file, stored as (name, kind, file, line) in
one arena; it also feeds `@symbol` goto (016 M6).

### 3.3 LSP client

JSON-RPC 2.0 over the server's stdin/stdout with `Content-Length` framing. What Bayān 0.5.6 has, and lacks:

| Need | Bayān 0.5.6 | Verdict |
|---|---|---|
| Spawn a server | `Io.start(program, args:, directory:, env:)` → `unique Child`; `takeStdin/takeStdout/takeStderr`; drop kills the process tree (spec §13.7) | **have** |
| Non-blocking reads | `ChildReader.read(to:)`, `readLine(max:)` park the fiber, not the thread (§13.7, §15.1) | **have** |
| Fibers | `scope { spawn … }` on the UI worker (phase 1) | **have**; Lawh's `UiLoop.next` yields to them every turn (`src/kit/ui/run/loop.byn:86,96`) |
| Wake the UI when the server replies | The UI thread blocks in AppKit's event wait. A parked reader fiber runs only when that wait ends: an event, or its **0.1 s** bound (`src/kit/platform/macos/waker.byn:1-2`). Lawh's `MacWaker` can end it at once, but only from another thread | **gap**: reader fibers cannot be placed on a second I/O worker (spec §13.1: "until then I/O workers past the first stay idle"), and a `.compute` child cannot suspend (`src/kit/ui/run/task.byn:274-276`), so it cannot park on a pipe |
| JSON | `lib/std/json` | **have**; check its speed on a 1 MB completion list |
| Freeing per-message strings | not freed (lesson above) | **gap**: every LSP message leaks unless parsed into reused buffers |
| Threads for a parse | `scope(workers: .compute)` | **have** (no suspend inside) |

Workable today: the reader fiber on the UI worker, with the 0.1 s wait bound lowered to ~8 ms while a request is
outstanding (`p.wakeIn`, `loop.byn:87`). Right fix: Bayān lets an I/O fiber run on a second worker (or exposes a
child's pipe fd so the host's `CFRunLoop` can watch it), and the reader calls `MacWaker.wake()`.

Features, in order of use: `didOpen`/`didChange` with **incremental sync** (ranges in UTF-16, which the rope already
sums, `src/buffer/rope.byn:1-27`), `publishDiagnostics` (gutter + squiggle + list), `completion` (+ `resolve`), `hover`,
`signatureHelp`, `definition`, `references`, `rename` (`prepareRename`, then a `WorkspaceEdit` applied as one undo
group), `semanticTokens/full/delta`, `inlayHint`, `formatting`. Requests are versioned: a reply for an older buffer
revision is dropped. Completion merges server items with word items (words below, Zed's `fallback` when the server
answers).

### 3.4 Where a small local LLM helps, and where it must not

Helps (all off the typing path, all optional):
- **Fill-in-the-middle** ghost text after a pause (≥ 300 ms idle), from a local model (1–3 B params, Q4: ~1–2 GB
  RAM, in its own process like a language server).
- **Re-ranking** server and word items by the surrounding code, only reordering items the server returned.
- **Explain** a selection, **commit messages** from the staged diff, **regex from words** ("dates like 2026-12-18" →
  regex shown for review before Find uses it).

Must not replace the language server: **types, members, signatures, definitions, references, renames and
diagnostics come from the LSP**. A model may reorder or phrase them; it never invents an item the server did not
give, and a rename never comes from a model.

### 3.5 Budgets

| Piece | Memory | Latency |
|---|---|---|
| Word index | ≤ 0.5× file up to 16 MB (log-10m: 5.4 MB); 0 above | edit ≤ 5 µs on the UI fiber; build off-thread, 10 MB ≤ 50 ms; query ≤ 1 ms |
| Syntax tree + highlights | ≤ 10× file up to 16 MB (tree-sitter trees, Helix/Zed experience; measure in M3); 0 above | sync parse ≤ 1 ms per edit (Zed); visible rows highlighted in the first frame |
| Project symbol index | ≤ 50 MB for 100k files | off-thread; goto list within one frame |
| LSP client (Midad side) | ≤ 10 MB besides the server | typing latency with a server = without (016 M5); list drawn ≤ 50 ms after the reply |
| Language server | the server's own (tsserver 300–500 MB is typical); count it separately, as for rivals | — |
| Local LLM | separate process, opt-in, 1–2 GB | never on a keystroke |

A fully featured Midad on ts-100k: 19 MB + index 0.04 + tree ~1–2 MB + client ~10 MB ≈ **35 MB in-process**, plus the
server process. On big-200m: unchanged (227 MB), as every rival also turns these features off there.

## 4. Fair benchmark plan

**Tier "bare":** syntax, completion and language servers off, where the editor allows it. Settings to record per row:

| Editor | Settings |
|---|---|
| VS Code | `--disable-extensions` **and** `--disable-extension vscode.typescript-language-features` (built-ins are not disabled by the first flag), `editor.wordBasedSuggestions: off`, `editor.quickSuggestions: off`, `editor.semanticHighlighting.enabled: false`, `files.associations: {"*": "plaintext"}` (no TextMate), `editor.experimental.asyncTokenization: false` |
| Zed | `languages`→all `"language_servers": []`, `completions.words: "disabled"`, `show_completions_on_input: false`, `file_types` map `*.ts`/`*.json` to `Plain Text` |
| Sublime | `auto_complete: false`, `index_files: false`, syntax forced to Plain Text (`.sublime-settings` per extension) |
| Helix | `editor.lsp.enable: false`, `word-completion.enable: false`, `--config` with `language = text` overrides |
| CotEditor, TextEdit, Lapce, rhun, Xcode | plain-text mode where it exists (CotEditor syntax "None"; Lapce no plugins); record "not settable" otherwise |
| Midad | today's build |

**Tier "full":** rivals on defaults (as round 2), Midad with its word completion, tree-sitter syntax and a language
server attached (typescript-language-server for ts files), once those exist. Count the server's process in both.

Round-2 numbers that are **not apples-to-apples**:

| Number | Why |
|---|---|
| Footprint and settled time on **ts-100k** (all rivals) | VS Code ran tsserver (built-in, not disabled), TextMate in a worker, a worker copy for word suggestions and semantic tokens; Zed tree-sitter TS (server state unrecorded); Sublime, CotEditor, Xcode their syntax engines. Midad: none |
| **memory-edit** (2 min of typing in ts-100k) | rivals re-highlight, re-suggest and (VS Code) re-check types on every keystroke; Midad does none |
| **Typing latency** on ts-100k and ts-10m | rivals' frames include re-tokenizing the edited line and the suggest widget opening (VS Code, Sublime show a completion popup while typing). Midad's 32.8 ms does no such work |
| **one-line-1m.json** | Zed and Sublime parse JSON on that line; VS Code skips it (> 20 000 chars); Midad has no highlighting (row's `settings`) |
| **log-10m** (open and scroll) | under VS Code's 20 MB and 50 MB limits, so it tokenizes (built-in Log grammar) and syncs a copy to the worker |
| **big-200m** | the closest to fair: VS Code, Sublime and Zed all switch the features off at this size. Typing on big-200m is fair; VS Code's 765 ms there is its own |
| Round-1 (`2026-12-18-backfill`) VS Code footprints | same issue, and taken while the owner's own VS Code ran; prefer r2 |

## 5. Roadmap

Sizes: S ≤ 2 days, M ≤ 1 week, L ≤ 3 weeks (one agent-session day ≈ 1 day).

| # | Milestone | Size | Needs | Acceptance |
|---|---|---|---|---|
| I0 | **Bare tier re-run** of round 2 with the settings above, idle machine | S | screen time from the owner | every r2 cell has a bare twin row |
| I1 | **Word index + completion popup**: index (3.1), prefix/fuzzy ranking, popup | M | Lawh: completion popup | 2. budgets met; typing p50 unchanged ±1 ms on ts-100k |
| I2 | **tree-sitter spike** on ts-100k, then highlighting | M | prebuilt libs, `extern c`; compute worker | full parse ≤ 42 ms (CM6), sync ≤ 1 ms per edit |
| I3 | Folding, indentation, outline, structural selection from queries | M | Lawh: fold gutter in the text view | Helix's query files pass on TS, Rust, JSON |
| I4 | **LSP core**: spawn, framing, incremental sync, diagnostics | M | Bayān: worker for I/O fibers or fd wake (else 8 ms polling) | no dropped frame while diagnostics stream |
| I5 | Completion from LSP (+ resolve, snippets), hover, signature help | M | Lawh: hover card, signature strip | list drawn ≤ 50 ms after reply |
| I6 | Definition, references (multibuffer, 016), rename, semantic tokens, inlay hints | L | 016 M2 display map for inlays | rename = one undo group |
| I7 | Project symbol index (tags queries) | M | compute workers | goto `@symbol` within one frame on 100k files |
| I8 | **Full tier bench** against rivals' defaults | S | I1–I5 | report with both tiers |
| I9 | Local LLM (FIM ghost text, re-rank, commit message) | M | Lawh: ghost-text decoration | never on the keystroke path |

**What Lawh must provide** (shared, since Dalil's rename field and search box want the same):
- **Completion popup control:** a virtualized list (exists, spec 011 R8) in a borderless child surface, with
  keyboard routing that leaves focus in the editor (Up/Down/Tab/Enter/Escape consumed only while open), a detail
  pane, icons by kind, matched-chars highlighting.
- **Anchor at a text range:** the popover placed at a caret rect from the text view, flipped at screen edges, moved
  with scroll, hidden when the anchor scrolls out; the same anchor for hover cards, signature help, rename field and
  the IME candidate window (P8).
- **Text view decorations:** per-range styles (highlights, semantic tokens), squiggles, gutter marks (diagnostics,
  folds), ghost text (inline completion), inlays (needs the display map, 016 M2).
- **Child processes with a wake:** a platform service that runs a child and delivers its output as UI-loop events,
  until Bayān has an I/O worker.
- **Fuzzy matcher** shared by the palette and the completion list (016 M6).
