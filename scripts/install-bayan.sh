#!/bin/bash
# what: download the pinned Bayān release for this host (Linux or macOS, x64 or arm64) into tmp/bayan/, verify its
#       checksum, print the bayan path.
# use:  bayan=$(bash scripts/install-bayan.sh)   (on Windows use the installed bayan)
set -euo pipefail
ver=0.5.8
# Asset names and SHA-256 sums from the v0.5.8 release's SHA256SUMS.
# Copy both from releases/download/v<ver>/SHA256SUMS on a pin bump; never guess an asset name.
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64)               asset=linux-x64;   sum=2f568530c49b9cc6600fb227e2fd4114a7195c234d359c3068a0193784bed13d ;;
  Linux-aarch64|Linux-arm64)  asset=linux-arm64; sum=6e077d9168873f9aef1c9d37b63a58037a10cef119dfc7890a73b2e97c29d2c7 ;;
  Darwin-arm64)               asset=macos-arm64; sum=4f2924191c48566a24129f2f2e0c0f6f5f9e0f96e981c0bb1e4d365a1f8d0978 ;;
  Darwin-x86_64)              asset=macos-x64;   sum=d90fed8f83081cd3c32891525d44881b7ed497df650a2d2a6d30220f4a3ff870 ;;
  # Windows x64, read by scripts/windows-check.sh: sum=50ab27210ccf2c0cc69a2a2fd8d785bf03c3f20f1c1db729fdc84454e51ca18b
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
