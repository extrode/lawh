# Loom: what Lawh can borrow, and what to avoid

Snapshot: 2026-12-09; not maintained. Loom is the earlier UI engine at `wp1:C:\home\code\beparey.com\loom` (141 commits,
last 2026-09-01; Rust core, ~17k lines with bindings). Its code cannot be reused (Rust, Taffy, Parley, AccessKit);
its design notes, Win32 lessons and test cases can. Paths below are relative to the Loom repo; the design docs are
under `docs/cross-platform UI framework with css/`, the real lessons under that folder's `lessons/`.

## (1) What Loom is, how far it got, where it stalled

Loom is a custom-drawn UI engine styled with CSS. It has a Rust core (arena tree, `cssparser`+`selectors` with its own cascade, Taffy layout, Parley shaping), a Win32/Direct2D/DirectWrite platform layer, and C# (P/Invoke), Python (ctypes) and Deno bindings over one batched C ABI (`01-architecture-spec.md:9-22`; decisions log `02-deep-design.md:401-415`). It planned Phases 0-7, plus a Phase 8 for the controls library (`01-architecture-spec.md:33-42`, `04-phase8-controls.md`).

How far it got: 62 tasks, 60 done. Phase 6 (AccessKit/UIA, IME, DPI, borderless chrome) was "in progress", waiting on a manual Narrator/IME check by a person. Phase 7 (macOS/Linux) was "blocked by #10" (`docs/controls.md:42-44`). That file is a pasted agent transcript, not a controls list. Only three widgets exist: button, checkbox and textbox (`09-phase6-plan.md:34`).

Why it stalled, per its own records:
- **The manual verification gate failed on a stale build.** The tester ran an 08:49 exe while the source was from 19:11 (`human-lessons.md:5-8`, `controls.md:5-6`).
- **The ABI had to change in six places at once.** Bindings drifted silently and produced garbage values (`ai-lessons.md:11-22`, `39-41`).
- **Damage redraw was designed but never built.** `RenderBackend::execute(&mut self, items)` has no damage parameter (`core/engine/src/render_backend.rs:51`), and every frame redraws the whole list (`ai-lessons.md:201-202`, `275-279`). `grep damage` finds nothing in the engine or the backend.
- **The Rust platform layer was bypassed.** The C# sample owns the real WndProc, so the Rust `wndproc` is dead code, and the chrome hit-test geometry is duplicated in C# (`ai-lessons.md:177-196`).
- **Process files were never filled in.** `work/` and `docs/lessons/` are untouched templates; the real lessons are in the design folder's `lessons/`.

## (2) Worth borrowing (design or tests)

| Item | Loom path | Why it transfers | Effort |
|---|---|---|---|
| Dirty bits STYLE/LAYOUT/PAINT/DESCENDANT, subtree restyle with per-group early-out | `02-deep-design.md:114-139`; `core/engine/src/tree.rs:57-70,917-926` | Directly serves "idle does nothing". O(1) skip of clean branches. | S |
| Retained display list split into per-node chunks plus damage rects; backend only rasterizes | `02-deep-design.md:150-199` | The damage-only design, already reasoned out. Loom never built the damage half. | M |
| Computed style in groups (layout/paint/text/custom), with a total mapping to layout input | `02-deep-design.md:82-97` | Fits build-time CSS: the property set is closed and typed. | S |
| Logical→physical resolution at compute time, before layout | `02-deep-design.md:322-338`; `cascade.rs:190` | RTL correctness that does not depend on the layout engine. | S |
| Widget states as a u32 flag word used as pseudo-classes | `02-deep-design.md:99-102`; `dom.rs:72-94` | No reflection needed, and state changes stay on the invalidation path. | S |
| Fast path for opacity/transform/offsets through the inline slot | `02-deep-design.md:104-112` | Cheap animation that still respects `!important`. | S |
| Text API in logical UTF-8 offsets, caret affinity to the preceding character | `02-deep-design.md:357-361` | Right contract for an editor. | S |
| One shaper on every OS, the OS only rasterizes | `02-deep-design.md:355,367` | Identical line breaks and hit-tests across platforms. | design |
| Single-threaded apartment, pull-model events, no callbacks | `02-deep-design.md:286-318` | Simple and reentrancy-safe. Also fits a C runtime. | S |
| Binary batch format: header, fixed-size records, string table, validate-before-apply, no forward refs | `02-deep-design.md:203-245`; `ai-lessons.md:42-55` | Only matters if Lawh exposes a C ABI. Otherwise skip it. | M |
| Accessibility as a filtered projection (role-bearing nodes only); AT actions arrive as ordinary events | `02-deep-design.md:371-392` | Keeps accessibility from rotting. AccessKit is Rust, so only the mapping transfers. | M |
| Event-driven frame: input queues events and calls InvalidateRect, WM_PAINT renders once | `samples/csharp-hello/Program.cs:202-208,281-292,658-680` | Already idle-zero. | S |
| Win32 facts: BeginDraw does not clear; DXGI bitmap flags; borderless window needs NCCALCSIZE+NCHITTEST with signed lParam; DPI per-monitor-v2 + WM_DPICHANGED rect; IME return 0 / UTF-16 cursor offset; synthesize triple-click | `ai-lessons.md:160-213` | Saves days of Win32 debugging. | S |
| Single-line textbox scroll: caret margin, symmetric scroll_x convention | `ai-lessons.md:289-302` | Direct editor relevance. | S |
| Pure, testable geometry kept apart from HWND glue | `platform/win32/src/{dpi,ime,chrome}.rs` (`ai-lessons.md:183-185`) | Good unit-test seam. | S |
| Test pyramid: unit → ABI → headless pixel E2E → manual smoke | `04-phase1-architecture-plan.md:69-87,151-153` | Headless renderer plus `read_pixel` makes CI possible. | M |
| Pixel test drawn twice with partial-alpha content | `ai-lessons.md:160-163` | Catches missing clears. | S |
| Header snapshot test as the ABI-leak guard | `ai-lessons.md:86-91`; `core/ffi/tests/cbindgen_header.rs` | Cheap ABI stability check. | S |
| Controls tiering and priority order | `04-phase8-controls.md:5-14` | A ready backlog order. For an editor, move TextArea and virtualized lists up. | design |
| Phase plans, each with explicit non-goals | `05`..`09-phase*-plan.md` (e.g. `09-phase6-plan.md:31-37`) | A scope-control template that worked. | design |

