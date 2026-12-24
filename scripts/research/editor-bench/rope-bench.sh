#!/usr/bin/env bash
# what: build and run the headless buffer benchmark (rope-bench/) on the research files: ropey (Helix) and xi-rope
#       (xi/Lapce). Copies the crate to $R/bench/rope-bench (fills in the xi-rope path), builds --release --offline.
#       Columns: buffer, build_ms, 10k_inserts_ms, 100k_line_lookups_ms, scan_ms (memmem over chunks), clone_us, found, rss_mb.
# use:  rope-bench.sh [file ...]    # default: big-200m.txt log-10m.log;  R=~/Developer/extrode.com/research/editors
set -euo pipefail
R="${R:-$HOME/Developer/extrode.com/research/editors}"; here="$(cd "$(dirname "$0")" && pwd)"
rm -rf "$R/bench/rope-bench"; cp -R "$here/rope-bench" "$R/bench/rope-bench"
sed -i '' "s#XI_ROPE#$R/xi-editor/src/rust/rope#" "$R/bench/rope-bench/Cargo.toml"
(cd "$R/bench/rope-bench" && CARGO_TARGET_DIR="$R/bench/rope-target" cargo build --release --offline -q)
files=("$@"); [ ${#files[@]} -eq 0 ] && files=(big-200m.txt log-10m.log)
printf 'file\tbuffer\tbuild_ms\tins10k_ms\tlookup100k_ms\tscan_ms\tclone_us\tfound\trss_mb\n'
for f in "${files[@]}"; do for b in ropey xi; do
  printf '%s\t' "$f"; "$R/bench/rope-target/release/rope-bench" "$R/files/$f" $b
done; done | tee -a "$R/bench/results/rope.tsv"
