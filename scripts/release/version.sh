# shellcheck shell=bash
# what: sourced by scripts/release/*: where Lawh states its version. package.byn's `version: "X.Y.Z"` is the source;
#       README.md's "The version in this tree is X.Y.Z," mirrors it. The Bayān it builds on is install-bayan.sh's `ver=`.
# use:  . scripts/release/version.sh; lawh_version <root>; lawh_readme_version <root>; lawh_bayan_version <root>;
#       lawh_valid_version <v>; lawh_set_version <root> <v>

lawh_valid_version() { [[ $1 =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; }

lawh_version() { sed -nE 's/^[[:space:]]*version: "([^"]+)",.*/\1/p' "$1/package.byn" | head -n 1; }

lawh_readme_version() { sed -nE 's/.*The version in this tree is ([0-9.]+),.*/\1/p' "$1/README.md" | head -n 1; }

lawh_bayan_version() { sed -nE 's/^ver=([0-9.]+)$/\1/p' "$1/scripts/install-bayan.sh" | head -n 1; }

# lawh_set_version <root> <v>: writes <v> into package.byn and the README mirror; fails if either has no version line.
lawh_set_version() {
  local root=$1 v=$2 f
  [[ -n $(lawh_version "$root") ]] || { echo "version: package.byn has no version line" >&2; return 1; }
  [[ -n $(lawh_readme_version "$root") ]] || { echo "version: README.md has no 'The version in this tree is'" >&2; return 1; }
  for f in package.byn README.md; do
    sed -E -e "s/^([[:space:]]*version: \")[^\"]+(\",)/\1$v\2/" \
      -e "s/(The version in this tree is )[0-9.]+,/\1$v,/" "$root/$f" > "$root/$f.tmp"
    mv "$root/$f.tmp" "$root/$f"
  done
}
