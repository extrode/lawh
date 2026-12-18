#!/usr/bin/env bash
# what: check a typing-latency number by eye. Opens a scratch copy of the file in the editor, waits for loading to
#       settle, records the top of its window as video (screencapture -v), and posts 3 keys 1.5 s apart through
#       actprobe (which also prints, per key, the first and last changed frame of the whole window, from
#       ScreenCaptureKit display times). Then cuts, per key, a 2.4 s strip of 100 ms frames (left half of the window, time stamped) (ffmpeg tile) to
#       $R/bench/shots/r2/verify-<editor>-<file>-k<n>.png, to see in which frame the glyph appears.
# use:  bash scripts/with-screen.sh scripts/research/editor-bench/r2-verify-type.sh vscode big-200m.txt
set -uo pipefail
e=$1 fn=$2
. "$(dirname "$0")/r2-lib.sh"
profiles; fair_on; trap 'quit; fair_off' EXIT
d=/tmp/r2-type/$e/$(date +%s); mkdir -p $d; cp "$F/$fn" $d/
quit; t0=$(now_ms); owner=$(launch "$d/$fn")
read -r win pid < <("$B/winwait" "$owner" "$t0" 60) || true
[ -z "${pid:-}" ] && { echo "verify $e $fn: no window"; exit 0; }
waited=$(settle_wait $pid); dismiss $pid
rect=$(osascript -l JavaScript -e "ObjC.import('CoreGraphics');var l=ObjC.deepUnwrap(\$.CGWindowListCopyWindowInfo(1,0));var b=null,a=0;l.forEach(function(w){if(w.kCGWindowOwnerPID==$pid&&w.kCGWindowLayer==0){var r=w.kCGWindowBounds;if(r.Width*r.Height>a){a=r.Width*r.Height;b=r}}});[b.X,b.Y,b.Width,Math.min(220,b.Height)].map(Math.round).join(',')")
out="$R/bench/shots/r2"; mkdir -p "$out"; mov="$out/verify-$e-$fn.mov"; rm -f "$mov"
v0=$(now_ms); screencapture -x -v -V 8 -R"$rect" "$mov" & rec=$!
sleep 1.2
keys=""
for k in 1 2 3; do tk=$(now_ms); r=$("$B/actprobe" keys $pid x | tr '\t' ' '); keys="$keys k$k@$((tk - v0))ms[$r]"; sleep 1.5; done
wait $rec 2>/dev/null
echo "verify	$e	$fn	settle_wait=${waited}ms	rect=$rect	$keys"
# actprobe activates the app and waits ~0.8 s before it posts, so each strip covers 2.4 s from the call, 100 ms a frame
for k in 1 2 3; do
  at=$(echo "$keys" | sed -E "s/.*k$k@([0-9]+)ms.*/\1/")
  ss=$(python3 -c "print(max(0,$at/1000))")
  ffmpeg -loglevel error -y -ss "$ss" -i "$mov" -t 2.4 -vf "fps=10,crop=iw/2:ih:0:0,scale=700:-1,drawtext=text='%{pts\:hms}':x=5:y=5:fontcolor=red:fontsize=18,tile=2x12" -frames:v 1 "$out/verify-$e-$fn-k$k.png"
done
