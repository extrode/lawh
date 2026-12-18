# Brief (ccc): spec 003 T11, render goldens on Linux x64

**Branch:** `test/linux-goldens`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
Spec 003 R14 (`docs/specs/003-renderer/003-spec.md`) says goldens pass unchanged on every platform: the rasterizer is
integer-only, so the seven PNGs in `tests/golden/render/` (made on macOS arm64) must match byte for byte on Linux
x64. Task T11 in `docs/specs/003-renderer/003-tasks.md`.

## How
1. Read `AGENTS.md` and `docs/lessons/for-ai.md`.
2. `bayan=$(bash scripts/install-bayan.sh)` (downloads the pinned v0.4.4 for Linux x64 into `tmp/bayan/`, checks its
   SHA-256).
3. Run `"$bayan" test` from the repo root. Expected: 169 passed, 0 failed. The golden tests are in
   `tests/render-goldens.test.byn` (each one draws twice and compares with the embedded PNG).
4. Run `BAYAN="$bayan" bash scripts/check-goldens.sh`; expected last line `goldens ok`.
5. Run `bash scripts/gen-goldens.sh render` (it rewrites `tests/golden/render/*.png` from the scenes), then
   `git status --short tests/golden/render/`: expected no change. If any PNG changes, do not commit it: report the
   file names and the first failing test message from step 3 (it names the pixel, expected and actual BGRA).
6. Do not change any code under `src/`. If a test fails, report it; do not fix it.
7. Write `docs/handoffs/2026-12-10-1001-ccc-linux-goldens-result.md` with: `uname -a`, the bayan path, the exact last
   lines of steps 3–5, and the verdict. Commit it (`test: …`, no AI attribution) and push the branch.

## Report (last message)
Test counts (passed / failed), `check-goldens.sh` result, whether `gen-goldens.sh render` changed any PNG, and any
failure message verbatim.
