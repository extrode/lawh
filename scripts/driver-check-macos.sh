#!/usr/bin/env bash
# what: spec 007 T12: every ui-check script (scripts/ui-check-macos.sh's cases and its composed-input case) replayed
#       through lawh-driver (driver/check/main.byn) against the same script run headless (--keys --snapshot), but the
#       ones `skipped` names, with why. For each script the app's event log and last frame must be the same; a difference fails the script and names
#       it, with the first differing log line or the differing pixel region. Prints the per-action overhead (action
#       start to settled frame, as the driver's answers time it) as median and p95 per demo app.
#       Also checks: the user's general pasteboard is unchanged (tools/driver/pasteboard.byn reads it before and
#       after, read only; nothing here writes it), and driver input reaches only the app under test (R9): a second
#       demo, a sentinel on its own channel, must log no input event during the run, and no app of this run may
#       become the frontmost app. What cannot be checked here is printed as a manual step.
#       Spec 007 R11 (T13): every reachable spec 006 macOS case of testdata/driver/edit-mac-cases.json (written by
#       tools/edit/gen-catalogue.byn, checked fresh here) runs through lawh-driver (driver/edit/main.byn) on a fresh caret
#       demo; the field's text and selection (AX value and AXSelectedTextRange) must be the case's start after its setup
#       and its expected state after its input. Prints pass or fail per row and the totals; a case marked expectedFail
#       (a spec 006 bug with a work/todo.md entry) counts apart, and fails the run if it passes.
#       Needs the Accessibility grant (System Settings > Privacy & Security > Accessibility). Do not type, click or
#       move the pointer over the demo windows while it runs. macOS only.
#
#   BAYAN=<bayan with extern c> scripts/driver-check-macos.sh        # exit 0 = every script agrees
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "driver-check-macos.sh: macOS only" >&2; exit 2; }
# With VoiceOver on, AppKit animates a resize made through Accessibility: the app logs sizes in between, and the logs differ.
! pgrep -xq VoiceOver || { echo "driver-check-macos.sh: VoiceOver is on; turn it off (cmd-F5) and run again" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "driver-check-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }

dir=tmp/driver-check
mkdir -p "$dir"
log=$dir/build.log
: >"$log"
board=lawh.driver-check.$$
build() { "$bayan" build "$1" -o "$2" >>"$log" 2>&1 || { bash scripts/stamp-build.sh --reset; tail -30 "$log" >&2; echo "driver-check: cannot build $1" >&2; exit 1; }; }
bash scripts/stamp-build.sh
build demo/bidi-caret/main.byn "$dir/bidi-caret"
build demo/window/main.byn "$dir/window"
build demo/gallery/main.byn "$dir/gallery"
build demo/menu-keys/main.byn "$dir/menu-keys"
build demo/edit-keys/main.byn "$dir/edit-keys"
build demo/grid-edit/main.byn "$dir/grid-edit"
build driver/check/main.byn "$dir/check"
build tools/driver/pasteboard.byn "$dir/pasteboard"
build driver/edit/main.byn "$dir/edit"
bash scripts/stamp-build.sh --reset
driver=$(bash scripts/build-driver.sh "$dir/lawh-driver")

# The cases are ui-check's, read from it, so the two never drift apart: its block from `alternate=""` to the end of
# `cases=(…)` runs here, so the scripts it builds in shell variables (drive-alternate, drive-resize-edges) are expanded.
cases=()
source <(sed -n '/^alternate=""$/,/^)$/p' scripts/ui-check-macos.sh)
[[ ${#cases[@]} -gt 0 ]] || { echo "driver-check: no cases found in scripts/ui-check-macos.sh" >&2; exit 1; }
for c in "${cases[@]}"; do
  [[ $c != *'$'* ]] || { echo "driver-check: a ui-check case was not expanded: ${c:0:80}" >&2; exit 1; }
done
# The ui-check cases lawh-driver cannot give the snapshot's events, by name, and why. Its input is real: events posted
# to the app as a user's would be, and a window resized through Accessibility. ui-check keeps them for the --ui-script
# window, whose script points are content points.
skipped() { # skipped <name>: why the driver does not replay case <name>, or nothing
  case $1 in
    caret-edge-clicks | caret-corner-drags | drive-resize-edges)
      echo "it presses in the window's resize zones (3 pt inside an edge, a 12 pt bottom corner: Native.resizeEdges), where real input resizes the window (appkit.byn grab), not clicks" ;;
    caret-tiny-window)
      echo "a window resized through Accessibility keeps its title bar's minimum width (40x40 gives 87x40), and its presses are in the resize zones" ;;
    caret-control-text | grid-edit-refused)
      echo "a keyboard types a tab or a newline as a key (Tab, Return), not as text; the driver's type cannot give \`text 09\` or \`text 0a\`" ;;
    menu-standard-keys)
      echo "in an app that is not in front, as the driver's is, ⌘H and ⌘M reach the window as keys instead of running their menu items" ;;
    drive-scroll-phases)
      echo "it swipes with two fingers, which has no driver request" ;;
    drive-two-moves | drive-alternate | drive-drag-outside)
      echo "its mouse-down, mouse-move and mouse-up steps have no driver request (a pointer act is a click, drag or scroll); it checks the --ui-script window's one event in flight" ;;
  esac
}
compose_keys=$(sed -n 's/^compose_keys="\(.*\)"$/\1/p' scripts/ui-check-macos.sh)
compose_text=$(sed -n 's/^compose_text="\(.*\)"$/\1/p' scripts/ui-check-macos.sh)

