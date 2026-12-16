#!/bin/bash
# what: download the pinned Bayān release for this host (Linux or macOS, x64 or arm64) into tmp/bayan/, verify its
#       checksum, print the bayan path.
# use:  bayan=$(bash scripts/install-bayan.sh)   (on Windows use the installed bayan)
set -euo pipefail
ver=0.5.5
# Asset names and SHA-256 sums from the v0.5.5 release's SHA256SUMS.
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64)               asset=linux-x64;   sum=e32dc456c5062a2637ac48f29b1aa968982e23a189155f8df766ca567aefb9e0 ;;
  Linux-aarch64|Linux-arm64)  asset=linux-arm64; sum=0e5e58f22a40b5accedfb2ac431ef9a621f403c3d8f564ccced6136f05adb9de ;;
  Darwin-arm64)               asset=macos-arm64; sum=2d9879d9a3bf759a1bc1066d8be25a81b190b992e40a9d0296cb0f48e23e4c5e ;;
  Darwin-x86_64)              asset=macos-x64;   sum=dd9acd107020f1edefecc179fa962b2bdd1003203d1d1841c7db34f0dff6777a ;;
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
