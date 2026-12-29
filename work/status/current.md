# Current state (2026-12-29)

## Goal
Ship **Lawh `v0.5.0`** to `origin` (`github.com/extrode/lawh`) from `release/0.5.0`, then pop the owner's stashed `work/digest/*.md` edits back onto `dev`.

## Landed on `dev`
- Spec 024 S1 (`1b1d03b1`): live `NSColor.controlAccentColor` RGB + WCAG AA `AccentPalette`.
- Spec 024 S2 (`b3b995de`): demand-driven `AnimClock`, switch/segment/sheet/scrollbar animations, `prefers-reduced-motion`.
- Spec 024 S3 (`ed387a5`): borderless child `NSWindow` popovers (`LawhOffscreenWindow` under `LAWH_OFFSCREEN=1`).
- Spec 024 S4 (`9806770`): macOS 26 chrome polish (`:window-inactive`, destructive red `#C42B2B`/`#FF383C`, opt-in sidebar material).
- Spec 024 S5 (`3f40e91`): AppKit parity twin (`popup-size` 112/112, `button-press` 88/88, 0 bounds errors, refreshed goldens).
- Release-gate fixes (`ab144e1`, `508b177`): `RuleIndex` `@media` bitmask + matcher-run dedup (Windows gallery 18/18 pass), `linux-check.sh --jobs 1`, deterministic `NativeHost.settings()` for driven/`--driver`/snapshot hosts, `paintExtent` glyph sidebearing pad, refreshed native goldens, Windows `comptime` guard on `tests/run-task.test.byn:598`.

## State
- Branch `release/0.5.0` cut off `dev`; `CHANGELOG.md`, `package.byn`, and `README.md` updated for `0.5.0`.
- Owner's 3 `work/digest/*.md` edits safely stashed in `git stash@{0}` (`owner work/digest edits before v0.5.0 release`).

## Next
1. Run off-screen `scripts/release/preflight.sh 0.5.0` under `with-screen.sh --watching`.
2. Ping owner for ~1 min unlocked screen -> run `bash scripts/with-screen.sh bash scripts/release-check.sh --screen`.
3. Run `bash scripts/release/ship.sh 0.5.0 --execute`, verify `gh release view v0.5.0 -R extrode/lawh`, then `git stash pop` on `dev`.
4. After release: Windows slice 1 spike on `wlt1` (`agent`).
