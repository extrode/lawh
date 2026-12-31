#!/bin/bash
# what: download the pinned Bayān release for this host (Linux or macOS, x64 or arm64) into tmp/bayan/, verify its
#       checksum, print the bayan path.
# use:  bayan=$(bash scripts/install-bayan.sh)   (on Windows use the installed bayan)
set -euo pipefail
ver=0.5.9
# Asset names and SHA-256 sums from the v0.5.9 release's SHA256SUMS.
# Copy both from releases/download/v<ver>/SHA256SUMS on a pin bump; never guess an asset name.
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64)               asset=linux-x64;   sum=c701b42797106c05adc57b895a73208dca81d74806a5700fd4efd36a9d71dc7d ;;
  Linux-aarch64|Linux-arm64)  asset=linux-arm64; sum=61eea5af93f2cdf676d12859c9339a661b05527b9791f69efe6029f837e12ae0 ;;
  Darwin-arm64)               asset=macos-arm64; sum=bbb86ea09c81c3b0c2f5676a83815ec49351b5dcf3b6aaac078ebb45a73e3fdc ;;
  Darwin-x86_64)              asset=macos-x64;   sum=b2287329e586504b21b7d0d1594bfe3fe5b8882757de208b1ef78c916022f9e6 ;;
  # Windows x64, read by scripts/windows-check.sh: sum=b95101573e27fbc2ce6b4d7fd07d6ec5e51465f23d582ba6d91f5fe8166cb1e1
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
