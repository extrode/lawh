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
- `087ae6cf` `builder-gem-neon-0w07`: Spec 024 S3 `material.byn` view lifecycle & slot-matching hygiene (reviewed pass by `reviewer-ol-dspro-o2j5`)
- `c614237a` `builder-gem-neon-7nr5`: Spec 024 S2 standalone demand-driven `AnimClock` (reviewed pass by `reviewer-ol-dspro-gu8l`)
- `b7f5961c` `builder-gem-neon-vhje`: Regenerated 26 stale macOS look goldens + updated 7 stale assertions (`dev` full suite: **3808 passed, 0 failed**; reviewed pass by `reviewer-ol-dspro-vib0`)
- Spec 024 S2 wiring (`feat/spec-024-s2-anim-wiring`): wired `AnimClock` into `Ui`, `Platform.wakeIn`, `prefers-reduced-motion`, switch knob slide, segmented pill slide (`RectPrim`), sheet presentation, and overlay scrollbar hold/fade + hover reveal (`3829 passed, 0 failed`)
- Spec 024 S1 live accent (`feat/spec-024-s1-live-accent`): live `NSColor.controlAccentColor` RGB in `PlatformSettings`, `AccentSlot` emission in `kit.css`/`look-gen.byn`, hue-preserving WCAG AA `AccentPalette` in `kit.ui.style`, and `Ui.readSettings` wiring (`3833 passed, 0 failed`)

## Follow-ups & notes
- Owner routing preference (2026-12-29): build on Gemini Neon when not waiting on ChatGPT; for cross-model reviews use `reviewer-gpt` (Sol/Astra) when available, paid Ollama (`reviewer-ol-dspro`) only when other models are exhausted.
- Minor non-blocking follow-ups from reviews:
  - `src/kit/ui/testkit/ui.byn:218-220`: turned-glyph box uses heuristic offsets (`cw ? 2.0 : -8.0`, depth `6.0`).
  - `tests/control-turned-text.test.byn:165-177`: CoreText test checks verticality (`h > w`), not cw vs ccw direction.
  - `src/kit/platform/macos/material.byn:30`: add explicit NaN size test case in `tests/macos-material.test.byn`.
  - `src/kit/ui/anim/clock.byn`: consider renaming `*Ms` to `*Millis` to match existing `grammar.nouns` (`millis`).
- Parked `worker/builder-gpt-kr1c` and `worker/builder-gpt-3p9p` are superseded by `d153a98c` and `b0c17137`.

## Owner decisions settled (2026-12-28)
- Open/Save panel ownership: Dalil owns file listing/safety/naming; Lawh provides modal/sheet host + primitives (posted on `coordination.md`).
- Destructive red contrast: `#C42B2B` text/icons (AA >= 4.5:1), `#FF383C` large fills only.
- Sidebars: opt-in translucent material.
- Windows: slices 1–5 approved on `wlt1` (`agent`); post-slice-5 spike comparing Win32 common controls vs. WinUI 3 Islands; W3 asked Bayān on board.

## Next
1. Spec 024 **S3** remaining: borderless child `NSWindow` popovers (`LawhOffscreenWindow` under `LAWH_OFFSCREEN=1`).
2. Spec 024 **S4–S5**: drawn theme polish, AppKit parity twin, and `v0.5.0` release.
3. Windows **slice 1** spike on `wlt1` (`agent`).
4. Leave owner's uncommitted `work/digest/*.md` edits untouched.
