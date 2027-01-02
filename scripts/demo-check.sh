#!/bin/bash
# what: build the BiDi caret demo (demo/bidi-caret/main.byn) to tmp/demo/bidi-caret and run its event loop on the
#       fake platform (no window; one glyph per character, advance 10) with the keys cmd-right, right (held at the
#       last slot), cmd-left, left (held at 0), right 20 times (across both direction changes) and left 20 times back
#       to 0. (The field follows the mac convention, where end and home leave the caret; ⌘→ and ⌘← are the old walk's
#       end and home.)
#       The calls it makes (shape, fill, draw, present; the info line names slot and byte) are diffed with
#       testdata/demo/caret-walk.txt. A second replay sends the other events the host sends (up/down, a
#       shift-selection, backspace/delete, cmd-z/shift-cmd-z and a `text` insert), one frame each, diffed with
#       testdata/demo/edit-keys.txt. The window demo (demo/window/) draws a wide, a narrow and a recoloured frame, diffed with
#       testdata/demo/window.txt, after its compiled sheet is checked against window.css. The hello app (demo/hello/)
#       greets on Return and on a click, diffed with testdata/demo/hello.txt. The API examples (examples/api-today/,
#       examples/api-a/, examples/api-d/) run one script each, diffed with testdata/demo/api-today.txt; api-d's --items
#       app is diffed with testdata/demo/api-d-items.txt. examples/api-l1/ renames a file in its dialog (its last line is
#       checked), examples/settings/ finds an option and turns its switch, and
#       examples/rename-sheet/ renames through its sheet. Writes only under tmp/.
#       Exit 0 on a match, 1 otherwise. With --linux it only builds demo/platform-fake (kit.platform without
#       kit.platform.macos) for linux-x64 to tmp/p3/platform-fake: exit 0 when it links.
# use:  bash scripts/demo-check.sh [--linux]
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
bayan=${BAYAN:-}
if [ -z "$bayan" ]; then
  bayan=$(bash scripts/install-bayan.sh 2>/dev/null) || bayan=$(command -v bayan || true)
fi
[ -n "$bayan" ] || { echo "demo-check: no bayan; set BAYAN" >&2; exit 1; }
if [ "${1:-}" = "--linux" ]; then
  mkdir -p tmp/p3
  "$bayan" build demo/platform-fake/main.byn --target linux-x64 -o tmp/p3/platform-fake >tmp/p3/linux-build.log 2>&1 \
    || { cat tmp/p3/linux-build.log >&2; exit 1; }
  echo "demo-check: demo/platform-fake links for linux-x64"
  exit 0
fi
mkdir -p tmp/demo
trap 'bash scripts/stamp-build.sh --reset' EXIT
bash scripts/stamp-build.sh
# Reuse binaries already linked by scripts/build-check.sh when LAWH_REUSE_BUILD=1 (release-check.sh).
ensure_bin() {
  local src=$1 bc_name=$2 dest=$3 log=$4
  if [ "${LAWH_REUSE_BUILD:-}" = 1 ] && [ -x "tmp/build-check/$bc_name" ]; then
    cp "tmp/build-check/$bc_name" "$dest"
    return 0
  fi
  "$bayan" build "$src" -o "$dest" >"$log" 2>&1 || { cat "$log" >&2; exit 1; }
}
bin=tmp/demo/bidi-caret
ensure_bin demo/bidi-caret/main.byn demo-bidi-caret "$bin" tmp/demo/build.log

keys=(cmd-right right cmd-left left)
for _ in $(seq 20); do keys+=(right); done
for _ in $(seq 20); do keys+=(left); done

