# Current Task

Unattended run toward the next version (2026-12-27). Claude workers only (`asRequested`); Neon reviews, else Claude
`reviewer`. Digests in `work/digest/`. 0.4.1 is released; `dev` holds unreleased work.

## Running at 19:00 limit (resume by id; reports in `~/.pi/workers/jobs/<id>/`)

- `lead-q6l2`: `feat/mac-controls-look` (`.worktrees/look`, includes spec 020 and `dev`). Step A make green (9 tests,
  goldens), B decision 022 (AppKit sizes, app-settable), C owner list `docs/research/mac-look-gaps-2026-12-27.md`.
  Before/after copy: `tmp/look-audit/index.md`.
- `lead-srnq`: `fix/harf-scrollbars` (`.worktrees/harf`), wrapped textView bar after re-overflow.
- `lead-yifu`: `fix/midad-memory` (`.worktrees/mem`), finishing one label-release test. Spare surface now volatile
  (1512x945: 59 -> 37 MB), `measurer.release`.
- bg `786726`: full checks on `.worktrees/l3` then `.worktrees/harfbugs`; log `tmp/full-l3-harfbugs.log`.

## Next

1. Read that log. `feat/textview-l3`: two review fixes unproven (caret column off-screen: red-check by
   `ed.needsFonts = false` at `textview-input.byn:157`; sideways range). Then review, merge into `dev`.
2. `fix/harf-bugs` (`lead-qq54`, L5/L12/L13/L17/L24): check goldens, review, merge.
3. Review and merge scroll bars and Midad memory; board lines Done (Midad's two are Taken).
4. Look branch: review, show the owner live apps (he judges those, not small screenshots), then merge.
5. Then Harf L9, L10, design `docs/research/harf-asks-design.md`; adoptable controls
   `docs/research/adoptable-controls-2026-12-27.md`; Markdown L7.

## Open with owner

Digests `2026-12-27-asks-on-dev.md` (Q2-Q3, Q5-Q7; Q4 answered) and `-windows-plan.md` (W1-W5; no Windows build
until W1). Owner is at the machine: ask before screen or input use.

## Traps

- Neon `neon-think1` fails (ProcessSingleton); use a `reviewer` worker.
- At most 4 jobs; `memguard run --` for heavy commands; `export BAYAN=$PWD/tmp/bayan/bayan-0.5.8-macos-arm64/bayan`.