"$dir/pasteboard" >"$dir/pasteboard-before.txt"

# R9 sentinel: a second demo on its own channel (a --driver window, never active), quit through it at the end so its
# event lines come out. Every input it logs is a post that went to the wrong process.
rm -f "$dir/sentinel.fifo"
mkfifo "$dir/sentinel.fifo"
"$dir/bidi-caret" --driver --size 300x120 --log-events --pasteboard "$board.sentinel" <"$dir/sentinel.fifo" >"$dir/sentinel.out" 2>&1 &
sentinel=$!
exec 3>"$dir/sentinel.fifo"
# The frontmost app, sampled while the scripts run: a demo of this run must never be it. Each line is its pid and its
# executable's path, read now: a demo has exited by the time the samples are checked.
(while kill -0 $$ 2>/dev/null; do
  pid=$(lsappinfo info -only pid "$(lsappinfo front)" 2>/dev/null | tr -dc 0-9) || true
  [[ -z $pid ]] || echo "$pid $(ps -o comm= -p "$pid" 2>/dev/null || true)"
  sleep 0.5
done) >"$dir/front.txt" &
sampler=$!

fail=0
failed=()
first_diff() { # first_diff <a> <b>: the first line where two logs differ
  python3 -I -c '
import sys
a = open(sys.argv[1], encoding="utf-8").read().splitlines()
b = open(sys.argv[2], encoding="utf-8").read().splitlines()
for i in range(max(len(a), len(b))):
    x = a[i] if i < len(a) else "(end)"
    y = b[i] if i < len(b) else "(end)"
    if x != y:
        print(f"line {i + 1}: headless `{x}`, driver `{y}`")
        break
' "$1" "$2"
}
region() { # region <a.bmp> <b.bmp>: the first differing pixel and the box around every differing pixel
  python3 -I -c '
import struct, sys
def load(p):
    d = open(p, "rb").read()
    off, w, h, bpp = struct.unpack_from("<I", d, 10)[0], *struct.unpack_from("<ii", d, 18), struct.unpack_from("<H", d, 28)[0]
    row = (w * bpp // 8 + 3) & ~3
    return w, h, bpp // 8, row, off, d
wa, ha, na, ra, oa, da = load(sys.argv[1])
wb, hb, nb, rb, ob, db = load(sys.argv[2])
if (wa, abs(ha)) != (wb, abs(hb)):
    sys.exit(print(f"sizes differ: headless {wa}x{abs(ha)}, driver {wb}x{abs(hb)}"))
box = None
first = None
for y in range(abs(ha)):
    ya = abs(ha) - 1 - y if ha > 0 else y
    yb = abs(hb) - 1 - y if hb > 0 else y
    for x in range(wa):
        pa = da[oa + ya * ra + x * na: oa + ya * ra + x * na + 3]
        pb = db[ob + yb * rb + x * nb: ob + yb * rb + x * nb + 3]
        if pa != pb:
            first = first or (x, y)
            box = (min(box[0], x), min(box[1], y), max(box[2], x), max(box[3], y)) if box else (x, y, x, y)
print(f"first differing pixel at {first[0]},{first[1]}; differing region x {box[0]}..{box[2]}, y {box[1]}..{box[3]} (pixels)" if box else "the PNGs differ but not in pixels")
' "$1" "$2"
}
check_case() { # check_case <name> <demo> <size> <driver script> <headless script>
  local name=$1 demo=$2 size=$3 script=$4 keys=$5
  rm -f "$dir/$name-driver.png" "$dir/$name-snap.png"
  local ok=1
  if ! "$dir/$demo" --size "$size" --keys "$keys" --snapshot "$root/$dir/$name-snap.png" --log-events --pasteboard "$board" \
    >"$dir/$name-snap.out" 2>&1; then
    echo "driver-check: $name: the headless run failed:" >&2
    tail -5 "$dir/$name-snap.out" >&2
    ok=0
  fi
  if ! "$dir/check" "$root/$driver" "$root/$dir/$demo" "$size" "$script" "$root/$dir/$name-driver.png" "$board" \
    >"$dir/$name-driver.out" 2>&1; then
    echo "driver-check: $name: the driver run failed: $(grep '^FAIL' "$dir/$name-driver.out" | head -1)" >&2
    ok=0
  fi
  grep '^event ' "$dir/$name-snap.out" >"$dir/$name-snap.log" || true
  # The driven window blinks its caret (`tick` lines) and reports `focus in` once on its own; the headless run has
  # neither (ui-check's events() drops the same `focus in`). Its key lines carry the key's `code`; a script's don't.
  grep '^event ' "$dir/$name-driver.out" | grep -v '^event tick ' | sed -E 's/^(event key .*) code [0-9]+$/\1/' \
    | awk '!d && $0 == "event focus in" { d = 1; next } { print }' >"$dir/$name-driver.log" || true
  if [[ $ok == 1 ]] && ! cmp -s "$dir/$name-snap.log" "$dir/$name-driver.log"; then
    echo "driver-check: $name: the event logs differ at $(first_diff "$dir/$name-snap.log" "$dir/$name-driver.log")" >&2
    ok=0
  fi
  if [[ $ok == 1 ]] && ! cmp -s "$dir/$name-snap.png" "$dir/$name-driver.png"; then
    sips -s format bmp "$dir/$name-snap.png" --out "$dir/$name-snap.bmp" >/dev/null
    sips -s format bmp "$dir/$name-driver.png" --out "$dir/$name-driver.bmp" >/dev/null
    echo "driver-check: $name: the last frames differ: $(region "$dir/$name-snap.bmp" "$dir/$name-driver.bmp")" >&2
    ok=0
  fi
  sed -n "s/^time \(.*\) \([0-9.]*\)$/$demo \2/p" "$dir/$name-driver.out" >>"$dir/times.txt"
  if [[ $ok == 1 ]]; then
    echo "driver-check: $name: same events and frame"
  else
    failed+=("$name")
    fail=1
  fi
}

skips=0
: >"$dir/times.txt"
for c in "${cases[@]}"; do
  IFS='|' read -r name demo size script <<<"$c"
  why=$(skipped "$name")
  if [[ -n $why ]]; then
    echo "driver-check: $name: skipped: $why"
    skips=$((skips + 1))
    continue
  fi
  check_case "$name" "$demo" "$size" "$script" "$script"
done
# Composed input: the key presses through the driver against the text they compose, typed headless. Key codes are
# the US/ABC layout's; another layout skips this check.
layout=$(defaults read ~/Library/Preferences/com.apple.HIToolbox AppleCurrentKeyboardLayoutInputSourceID 2>/dev/null || true)
if [[ $layout == com.apple.keylayout.US || $layout == com.apple.keylayout.ABC ]]; then
  check_case compose bidi-caret 900x240 "$compose_keys" "$compose_text"
else
  echo "driver-check: compose: skipped, keyboard layout is ${layout:-unknown}, not US or ABC" >&2
fi

# R11: the spec 006 mac cases. The cases file must be what gen-catalogue writes now.
mkdir -p "$dir/gen/driver"
"$bayan" run tools/edit/gen-catalogue.byn -- --tests "$dir/gen" --data "$dir/gen" >>"$log" 2>&1 || { tail -5 "$log" >&2; echo "driver-check: gen-catalogue failed" >&2; exit 1; }
for f in tests/edit-catalogue-cases.test.byn testdata/driver/edit-mac-cases.json; do
  if ! cmp -s "$dir/gen/${f#*/}" "$f"; then
    echo "driver-check: $f is not what tools/edit/gen-catalogue.byn writes; regenerate it" >&2
    failed+=("fresh:$f")
    fail=1
  fi
done
if ! python3 -I -u -c '
import json, subprocess, sys
edit, driver, demo, board, times = sys.argv[1:6]
d = json.load(open("testdata/driver/edit-mac-cases.json", encoding="utf-8"))
cases, unreachable, rows = d["cases"], d["unreachable"], d["rows"]
if len(cases) + len(unreachable) != rows:
    sys.exit(print(f"driver-check: edit: {len(cases)} cases and {len(unreachable)} unreachable rows are not the {rows} macOS rows"))
passed = failed = xfail = 0
with open(times, "a") as t:
    for c in cases:
        cid, todo = c["id"], c.get("expectedFail", "")
        steps = [json.dumps(s, ensure_ascii=False) for s in c["setup"] + c["input"]]
        try:
            out = subprocess.run([edit, driver, demo, board, str(len(c["setup"]))] + steps,
                                 capture_output=True, text=True, timeout=180).stdout.splitlines()
        except subprocess.TimeoutExpired:
            out = ["FAIL timed out after 180 s"]
        got = {}
        for line in out:
            f = line.split(" ")
            if f[0] in ("start", "end") and len(f) == 4:
                got[f[0]] = (bytes.fromhex(f[1]).decode("utf-8"), [int(f[2]), int(f[3])])
            elif f[0] == "time" and len(f) == 2:
                t.write("edit-cases " + f[1] + "\n")
        why = next((l[5:] for l in out if l.startswith("FAIL ")), "")
        want_start = (c["start"]["text"], c["start"]["selection"])
        want_end = (c["expected"]["text"], c["expected"]["selection"])
        got_start, got_end = got.get("start"), got.get("end")
        if not why and got_start != want_start:
            why = f"after the setup the field is {got_start!r}, not the start {want_start!r}"
        if not why and got_end != want_end:
            why = f"the field is {got_end!r}, expected {want_end!r}"
        if why and todo:
            xfail += 1
            print(f"driver-check: edit {cid}: expected fail ({todo}): {why}")
        elif why:
            failed += 1
            print(f"driver-check: edit {cid}: FAIL: {why}", file=sys.stderr)
        elif todo:
            failed += 1
            print(f"driver-check: edit {cid}: FAIL: passes but is marked expectedFail ({todo})", file=sys.stderr)
        else:
            passed += 1
            print(f"driver-check: edit {cid}: pass")
print(f"driver-check: edit: {rows} macOS rows: {len(cases)} reachable, {len(unreachable)} unreachable; "
      f"{passed} passed, {failed} failed, {xfail} expected-fail")
sys.exit(1 if failed else 0)
' "$dir/edit" "$root/$driver" "$root/$dir/bidi-caret" "$board.edit" "$dir/times.txt"; then
  failed+=("edit-cases")
  fail=1
fi

kill "$sampler" 2>/dev/null || true
wait "$sampler" 2>/dev/null || true
echo quit >&3
exec 3>&-
wait "$sentinel" || true
rm -f "$dir/sentinel.fifo"

# Per-action overhead, per demo: median and p95 (nearest rank) of the act times.
python3 -I -c '
import math, sys
by = {}
for line in open(sys.argv[1]):
    demo, ms = line.split()
    by.setdefault(demo, []).append(float(ms))
for demo, ms in sorted(by.items()):
    ms.sort()
    p95 = ms[max(0, math.ceil(0.95 * len(ms)) - 1)]
    n = len(ms)
    median = ms[n // 2] if n % 2 else (ms[n // 2 - 1] + ms[n // 2]) / 2
    print(f"driver-check: overhead {demo}: {n} actions, median {median:.1f} ms, p95 {p95:.1f} ms")
' "$dir/times.txt"

# Acceptance: the user's general pasteboard is byte for byte what it was.
"$dir/pasteboard" >"$dir/pasteboard-after.txt"
if cmp -s "$dir/pasteboard-before.txt" "$dir/pasteboard-after.txt"; then
  echo "driver-check: the general pasteboard is unchanged ($(head -1 "$dir/pasteboard-before.txt"), $(($(wc -l <"$dir/pasteboard-before.txt") - 1)) items)"
else
  echo "driver-check: the general pasteboard changed during the run:" >&2
  diff "$dir/pasteboard-before.txt" "$dir/pasteboard-after.txt" | head -6 >&2
  fail=1
fi

# R9: the sentinel took no input, and no demo of this run became the frontmost app.
if ! grep -q '^event quit$' "$dir/sentinel.out"; then
  echo "driver-check: R9: the sentinel did not quit through its channel; its log is incomplete" >&2
  fail=1
elif grep -E '^event (key|text|mouse down|mouse up|scroll)' "$dir/sentinel.out" >"$dir/sentinel-input.txt"; then
  echo "driver-check: R9: the sentinel (pid $sentinel) got input meant for the app under test:" >&2
  head -4 "$dir/sentinel-input.txt" >&2
  fail=1
else
  echo "driver-check: R9: the sentinel (pid $sentinel) got no input event"
fi
demo_front=""
while read -r _ path; do
  # ps gives the path as it was launched: the sentinel's is relative.
  [[ $path == "$root/$dir/"* || $path == "$dir/"* ]] && demo_front=$path
done <"$dir/front.txt"
if [[ -n $demo_front ]]; then
  echo "driver-check: R9: $demo_front became the frontmost app" >&2
  fail=1
else
  echo "driver-check: R9: no demo became the frontmost app (front pids seen: $(cut -d' ' -f1 "$dir/front.txt" | sort -u | paste -sd, -))"
fi
cat <<'EOF'
driver-check: manual step (not checked here): keep a text editor frontmost and type in it while the script runs;
  every character must land in the editor and none in a demo window, and the demo windows must never come to the
  front. The sentinel above only shows that posts go to no other process of this run; the user's own keys reaching
  the frontmost app need a person to watch.
EOF

if [[ $fail == 0 ]]; then
  echo "driver-check: PASS ($((${#cases[@]} - skips)) ui-check scripts ($skips skipped), compose and the spec 006 mac cases)"
else
  echo "driver-check: FAIL: ${failed[*]:-}" >&2
  exit 1
fi
