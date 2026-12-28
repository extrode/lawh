#!/usr/bin/env bash
# Off-screen smoke test. Pass a built native-controls binary and a directory for evidence.
set -euo pipefail
bin=${1:?usage: check.sh /path/to/native-controls /path/to/evidence}
out=${2:?usage: check.sh /path/to/native-controls /path/to/evidence}
mkdir -p "$out"
export LAWH_OFFSCREEN=1
"$bin" --probe "$out/demo" > "$out/probe.txt"
"$bin" --fake-host tab,tab > "$out/fake.txt"
"$bin" --snapshot "$out/drawn.png" --snapshot-scale 2 > "$out/snapshot.txt"
for action in 'Push button clicked' 'Default button clicked' 'Checkbox: OFF' 'Switch: OFF' \
    'Text field: ""' 'Search field: ""' 'Segmented: index 0' 'Pop-up: Alpha (#0)' 'Slider: 50'; do
    grep -Fxq "action: $action" "$out/probe.txt"
done
grep -Fxq 'responder: makeFirstResponder(text)=true, routes=true' "$out/probe.txt"
grep -Fxq 'responder: restored Lawh input=true, native owns=false' "$out/probe.txt"
grep -Fxq 'menu hit AppKit: raw=true, repaired=false' "$out/probe.txt" || {
    echo 'menu repair did not remove the native hit' >&2
    exit 1
}
grep -Fxq 'scroll offset: 13' "$out/probe.txt"
grep -Fxq 'clip: viewport=84, slider-y-up=69, slider-height=28, masks=true' "$out/probe.txt"
grep -Fxq 'snapshot: layer=true, cache=true' "$out/probe.txt"
grep -Eq '^fake: window=0, presents=[1-9][0-9]*, native event=\(none\)$' "$out/fake.txt"
for png in demo demo-cache demo-menu-raw demo-menu-repaired demo-scroll drawn; do
    test -s "$out/$png.png"
done
! cmp -s "$out/demo-menu-raw.png" "$out/demo-menu-repaired.png"
! cmp -s "$out/demo.png" "$out/demo-scroll.png"
printf 'native-controls off-screen smoke passed: %s\n' "$out"
