#!/usr/bin/env bash
# what: asks-audit row 6 headless check: builds driver/task-process (a compute task whose work runs `/bin/echo`,
#       `/usr/bin/true`, a missing program and `/bin/sleep 0.2` through `Io.run`, on the fake platform, no window) and
#       runs it. Passes when every case prints PASS, the sleep one only if the UI fiber kept turning meanwhile.
#
#   BAYAN=<bayan> scripts/task-process-check.sh        # exit 0 = all cases pass
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "task-process-check.sh: set BAYAN to a bayan" >&2; exit 2; }

[[ -e driver/task-process/kit ]] || ln -s ../../src/kit driver/task-process/kit
dir=tmp/task-process
mkdir -p "$dir"
"$bayan" build driver/task-process/main.byn -o "$dir/task-process" >"$dir/build.log" 2>&1 || { tail -30 "$dir/build.log" >&2; echo "task-process: cannot build" >&2; exit 1; }
timeout 60 "$dir/task-process"
