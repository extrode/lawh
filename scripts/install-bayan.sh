#!/bin/bash
# what: download the pinned Bayān release for this host (Linux or macOS, x64 or arm64) into tmp/bayan/, verify its
#       checksum, print the bayan path.
# use:  bayan=$(bash scripts/install-bayan.sh)   (on Windows use the installed bayan)
set -euo pipefail
ver=0.5.6
# Asset names and SHA-256 sums from the v0.5.6 release's SHA256SUMS.
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64)               asset=linux-x64;   sum=8c3460dda0f0b2c2636efaf3acc667249ef5283f2227acc5a8c45a8ff571b030 ;;
  Linux-aarch64|Linux-arm64)  asset=linux-arm64; sum=4886e0807bcb5adfd192488bb68793b8d5fef08b5958b6509bbc0387fcd874e9 ;;
  Darwin-arm64)               asset=macos-arm64; sum=5ad3716f9d95551b7bccd536f77435a4c86854d64da7df8b094e8d38428b0db8 ;;
  Darwin-x86_64)              asset=macos-x64;   sum=09b42fa6ea611b160b649f86d131c63186f89dd4699c823c9a085f57b05bbc18 ;;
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
