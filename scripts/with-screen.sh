#!/usr/bin/env bash
# what: run a command that needs the screen (native gates, GUI benches, real mouse or keys) while holding a machine-wide
#       lock, so two such runs never spoil each other. Waits for the lock; refuses an asleep or locked screen, and exits 4 when
#       it slept or locked during the run.
#       --watching: for runs while the owner uses the machine. Exports LAWH_OFFSCREEN=1 (every Lawh window outside all
#       screens, the app never active; kit.platform.macos offscreen.byn) and refuses a command whose script posts global
#       input (scripts/ax/fling.swift, an axprobe drag, CGEventPost or CGWarpMouse). Which gates hold off-screen:
#       docs/conventions.md, "Native runs while the owner works". Stop a run with scripts/screen-stop.sh.
# use:  bash scripts/with-screen.sh [--watching] <command> [args...]   e.g. bash scripts/with-screen.sh bash scripts/ui-check-macos.sh
set -euo pipefail
watching=0
if [[ "${1:-}" == "--watching" ]]; then watching=1; shift; fi
[[ $# -gt 0 ]] || { echo "use: with-screen.sh [--watching] <command> [args...]" >&2; exit 2; }
if [[ $watching == 1 ]]; then
  # Global input moves the owner's pointer or types into their app. Look at the command's words and any file it names.
  global='fling|(axprobe|probe)"? drag|CGEventPost\(|\.post\(tap|CGWarpMouse|cghidEventTap'
  # A script whose global input is opt-in names the flag in a `# watching-global: <flag>` line; it is refused only
  # with that flag.
  for a in "$@"; do
    hit=""
    if [[ "$a" =~ $global ]]; then hit="$a"
    elif [[ -f "$a" ]]; then
      flag=$(sed -n 's/^# watching-global: *//p' "$a" | head -1)
      if [[ -n "$flag" ]]; then
        for b in "$@"; do [[ "$b" != "$flag" ]] || hit="$flag"; done
      else
        hit=$(grep -nE "$global" "$a" | head -1 || true)
      fi
    fi
    [[ -z "$hit" ]] || { echo "with-screen --watching: refused, $a posts global input ($hit)" >&2; exit 3; }
  done
  export LAWH_OFFSCREEN=1
fi
lock=/tmp/screen-runner.lock
while ! mkdir "$lock" 2>/dev/null; do
  holder=$(cat "$lock/pid" 2>/dev/null || true)
  if [[ -n "$holder" ]] && ! kill -0 "$holder" 2>/dev/null; then rm -rf "$lock"; continue; fi
  sleep 5
done
echo $$ > "$lock/pid"
export LAWH_SCREEN_HELD=1  # release-check.sh takes the lock for its native gates unless it runs under it
trap 'rm -rf "$lock"' EXIT
screen_state() {
  osascript -l JavaScript -e 'ObjC.import("CoreGraphics");$.CGDisplayIsAsleep($.CGMainDisplayID())+" "+Number((ObjC.deepUnwrap(ObjC.castRefToObject($.CGSessionCopyCurrentDictionary()))||{}).CGSSessionScreenIsLocked||0)'
}
state=$(screen_state)
if [[ "$state" != "0 0" ]]; then echo "with-screen: screen asleep or locked ($state)" >&2; exit 4; fi
if [[ $watching == 1 ]]; then
  echo "with-screen: watching mode (pid $$): windows off-screen, no focus taken; stop with bash scripts/screen-stop.sh: $*" >&2
fi
# A screen that locks or sleeps during the run empties every app's AX tree: name it, or the failures look like bugs.
seen=$(mktemp -t with-screen)
( while sleep 5; do now=$(screen_state 2>/dev/null) || continue
    [[ "$now" == "0 0" ]] || { echo "$(date +%T) ($now)" > "$seen"; break; }; done ) >/dev/null 2>&1 &
watcher=$!
trap 'kill "$watcher" 2>/dev/null || true; rm -rf "$lock" "$seen"' EXIT
rc=0
caffeinate -dimsu "$@" || rc=$?
if [[ -s "$seen" ]]; then
  echo "with-screen: the screen locked or slept during the run, seen at $(cat "$seen"): its result does not count" >&2
  exit 4
fi
exit "$rc"
