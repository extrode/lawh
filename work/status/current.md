# Current state (2026-12-28)

## Landed on `dev` this session
- `42ca5758` `builder-gpt-156a`: AppKit showcase text alignment & native tab snapshots
- `1cc193c1` `builder-gpt-bo7a`: AppKit controls prototype + kit hooks (`prototypes/native-controls/`)
- `fd119d7c` `lead-gpt-i3tp`: `feat/mac-controls-look` merge + off-screen macOS control state matrix + focus ring fix
- `d78fd802`: `NativeHost.grab` ignores other windows' mouse-downs (Dalil V9)
- `711f0a0e` `builder-gpt-rvic`: Searchable native `popUpMenu` (Dalil G5 blocking)
- `f1c98f74` `builder-gem-neon-6lcd`: Off-screen native-menu driver ops (Dalil #7)
- `27bedec6` `builder-gem-neon-lrvf`: Per-row heights in `ui.textView` (Midad L7)
- `2be03ed9`: Spec 022 approval (W1–W3, W5, D1–D6) + Neon/WinUI 3 post-slice-5 spike note
- `f143b8e1`: Spec 020 Q1/Q2 + accepted T35 AX diffs (4 Low diffs per `ask-202612281324-6jii.md`)
- `fd8f2d4a` `builder-gpt-gir1`: Fluent 2 comparison prototype (`prototypes/fluent2-demo/`)
- `3770bd45` `builder-gem-neon-i3d2`: Re-scoped `docs/specs/024-mac-look/024-spec.md` (Decision 023, macOS 26 flat fills, opt-in sidebar material, destructive red `#C42B2B` / `#FF383C`)

## Parked branches (wrapped up early at ChatGPT 5h 6–7%, resets 04:53)
- `worker/builder-gpt-kr1c` (`4a11066f`) — Dalil's **#3** (`GridColumn.hidePriority` + `GridWindow.frame` dirty invalidation; 5/5 tests pass). Needs: break-test, then `reviewer-gem-neon` re-review, then `land`.
- `worker/builder-gpt-3p9p` — Midad's **90° turned text** (`label`/`button` `turn: .clockwise | .counterclockwise`; 4/4 tests + `bayan check .` + Swift demo typecheck + break-test pass). Needs: resume to finish cleanly, then cross-model review, then `land`.

## Owner decisions settled (2026-12-28)
- Open/Save panel ownership: Dalil owns file listing/safety/naming; Lawh provides modal/sheet host + primitives (posted on `coordination.md`).
- Destructive red contrast: `#C42B2B` text/icons (AA >= 4.5:1), `#FF383C` large fills only.
- Sidebars: opt-in translucent material.
- Windows: slices 1–5 approved on `wlt1` (`agent`); post-slice-5 spike comparing Win32 common controls vs. WinUI 3 Islands; W3 asked Bayān on board.

## Next
1. After ChatGPT 5h reset (04:53): finish + review + land `builder-gpt-kr1c` (Dalil #3) and `builder-gpt-3p9p` (Midad 90° text).
2. Next safe work: Spec 024 **S1** (`:window-inactive`, live accent, contrast check) or Windows **slice 1** spike on `wlt1` (`agent`).
3. Leave owner's uncommitted `work/digest/*.md` edits untouched.
