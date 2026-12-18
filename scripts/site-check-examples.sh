#!/usr/bin/env bash
# what: compile the whole-file Bayān examples on the website (site/content) against this Lawh.
# use:  bash scripts/site-check-examples.sh
#
# Compiles the whole-file Bayān examples in site/content: every ```swift block whose first line is a path comment
# (`// src/hello/hello.byn`, `// tests/hello.test.byn`) becomes that file in tmp/site-examples-auto/, a throwaway
# package that depends on Lawh by path. Then `bayan build` and `bayan test`. Takes a minute or more (a cold build of
# Lawh), so site-build.sh does not run it. Fragments (no path comment) are not checked here.
set -euo pipefail
cd "$(dirname "$0")/.."
out=tmp/site-examples-auto
rm -rf "$out"; mkdir -p "$out"
cat > "$out/package.byn" <<'P'
Package {
    name: "local/site-examples-auto",
    version: "0.1.0",
    edition: 2027,
    kind: .app,
    capabilities: [.fs],
    deps: [Dep { name: "local/lawh", path: "../.." }],
    dist: Dist { targets: [.host], mode: .safe },
}
P
python3 -I - "$out" <<'P'
import re, sys, glob, os
out = sys.argv[1]
seen = {}
for f in sorted(glob.glob("site/content/**/*.md", recursive=True)):
    for b in re.findall(r"```swift\n(.*?)```", open(f).read(), re.S):
        m = re.match(r"// ((?:src|tests)/\S+\.byn)\n", b)
        if not m: continue
        if m.group(1) in seen and seen[m.group(1)] != b:
            sys.exit(f"{m.group(1)}: two different blocks ({f})")
        seen[m.group(1)] = b
        dst = os.path.join(out, m.group(1))
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        open(dst, "w").write(b)
print(f"{len(seen)} example files")
P
cd "$out"
bayan build
bayan test
