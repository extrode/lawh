#!/usr/bin/env bash
# what: run a command that needs the screen (native gates, GUI benches, real mouse or keys) while holding a machine-wide
#       lock, so two such runs never spoil each other. Waits for the lock; refuses an asleep or locked screen.
# use:  bash scripts/with-screen.sh <command> [args...]        e.g. bash scripts/with-screen.sh bash scripts/ui-check-macos.sh
set -euo pipefail
lock=/tmp/screen-runner.lock
while ! mkdir "$lock" 2>/dev/null; do
  holder=$(cat "$lock/pid" 2>/dev/null || true)
  if [[ -n "$holder" ]] && ! kill -0 "$holder" 2>/dev/null; then rm -rf "$lock"; continue; fi
  sleep 5
done
echo $$ > "$lock/pid"
trap 'rm -rf "$lock"' EXIT
state=$(osascript -l JavaScript -e 'ObjC.import("CoreGraphics");$.CGDisplayIsAsleep($.CGMainDisplayID())+" "+(ObjC.deepUnwrap($.CGSessionCopyCurrentDictionary())["CGSSessionScreenIsLocked"]||0)')
if [[ "$state" != "0 0" ]]; then echo "with-screen: screen asleep or locked ($state)" >&2; exit 4; fi
caffeinate -dimsu "$@"
