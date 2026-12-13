#!/usr/bin/env bash
# what: spec 013 T7 real-window close and quit check: builds driver/scope (a window with a critical task of about
#       600 ms, then a close request through `performClose:`) and runs it under `timeout 20`. Passes when the lines
#       come in the order busy-shown, task-done, closed. With --quit the request is `terminate:`: passes when
#       quit-held comes before task-done and the program exits 0. Takes one snapshot of the window while the
#       progress sheet is up, to tmp/driver-scope/sheet.png (skipped, with a note, if screencapture cannot).
#       macOS only.
#
#   BAYAN=<bayan with extern c> scripts/driver-scope-macos.sh [--quit]   # exit 0 = the order held
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-scope-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-scope-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }
mode=${1:-}
[[ -z "$mode" || "$mode" == --quit ]] || { echo "driver-scope-macos.sh: unknown argument \`$mode\`" >&2; exit 2; }

[[ -e driver/scope/kit ]] || ln -s ../../src/kit driver/scope/kit
dir=tmp/driver-scope
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
"$bayan" build driver/scope/main.byn -o "$dir/scope" >>"$log" 2>&1 || { tail -30 "$log" >&2; echo "driver-scope: cannot build" >&2; exit 1; }

out=$dir/run.out
: >"$out"
timeout 20 "$dir/scope" $mode >"$out" 2>&1 &
pid=$!
held=busy-shown
[[ "$mode" == --quit ]] && held=quit-held
for _ in $(seq 1 100); do
  grep -q "^$held " "$out" && break
  kill -0 "$pid" 2>/dev/null || break
  sleep 0.05
done
if [[ -z "$mode" ]] && grep -q "^$held " "$out"; then
  sleep 0.2
  number=$(awk '/^window /{print $2; exit}' "$out")
  if timeout 10 screencapture -x -o -l "$number" "$dir/sheet.png" 2>/dev/null && [[ -s "$dir/sheet.png" ]]; then
    echo "snapshot: $dir/sheet.png"
  else
    echo "snapshot: screencapture could not take the window"
  fi
fi
rc=0
wait "$pid" || rc=$?
grep -E '^(busy-shown|quit-held|task-done|closed|quit-replied) ' "$out" || true

order=$(grep -E '^(busy-shown|quit-held|task-done|closed|quit-replied) ' "$out" | awk '{print $1}' | tr '\n' ' ' || true)
if [[ "$mode" == --quit ]]; then
  want="quit-held task-done quit-replied "
else
  want="busy-shown task-done closed "
fi
[[ "$order" == "$want" && "$rc" -eq 0 ]] || { echo "FAIL: order \`$order\`, exit $rc; want \`$want\`, exit 0" >&2; tail -5 "$out" >&2; exit 1; }
if [[ -z "$mode" ]]; then
  done_ms=$(awk '/^task-done /{print $2; exit}' "$out")
  closed_ms=$(awk '/^closed /{print $2; exit}' "$out")
  (( closed_ms >= done_ms )) || { echo "FAIL: closed $closed_ms < task-done $done_ms" >&2; exit 1; }
fi
echo "PASS scope${mode:+ $mode}"
