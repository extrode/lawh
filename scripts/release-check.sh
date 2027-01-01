#!/bin/bash
# what: every release gate on the checked-out commit (plan docs/plans/2026-12-18-010-release-0-1-0.md): the full
#       suite, generated files, goldens, look, panics, demo, build (all targets), Linux, laws, structure, and on macOS
#       with an awake, unlocked screen the native window and driver checks. One line per gate: status, seconds, name.
#       Logs in tmp/release-check/. Exit 0 only when every gate passed; a native gate skipped is a failure.
#       look-check and driver-resize need the real screen (focus, the pointer, captures). An off-screen run
#       (with-screen.sh --watching) does not start them: it takes the pass a --screen run recorded for this commit, and
#       fails without one.
# use:  bash scripts/release-check.sh            # all gates
#       bash scripts/release-check.sh --screen   # only look-check and driver-resize, about 1 min of the owner's screen
#       bash scripts/release-check.sh --headless # skip the native gates (they then count as not run, exit 3)
set -uo pipefail
cd "$(dirname "$0")/.."
headless=0
[[ ${1:-} == --headless ]] && headless=1
screen=0
[[ ${1:-} == --screen ]] && screen=1
# The pinned compiler, resolved once and exported: every gate uses the same one.
export BAYAN="${BAYAN:-$(bash scripts/install-bayan.sh)}"
[[ -n "$BAYAN" ]] || { echo "release-check.sh: no bayan: scripts/install-bayan.sh failed; set BAYAN" >&2; exit 1; }
bayan=$BAYAN
logs=tmp/release-check
mkdir -p "$logs"
failed=0
gate() {
  local name=$1; shift
  local t0=$SECONDS
  "$@" > "$logs/$name.log" 2>&1
  local rc=$?
  printf '%-4s %5ss %s\n' "$([[ $rc == 0 ]] && echo ok || echo FAIL)" $((SECONDS - t0)) "$name"
  [[ $rc == 0 ]] || failed=1
}
echo "commit $(git rev-parse --short HEAD)$([[ -n $(git status --porcelain) ]] && echo ' (dirty)')"
# The commit whose screen gates passed.
passed=$logs/screen-passed
screen_gates() {
  gate look-check env BAYAN="$bayan" bash scripts/look-check-macos.sh
  gate driver-resize env BAYAN="$bayan" bash scripts/driver-resize-macos.sh
}
if [[ $screen == 1 ]]; then
  [[ -z "${LAWH_OFFSCREEN:-}" ]] || { echo "release-check.sh: --screen needs the real screen, not --watching" >&2; exit 2; }
  screen_gates
  if [[ $failed == 0 && -z $(git status --porcelain) ]]; then git rev-parse HEAD > "$passed"; fi
  exit $failed
fi
# One job: the suite holds time budgets, and in parallel it competes with itself for them.
gate test "$bayan" test --jobs 1
gate l10n bash scripts/l10n-check.sh
gate goldens bash scripts/check-goldens.sh
gate look bash scripts/check-look.sh
gate contrast node scripts/contrast-check.mjs --check
gate panics bash scripts/check-panics.sh
gate demo bash scripts/demo-check.sh
gate perf env BAYAN="$bayan" bash scripts/perf-check.sh --headless
gate build bash scripts/build-check.sh
gate linux bash scripts/linux-check.sh
gate windows bash scripts/windows-check.sh
gate laws deno run -A "$HOME/.claude/tools/laws-check.js" --run
# Warnings (worker worktrees outside .worktrees/, INDEX.md's own name) are not a release failure; errors are.
gate structure bash -c 'deno run -A "$HOME/.claude/tools/structure-audit.js" 2>&1 | tee /dev/stderr | grep -q " 0 error(s)"'
if [[ $headless == 1 || $(uname) != Darwin ]]; then
  echo "skip native gates (ui-check, driver-accept, driver-check, driver-look, look-check, driver-checkbox, driver-ax-audit, driver-resize, fuzz-replay, perf-native)"
  [[ $failed == 0 ]] && exit 3
  exit 1
fi
gate ui-check env BAYAN="$bayan" bash scripts/ui-check-macos.sh
gate driver-accept env BAYAN="$bayan" bash scripts/driver-accept-macos.sh
gate driver-check env BAYAN="$bayan" bash scripts/driver-check-macos.sh
gate driver-look env BAYAN="$bayan" bash scripts/driver-look-macos.sh
gate driver-checkbox env BAYAN="$bayan" bash scripts/driver-checkbox-macos.sh
gate driver-ax-audit env BAYAN="$bayan" bash scripts/driver-ax-audit-macos.sh
gate fuzz-replay env BAYAN="$bayan" bash scripts/ui-fuzz-replay-macos.sh
gate perf-native env BAYAN="$bayan" bash scripts/perf-check.sh --native
if [[ -z "${LAWH_OFFSCREEN:-}" ]]; then
  screen_gates
elif [[ $(cat "$passed" 2>/dev/null) == "$(git rev-parse HEAD)" && -z $(git status --porcelain) ]]; then
  echo "ok     (screen) look-check, driver-resize: passed on this commit"
else
  echo "FAIL   (screen) look-check, driver-resize: not run on this commit, or the tree is dirty: bash scripts/with-screen.sh bash scripts/release-check.sh --screen"
  failed=1
fi
exit $failed
