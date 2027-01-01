#!/usr/bin/env bash
# what: UI checks on the real macOS event path (docs/architecture/004-ui-testing.md, layer 3). Each case runs a demo
#       twice on one script: as a driven window (`--ui-script`: real NSEvents posted to the app's own queue, resize
#       and close done to the window) and as a snapshot (`--keys`: the same event lines, no window). The two event
#       logs must be equal (the key table, `characters` and the mouse flip give back what the script said), the two
#       PNGs byte-equal, and the snapshot must match its golden testdata/golden/native/<name>.png within pixel-parity's
#       measured tolerance. A snapshot one key short must fail that check, or it proves nothing. Runs with
#       LAWH_DAMAGE_CHECK=1: a damage-only frame unlike a whole redraw fails its case. macOS only.
#
#   BAYAN=<bayan with extern c> scripts/ui-check-macos.sh            # exit 0 = every case holds
#   BAYAN=… scripts/ui-check-macos.sh --write                        # rewrite the goldens, then check
#
# With LAWH_OFFSCREEN=1 it passes on a locked or sleeping Mac too, run without with-screen.sh (2026-12-24): it reads no
# accessibility tree, which is what driver-check needs an unlocked session for.
# The windows are shown but never made active: typing elsewhere goes on to the app in front. The goldens are at the
# main display's backing scale (2x when written); on a display of another scale the sizes differ and the check
# fails with a size message.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "ui-check-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "ui-check-macos.sh: set BAYAN to a bayan with extern c" >&2; exit 2; }
write=0
[[ "${1:-}" == "--write" ]] && write=1

dir=tmp/ui-check
# Every frame drawn from its damage alone is drawn whole again and compared (kit.platform's LAWH_DAMAGE_CHECK): a
# draw that spills past its chunk's extent fails the case.
export LAWH_DAMAGE_CHECK=1
mkdir -p "$dir" testdata/golden/native
log=$dir/build.log
: >"$log"
# The user's pasteboard is never touched: `edit-copy-paste` copies and pastes through a private named pasteboard
# (`--pasteboard`), not the general one.
board="lawh-ui-check-$$"
trap 'exit 130' INT TERM
build() { "$bayan" build "$1" -o "$2" >>"$log" 2>&1 || { bash scripts/stamp-build.sh --reset; tail -30 "$log" >&2; echo "ui-check: cannot build $1" >&2; exit 1; }; }
bash scripts/stamp-build.sh
build tools/native/pixel-parity.byn "$dir/pixel-parity"
build tools/native/clipboard.byn "$dir/clipboard"
build demo/bidi-caret/main.byn "$dir/bidi-caret"
build demo/window/main.byn "$dir/window"
build demo/gallery/main.byn "$dir/gallery"
build demo/menu-keys/main.byn "$dir/menu-keys"
build demo/edit-keys/main.byn "$dir/edit-keys"
build demo/grid-edit/main.byn "$dir/grid-edit"
build tools/native/close-ask.byn "$dir/close-ask"
bash scripts/stamp-build.sh --reset
swiftc -O scripts/ax/axprobe.swift -o "$dir/axprobe" >>"$log" 2>&1 \
  || { tail -30 "$log" >&2; echo "ui-check: cannot build scripts/ax/axprobe.swift" >&2; exit 1; }

