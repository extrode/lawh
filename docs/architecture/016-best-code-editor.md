# 016 — What makes the best code editor, and what Midad borrows

2026-12-18. Follows 014 (`014-code-editor-research.md`), which measured open time, memory, buffers, CM6 and bidi. This
note goes wider: for each feature area, which product does it best, why, and whether we may port its code or only
learn from it. Then Midad's gap, a layered design for Midad on Lawh, milestones with numbers, and things to try by hand.

## Method and limits

- **Read locally** (versions as found): Zed `~/Developer/extrode.com/research/editors/zed/src` (241 crates) and gpui at `ae35287`
  (`~/.cargo/git/checkouts/gpui-*/ae35287`); VS Code `vscode/src` (code-oss); Helix `helix/src` and the 25.07.1
  binary; Lapce `lapce/src`; xi `xi-editor/src` (code and `docs/docs/*.md`); CM6 `@codemirror/state` 6.7.1, `view`
  6.43.6, `language` 6.12.4 (`~/Developer/viewsrc.com/learn/node_modules/@codemirror`); rhun 0.20.1
  (`~/Developer/remote/rhun`, 520k lines of assembly); Sublime Text 4215's bundled `Default.sublime-package`.
  Paths below are relative to those roots.
- **Installed, not driven:** Zed 1.33, Zed Mini 0.80, VS Code 1.151, Sublime 4215, Xcode 27.2, CotEditor 7.2.1,
  Lapce 0.4.6, Ghostty 1.4. No GUI benches ran (out of scope). Every number below is either **measured** in 014 on this
  M1 Max or **published** by the vendor or a named author, and marked as one or the other.
- **Not on this machine:** JetBrains IDEs, BBEdit, Emacs, Neovim, Kakoune. Their entries come from their docs and are
  weaker evidence. The owner should check them by hand (last section).
- **Hands-on without a GUI:** `hx --health typescript` (tree-sitter, highlight, textobject and indent queries all
  present with zero config; the release ships 245 grammars and 279 query sets). Sublime's settings, read from the
  package: GPU rendering is on by default on macOS (`"hardware_acceleration": "opengl"` in `Preferences
  (OSX).sublime-settings`, `"none"` elsewhere, `Preferences.sublime-settings:712`), completion pops up after 50 ms
  (`:404`), and symbol indexing is on (`:890`).

### Licenses

**Port** means MIT, Apache-2.0, BSD, ISC or Unlicense: the code can be translated to Bayān, with its notice kept.
**Learn** means copyleft (GPL, AGPL, MPL file-level) or closed: design only, written from scratch.

