# Current Task

Unattended run toward the next version. Claude workers only (`asRequested`); Neon reviews, else Claude `reviewer`.
Digests in `work/digest/`. 0.4.1 is released; `dev` holds unreleased work.

## State (2026-12-28)

- On `dev`: Midad memory fixes, Harf scroll bar fix, Harf L5/L12/L13/L17/L24, text view looks (Midad L3). Full checks
  passed on each branch before its merge.
- `feat/mac-controls-look` (`.worktrees/look`): checks passed with `dev` as of `1a03c90b`; not merged, waiting for the
  owner to judge live apps (`work/digest/2026-12-28-macos-look-ready.md`).

## Next

1. Owner's answer on the digest. Then merge `dev` into the look branch (text view looks came in after its checks;
   expect conflicts in `ui.byn`, `shape.byn`), run `tmp/full-checks.sh .worktrees/look`, merge.
2. Harf L9, L10, design `docs/research/harf-asks-design.md`; adoptable controls
   `docs/research/adoptable-controls-2026-12-27.md`; Markdown L7.
3. Release once the look work is in.

## Open with owner

Digests `2026-12-28-macos-look-ready.md` (Q1, Q2), `2026-12-27-asks-on-dev.md` (Q2-Q3, Q5-Q7) and `-windows-plan.md`
(W1-W5; no Windows build until W1). Owner is at the machine: ask before screen or input use.

## Traps

- Claude's weekly allowance was at 6% on 2026-12-28: avoid new workers where possible.
- Neon `neon-think1` fails (ProcessSingleton); use a `reviewer` worker.
- At most 4 jobs; `memguard run --` for heavy commands; `export BAYAN=$PWD/tmp/bayan/bayan-0.5.8-macos-arm64/bayan`.