# name|demo|size|script. caret-edge-clicks clicks within 3 pt of the left, right and bottom edges, where a window's
# frame would start a resize; caret-tiny-window does the same where those bands cover most of a 40x40 window.
# caret-control-text types a tab and CR LF as text, which a window would otherwise make the commands insertTab: and
# insertNewline:. The edit-* cases are spec 006's (word moves, ⌘⌫, ⌃K/⌃Y, double and triple click, a drag after a
# double click, ⌘C/⌘V). The caret demo follows the mac convention, where End does not move the caret: ⌘→ goes to
# the line's end. A `resize:` must change the size: the snapshot logs every resize line, a window only a
# size that changed, so a resize to the current size (or one the screen clamps) fails the log check. gallery-switch
# switches the controls gallery to Arabic and resizes: the loader reads a catalog per frame, so the resizes give it
# frames (a `wait:` would not do: a window's ticks carry real times the snapshot's cannot). The drive-* cases hold the
# driven window to one scripted event in flight (appkit.byn `drive`): a held press keeps its moves and its release outside
# the window, scrolls keep their phases, two drag steps in a row are both told (no
# coalescing), and 50 rounds of a held press, a resize and typed text come in script order (a resize done at once
# once overtook the press still queued). drive-resize-edges presses near the edges of a 40x40 and a 900x240 window in
# turn, 50 rounds: a press posted for one size must not meet the other (AppKit may lay out a `resize:` a turn late).
alternate=""
for i in $(seq 25); do alternate+="mouse-down:100x60,resize:640x300,text:61,mouse-up:100x60,mouse-down:120x60,resize:900x240,text:62,mouse-up:120x60,"; done
edges=""
for i in $(seq 50); do edges+="resize:40x40,mouse-down:2x20,mouse-up:2x20,mouse-down:38x38,mouse-up:38x38,resize:900x240,mouse-down:898x120,mouse-up:898x120,mouse-down:450x238,mouse-up:450x238,"; done
alternate=${alternate%,}
cases=(
  "caret-walk|bidi-caret|900x240|right,right,right,right,right,right,right,right,right,shift-left,cmd-right,cmd-left,end,home,shift-right,text:61,text:d8a7,click:100x60,backspace,delete,cmd-z,shift-cmd-z,up,down,right"
  "caret-resize|bidi-caret|900x240|cmd-right,left,resize:640x320,left"
  "caret-unicode|bidi-caret|900x240|cmd-right,text:20d984d8a7,text:65cc81,text:f09f91a9e2808df09f92bb,text:f09f87b8f09f87a6,text:efa3bf,text:e2808be281a7efbbbf,backspace,text:e0a495e0a58de0a4b7"
  "caret-mouse|bidi-caret|900x240|click:150x80,text:41,drag:60x80-300x90,shift-click:520x70,click:100x10,shift-click:700x60"
  "caret-edit|bidi-caret|900x240|right,text:41,text:42,right,right,right,right,shift-right,shift-right,text:d8b3,shift-cmd-left,shift-right,cmd-z,shift-cmd-z,cmd-z"
  "caret-chords|bidi-caret|900x240|click:150x80*2,right-click:300x80,middle-click:400x80,click:200x80*3,alt-left,ctrl-a,cmd-c,shift-tab,pageup,escape,ctrl-alt-shift-cmd-down,cmd-return,right"
  "edit-word-moves|bidi-caret|900x240|cmd-left,alt-right,alt-right,alt-right,alt-right,alt-left,alt-shift-right,alt-shift-right"
  "edit-delete-line|bidi-caret|900x240|click:300x80,cmd-backspace"
  "edit-kill-yank|bidi-caret|900x240|click:300x80,ctrl-k,cmd-left,ctrl-y"
  "edit-double-click|bidi-caret|900x240|click:300x80*2"
  "edit-triple-click|bidi-caret|900x240|click:300x80*3"
  "edit-double-drag|bidi-caret|900x240|drag:300x80-420x80*2"
  "edit-copy-paste|bidi-caret|900x240|cmd-left,shift-right,shift-right,shift-right,cmd-c,cmd-right,cmd-v"
  "caret-scroll|bidi-caret|900x240|cmd-click:100x80,scroll:0x-30@100x80,scroll:12x5@300x100"
  "caret-edge-clicks|bidi-caret|900x240|click:400x238,click:2x100,click:897x100,drag:3x100-400x238"
  "caret-tiny-window|bidi-caret|900x240|resize:40x40,click:30x33,drag:5x29-20x10"
  "caret-control-text|bidi-caret|900x240|text:61,text:09,text:62,text:0d0a,left"
  "caret-corner-drags|bidi-caret|320x160|drag:6x145-100x80,drag:15x155-100x80,drag:2x158-100x80,drag:318x158-100x80"
  "caret-text-then-command|bidi-caret|900x240|text:f3b08080,cmd-x,text:61,shift-cmd-left,text:f3b08080,cmd-x,text:f3b08080"
  "window-accent|window|900x560|text:61,left,click:200x100,resize:500x560"
  "window-close|window|900x560|text:61,close,text:61"
  "gallery-switch|gallery|900x640|cmd-2,resize:640x640,resize:700x640,resize:640x600,resize:600x600"
  "menu-key-equivalents|menu-keys|500x140|cmd-g,shift-cmd-g,cmd-[,shift-cmd-[,shift-cmd-]"
  "menu-standard-keys|menu-keys|500x140|cmd-g,cmd-h,cmd-m,text:61,cmd-q"
  "menu-edit-keys|edit-keys|500x160|text:6162,cmd-backspace,text:6364,cmd-left,text:62,cmd-s,cmd-backspace,cmd-a,text:78,tab,cmd-backspace,cmd-a"
  "drive-drag-outside|bidi-caret|900x240|drag:300x80--40x80,text:41,mouse-down:200x80,mouse-move:200x-30,mouse-move:950x300,mouse-up:950x300,shift-left"
  "drive-scroll-phases|bidi-caret|900x240|pan:0x-30@100x100,fling:0x-40@100x100,scroll:3x5@50x50"
  "grid-edit-one|grid-edit|420x260|f2,text:d8b3,shift-left"
  "grid-edit-many|grid-edit|420x260|shift-down,shift-down,f6,text:4e6577"
  "grid-edit-refused|grid-edit|420x260|text:0a,text:2f,text:0a"
  "drive-two-moves|bidi-caret|900x240|mouse-down:100x60,mouse-move:150x60,mouse-move:200x60,mouse-up:200x60"
  "drive-alternate|bidi-caret|900x240|$alternate"
  "drive-resize-edges|bidi-caret|900x240|${edges%,}"
)

