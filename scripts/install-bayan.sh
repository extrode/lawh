#!/bin/bash
# what: download the pinned Bayān release for Linux x64 into tmp/bayan/, verify its checksum, print the bayan path.
# use:  bayan=$(bash scripts/install-bayan.sh)   (Linux x64 only; on a Mac use the installed bayan)
set -euo pipefail
ver=0.4.4
sum=b8e14dd9ba06cc6d7445f0421eb5a9ebcd6f87887046061c20ca7594072a5bb0
name=bayan-$ver-linux-x64
root=$(cd "$(dirname "$0")/.." && pwd)
dir=$root/tmp/bayan
if [ ! -x "$dir/$name/bayan" ]; then
  mkdir -p "$dir"
  curl -fsSL -o "$dir/$name.tar.gz" "https://github.com/ikhbat-org/bayan/releases/download/v$ver/$name.tar.gz"
  echo "$sum  $dir/$name.tar.gz" | sha256sum -c --quiet - >&2
  tar xzf "$dir/$name.tar.gz" -C "$dir"
fi
echo "$dir/$name/bayan"
