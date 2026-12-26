#!/bin/bash
# Empties Bayān's Zig build cache, shared by every Bayān project on this machine; the next build of each is slower.
# Dry run by default; --execute / -e deletes. Refuses while a build or test is running.
set -u

case "${1:-}" in
  -e | --execute) run=1 ;;
  '') run=0 ;;
  *)
    echo "usage: $0 [--execute|-e]" >&2
    exit 2
    ;;
esac

cache="${HOME:?}/Library/Caches/bayan/zig"
[ -d "$cache" ] || { echo "nothing at $cache"; exit 0; }
du -sh "$cache"
if [ "$run" = 0 ]; then
  echo "dry run; nothing deleted. Run again with --execute."
  exit 0
fi
if pgrep -fl '(/bayan[^ /]* (build|test|run|check))|zig (cc|build)' >/dev/null; then
  echo "a Bayān build is running; try again when it is done:" >&2
  pgrep -fl '(/bayan[^ /]* (build|test|run|check))|zig (cc|build)' | cut -c1-160 >&2
  exit 1
fi
rm -rf -- "$cache"
echo "deleted $cache"