fail=0
events() { # events <out> <how>: the `event` lines of a run's output. A driven window with ticks on reports `focus in`
  # once on its own (never key; kit.platform wantTicks); the snapshot has no window, so that line is dropped. A
  # window's key lines carry the key's `code`, a script's don't: it is dropped too.
  grep '^event ' "$1" | sed -E 's/^(event key .*) code [0-9]+$/\1/' \
    | awk -v w="$2" 'w == "window" && !d && $0 == "event focus in" { d = 1; next } { print }' || true
}
run() { # run <name> <demo> <size> <script>: driven and snapshot, logs and PNGs in $dir
  local name=$1 demo=$2 size=$3 script=$4 how
  rm -f "$dir/$name-window.png" "$dir/$name-snap.png"
  for how in window snap; do
    local flag=--keys
    [[ $how == window ]] && flag=--ui-script
    # A run gets 20 s: a window that hangs (a click in AppKit's resize band once did) fails the case, not the check.
    if ! perl -e 'alarm shift; exec @ARGV' 20 "$dir/$demo" --size "$size" "$flag" "$script" --snapshot "$root/$dir/$name-$how.png" --log-events --pasteboard "$board" \
      >"$dir/$name-$how.out" 2>&1; then
      echo "ui-check: $name: the $how run failed:" >&2
      tail -5 "$dir/$name-$how.out" >&2
      fail=1
    fi
    if grep -q 'LAWH_DAMAGE_CHECK' "$dir/$name-$how.out"; then
      echo "ui-check: $name: the $how run drew a damage-only frame unlike a whole redraw:" >&2
      grep 'LAWH_DAMAGE_CHECK' "$dir/$name-$how.out" | head -3 >&2
      fail=1
    fi
    events "$dir/$name-$how.out" "$how" >"$dir/$name-$how.log"
  done
}
bmp() { sips -s format bmp "$1" --out "$2" >/dev/null || { echo "ui-check: cannot convert $1" >&2; exit 1; }; }

