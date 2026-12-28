# Current Task

OS controls plus a drawn theme (decision 023). Claude 7-day window nearly out on 2026-12-28; resume after Thu 18:00.
The owner asked for no new scheduled prompts.

## Workers (GPT; restarted 2026-12-28 13:46, still running at wrap-up; nothing lands without a review)

- `lead-gpt-i3tp` (branch `worker/lead-gpt-i3tp`): look-branch merge into dev + visual state checks. Partial work
  committed, final gates not confirmed.
- `builder-gpt-bo7a` (`worker/builder-gpt-bo7a`): move the spike demo to `prototypes/native-controls/`, fix Tab and
  Cmd+Z/C/V. Earlier work committed.
- `builder-gpt-156a` (`worker/builder-gpt-156a`): AppKit showcase text alignment (ours or AppKit's; snapshot must
  match live).

## Next

1. Read each worker's report (`pi-worker tail <id>`); resume unfinished ones, review finished ones.
2. Fluent 2 demo, before any commitment (owner): drawn Fluent 2 theme side by side with today's look, and mixed in one
   window with real OS controls. Needs the prototype from `bo7a`.
3. Then the backlog "Owner's review, 2026-12-28" in `work/todo.md`; Harf L9, L10.

## Open with owner

- Look branch merge (`work/digest/2026-12-28-macos-look-ready.md`); older digests `2026-12-27-*` (asks, Windows W1-W5).
- New ask on the board, dalil -> lawh: `NativeHost.grab` and events of another window. Not looked at.
- `docs/research/Screenshot 2026-12-27 at 10.02.12 PM.png` (untracked): copied there by accident at 09:10 while in
  Dalil; original is in `~/Pictures/screenshots`. Dalil bug or a keypress: not known.

## Traps

- Screen and input are the owner's: ask first. At most 4 jobs; `memguard run --` for heavy commands.
- `export BAYAN=$PWD/tmp/bayan/bayan-0.5.8-macos-arm64/bayan`. Neon `neon_code` can run only its verify command.
