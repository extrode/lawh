# Brief (ccc): `--fake-host` replays every key and text event

**Branch:** `test/fake-host-keys`, off `dev`. Push that branch only; do not merge, do not touch `dev` or `main`.

## Goal
`work/todo.md` line "`--fake-host` in `demo/bidi-caret/main.byn` accepts only left/right/home/end, so `scripts/demo-check.sh` cannot replay up/down, shift-, edit keys or `text` events". Make the fake host accept every event the real host sends (read the host event format the demo already parses, and `docs/architecture/001-platform-boundary.md`), and add replay cases to `scripts/demo-check.sh` for up/down, a shift-selection, backspace/delete and a `text` insert.

## How
1. Read `AGENTS.md`, `docs/lessons/for-ai.md`, `demo/bidi-caret/main.byn`, `scripts/demo-check.sh`, the event parsing in `src/kit/platform/` (or wherever the demo reads host events). Never guess the event spelling: use the one the code parses.
2. `bash scripts/install-bayan.sh`, then `bash scripts/demo-check.sh` and the installed `bayan test` (see README). Break-check: drop one new key from the fake host (length-changing), see demo-check fail, `git checkout --`.
3. Remove the todo line. Commit (conventional prefix, no AI attribution), push the branch.

## Report (last message)
Events added, demo-check and test counts, break-check result.