for c in "${cases[@]}"; do
  IFS='|' read -r name demo size script <<<"$c"
  before=$fail
  fail=0
  run "$name" "$demo" "$size" "$script"
  if [[ ! -s "$dir/$name-snap.log" ]] || ! diff -q "$dir/$name-snap.log" "$dir/$name-window.log" >/dev/null; then
    echo "ui-check: $name: the window got other events than the script's:" >&2
    { diff "$dir/$name-snap.log" "$dir/$name-window.log" || true; } | head -8 >&2
    fail=1
  fi
  if ! cmp -s "$dir/$name-snap.png" "$dir/$name-window.png"; then
    echo "ui-check: $name: the window's last frame differs from the snapshot's" >&2
    fail=1
  fi
  # A golden is only written from a case whose window and snapshot agree.
  [[ $write == 1 && $fail == 0 ]] && cp "$dir/$name-snap.png" "testdata/golden/native/$name.png"
  [[ $before == 1 ]] && fail=1
  [[ -f "testdata/golden/native/$name.png" ]] || { echo "ui-check: $name: no golden testdata/golden/native/$name.png (run with --write)" >&2; fail=1; continue; }
  bmp "$dir/$name-snap.png" "$dir/$name-snap.bmp"
  bmp "testdata/golden/native/$name.png" "$dir/$name-golden.bmp"
  "$dir/pixel-parity" "$dir/$name-snap.bmp" "$dir/$name-golden.bmp" >"$dir/$name-parity.txt" \
    || { echo "ui-check: $name: the frame differs from testdata/golden/native/$name.png" >&2; cat "$dir/$name-parity.txt" >&2; fail=1; }
done

# Composed input: raw key presses that compose in the window's input view (dead keys, ⌥ letters) against the text
# they compose, typed as text events, and text inserted with no event (the emoji picker) followed at once by a click.
# Key codes are the US/ABC layout's; another layout skips this check.
layout=$(defaults read ~/Library/Preferences/com.apple.HIToolbox AppleCurrentKeyboardLayoutInputSourceID 2>/dev/null || true)
compose_keys="end,press:14+option,press:14,press:32+option,press:32+shift,press:14+option,left,press:14,press:14+option,press:49,press:1+option,insert:e282ac,click:150x80,press:0"
compose_text="end,text:c3a9,text:c39c,left,text:65,text:c2b4,text:c39f,text:e282ac,click:150x80,text:61"
if [[ $layout == com.apple.keylayout.US || $layout == com.apple.keylayout.ABC ]]; then
  rm -f "$dir/compose-window.png" "$dir/compose-snap.png"
  perl -e 'alarm shift; exec @ARGV' 20 "$dir/bidi-caret" --size 900x240 --ui-script "$compose_keys" --snapshot "$root/$dir/compose-window.png" --log-events \
    >"$dir/compose-window.out" 2>&1 || { echo "ui-check: compose: the window run failed" >&2; tail -5 "$dir/compose-window.out" >&2; fail=1; }
  perl -e 'alarm shift; exec @ARGV' 20 "$dir/bidi-caret" --size 900x240 --keys "$compose_text" --snapshot "$root/$dir/compose-snap.png" --log-events \
    >"$dir/compose-snap.out" 2>&1 || { echo "ui-check: compose: the snapshot run failed" >&2; fail=1; }
  # A dead key pending is marked text, which typed text never was; the letters it gives must be the same.
  grep -q '^event marked .' "$dir/compose-window.out" || { echo "ui-check: compose: a dead key gave no marked text" >&2; fail=1; }
  events "$dir/compose-window.out" window | grep -v '^event marked' >"$dir/compose-window.log"
  events "$dir/compose-snap.out" snap >"$dir/compose-snap.log"
  if ! diff -q "$dir/compose-snap.log" "$dir/compose-window.log" >/dev/null; then
    echo "ui-check: compose: the key presses composed other text:" >&2
    { diff "$dir/compose-snap.log" "$dir/compose-window.log" || true; } | head -8 >&2
    fail=1
  fi
  cmp -s "$dir/compose-snap.png" "$dir/compose-window.png" \
    || { echo "ui-check: compose: the window's last frame differs from the composed text's" >&2; fail=1; }
else
  echo "ui-check: compose: skipped, keyboard layout is ${layout:-unknown}, not US or ABC" >&2
fi

