#!/bin/bash
# what: download the pinned Bayān release for this host (Linux or macOS, x64 or arm64) into tmp/bayan/, verify its
#       checksum, print the bayan path.
# use:  bayan=$(bash scripts/install-bayan.sh)   (on Windows use the installed bayan)
set -euo pipefail
ver=0.5.1
# Asset names and SHA-256 sums from the v0.5.1 release's SHA256SUMS.
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64)               asset=linux-x64;   sum=5b09dfc64e5cf712c6197b27d52c91e008d39d26e2ce78eb3508c3754ed14b5b ;;
  Linux-aarch64|Linux-arm64)  asset=linux-arm64; sum=3ff08cb44a7d44dcb1db88b98393a8c163a3473c22f09ae62c753c0248bac83a ;;
  Darwin-arm64)               asset=macos-arm64; sum=5028abeb342ade647b9f214624462cf6fbcd9048eef18e082d7bfcbf227bbfe9 ;;
  Darwin-x86_64)              asset=macos-x64;   sum=0cd0f9a63eb66c2d00cd6d7a6d2720b62382b926147d12bff11a6798c340028a ;;
  *) echo "no Bayān $ver release for $(uname -s) $(uname -m); install it by hand" >&2; exit 1 ;;
esac
name=bayan-$ver-$asset
root=$(cd "$(dirname "$0")/.." && pwd)
dir=$root/tmp/bayan
if [ ! -x "$dir/$name/bayan" ]; then
  mkdir -p "$dir"
  curl -fsSL -o "$dir/$name.tar.gz" "https://github.com/ikhbat-org/bayan/releases/download/v$ver/$name.tar.gz"
  sha=sha256sum
  command -v sha256sum >/dev/null || sha="shasum -a 256"
  echo "$sum  $dir/$name.tar.gz" | $sha -c --quiet - >&2
  tar xzf "$dir/$name.tar.gz" -C "$dir"
fi
echo "$dir/$name/bayan"
