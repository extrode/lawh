#!/bin/bash
# what: download the pinned Bayān release for this host (Linux or macOS, x64 or arm64) into tmp/bayan/, verify its
#       checksum, print the bayan path.
# use:  bayan=$(bash scripts/install-bayan.sh)   (on Windows use the installed bayan)
set -euo pipefail
ver=0.5.3
# Asset names and SHA-256 sums from the v0.5.3 release's SHA256SUMS.
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64)               asset=linux-x64;   sum=f2b5ed8437b2b80e2dab2c5d1a9015c9705b56993911f187e65cffb7cd866b8d ;;
  Linux-aarch64|Linux-arm64)  asset=linux-arm64; sum=00f8b91757f245dd4d917017b6cac64462748b6ae733018edb925bb1dc0185b4 ;;
  Darwin-arm64)               asset=macos-arm64; sum=4eb739a6d57014074e81187bcaa9f472f63acaa02b2392ee05cadc6dd6d2a7f9 ;;
  Darwin-x86_64)              asset=macos-x64;   sum=f0351dfdf91862af7d5e20e9228fcf5e984016fa81dd57a402e393c42008f820 ;;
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
