# Current Task

OS controls plus a drawn theme (decision 023). The three queued workers (`156a`, `bo7a`, `i3tp`) and the Dalil
`NativeHost.grab` fix are now merged on `dev`.

## Merged this session

- `builder-gpt-156a` → `42ca5758` (AppKit showcase text alignment & native tab snapshots; `reviewer-gem-neon-teuf` pass).
- `builder-gpt-bo7a` → `1cc193c1` (AppKit controls prototype in `prototypes/native-controls/` + minimal kit hooks;
  `reviewer-gem-neon-ng1c` pass; 2 minor prototype nits left: clear `target`/`delegate` before `CFRelease`, wrap
  `probeKeyboard` in autorelease pool).
- `lead-gpt-i3tp` → `fd119d7c` (`feat/mac-controls-look` merge + off-screen macOS control state matrix + field focus
  ring fix; L043 passed 13/13 → law gate 36/36; `reviewer-gem-neon-9yaq` pass).
- Direct fix → `d78fd802` (`NativeHost.grab` ignores other windows' mouse-downs; Dalil V9 ask moved to Done on board;
  124/124 tests pass, break-tested).

## Next

1. Fluent 2 demo, before any commitment (owner): drawn Fluent 2 theme side by side with today's look, and mixed in one
   window with real OS controls (uses `prototypes/native-controls/` from `bo7a`).
2. Dalil board asks: searchable `popUpMenu` native menu (**blocking G5**), driver op for native menus (off-screen).
3. Backlog "Owner's review, 2026-12-28" in `work/todo.md`; Harf L9, L10; Midad asks (90° text, L7 per-row height).

## Open with owner

- `work/digest/2026-12-28-macos-look-ready.md` (Q1 live look check, Q2 sidebar translucent material default); older
  digests `2026-12-27-*` (asks, Windows W1-W5).
- `docs/research/Screenshot 2026-12-27 at 10.02.12 PM.png` (untracked): accidental copy; original in
  `~/Pictures/screenshots`.

## Traps

- Screen and input are the owner's: ask first. At most 4 jobs; `memguard run --` for heavy commands.
- `export BAYAN=$PWD/tmp/bayan/bayan-0.5.8-macos-arm64/bayan`.
- Review rule: `reviewer-gpt` shares the model of `*-gpt` workers; use `reviewer-gem-neon` (`asRequested: true`).
