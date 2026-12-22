#!/bin/bash
# what: download the pinned Bayān release for this host (Linux or macOS, x64 or arm64) into tmp/bayan/, verify its
#       checksum, print the bayan path.
# use:  bayan=$(bash scripts/install-bayan.sh)   (on Windows use the installed bayan)
set -euo pipefail
ver=0.5.7
# Asset names and SHA-256 sums from the v0.5.7 release's SHA256SUMS.
# Copy both from releases/download/v<ver>/SHA256SUMS on a pin bump; never guess an asset name.
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64)               asset=linux-x64;   sum=86e0f876e6ff2b9eee48deafa3d2d8588c92d2cf4a181114d8ef31ed71b2187d ;;
  Linux-aarch64|Linux-arm64)  asset=linux-arm64; sum=18feb6ee6f7aaaa99004058b1c72c1333fb3406b014c191babe6efbe949dbbc3 ;;
  Darwin-arm64)               asset=macos-arm64; sum=ede59a323b9f2efee49ed3b1db50da0cec08b11616ff3242094102b216f5486c ;;
  Darwin-x86_64)              asset=macos-x64;   sum=d21246d62e431739f0f26de49ae67fcca72e893ccb1c24e9ffa0936219eb998d ;;
  # Windows x64, read by scripts/windows-check.sh: sum=52a9dedd37a859191f75ccca99d9226a11df0902f4a3800817f217bff4e48739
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
