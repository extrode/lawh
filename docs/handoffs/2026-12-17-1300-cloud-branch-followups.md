# Handoff: follow-ups from the landed cloud-session branches

Written 2026-12-17 from the pi session in `~/.pi` (lawh had uncommitted work, so this sits in the
fallback location; move it into `docs/handoffs/` if you want it on record).

## What happened

The unattended Claude cloud spender (`ccc-offload.sh daily`, archived and now switched off) left two
branches on the boomerang mirror. A pi builder merged both into dev today (merge `e6e3e26`):

- `auto/2026-12-12-1`: spec 001 R5/R6 acceptance wording, `1 + d + siblings`. Its report:
  `docs/handoffs/2026-12-12-auto-result.md`.
- `auto/2026-12-14-1`: `src/kit/driver/protocol.byn`, a hello answer with an empty backend keeps its
  `capabilities` (+ test). Its report: `docs/handoffs/2026-12-14-auto-result.md`.

`bayan test` (0.5.6, macOS) after both: 1857 passed, 0 failed. The builder first committed conflict
markers in `docs/lessons/for-ai.md` and fixed them in two follow-up commits; the file was checked clean.
Not run: `scripts/*.sh`, structure-audit, laws-check.

## To do (owner asked this session to settle them)

1. `work/todo.md:36` (laws-style `t.root` fallback) and `:37` (O(n) `dump` test counts only moves):
   the 12-12 report says `1607adb` ("count depth lookups in Table.steps; fail L011 harness on append
   failure") already fixed both. Check the code, then drop the lines that are done.
2. `work/todo.md:243` and `docs/lessons/for-ai.md:118`: "`bayan test` does not link on linux-x64 at
   the 0.5.3 pin" (macOS symbols from kit.platform/kit.driver). Seen by the cloud container at 0.5.3.
   Nobody has checked Linux at the 0.5.6 pin: the macOS run says nothing about it. If a Linux host is
   at hand (e.g. the offload VM other repos use), run `bayan test` there at 0.5.6; if it still fails
   it is a real breach of the constitution's headless rule (`docs/constitution.md:21`) and stays as a
   todo; if it links, drop both lines.
3. Then push dev to origin (the owner has allowed pushing; dev was 20 commits ahead of origin/dev).

Leave the four modified `scripts/cleanup/*.sh` alone unless they are yours.
