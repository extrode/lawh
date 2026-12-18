#!/usr/bin/env bash
# what: stop a screen run: the with-screen.sh job holding /tmp/screen-runner.lock, any other with-screen.sh, every
#       process under them (gates, demos, probes), and caffeinate. Safe when nothing runs.
# use:  bash scripts/screen-stop.sh
set -uo pipefail
tree() { local c; for c in $(pgrep -P "$1"); do tree "$c"; done; echo "$1"; }
pids=()
holder=$(cat /tmp/screen-runner.lock/pid 2>/dev/null || true)
[[ -n "$holder" ]] && pids+=("$holder")
for p in $(pgrep -f 'with-screen\.sh'); do [[ $p != $$ ]] && pids+=("$p"); done
victims=()
for p in "${pids[@]+"${pids[@]}"}"; do kill -0 "$p" 2>/dev/null && victims+=($(tree "$p")); done
for p in $(pgrep -f '^caffeinate -dimsu'); do victims+=("$p"); done
if [[ ${#victims[@]} == 0 ]]; then echo "screen-stop: nothing running"; exit 0; fi
kill -TERM "${victims[@]}" 2>/dev/null
sleep 1
kill -KILL "${victims[@]}" 2>/dev/null
rm -rf /tmp/screen-runner.lock
echo "screen-stop: stopped ${#victims[@]} processes"