# `close-request` on a driven window is the close button (performClose:): the program is asked and vetoes. The driven window's events must equal the snapshot's, and the veto leaves it open (the
# `text:61` between the two requests is told).
for how in window snap; do
  flag=--keys
  [[ $how == window ]] && flag=--ui-script
  perl -e 'alarm shift; exec @ARGV' 20 "$dir/close-ask" --size 300x200 "$flag" "close-request,text:61,close-request" --snapshot "$root/$dir/close-request-$how.png" --log-events --pasteboard "$board" \
    >"$dir/close-request-$how.out" 2>&1 || { echo "ui-check: close-request: the $how run failed" >&2; tail -5 "$dir/close-request-$how.out" >&2; fail=1; }
  events "$dir/close-request-$how.out" "$how" >"$dir/close-request-$how.log"
done
if [[ "$(sed -n 2,4p "$dir/close-request-snap.log" | tr '\n' ',')" != "event close-request,event text 61,event close-request," ]] \
  || ! diff -q "$dir/close-request-snap.log" "$dir/close-request-window.log" >/dev/null; then
  echo "ui-check: close-request: the driven window's events differ from the snapshot's:" >&2
  { diff "$dir/close-request-snap.log" "$dir/close-request-window.log" || true; } | head -8 >&2
  fail=1
fi

# The pointer passing over a driven window, or AppKit's move after a resize under it, is no script line: plain moves
# posted to its pid between resizes give no `mouse move` event. The same moves stamped as a test's (axprobe `move`)
# do, or the check proves nothing.
for how in move-plain move; do
  "$dir/bidi-caret" --size 900x240 --ui-script "resize:640x320,wait:1500,resize:900x240,wait:1500" --log-events \
    >"$dir/pointer-$how.out" 2>&1 &
  pid=$!
  perl -e 'alarm shift; exec @ARGV' 15 "$dir/axprobe" "$how" "$pid" 100,100 300,120 200,90 >/dev/null 2>&1 || true
  wait "$pid" || { echo "ui-check: pointer ($how): the window run failed" >&2; tail -5 "$dir/pointer-$how.out" >&2; fail=1; }
  moves=$(grep -c '^event mouse move' "$dir/pointer-$how.out" || true)
  if [[ $how == move-plain && $moves != 0 ]]; then
    echo "ui-check: pointer: a driven window took $moves plain moves no script line made ($dir/pointer-$how.out)" >&2
    fail=1
  elif [[ $how == move && $moves == 0 ]]; then
    echo "ui-check: pointer: a driven window took none of the stamped moves ($dir/pointer-$how.out)" >&2
    fail=1
  fi
done

# The private pasteboard is released when its window closes: nothing is left on it.
read -r _ held < <("$dir/clipboard" "$board" peek | grep '^held ') || true
if [[ "${held:-?}" != 0 ]]; then
  echo "ui-check: the pasteboard $board still holds ${held:-?} bytes after the runs" >&2
  fail=1
fi

# Negative control: the resize script one key short must not pass as its golden.
"$dir/bidi-caret" --size 900x240 --keys "cmd-right,left,resize:640x320" --snapshot "$root/$dir/short.png" >/dev/null
bmp "$dir/short.png" "$dir/short.bmp"
if "$dir/pixel-parity" "$dir/short.bmp" "$dir/caret-resize-golden.bmp" >/dev/null 2>&1; then
  echo "ui-check: a snapshot one key short passed the golden check" >&2
  fail=1
fi
# The gallery without its cmd-2 stays English and must not pass as the Arabic golden.
perl -e 'alarm shift; exec @ARGV' 20 "$dir/gallery" --size 900x640 --keys "resize:640x640,resize:700x640,resize:640x600,resize:600x600" --snapshot "$root/$dir/gallery-en.png" >/dev/null
bmp "$dir/gallery-en.png" "$dir/gallery-en.bmp"
if "$dir/pixel-parity" "$dir/gallery-en.bmp" "$dir/gallery-switch-golden.bmp" >/dev/null 2>&1; then
  echo "ui-check: the gallery without its language switch passed the gallery-switch golden" >&2
  fail=1
fi

[[ $fail == 0 ]] && echo "ui-check: ${#cases[@]} scripts: window events and frames equal the snapshot's, frames match testdata/golden/native/; composed key presses equal their text; a driven window drops plain moves"
exit $fail
