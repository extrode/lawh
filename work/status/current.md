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

- `028f79ed` `builder-gem-neon-d1q0`: `:window-inactive` state propagation and HC accent hues + `css-emit` flagSens check
- `d153a98c` `builder-gem-neon-2t8a`: Dalil #3 responsive grid columns (`GridColumn.hidePriority` + `window.dirty` invalidation; reviewed pass by `reviewer-ol-dspro-j964`)
- `b0c17137` `builder-gem-neon-v1it`: Midad 90° turned text (`label`/`button` `turn: .clockwise | .counterclockwise`; reviewed pass by `reviewer-ol-dspro-ylf3`)

## Follow-ups & notes
- Pre-existing on `028f79ed`: 12 failures in `look-goldens.test.byn` and `look-states.test.byn` (stale goldens / host color profile; confirmed on base before merging `d153a98c` and `b0c17137`).
- Minor follow-ups from `reviewer-ol-dspro-ylf3` (non-blocking):
  - `src/kit/ui/testkit/ui.byn:218-220`: turned-glyph box uses heuristic offsets (`cw ? 2.0 : -8.0`, depth `6.0`).
  - `tests/control-turned-text.test.byn:165-177`: CoreText test checks verticality (`h > w`), not cw vs ccw direction.
- Parked `worker/builder-gpt-kr1c` and `worker/builder-gpt-3p9p` are superseded by `d153a98c` and `b0c17137`.

## Owner decisions settled (2026-12-28)
- Open/Save panel ownership: Dalil owns file listing/safety/naming; Lawh provides modal/sheet host + primitives (posted on `coordination.md`).
- Destructive red contrast: `#C42B2B` text/icons (AA >= 4.5:1), `#FF383C` large fills only.
- Sidebars: opt-in translucent material.
- Windows: slices 1–5 approved on `wlt1` (`agent`); post-slice-5 spike comparing Win32 common controls vs. WinUI 3 Islands; W3 asked Bayān on board.

## Next
1. Spec 024 **S1** remaining (live `NSColor.controlAccentColor` in `kit.ui.style`) or **S2** (demand-driven `AnimClock`, `prefers-reduced-motion`, overlay scrollbars) or Windows **slice 1** spike on `wlt1` (`agent`).
2. Investigate/refresh the 12 pre-existing `look-goldens`/`look-states` failures (likely stale after `:window-inactive`/`macos.css` or color profile).
3. Leave owner's uncommitted `work/digest/*.md` edits untouched.
