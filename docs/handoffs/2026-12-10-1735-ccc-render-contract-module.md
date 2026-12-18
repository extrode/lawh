# Brief (ccc): split render contract types so raster does not reach the node table

**Branch:** `refactor/render-contract-module`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
`work/todo.md` line "Spec 003 L005/R25: `kit.ui.raster` imports only `kit.ui.render`, but that module holds the recorder, which imports `kit.ui.node`". Move the contract types the back ends use (frame, chunk, rect, paint records: whatever `src/kit/ui/raster/` references from `kit.ui.render`) into a new module (e.g. `src/kit/ui/render/contract.byn` as module `kit.ui.render.contract`, or the naming the repo's module layout uses) that imports nothing from `kit.ui.node`. `kit.ui.raster` imports only that module. Behaviour unchanged.

## How
1. Read `AGENTS.md`, `docs/lessons/for-ai.md`, `docs/laws/005-*.md` and its proof test, `docs/specs/003-*/003-spec.md` R25, everything under `src/kit/ui/render/` and `src/kit/ui/raster/`. Check how Bayān 0.4.4 maps files to modules before naming the file; never guess.
2. Move the types, update imports everywhere (`grep -rn 'kit.ui.render' src tests demo`). Tighten L005's proof so it fails if raster transitively reaches `kit.ui.node` (if the proof is a script/test in the repo; edit the proof, not the law's Statement).
3. `bash scripts/install-bayan.sh`, then the installed `bayan test` (see README); run `bash scripts/check-law.sh L005` if present. Break-check: re-add a raster → node path (length-changing), see the L005 proof fail, `git checkout --`.
4. Remove the todo line, `CHANGELOG.md` Changed line. Commit, push the branch.

## Report (last message)
Files moved, test counts, break-check result, anything left open.