## (3) Avoid

- **Hand-mirroring the ABI in several languages.** A mirror struct that is too short still compiles and marshals, then returns garbage (`ai-lessons.md:17-22`). Deno packs offsets by hand (`23-33`). In C#, a stale signature compiles and corrupts the stack (`39-41`). Generate every binding from one source, or ship fewer bindings.
- **Declaring damage in the design but leaving it out of the backend contract** (`ai-lessons.md:275-279`; `render_backend.rs:50-52`). Put damage in the contract from day one.
- **Letting the host own the window while the platform layer has a second, dead WndProc**, with geometry copied twice (`ai-lessons.md:177-196`).
- **Two compiling edits per CSS property (parser arm, cascade arm) where one alone silently does nothing** (`ai-lessons.md:136-137`). Same with tag selectors that match nothing (`56-58`). A build-time style compiler should reject unknown properties and selectors.
- **Defaults that hide wiring bugs.** A test expecting the default value proves nothing (`ai-lessons.md:7`). Default flex is Row (`95-96`).
- **Hit-testing against the previous frame's rects**, because events are routed before layout (`ai-lessons.md:105-106`).
- **Simplifying `text-align: start` inheritance** instead of re-resolving it per descendant (`ai-lessons.md:147-150`). This matters for mixed Arabic/English text.
- **Leaning on an editor library, then rewriting your own state machine around it.** Two textbox rewrites happened (`docs/plans/2026-07-10-001-...md:3-45`). The caret/selection/IME state model must be Lawh's own.
- **Gating milestones on manual checks of untracked build output** (`human-lessons.md:5-8`).

## (4) Reusable fixtures and data

- **Images and CSS files:** none. Loom has no golden images and no `.css` fixtures.
- **Inline test cases to port** (as specs, not code):
  - Cascade: `core/engine/src/cascade.rs:364,384,401,600,638,704,743,765`
  - Parser robustness: `stylesheet.rs:528,550`
  - BiDi: `frame.rs:382` (visual run order for `"hello \u{0645}\u{0631}\u{062D}\u{0628}\u{0627}"`), `tree.rs:1617` (caret affinity at a run boundary)
  - Pixel tests: `platform/win32/tests/direct2d_backend.rs`. Its helper double-applies the baseline (`ai-lessons.md:214-219`).
  - Chrome, DPI, IME: `chrome.rs` (9 tests), `dpi.rs` (7), `ime.rs` (11).
  - Batch validation: `core/ffi/src/batch.rs` (25), `core/ffi/tests/ffi_integration.rs` (15).
- **Thin for Hebrew and line breaking:** no Hebrew strings, no line-wrap or BiDi paragraph corpora. Build these fresh, for example from UAX #9's `BidiCharacterTest.txt`.
