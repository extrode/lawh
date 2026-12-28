#!/usr/bin/env bash
# what: builds the macOS gallery twins, parity-probe, and the AppKit showcase with
#       swiftc -O, no Xcode project, into tmp/parity/ (or <out>). Rebuilds only what changed.
# use:  bash native-twins/macos/build.sh [<out dir>]   # exit 0 built, 1 a compile failed (its log on stderr)
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
cd "$here/../.."
out=${1:-tmp/parity}
mkdir -p "$out"
# build <name> <sources…>: swiftc into $out/<name> when a source is newer than it.
build() {
  local name=$1; shift
  local bin=$out/$name stale=0
  [[ -x $bin ]] || stale=1
  for s in "$@"; do [[ $s -nt $bin ]] && stale=1; done
  ((stale)) || return 0
  swiftc -O -o "$bin" "$@" 2>"$out/$name.log" || { tail -30 "$out/$name.log" >&2; echo "build.sh: cannot build $name" >&2; exit 1; }
}
build keys-probe native-twins/macos/tools/keys-probe.swift
build appkit-gallery native-twins/macos/shared/twin.swift native-twins/macos/appkit-gallery/{main,look-probe}.swift
build swiftui-gallery native-twins/macos/shared/twin.swift native-twins/macos/swiftui-gallery/main.swift
build parity-probe native-twins/macos/tools/parity-probe.swift
build appkit-showcase native-twins/macos/appkit-showcase/*.swift native-twins/macos/appkit-showcase/pages/*.swift
