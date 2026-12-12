#!/bin/bash
# what: download the pinned Bayān release for this host (Linux or macOS, x64 or arm64) into tmp/bayan/, verify its
#       checksum, print the bayan path.
# use:  bayan=$(bash scripts/install-bayan.sh)   (on Windows use the installed bayan)
set -euo pipefail
ver=0.5.2
# Asset names and SHA-256 sums from the v0.5.2 release's SHA256SUMS.
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64)               asset=linux-x64;   sum=d3ad4c7032ccd1fc8711a33273269e076bbafa04233bc5b8cd59ac3c9899c79a ;;
  Linux-aarch64|Linux-arm64)  asset=linux-arm64; sum=9dbf62ad9b1ca47d51c85568b7a43ffa3555b8a3087890e9ca00e3e96e8ee1d9 ;;
  Darwin-arm64)               asset=macos-arm64; sum=674ec45ed95e27820e409f731ef921da773eeee4e7a618851ed926d49dd8d0e8 ;;
  Darwin-x86_64)              asset=macos-x64;   sum=730acae5b87ad2a8c04147a1f3b936550b356c6e2a5b190211b68621621e6595 ;;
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