out=tmp/demo/caret-walk.txt
list=$(IFS=,; echo "${keys[*]}")
"$bin" --fake-host "$list" > "$out"
frames=$(grep -c '^present$' "$out" || true)
[ "$frames" -eq $((${#keys[@]} + 1)) ] || { echo "demo-check: $frames frames for ${#keys[@]} keys and a resize" >&2; exit 1; }

# The demo's field follows the mac convention: Home and End leave the caret (docs/architecture/005-text-editing-defaults.md),
# so at either end of the line they draw what a held arrow draws there.
for pair in "cmd-right,end|cmd-right,right" "cmd-right,home|cmd-right,right" "home,end|left,left"; do
  [ "$("$bin" --fake-host "${pair%%|*}" 2>&1)" = "$("$bin" --fake-host "${pair#*|}" 2>&1)" ] \
    || { echo "demo-check: keys ${pair%%|*} differ from ${pair#*|}" >&2; exit 1; }
done

if diff -u testdata/demo/caret-walk.txt "$out"; then
  echo "demo-check: ${#keys[@]} keys, $frames frames match testdata/demo/caret-walk.txt"
else
  echo "demo-check: output differs from testdata/demo/caret-walk.txt" >&2
  exit 1
fi

# Every other event the host sends (contract 001 `next`): each reaches the demo and draws one frame. text:d8a7 is "ا".
edit=(cmd-right up down shift-left shift-right shift-home shift-end backspace delete cmd-z shift-cmd-z text:d8a7)
out=tmp/demo/edit-keys.txt
list=$(IFS=,; echo "${edit[*]}")
"$bin" --fake-host "$list" > "$out"
frames=$(grep -c '^present$' "$out" || true)
[ "$frames" -eq $((${#edit[@]} + 1)) ] || { echo "demo-check: $frames frames for ${#edit[@]} events and a resize" >&2; exit 1; }
if diff -u testdata/demo/edit-keys.txt "$out"; then
  echo "demo-check: ${#edit[@]} edit events, $frames frames match testdata/demo/edit-keys.txt"
else
  echo "demo-check: output differs from testdata/demo/edit-keys.txt" >&2
  exit 1
fi

# The styled first window (demo/window/): its compiled sheet is current with window.css, and a wide then a narrow
# frame on the fake platform (cards in a row, then stacked), then typing `a` (the first card turns accent: colours
# only, no layout change) make the calls in testdata/demo/window.txt.
bash scripts/style-compile.sh src/demos/window/window.css tmp/demo/window-sheet.byn window-sheet >tmp/demo/window-css.log 2>&1 \
  || { cat tmp/demo/window-css.log >&2; exit 1; }
cmp -s tmp/demo/window-sheet.byn src/demos/window/sheet-gen.byn \
  || { echo "demo-check: src/demos/window/sheet-gen.byn is stale: run bash scripts/style-compile.sh src/demos/window/window.css src/demos/window/sheet-gen.byn window-sheet" >&2; exit 1; }
# The title-bar demo (demo/title-bar/): its compiled sheet is current with title.css.
bash scripts/style-compile.sh src/demos/title/title.css tmp/demo/title-sheet.byn title-sheet >tmp/demo/title-css.log 2>&1 \
  || { cat tmp/demo/title-css.log >&2; exit 1; }
cmp -s tmp/demo/title-sheet.byn src/demos/title/sheet-gen.byn \
  || { echo "demo-check: src/demos/title/sheet-gen.byn is stale: run bash scripts/style-compile.sh src/demos/title/title.css src/demos/title/sheet-gen.byn title-sheet" >&2; exit 1; }
# The window draws through kit.ui.present, which must stay clear of the node table (plan 2026-12-10-003 step 4).
# kit.platform imports kit.locale for its format tables (spec 012 T7); kit.locale is walked too, so a later
# import from it that reaches kit.ui.node still fails.
bash scripts/check-raster-imports.sh --module kit.ui.present --allow 'kit\.platform|kit\.locale|kit\.version|kit\.io' >tmp/demo/present-imports.log 2>&1 \
  || { cat tmp/demo/present-imports.log >&2; exit 1; }
win=tmp/demo/window
ensure_bin demo/window/main.byn demo-window "$win" tmp/demo/window-build.log
out=tmp/demo/window.txt
"$win" --fake-host 900x600,500x600,a > "$out"
frames=$(grep -c '^present$' "$out" || true)
[ "$frames" -eq 3 ] || { echo "demo-check: window demo drew $frames frames for 2 sizes and a recolour" >&2; exit 1; }
if diff -u testdata/demo/window.txt "$out"; then
  echo "demo-check: window demo, 3 frames match testdata/demo/window.txt"
else
  echo "demo-check: window demo output differs from testdata/demo/window.txt" >&2
  exit 1
fi

# A backing-scale change (`900x600r`, `resize 900 600 rescale`) sends the next frame in full: the first frame and the
# one after the rescale are drawn, the same-size resize between them is skipped.
"$win" --fake-host 900x600,900x600,900x600r > tmp/demo/window-rescale.txt
frames=$(grep -c '^present$' tmp/demo/window-rescale.txt || true)
[ "$frames" -eq 2 ] || { echo "demo-check: window demo drew $frames frames for a resize, a repeat and a rescale, expected 2" >&2; exit 1; }
echo "demo-check: window demo, a rescale redraws in full (2 frames)"

# The smallest app (demo/hello/, docs/architecture/010-using-lawh.md), built as an outside app is, through a path
# dependency: Return in the field and a click on the button each greet what the field holds.
hello=tmp/demo/hello
ensure_bin demo/hello/main.byn demo-hello "$hello" tmp/demo/hello-build.log
{ "$hello" --fake-host tab,end,text:21,text:0a; echo "--"; "$hello" --fake-host click:40x62; } > tmp/demo/hello.txt
if diff -u testdata/demo/hello.txt tmp/demo/hello.txt; then
  echo "demo-check: hello demo, Return and a click greet, match testdata/demo/hello.txt"
else
  echo "demo-check: hello demo output differs from testdata/demo/hello.txt" >&2
  exit 1
fi

# The API examples (docs/architecture/019-app-api-design.md): one two-screen app written against today's API
# (examples/api-today/) and against the option (a) prototype (examples/api-a/), both driven by one keyboard script
# (greet by Return and by Space, open Settings, pick Dark, tick Autosave, Save, pick System, back to Hello) and both
# diffed with testdata/demo/api-today.txt: the same UI behaves the same.
script=tab,tab,tab,end,text:21,text:0a,tab,text:20,shift-tab,shift-tab,text:20,up,shift-tab,text:20,tab,tab,text:20,shift-tab,down
script=$script,shift-tab,shift-tab,shift-tab,shift-tab,text:20
for ex in api-today api-a api-d; do
  ensure_bin "examples/$ex/main.byn" "examples-$ex" "tmp/demo/$ex" "tmp/demo/$ex-build.log"
  "tmp/demo/$ex" --fake-host "$script" > "tmp/demo/$ex.txt"
  if diff -u testdata/demo/api-today.txt "tmp/demo/$ex.txt"; then
    echo "demo-check: examples/$ex matches testdata/demo/api-today.txt"
  else
    echo "demo-check: examples/$ex output differs from testdata/demo/api-today.txt" >&2
    exit 1
  fi
done
# Design (d) (docs/architecture/022-app-api-we-love.md) also has a third app, `--items`: a keyed list (add, rename,
# remove; a renamed row keeps its node) and a load task whose progress feeds cells, diffed with
# testdata/demo/api-d-items.txt.
items=tab,end,tab,text:20,shift-tab,end,text:73,tab,text:20,shift-tab,end,text:21,tab,tab,tab,text:20,shift-tab,text:20
# Load is disabled while it runs, so the focus goes on to the first row by itself.
items=$items,wait:16,wait:16,wait:16,wait:16,wait:16,tab,tab,tab,text:20,wait:16
tmp/demo/api-d --items --fake-host "$items" > tmp/demo/api-d-items.txt
if diff -u testdata/demo/api-d-items.txt tmp/demo/api-d-items.txt; then
  echo "demo-check: examples/api-d --items matches testdata/demo/api-d-items.txt"
else
  echo "demo-check: examples/api-d --items output differs from testdata/demo/api-d-items.txt" >&2
  exit 1
fi
# The app code of spec 019 (L1): opens the dialog, picks Add Text, types "b" and presses Return.
ensure_bin examples/api-l1/main.byn examples-api-l1 tmp/demo/api-l1 tmp/demo/api-l1-build.log
last=$(tmp/demo/api-l1 --fake-host "tab,text:20,wait:20,shift-tab,text:20,wait:20,text:62,wait:20,text:0a,wait:20" | tail -1)
[ "$last" = "Renaming 1" ] || { echo "demo-check: examples/api-l1 ended with \"$last\", not \"Renaming 1\"" >&2; exit 1; }
echo "demo-check: examples/api-l1 renames through its dialog"
# The settings page of spec 020: finds the options with "hover" in them and turns the switch of the one there is.
ensure_bin examples/settings/main.byn examples-settings tmp/demo/settings tmp/demo/settings-build.log
last=$(tmp/demo/settings --fake-host "tab,text:686f766572,wait:20,tab,tab,tab,tab,tab,tab,tab,tab,text:20,wait:20" | tail -1)
[ "$last" = "Highlight under the pointer: 0" ] || { echo "demo-check: examples/settings ended with \"$last\"" >&2; exit 1; }
echo "demo-check: examples/settings finds an option and turns its switch"
# The rename sheet of spec 020: replaces a text in the names, which turns Rename on, and Return renames.
ensure_bin examples/rename-sheet/main.byn examples-rename-sheet tmp/demo/rename-sheet tmp/demo/rename-sheet-build.log
last=$(tmp/demo/rename-sheet --fake-host "tab,text:20,wait:20,text:49,wait:20,tab,text:50,wait:20,text:0a,wait:20" | tail -1)
[ "$last" = "Renamed 3 files" ] || { echo "demo-check: examples/rename-sheet ended with \"$last\"" >&2; exit 1; }
echo "demo-check: examples/rename-sheet renames through its sheet"
