#!/usr/bin/env bash
# what: builds release X.Y.Z's assets into dist/ from a checkout at tag vX.Y.Z: lawh-X.Y.Z-src.tar.gz (git archive of
#       the tag), lawh-X.Y.Z-gallery-macos-arm64.tar.gz (the demo gallery binary, its locales and run.sh), lawh-X.Y.Z-docs.tar.gz
#       (docs/architecture, README, CHANGELOG, LICENSE) and SHA256SUMS. macOS arm64, with the pinned Bayān (BAYAN or PATH).
# use:  bash scripts/release/package.sh X.Y.Z [--tree DIR]   DIR: a clean checkout at vX.Y.Z (default: this repo)
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$root/scripts/release/version.sh"
die() { echo "package: $*" >&2; exit 1; }

v=${1:?usage: package.sh X.Y.Z [--tree DIR]}
tree=$root; [[ ${2:-} == --tree ]] && tree=$(cd "${3:?--tree needs a dir}" && pwd)
lawh_valid_version "$v" || die "'$v' is not X.Y.Z"
[[ "$(uname -s)-$(uname -m)" == Darwin-arm64 ]] || die "the gallery asset is built on macOS arm64 only"
tag_commit=$(git -C "$tree" rev-parse -q --verify "v$v^{commit}") || die "no tag v$v in $tree"
[[ $(git -C "$tree" rev-parse HEAD) == "$tag_commit" ]] || die "$tree is not at v$v"
[[ -z $(git -C "$tree" status --porcelain) ]] || die "$tree is dirty"
[[ $(lawh_version "$tree") == "$v" ]] || die "package.byn at v$v says '$(lawh_version "$tree")'"
bayan=${BAYAN:-$(command -v bayan || true)}
[[ -n $bayan ]] || die "no bayan on PATH (or set BAYAN)"
pin=$(lawh_bayan_version "$tree")
[[ $("$bayan" --version) == "bayan $pin" ]] || die "$bayan is '$("$bayan" --version)', the tag pins Bayān $pin"

out="$root/dist"; mkdir -p "$out"
stage=$(mktemp -d); trap 'rm -rf "$stage"' EXIT
export COPYFILE_DISABLE=1   # no AppleDouble ._ files in the tarballs

src=lawh-$v-src.tar.gz docs=lawh-$v-docs.tar.gz gname=lawh-$v-gallery-macos-arm64
git -C "$tree" archive --format=tar.gz --prefix="lawh-$v/" -o "$out/$src" "v$v"
git -C "$tree" archive --format=tar.gz --prefix="lawh-$v-docs/" -o "$out/$docs" "v$v" \
  docs/architecture README.md CHANGELOG.md LICENSE.md

g=$stage/$gname; mkdir -p "$g/locales"
bash "$tree/scripts/stamp-build.sh"
(cd "$tree" && "$bayan" build demo/gallery/main.byn -o "$g/lawh-gallery") > "$stage/build.log" 2>&1 \
  || { bash "$tree/scripts/stamp-build.sh" --reset; tail -30 "$stage/build.log" >&2; die "gallery build failed"; }
bash "$tree/scripts/stamp-build.sh" --reset
cp "$tree"/src/demos/gallery/locales/*.ftl "$g/locales/"
cp "$tree/LICENSE.md" "$g/"
cat > "$g/run.sh" <<'SH'
#!/bin/sh
# Opens the Lawh controls gallery. Args go to the app: --size WxH, --title <t>.
cd "$(dirname "$0")" && exec ./lawh-gallery --locales locales "$@"
SH
chmod +x "$g/run.sh"
cat > "$g/README.txt" <<TXT
Lawh $v controls gallery, macOS arm64 (built with Bayān $pin).
Run: ./run.sh   Every Lawh control, with an English / Arabic / Pseudo switch.
Unsigned: if macOS refuses it, run  xattr -dr com.apple.quarantine .  in this folder.
TXT
tar --uid 0 --gid 0 --uname root --gname wheel -C "$stage" -czf "$out/$gname.tar.gz" "$gname"

(cd "$out" && shasum -a 256 "$src" "$gname.tar.gz" "$docs" > SHA256SUMS)
echo "package: dist/ for $v"
(cd "$out" && ls -l "$src" "$gname.tar.gz" "$docs" SHA256SUMS | awk '{print "  " $5 "\t" $9}')
