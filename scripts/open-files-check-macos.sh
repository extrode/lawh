#!/usr/bin/env bash
# what: files the OS asks an app to open reach it (`EventKind.openFiles`), on a real app bundle through Launch Services:
#       the file that launches the app, files opened while it runs (one event's order kept), names with spaces and
#       Arabic, and command-line files only once (as arguments, never also as an event). macOS only.
# use:  BAYAN=<bayan> bash scripts/with-screen.sh --watching bash scripts/open-files-check-macos.sh   # exit 0 = holds
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname)" == Darwin ]] || { echo "open-files-check-macos.sh: macOS only" >&2; exit 2; }
bayan=${BAYAN:?set BAYAN to a bayan}
dir=$PWD/tmp/open-files-check
rm -rf "$dir"; mkdir -p "$dir"
"$bayan" build demo/open-files/main.byn -o "$dir/open-files" >"$dir/build.log" 2>&1 || { tail -20 "$dir/build.log" >&2; exit 1; }
app=$(bash scripts/bundle-dev.sh "$dir/open-files" --id "com.extrode.lawh.open-files-check" --name OpenFilesCheck --out "$dir")
one="$dir/one.txt" two="$dir/two words.txt" three="$dir/ملف.md"
for f in "$one" "$two" "$three"; do echo x >"$f"; done
pid=""
trap '[[ -z "$pid" ]] || kill "$pid" 2>/dev/null || true' EXIT
# Waits up to 10 s for `$1` lines in the output, then a little more for one too many.
lines() {
  for _ in $(seq 1 50); do [[ $(grep -c . "$out" || true) -ge $1 ]] && break; sleep 0.2; done
  sleep 1
}
same() { diff <(printf '%s\n' "$@") "$out" >&2 || { echo "open-files-check: $what: wrong lines (< wanted, > got)" >&2; exit 1; }; }

what="launched by a file, then two more while running" out=$dir/launch.out
: >"$out"
open -g -n --env "LAWH_OFFSCREEN=${LAWH_OFFSCREEN:-}" --stderr "$out" -a "$app" "$one"
lines 1
pid=$(pgrep -f "$app/Contents/MacOS/open-files" | head -1)
same "opened $one"
open -g -a "$app" "$two" "$three"
lines 3
same "opened $one" "opened $two" "opened $three"
kill "$pid"; pid=""

what="files on the command line" out=$dir/args.out
"$app/Contents/MacOS/open-files" "$one" "$two" >/dev/null 2>"$out" &
pid=$!
lines 2
same "argument $one" "argument $two"
echo "open-files-check: launch, running and command-line files each arrive once"
