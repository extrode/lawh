#!/usr/bin/env bash
# what: stop a screen run: the with-screen.sh job holding /tmp/screen-runner.lock and every process under it (gates,
#       demos, probes, its caffeinate). Runs waiting for the lock go on. Safe when nothing runs.
# use:  bash scripts/screen-stop.sh
set -uo pipefail
tree() { local c; for c in $(pgrep -P "$1"); do tree "$c"; done; echo "$1"; }
holder=$(cat /tmp/screen-runner.lock/pid 2>/dev/null || true)
victims=()
[[ -n "$holder" ]] && kill -0 "$holder" 2>/dev/null && victims=($(tree "$holder"))
if [[ ${#victims[@]} == 0 ]]; then echo "screen-stop: nothing running"; exit 0; fi
kill -TERM "${victims[@]}" 2>/dev/null
sleep 1
kill -KILL "${victims[@]}" 2>/dev/null
# A waiting run may have taken the lock by now: remove it only while it is still the stopped job's.
[[ $(cat /tmp/screen-runner.lock/pid 2>/dev/null) == "$holder" ]] && rm -rf /tmp/screen-runner.lock
echo "screen-stop: stopped ${#victims[@]} processes"
