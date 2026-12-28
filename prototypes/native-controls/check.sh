#!/usr/bin/env bash
# Off-screen smoke test. Pass a built native-controls binary and a directory for evidence.
set -euo pipefail
bin=${1:?usage: check.sh /path/to/native-controls /path/to/evidence}
out=${2:?usage: check.sh /path/to/native-controls /path/to/evidence}
mkdir -p "$out"
export LAWH_OFFSCREEN=1
if ! "$bin" --probe "$out/demo" > "$out/probe.txt"; then
    tail -24 "$out/probe.txt" >&2
    exit 1
fi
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
grep -Fxq 'mixed tab: forward=true, backward=true, stops=21' "$out/probe.txt"
for kind in 5 6; do
    grep -Fxq "edit keys kind=$kind: bare undo=false, unchanged=true, undo=true, redo=true, select=true, copy=true, cut=true, paste=true" "$out/probe.txt"
done
grep -Fxq 'scroll offset: 13' "$out/probe.txt"
grep -Fxq 'clip: viewport=84, slider-y-up=69, slider-height=28, masks=true' "$out/probe.txt"
grep -Fxq 'snapshot: layer=true, cache=true' "$out/probe.txt"
grep -Eq '^fake: window=0, presents=[1-9][0-9]*, native event=\(none\)$' "$out/fake.txt"
for png in demo demo-cache demo-menu-raw demo-menu-repaired demo-scroll drawn; do
    test -s "$out/$png.png"
done
if cmp -s "$out/demo-menu-raw.png" "$out/demo-menu-repaired.png" || cmp -s "$out/demo.png" "$out/demo-scroll.png"; then
    echo 'expected the menu repair and scroll to change the image' >&2
    exit 1
fi
printf 'native-controls off-screen smoke passed: %s\n' "$out"