| Product | License of the editor code | Port? |
|---|---|---|
| Zed | `editor`, `text`, `rope`, `multi_buffer`, `language`, `lsp`, `collab`, `remote`, `extension_host`, `vim`, `git`, `buffer_diff`, `terminal`, `dap`, `fuzzy`: GPL-3.0-or-later (each `Cargo.toml`) | Learn |
| gpui and `sum_tree` (Zed's UI repo) | Apache-2.0 (`LICENSE-APACHE`) | Port |
| Zed `extension_api` (the WIT for extensions) | Apache-2.0 | Port |
| VS Code (code-oss) and Monaco | MIT. The shipped VS Code binary, Remote-SSH, Live Share and Pylance are closed | Port (code-oss only) |
| Sublime Text, BBEdit, Xcode | Proprietary | Learn |
| Helix | MPL-2.0 (`Cargo.toml`) | Learn |
| Kakoune | Unlicense (public domain) | Port |
| Neovim | Apache-2.0, except parts under the Vim license | Port the Apache parts, check each file |
| JetBrains IntelliJ Platform | Apache-2.0 (`intellij-community`) | Port. The language plugins of paid IDEs are closed |
| CotEditor | Apache-2.0 | Port |
| Emacs | GPL-3.0 | Learn |
| rhun | MIT | Port (x86-64 assembly, so design in practice) |
| Lapce, Floem, xi | Apache-2.0 | Port |
| CodeMirror 6, Lezer | MIT | Port |
| Tree-sitter runtime, most grammars | MIT | Port (runtime via FFI). Grammars' licenses vary, check each |
| alacritty_terminal / Ghostty / xterm.js | Apache-2.0 / MIT / MIT | Port |

## The matrix

One row per feature. "Best" is the product a developer would point to; "runner-up" is the best one we may port from
when the best is copyleft or closed. Sources are cited for what was read; "docs" means the product's public docs.

### Text and editing core

| Feature | Best | Why | Runner-up to port from | License of best |
|---|---|---|---|---|
| Buffer | **Zed** (rope on `SumTree`) | One B+ tree with monoid summaries carries the rope, the display map, excerpts and decorations; O(1) snapshots let any thread read a version (`gpui/crates/sum_tree/src/sum_tree.rs`). Midad's rope beats it on memory (014: 228 MB vs 2374 MB for 200 MB) | gpui `sum_tree` itself (Apache); ropey (MIT, fastest inserts in 014: 34 ms per 10k on 200 MB); xi-rope (Apache, fastest line lookup: 79 ms per 100k) | Learn (`rope` is GPL); port `sum_tree` |
| Undo | **Neovim/Vim** | A real undo tree (`g-`/`g+`), time travel (`:earlier 10m`), and undo kept on disk (`undofile`). Helix copies the tree and `:earlier`/`:later` (`helix-core/src/history.rs:13-42`, `helix-term/src/commands/typed.rs:3254`). Emacs adds a visual tree through packages | Neovim's Apache parts; Kakoune (Unlicense) also has a tree (`u`, `U`, `<a-u>`) | Port (Apache parts) |
| Multi-cursor | **Sublime Text** | ⌘D, ⌃⌘G, ⇧⌘L, column selection, all instant. The UX everyone copies | CM6: 1000 cursors plus a keystroke on 10 MB in 97 ms (014, measured) | Learn |
| Selection-first editing | **Kakoune** | Select, then act: every command works on every selection, and `s` (select regex inside selections) makes the selection itself the edit plan (Kakoune `doc/design.asciidoc`). Helix brings it with sane defaults | Kakoune (Unlicense) | Port |
| Structural selection | **JetBrains** (Extend Selection ⌥↑) on its PSI; **Helix** on tree-sitter (`expand_selection`, `shrink_selection`, `select_next_sibling`: `helix-core/src/object.rs:3,27,39`) | Grows the selection by syntax node; JetBrains' tree knows words inside strings and comments too | IntelliJ (Apache) for the rules; Helix only as design | JetBrains: port (Apache) |
| Snippets | **JetBrains** Live Templates (expressions, surround, postfix completion) for power; **VS Code** for the format (tabstops, choices, regex transforms), which LSP adopted | The VS Code grammar is what servers send, so it must exist anyway (`src/vs/editor/contrib/snippet`) | VS Code (MIT) | Both portable |

### Display

| Feature | Best | Why | Runner-up to port from | License |
|---|---|---|---|---|
| Display map | **Zed** | Inlay → fold → tab → wrap → block layers, each a sum tree of transforms with input and output summaries; an edit passes upward as a patch, so only touched rows change (`crates/editor/src/display_map.rs:1-30`) | VS Code view model (`src/vs/editor/common/viewModel`, `modelLineProjection.ts`): per-line projections, simpler and slower | Learn (GPL); VS Code port |
| Folds | **VS Code** | Folds from the language server, from indentation (`contrib/folding/browser/indentRangeProvider.ts`) or `#region`, kept across edits, with "fold level N" commands | VS Code (MIT) | Port |
| Inlays | **Zed** | An inlay is a layer of the display map, so carets, wrap and clicks treat it as text that is not there | VS Code (injected text in its view model) | Learn; VS Code port |
| Soft wrap | **Zed** for speed; **VS Code** for options | Zed wraps on a background thread and interpolates the old wrap through edits meanwhile, so typing never waits (`display_map/wrap_map.rs:48,214-230`). VS Code: wrap indent `same`/`indent`/`deepIndent`, wrap at a column | VS Code (MIT) | Learn; VS Code port |
| Minimap | **VS Code** | Draws real glyph shapes or blocks, and paints search hits, diagnostics, git changes and `// MARK:` section headers on it (`browser/viewParts/minimap`). Sublime's is the original and feels lighter | VS Code (MIT) | Port |
| Sticky scroll | **VS Code** | Scope headers pinned at the top, from the outline model, on by default (`common/config/editorOptions.ts:3351`, `maxLineCount: 5`). JetBrains has the same | VS Code (MIT) | Port |
| Bidi | **TextKit 2** (platform reference) and **CM6** | Correct UBA, joined Arabic, visual caret movement (CM6 `moveVisually`, `view/dist/index.js:1277`). Zed, Sublime, Helix, Lapce get run order wrong (014, by eye). Midad is already in this class | CM6 (MIT) | Learn (Apple); port CM6 |
| Ligatures | **Zed, VS Code, JetBrains** (tie) | Font features per setting through the shaper; carets can sit inside a ligature | Midad already splits a ligature's width over its clusters (`src/window/window.byn:1-4`) | — |
| Rendering and GPU | **Zed** | Its own Metal renderer: instanced quads and glyph atlas, one draw per primitive kind, frames paced by a per-display link (`gpui_renderer_metal/src/metal_renderer.rs:46-47`, `gpui_platform_macos/src/display_link.rs`). Published goal: 120 fps (Zed blog, "120 FPS in GPUI"). Sublime has a GPU path, on by default on macOS (settings above); VS Code's WebGPU view is still experimental, `off` by default (`editorOptions.ts:1453`) | gpui (Apache) | Port |
| Latency tricks | **JetBrains** "zero-latency typing" | Paints the typed character before the slow model work finishes. Pavel Fatin's 2015 measurements ("Typing with pleasure") put it in single-digit ms, next to GVim, while most editors then took tens. Zed ships an input-to-frame histogram (`dev: dump input latency histogram`, `crates/input_latency_ui`), a habit to copy | IntelliJ (Apache) | Port |

### Language

| Feature | Best | Why | Runner-up to port from | License |
|---|---|---|---|---|
| Parsing engine | **Tree-sitter** (Zed, Helix, Neovim, Emacs 29) | Incremental, error-tolerant, one grammar gives highlight, indent, folds, outline and text objects through queries. Zed parses with a 1 ms sync budget, then in the background (`crates/language/src/buffer.rs:1159-1162`). Lezer (CM6) is the pure-code alternative: 20 ms sync on a change, then slices of at most 100 ms (25 ms minimum) when idle (`language/dist/index.js:536-618`); 42 ms for a full 100 KB TS parse (014). TextMate (VS Code, Sublime) is line regex: no tree, imprecise, and VS Code never tokenizes a file over 20 MB or 300k lines (`common/model/textModel.ts:188-190,336-342`) | Tree-sitter (MIT) via FFI, or Lezer (MIT) ported | Port |
| Semantic analysis | **JetBrains** | Its own PSI and indexes: rename, inspections and quick-fixes that LSP servers rarely match | — | Paid IDE plugins closed |
| LSP client | **VS Code** | The reference client (`vscode-languageclient`, MIT); every server is tested against it. Zed runs several servers per buffer and merges results | VS Code (MIT); Lapce `lapce-proxy/src/plugin/lsp.rs` (Apache) | Port |
| Diagnostics | **Zed** | Project diagnostics as a multibuffer: each error with its code around it, editable in place. VS Code's Problems panel plus gutter and squiggles is the familiar baseline | VS Code (MIT) | Learn |
| Semantic tokens | **VS Code** | Defined the LSP feature; layers semantic over syntactic tokens without flicker (`contrib/semanticTokens`) | VS Code (MIT) | Port |
| Bracket pairs | **VS Code** | Colorization from an AST over the buffer, updated in O(log n) (`common/model/bracketPairsTextModelPart/bracketPairsTree`; VS Code blog "Bracket pair colorization 10,000x faster", 2021) | VS Code (MIT) | Port |
| Inline completions | **Zed** edit prediction and **VS Code** next-edit suggestions (tie) | Ghost text plus "jump to the next edit". Zed's model (Zeta) is open; VS Code's API is the shape providers target (`contrib/inlineCompletions`) | VS Code (MIT) for the API and UI | Zed: learn |

### Navigation

| Feature | Best | Why | Runner-up | License |
|---|---|---|---|---|
| Goto anything | **Sublime Text** | One box: `file@symbol`, `file:line`, `#term`, with a live preview; it started the pattern | VS Code's scorer (`base/common/fuzzyScorer.ts`, MIT) | Learn; VS Code port |
| Command palette | **VS Code** | Every command, with its key shown, recently used first | VS Code (MIT) | Port |
| Symbol search | **JetBrains** Search Everywhere (⇧⇧) | Instant over the whole project and its libraries, from persistent indexes | LSP `workspace/symbol` | Learn the UX |
| Multibuffer and project search | **Zed** | Search results, diagnostics and references open as one editable buffer of excerpts (`crates/multi_buffer/src/multi_buffer.rs:943`) | VS Code search (ripgrep, MIT) | Learn |
| Splits, tabs, buffers | **Vim/Neovim** for the keyboard (windows, buffers, tabs as layouts); **VS Code** for the mouse (grid, preview tabs, drag) | Two different strengths, no single winner | VS Code (MIT) | — |

### Diff and VCS

| Feature | Best | Why | Runner-up | License |
|---|---|---|---|---|
| Diff view | **VS Code** | Line plus char diffs, moved-code detection, unchanged regions collapsed, an accessible diff viewer; computed with a 5 s cap (`common/diff/defaultLinesDiffComputer/computeMovedLines.ts`, `common/config/diffEditor.ts:14`). JetBrains matches it | VS Code (MIT) | Port |
| Inline blame | **JetBrains** (annotate) and **Zed** (inline, after the line) | Out of the way until hovered; Zed's also shows on the current line only | VS Code's built-in blame (MIT) | Learn; VS Code port |
| Conflict resolution | **JetBrains** 3-way merge | Left, result, right, with the "magic wand" that applies every non-conflicting change | VS Code merge editor (`workbench/contrib/mergeEditor`, MIT) | Port (IntelliJ Apache, VS Code MIT) |

### Platform areas

| Feature | Best | Why | Runner-up | License |
|---|---|---|---|---|
| Collaboration (CRDT) | **Zed** | The buffer itself is a CRDT: Lamport clocks, fragments ordered by locators, an undo map (`crates/text/src/text.rs:59-64`, `undo_map.rs`), so sharing a project needs no mode switch; follow mode, shared terminals. xi tried a CRDT and its author judged it too complex for the payoff (Raph Levien, "xi-editor retrospective", 2020; `xi-editor/src/docs/docs/crdt.md`) | Eg-walker (Gentle and Kleppmann, 2025) and Yjs (MIT) | Learn |
| Remote editing | **VS Code** Remote (SSH, containers, WSL) | A server holds files, search, LSP and extensions; the UI stays local and feels local | Lapce proxy (`lapce-proxy`, Apache): the same split, readable; rhun does SSH, containers and WSL from assembly | VS Code Remote is closed; Lapce port |
| Extensions | **VS Code** for reach; **Zed** for the sandbox | VS Code: JS in a separate extension host over an RPC protocol (`workbench/services/extensions/common/rpcProtocol.ts`), so a slow extension can't freeze typing. Zed: WASM components with a versioned WIT API (`crates/extension_api/wit/since_v0.0.1..v0.8.0`). Lapce: WASI (`lapce-proxy/src/plugin/wasi.rs`). rhun: native child processes over a text protocol (`docs/extensions/v1.1.abnf`) | Zed WIT (Apache), Lapce (Apache), rhun (MIT) | Mixed, see column |
| Settings | **VS Code** | A searchable settings UI over JSON, each setting documented in place | VS Code (MIT) | Port |
| Keymaps | **Zed** | Contexts as predicates on a focus tree, a keymap editor, vim and helix modes built in (`assets/settings/default.json:151,154`). VS Code's `when` clauses are the same idea | VS Code (MIT) | Learn; VS Code port |
| Modal editing | **Kakoune / Helix** grammar (selection, then verb), **Neovim** for Vim users | Helix's `space` and `g` menus show the next keys (`helix-term/src/keymap.rs:57`), which makes a modal editor discoverable | Kakoune (Unlicense) | Port |
| Discoverability | **Emacs** | Self-documenting: `C-h k` names any key's command and its source, `C-h f` any function | — | Learn |
| Terminal | **VS Code** integrated (xterm.js) | Shell integration: command marks, exit codes, links, sticky commands. As a terminal alone, Ghostty is the best feel | alacritty_terminal (Apache, Zed uses it) or Ghostty's VT core (MIT) | Port |
| Debugging | **JetBrains** | Inline values, evaluate, smart step into, the best variables view. VS Code wrote DAP (`workbench/contrib/debug/common/debugProtocol.d.ts`), which every other editor uses | VS Code (MIT), Lapce `plugin/dap.rs` (Apache), rhun `src/app/dap*.s` | Port the protocol from VS Code |
| Accessibility | **VS Code** for a code editor; **TextKit** for platform behavior | Screen-reader mode, accessible view and diff viewer, audio cues (`platform/accessibilitySignal`, `controller/editContext/screenReaderUtils.ts`). Zed and Sublime expose little of the editor (014) | VS Code (MIT) | Port |
| IME | **TextKit** apps (Xcode, CotEditor, TextEdit) | Native `NSTextInputClient`: marked text at the caret, candidate window placed right. VS Code now uses the EditContext API (`controller/editContext`) | CotEditor (Apache) | Learn (Apple); CotEditor port |
| Arabic/RTL | **TextKit** (CotEditor, TextEdit) for prose; **Midad** for code | TextKit has the platform's bidi and a writing-direction menu; CotEditor sets per-document direction. Midad's visual caret in code with mixed runs is what none of the code editors do (014) | CM6 (MIT) | — |

### Performance architecture and joy

| Feature | Best | Why | License |
|---|---|---|---|
| Threads, async, incremental | **Zed** | Immutable snapshots (sum trees) handed to a background executor for parse, wrap, search and diff; the main thread only applies results. Every layer is incremental by patches | Learn the design; gpui scheduler (Apache) |
| Large files and long lines | **CM6** for long lines (1 MB line opens in 23 ms, types next frame, 014); **Midad** for big files (200 MB in 706 ms at 228 MB, 014) | CM6 lays out only the viewport even within a line. TextKit (6.4 s) and Zed (>30 s busy) fail the 1 MB line | Port CM6 |
| Memory | **Midad** (19–30 MB, 014) | No runtime, no per-line objects. Of the full-featured ones Sublime is lightest (309–371 MB); VS Code's tree is about 1.8 GB | — |
| Feel and responsiveness | **Sublime Text** | Everything is instant on any file, and it never stutters while indexing. Zed is the modern claim (120 fps) | Learn |
| Defaults | **Helix** | Tree-sitter, LSP and text objects with zero config (`hx --health` above) | Learn |
| Discoverability | **VS Code** | Palette with keys, settings UI, walkthroughs | Port |
| "It understands my code" | **JetBrains** | Analysis no LSP client gets | Learn |

## Midad today and the gap

Read from Midad at `41eeb3c` (`~/Developer/extrode.com/midad`).

| Area | Midad today | Best | Gap, stated plainly |
|---|---|---|---|
| Buffer | Treap of 128-byte chunks and file pieces in parallel lists, with byte, line and UTF-16 sums (`src/buffer/rope.byn:1-27`). 106 ms build and 57 ms for 10k inserts on 100 MB | Zed sum tree, ropey | **Ahead** on memory, on par on speed. **Behind** on snapshots: the parallel-list treap has no O(1) clone (014 leaves the cell blank), so a background parse, search or save cannot read a frozen version without copying. This is the largest structural gap |
| Undo | Linear history with groups; a new edit drops the redo branch (`src/buffer/buffer.byn:352`) | Neovim, Helix (tree, time travel, persistent) | **Worse**: redone states are lost |
| Selections | Multi-cursor with Sublime's keys (⌘D, ⌃⌘G, ⇧⌘L, ⌃⇧↑↓, ⌥-click) | Sublime, Kakoune | Close on the keys. No select-inside-selection by regex, no structural selection, no column drag |
| Display map | Spec 002 asks for Zed's layers, but the code is a per-line row cache keyed by line bytes plus wrapped rows (`src/editor/row-cache.byn:1-20`, `src/display/layout.byn`); no fold, inlay or block layer | Zed | **Behind**: wrap is per-line and the first 100 MB wrap is an open spec (013) |
| Bidi | Visual caret, clicks and selection by UAX #9/#29 (`src/display/`) | TextKit, CM6 | **Best among code editors** |
| Long lines | Crashes on a 1 MB line; the pinned Lawh (`package.byn`, `280f14c`) predates chunked shaping (`appkit.byn:1022`, checked: not an ancestor) | CM6 | **Worse than every product tested** until the pin moves |
| Rendering | CoreGraphics, CPU, drawn once per event batch, only rows in view, shaped rows reused across frames (`src/window/window.byn:197,985`) | Zed (Metal, 120 fps) | Fine at 60 Hz on normal files; unmeasured at 120 Hz. GPU is Lawh 0.4.0 |
| Syntax, LSP, diagnostics | None. LSP client spec 003 approved, not built. Comment toggle by extension (`src/editor/comment.byn`) | Tree-sitter + VS Code client | **Missing** |
| Search | Find and replace, regex within a line, harakat-insensitive (`src/editor/find*.byn`) | Sublime, VS Code | Ahead on Arabic. No multi-line regex, no project search |
| Navigation | ⌘L, several documents in one window with ⌘1…9 | Sublime, VS Code | **Missing**: goto anything, palette, symbols, splits, file tree |
| Files | Atomic save, hot exit every 2 s, reload on external change (README) | Sublime (hot exit), rhun (follows agent edits) | **On par** |
| VCS, terminal, DAP, extensions, remote, collab | None. Constitution rules out CRDT and multibuffer "in the first versions" (`docs/constitution.md:23-24`) | — | **Missing**, by choice for now |
| IME | Lawh has headless marked text (tasklist P8 step 1); the native host doesn't forward it | TextKit | **Worse than all native editors**: no CJK, no dead keys |
| Accessibility | Lawh AX tree exists; no line-level text ranges for the editor | VS Code, TextKit | **Behind** |
| Memory and launch | 19–30 MB, window in about 190 ms (014) | — | **Best measured** |
| Tests | 367 suite tests asserting counters, a bench with budgets, window fuzz, mutation runs | — | Stronger than most products publish |

Summary: Midad is the best of the set at the bottom (memory, launch, big files, bidi) and absent above the buffer. The
one place its design, not its age, is worse is the rope's lack of cheap snapshots: every feature that wants a thread
needs them.

## Layered architecture for Midad on Lawh

Rule for the split: a piece goes in **Lawh** if a second app (Dalil, the file browser; future apps) would use it
without knowing about code. It goes in **Midad** if it knows about code, languages or projects.

```
Midad  app shell       workspace, panes and tabs, file tree, settings, keymap file, palette commands
       services        LSP client · DAP client · git · project index and search · terminal · extensions host
                       (all child processes; constitution)
       multibuffer     excerpts over buffers: search results, diagnostics, references, diffs
       language        syntax tree (tree-sitter FFI or Lezer port), queries: highlight, indent, folds,
                       outline, text objects; bracket AST; semantic tokens merged over syntax
       display map     inlay → fold → tab → wrap → block, each a SumTree of transforms (Zed's design)
       editor core     buffer = rope + anchors + selection set + undo tree; transactions (ChangeSet,
                       composable, invertible); text objects; snippets (VS Code grammar)
------------------------------------------------------------------------------------------------------------
Lawh   text view       virtualized rows from an IRowSource; shaped-row cache across frames; caret,
                       selection and marked-text painting; bidi hit-testing; line-level AX text ranges;
                       IME (NSTextInputClient) anchored at the caret
       controls        virtualized list (exists, spec 011 R8) with variable heights; picker/palette with a
                       fuzzy matcher; tabs; split (exists); tree; popover anchored to a text range
                       (completion, hover); status bar (exists)
       commands/keys   command registry + keymap with context predicates (extends kit.ui.edit
                       bindings/commands); one palette and one keymap editor for every app
       sumtree         generic SumTree<Item, Summary> (port of gpui sum_tree, Apache)
       text            UAX #9/#14/#29, shaping in chunks, LineFill (exists)
       platform        display-link pacing, GPU back end (0.4.0), FSEvents watcher, child processes
```

Why each Lawh piece is shared:

- **SumTree.** Midad needs it for the display map and decorations, and possibly the rope. Dalil's grid (015) needs a
  flattened, filtered, grouped row index with O(log n) row-to-item lookups, and a list with variable row heights
  needs prefix sums of heights. One tested generic tree serves all three.
- **Text view.** Midad's window (`src/window/window.byn`, 2.9k lines) already does row virtualization, a shaped-row
  cache and bidi painting itself. Dalil needs the same for a preview pane, a log view and long rename fields; Lawh's
  `TextField`/area needs IME and AX the same way. Doing IME and AX once, in the view, is the only way every app gets
  them. Midad supplies rows and decorations; the view never learns what a token is.
- **Commands, keymap, palette.** Dalil asked for a command palette (plan 010). Zed's and VS Code's lesson is that a
  palette is only good when every command is registered with a name and the context it runs in, so the registry and
  the keymap's predicates belong under the palette, in Lawh.

Threading model (Zed's, sized to Bayān): the main fiber owns the buffer and applies transactions. Every edit bumps a
revision and publishes an immutable snapshot. Parser, wrapper, search, diff and LSP sync run on workers that read
snapshots and return patches tagged with the revision; stale patches are interpolated (Zed's wrap map) or dropped.
Budgets: parse sync at most 1 ms per keystroke (Zed), the rest in slices that yield to input (CM6). This needs the
O(1) snapshot, hence milestone 1.

Process model: Midad's constitution already matches VS Code's best decision (extensions and servers outside the
editor process). For extensions, start with rhun's and Lapce's choice, child processes over a versioned text
protocol; WASM (Zed's WIT, Apache) is a later option when sandboxing matters. Remote editing is the same protocol over
SSH (Lapce's proxy split), so design the services layer to talk to a proxy from day one, even when the proxy is local.

Collaboration: don't build it, but don't block it. Anchors that survive edits (Midad has `src/buffer/anchor.byn`) and
transactions as data are what a later CRDT (Eg-walker style) would need.

## Roadmap

Each milestone ends with numbers. **M** = measured in 014 on this machine; **P** = published; the bar is always the
best product's figure. "Same-run" means: measure the best product in the same session, per the fair-rival rule,
because no trustworthy figure exists.

| # | Milestone | Owner | Acceptance |
|---|---|---|---|
| M0 | **Unbreakable.** Move Midad's Lawh pin past `shapeChunk`; native IME in Lawh's macOS host (P8 steps 2–7); 1 MB and 10 MB one-line files in Midad's bench | Lawh + Midad | `one-line-1m.json` opens and settles ≤ 1331 ms (Sublime, M); keystroke on that line drawn by the next frame, p95 ≤ 17.4 ms (CM6, M). IME: every marked-text case gives the same text, caret and candidate-window position as `NSTextView` (TextKit oracle, same-run) |
| M1 | **Snapshots.** Port `sum_tree` to `lawh.kit.sumtree`; give the rope O(1) snapshots (rebase on the sum tree, or a persistent variant of the treap) | Lawh, then Midad | Snapshot < 1 µs (ropey and xi-rope, M). No regression: 10k inserts ≤ 57 ms and build ≤ 106 ms on 100 MB (Midad today, M); memory ≤ 1.2× file (Midad 1.1×, M) |
| M2 | **Display map.** Fold, tab, wrap, block (and inlay slot) layers on the sum tree; background wrap with interpolation | Midad | 100 MB with wrap on: first frame ≤ 706 ms (Midad's own unwrapped open, M); typing during the background wrap stays ≤ 1 frame; key in a wrapped paragraph ≤ 3.5 ms (Midad budget, M) |
| M3 | **Syntax.** Spike tree-sitter (FFI) vs a Lezer port on `ts-100k.ts`; keep the winner; highlight, brackets, indent, folds, outline | Midad | Full parse ≤ 42 ms (CM6, M); per-keystroke sync parse ≤ 1 ms (Zed's budget, P); visible rows highlighted in the first frame (CM6 parses the first 3000 chars synchronously, P) |
| M4 | **Editing power.** Undo tree with `:earlier`-style time travel and persistent undo; structural selection; select-in-selection by regex; snippets in the VS Code grammar | Midad | 1000 cursors + keystroke on 10 MB ≤ 97 ms (CM6, M); undo tree passes Helix's `history.rs` scenarios rewritten as Midad tests (no redone state lost) |
| M5 | **LSP.** Spec 003: sync, diagnostics, completion, hover, definition, semantic tokens, inlay hints | Midad + Lawh popover | Typing latency with a server attached = without (VS Code's isolation principle; same-run on `ts-100k.ts`); completion list drawn ≤ 50 ms after the reply (Sublime's popup delay is 50 ms, P); 0 dropped frames while diagnostics stream |
| M6 | **Navigation.** Palette, goto anything (file, `@symbol`, `:line`), project search into a multibuffer, splits | Lawh (palette, list, commands) + Midad | Fuzzy file list updates within one frame (≤ 16.7 ms) per keystroke on a 100k-file tree (Sublime, same-run); project search total time ≤ 1.2× ripgrep on the same tree (VS Code uses ripgrep, same-run) |
| M7 | **Diff and VCS.** Gutter marks, diff view (port VS Code's `defaultLinesDiffComputer`), inline blame, 3-way merge | Midad | Diff output equals VS Code's on a corpus of real commits; every diff in the corpus finishes inside VS Code's 5 s cap (P), and at most 1.0× VS Code's time (same-run) |
| M8 | **Accessibility pass.** Line-level AX text with ranges; VoiceOver caret, word and selection reading; a screen-reader mode | Lawh text view + Midad | VoiceOver reads the same as TextEdit on the bidi and emoji files (TextKit oracle, same-run), and VS Code's accessibility-help items each have an equivalent |
| M9 | **Terminal and DAP.** Port alacritty_terminal or Ghostty's VT core; DAP client | Midad | `vttest` and a 100 MB `cat` against Ghostty (same-run); breakpoints, step and variables on a Rust and a Node program |
| M10 | **GPU and 120 Hz.** After Lawh 0.4.0 | Lawh | Scrolling `log-10m.log`: no frame over 8.3 ms on a 120 Hz display in `xctrace` Animation Hitches (Zed's 120 fps goal, P); key-to-commit p95 ≤ 8.3 ms (Lawh measures p50 2.6 ms, p95 11.6 ms today, M) |
| later | Extensions host (child processes, versioned protocol), remote proxy, collaboration | Midad | Defined when scheduled |

Order rationale: M0 removes the crash and the IME hole that make Midad worse than every native editor. M1 comes before
syntax because syntax is the first feature that must run off the main fiber. M2 before M3 because folds and blocks
need the layers that syntax will feed.

## Things to try by hand

Each is about five minutes. Do them on the 014 files (`~/Developer/extrode.com/research/editors/files/`) and then the same thing in
Midad. Notes go in the report, per the Rules.

1. **Sublime: feel.** `⌘P`, type `ts100k:500`, then `ts100k@` and a symbol name: the preview follows each key. `⌘D` twenty times on a word in
   `ts-100k.ts`. Open `big-200m.txt` and drag the minimap. Note what "instant" means.
2. **Zed: multibuffer.** `⇧⌘F` for a word, edit two results in the results buffer, save: two files change. Open project
   diagnostics. Run `dev: dump input latency histogram` after typing for a minute. Turn on `"helix_mode": true`.
3. **Zed: wrap and inlays.** Toggle soft wrap on `log-10m.log` while typing. Turn on inlay hints in a Rust file and arrow
   across them.
4. **VS Code: diff and merge.** Diff two versions of a file where a function moved; open the merge editor on a conflict.
   Scroll `ts-100k.ts` and watch sticky scroll. Turn on VoiceOver, press `⌥F1`, and use the accessible diff viewer (`F7`).
5. **VS Code: palette and settings.** `⇧⌘P` and see keys beside commands; `⌘,` and search "wrap".
6. **Helix: selection-first.** `hx ts-100k.ts` (from `apps/helix`). `%` then `s` and a regex: every match becomes a
   selection. `Alt-o` / `Alt-i` to grow and shrink by syntax. `mif` to select a function body. `Space` and wait for
   the key menu. `:earlier 1m`.
7. **Kakoune** (needs `brew install kakoune`, slow network): the same `%s` flow, and `<a-u>` through the undo tree.
8. **Neovim** (needs install): `:set undofile`, edit, quit, reopen, `u` still works; `g-` walks branches.
9. **JetBrains** (needs install; Community edition is free): `⌥↑` repeatedly inside a string, `⇧⇧` for a symbol, a
   3-way merge with the magic wand, Local History.
10. **Xcode and CotEditor: native text.** Type Japanese with the Kotoeri IME and see where candidates appear. In CotEditor,
    Format → Writing Direction → Right to Left on `bidi-ar-en.txt`. This is the IME and bidi bar for M0.
11. **TextEdit with VoiceOver** on `bidi-ar-en.txt`: arrow by character and word, select a word. This is M8's oracle.
12. **Ghostty vs Zed's and VS Code's terminals:** `cat log-10m.log`, run `htop`, resize. Feel the difference.
13. **rhun:** cold launch, open a folder, the terminal, a remote host. A whole editor in assembly, at what size and
    speed.
14. **CM6 in a browser** (`~/Developer/extrode.com/research/editors/play.sh one-line-1m.json`): type at the end of the 1 MB line.
    Then the same in Midad after M0.

## What this note does not claim

- Feel cannot be ranked from source. The "joy" rows are the consensus of the products' own users and reviews, and
  the hands-on list is where the owner checks them.
- JetBrains, BBEdit, Emacs, Neovim and Kakoune were not run here. BBEdit has no row as "best": its strengths (huge
  files, grep with patterns, text factories) are each matched by a product above.
- Published latency figures (Zed's 120 fps goal, Fatin's 2015 typing measurements) were not re-measured here. A
  CGEvent + ScreenCaptureKit probe (014, "What was not measured") would make them comparable.
