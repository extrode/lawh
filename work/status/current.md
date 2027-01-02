# Current state (2027-01-02)

## Goal
`v0.9.0` kickoff: clean uncommitted state, run full `v0.9.0` codebase audit, drive coverage + mutation testing (`src/kit/io` first), and prepare `v0.9.0` scope.

## State
- **Shipped:** `v0.8.0` tagged on `main` (`736120a2`) and published on GitHub (`extrode/lawh`, 4 artifacts).
- **Branch:** `dev` at `08e91daf` (pushed to `origin/dev`), including post-v0.8.0 chores `chore/speedup-release-build` (`7c552960`) and `chore/adopt-bayan-board` (`f09d5708`).
- **Coverage baseline (`754091c5`, Bayān `v0.5.8` macOS arm64):** `src/kit/` production `85.80%` lines, `77.34%` branches, `19.41%` error paths (`docs/plans/2027-01-02-coverage-baseline-roadmap.md`).
- **Audit (`v0.8.0`):** `12/14` P1 + `8` P2 fixed and guarded; `3` owner-decision items held (`API-02`, `SCL-002`, `LTB-20`) in `docs/audits/2027-01-02-v080-audit/README.md`.

## Next
1. Run `v0.9.0` 3-worker full audit into `docs/audits/2027-01-02-v090-audit/`.
2. Raise `src/kit/io` (`44.30%` lines / `35.61%` branches) coverage + run mutation testing (`test/cov-io-and-mutation`).
3. Resolve `v0.9.0` scope: owner decisions (`API-02`, `SCL-002`, `LTB-20`), `@nightly` fuzz fixes (`control-fuzz` seed 190, `view-fuzz` seed 100), Bayān `v0.5.11`/`v0.6.2` pin bump, and coverage ratchet.

## Key files
- `docs/plans/2027-01-02-coverage-baseline-roadmap.md`
- `docs/audits/2027-01-02-v080-audit/README.md`
- `work/tasklist.md`, `work/todo.md`

## Traps
- **Pinned Bayān `0.5.8`:** `tmp/bayan/bayan-0.5.8-macos-arm64/bayan` (system `bayan` is `0.5.10`).
- Never run two `bayan` processes concurrently; set `BAYAN_CACHE_MAX_MB=8192 BAYAN_CC_TIMEOUT_S=1800`.
- Never use `--mode debug` for `bayan test`; use default `safe` mode (`--jobs 4`).
- Never push to `boomerang`; only `origin`. Never delete git branches.
