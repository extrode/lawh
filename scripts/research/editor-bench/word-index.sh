#!/usr/bin/env bash
# what: build and run the word-index bench (word-index/word-index.c, docs/architecture/017) on the research files.
#       Columns: file, bytes, lines, unique (live words), build_ms, footprint_mb (process footprint grown by the
#       build), struct_mb (table + arena), arena_mb (word bytes), file_mb, edit_us p50, edit_us p95, query_ms, hits.
# use:  word-index.sh [file ...]   # default: ts-100k.ts log-10m.log big-200m.txt;  R=~/Developer/extrode.com/research/editors
set -euo pipefail
R="${R:-$HOME/Developer/extrode.com/research/editors}"; here="$(cd "$(dirname "$0")" && pwd)"
out="${TMPDIR:-/tmp}/word-index"; cc -O2 -o "$out" "$here/word-index/word-index.c"
files=("$@"); [ ${#files[@]} -eq 0 ] && files=(ts-100k.ts log-10m.log big-200m.txt)
printf 'file\tbytes\tlines\tunique\tbuild_ms\tfootprint_mb\tstruct_mb\tarena_mb\tfile_mb\tedit_us_p50\tedit_us_p95\tquery_ms\thits\n'
for f in "${files[@]}"; do "$out" "$R/files/$f" 10000; done
