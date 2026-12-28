#!/usr/bin/env bash
# what: measure 200 of each control of spec 020 in one page (R87 to R89): making, frames, handling an input, the
#       allocations of 1,000 equal sets, how far outside the control a changed value draws, and memory for each control.
#       macOS only; builds under tmp/.
# use:  bash scripts/controls-bench.sh <run id> <out.jsonl>   appends a line for each number
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
[ "$(uname)" = Darwin ] || { echo "controls-bench: macOS only"; exit 2; }
[ $# = 2 ] || { echo "use: bash scripts/controls-bench.sh <run id> <out.jsonl>"; exit 2; }
bayan=${BAYAN:-}
[ -n "$bayan" ] || bayan=$(bash "$root/scripts/install-bayan.sh")
mkdir -p "$root/tmp/alloc"
bin="$root/tmp/controls-bench"
if [ -z "${CONTROLS_BENCH_BUILT:-}" ]; then
  "$bayan" build --mode fast "$root/tools/controls-bench/main.byn" -o "$bin" > "$bin.log" 2>&1 || { cat "$bin.log"; exit 1; }
fi
clang -O2 -Wall -dynamiclib -o "$root/tmp/alloc/count.dylib" "$root/tools/alloc-count/count.c"
commit=$(git -C "$root" rev-parse --short HEAD)
load=$(sysctl -n vm.loadavg | tr -d '{}' | awk '{print $1}')
host="$(sysctl -n machdep.cpu.brand_string), $(($(sysctl -n hw.memsize) / 1073741824)) GB"
# What the process holds at its peak, in bytes, without the counter.
peak() { /usr/bin/time -l "$bin" "$1" 2>&1 >/dev/null | awk '/peak memory footprint/ {print $1}'; }
empty=$(peak none)
line() {
  printf '{"run": "%s", "date": "%s", "suite": "controls", "case": "%s", "app": "lawh-controls-bench", "stat": "single", "n": 200, "host": "%s", "settings": "200 of the control in a scrolled page of 800 by 640, headless, fast mode, CPU time, load %s", "metric": "%s", "unit": "%s", "commit": "%s", "value": %s}\n' \
    "$1" "$(date +%F)" "$2" "$host" "$load" "$3" "$4" "$commit" "$5"
}
for kind in toggle segments radios popup tabs choices slider number combo date time calendar disclosure document-tabs search menu-button level; do
  out=$(DYLD_INSERT_LIBRARIES="$root/tmp/alloc/count.dylib" "$bin" "$kind")
  while read -r metric value; do
    case $metric in *-us) unit=us ;; *-ms) unit=ms ;; *-pt) unit=pt ;; *) unit=count ;; esac
    line "$1" "$kind" "$metric" "$unit" "$value"
  done <<< "$out" >> "$2"
  bytes=$(( ($(peak "$kind") - empty) / 200 ))
  line "$1" "$kind" memory-per-control bytes "$bytes" >> "$2"
  echo "$kind" $(awk '{print $1 "=" $2}' <<< "$out") "memory-per-control=$bytes"
done
