#!/bin/bash
# what: download the pinned Bayān release for this host (Linux or macOS, x64 or arm64) into tmp/bayan/, verify its
#       checksum, print the bayan path.
# use:  bayan=$(bash scripts/install-bayan.sh)   (on Windows use the installed bayan)
set -euo pipefail
ver=0.4.4
# Asset names and SHA-256 sums from the v0.4.4 release's SHA256SUMS.
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64)               asset=linux-x64;   sum=b8e14dd9ba06cc6d7445f0421eb5a9ebcd6f87887046061c20ca7594072a5bb0 ;;
  Linux-aarch64|Linux-arm64)  asset=linux-arm64; sum=e61e8b194957b4e5b904a96e6b9c408871aaba4a9dd838055ee0290f908a7319 ;;
  Darwin-arm64)               asset=macos-arm64; sum=bafa9180cbe06e50167f6316ca617bd17e14dd39bbb10af99b476aad1d5d4b00 ;;
  Darwin-x86_64)              asset=macos-x64;   sum=6196384d549be6c01f0075f94de85ebc0b5b88ede17f5531d85f6650e75c7288 ;;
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
