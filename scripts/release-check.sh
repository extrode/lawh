#!/bin/bash
# what: every release gate on the checked-out commit (plan docs/plans/2026-12-18-010-release-0-1-0.md): the full
#       suite, generated files, goldens, look, panics, demo, build (all targets), Linux, laws, structure, and on macOS
#       with an awake, unlocked screen the native window and driver checks. One line per gate: status, seconds, name.
#       Logs in tmp/release-check/. Exit 0 only when every gate passed; a native gate skipped is a failure.
#       Linux and Windows run beside the local gates and are reported at the end. Only the native gates hold the screen
#       lock: a full run outside with-screen.sh takes it for them alone (--watching when LAWH_OFFSCREEN is set).
#       look-check and driver-resize need the real screen (focus, the pointer, captures). An off-screen run
#       (with-screen.sh --watching) does not start them: it takes the pass a --screen run recorded for this commit, and
#       fails without one.
#       windows-ui-check needs a logged-on Windows host and moves its pointer, so it is never run here: the full and
#       --headless runs print it as a "skip" line, which does not change the exit code.
# use:  bash scripts/release-check.sh            # all gates
#       bash scripts/release-check.sh --screen   # only look-check and driver-resize, about 1 min of the owner's screen
#       bash scripts/release-check.sh --headless # skip the native gates (they then count as not run, exit 3)
#       bash scripts/with-screen.sh [--watching] bash scripts/release-check.sh --native-only   # only the native gates
#       bash scripts/release-check.sh --fast     # while coding, not a release pass: the cheap gates and the tests of
#                                                # modules changed since HEAD; no screen, no remote host
#       bash scripts/release-check.sh --static   # only the cheap gates (l10n, look, contrast, structure); no tests
#       env: LAWH_TEST_JOBS (test blocks at once, default 4; 1 runs the suite one at a time)
set -uo pipefail
cd "$(dirname "$0")/.."
mode=${1:-all}
case $mode in
  all|--headless|--native-only|--screen|--fast|--static) ;;
  *) echo "usage: release-check.sh [--headless|--native-only|--screen|--fast|--static]" >&2; exit 2 ;;
esac
[[ $mode != --native-only || $(uname) == Darwin ]] || { echo "release-check.sh: --native-only needs macOS" >&2; exit 2; }
# The pinned compiler, resolved once and exported: every gate uses the same one.
export BAYAN="${BAYAN:-$(bash scripts/install-bayan.sh)}"
[[ -n "$BAYAN" ]] || { echo "release-check.sh: no bayan: scripts/install-bayan.sh failed; set BAYAN" >&2; exit 1; }
bayan=$BAYAN
# This tree's programs outgrow Bayān's default cache cap (2048 MB), and builds then evict each other.
export BAYAN_CACHE_MAX_MB=${BAYAN_CACHE_MAX_MB:-8192}
# A gate's build needs no build id, and a stamp changes a source file under every program built after it.
export LAWH_NO_STAMP=1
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
  return $rc
}
# remote <name>: starts scripts/<name>-check.sh as a gate in a process group of its own, so the trap can stop its ssh
# too. The gate's line goes to <name>.line, its exit code to <name>.rc.
remotes=()
remote() {
  local name=$1
  : > "$logs/$name.rc"
  set -m
  { gate "$name" bash "scripts/$name-check.sh" > "$logs/$name.line"; echo $? > "$logs/$name.rc"; } </dev/null &
  set +m
  remotes+=("$name:$!")
}
stop_remotes() {
  local r
  for r in ${remotes[@]+"${remotes[@]}"}; do kill -TERM -- "-${r#*:}" 2>/dev/null; done
}
trap stop_remotes EXIT
# Waits for the remote gates and prints their lines.
collect_remotes() {
  local r name
  for r in ${remotes[@]+"${remotes[@]}"}; do
    name=${r%%:*}
    wait "${r#*:}"
    cat "$logs/$name.line"
    [[ $(cat "$logs/$name.rc") == 0 ]] || failed=1
  done
  remotes=()
}
echo "commit $(git rev-parse --short HEAD)$([[ -n $(git status --porcelain) ]] && echo ' (dirty)')"
# The commit whose screen gates passed.
passed=$logs/screen-passed
screen_gates() {
  gate look-check env BAYAN="$bayan" bash scripts/look-check-macos.sh
  gate driver-resize env BAYAN="$bayan" bash scripts/driver-resize-macos.sh
}
if [[ $mode == --screen ]]; then
  [[ -z "${LAWH_OFFSCREEN:-}" ]] || { echo "release-check.sh: --screen needs the real screen, not --watching" >&2; exit 2; }
  screen_gates
  if [[ $failed == 0 && -z $(git status --porcelain) ]]; then git rev-parse HEAD > "$passed"; fi
  exit $failed
fi
# The gate this script leaves out, said in the summary so that a pass does not read as covering it.
skipped_windows_ui() {
  echo "skip windows-ui (not run by release-check; needs a logged-on Windows host): bash scripts/windows-ui-check.sh"
}
cheap_gates() {
  gate l10n bash scripts/l10n-check.sh
  gate look bash scripts/check-look.sh
  gate contrast node scripts/contrast-check.mjs --check
  # Warnings (worker worktrees outside .worktrees/, INDEX.md's own name) are not a release failure; errors are.
  gate structure bash -c 'deno run -A "$HOME/.claude/tools/structure-audit.js" 2>&1 | tee /dev/stderr | grep -q " 0 error(s)"'
}
headless_gates() {
  local tested=0 built=0
  remote linux
  remote windows
  cheap_gates
  # Tests that hold a time budget are @serial: they run alone, after the parallel ones.
  gate test "$bayan" test --jobs "${LAWH_TEST_JOBS:-4}" && tested=1
  gate goldens bash scripts/check-goldens.sh
  # Before the gates that build some of the same programs again: they then find them in the cache.
  gate build bash scripts/build-check.sh --full-link && built=1
  gate panics bash scripts/check-panics.sh
  gate demo env LAWH_REUSE_BUILD=$built bash scripts/demo-check.sh
  gate perf env BAYAN="$bayan" bash scripts/perf-check.sh --headless
  # The laws' tests are part of the suite: when it passed above, check-law.sh does not run them again.
  gate laws env LAWH_TEST_PASSED=$tested deno run -A "$HOME/.claude/tools/laws-check.js" --run
}
native_gates() {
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
}
if [[ $mode == --static ]]; then
  cheap_gates
  exit $failed
fi
if [[ $mode == --fast ]]; then
  cheap_gates
  gate test "$bayan" test --changed --jobs "${LAWH_TEST_JOBS:-4}"
  exit $failed
fi
if [[ $mode == --native-only ]]; then
  native_gates
  exit $failed
fi
headless_gates
if [[ $mode == --headless || $(uname) != Darwin ]]; then
  collect_remotes
  skipped_windows_ui
  echo "skip native gates (ui-check, driver-accept, driver-check, driver-look, look-check, driver-checkbox, driver-ax-audit, driver-resize, fuzz-replay, perf-native)"
  [[ $failed == 0 ]] && exit 3
  exit 1
fi
if [[ -n "${LAWH_SCREEN_HELD:-}" ]]; then
  native_gates
else
  bash scripts/with-screen.sh ${LAWH_OFFSCREEN:+--watching} bash scripts/release-check.sh --native-only || failed=1
fi
collect_remotes
skipped_windows_ui
exit $failed
