#!/usr/bin/env bash
# what: spec 008 R6 (T12). Lays every corpus text (testdata/torture/corpus/*/*.txt) out with CoreText and with Lawh
#       at the T9 ladder (all 17 sizes, scales 1 and 2, box 320 px x scale, Ahem; tools/native/reference.byn) and
#       writes out/torture/coretext.txt: one row per text and size, `pass`, `deviation <kinds>` or `fail <kinds>`.
#       A difference is put in a kind; a kind is a deviation only for the texts testdata/torture/coretext-deviations.txt
#       lists it for. macOS only: elsewhere it says so and exits 0. Writes only under tmp/ and out/. Exit 1 on a fail.
# use:  BAYAN=<bayan> bash scripts/coretext-compare.sh
#
# Tolerance: caret x is compared to 0.02 px. Both sides print x in hundredths of a pixel, each rounded, so the same
# position can print 1/100 apart (measured: indic-line at 9 px, offset 66, 128.20 against 128.21); 2/100 is that
# rounding with room, and far below the smallest shaping difference seen (0.18 px, CJK punctuation at 6 px).
#
# Kinds. Line breaks, per line whose start or end differs:
#   tab        the line holds U+0009 (CoreText's tab stops depend on position; Lawh has none, gap B177)
#   emergency  CoreText ends the line inside a piece wider than the box, where UAX #14 has no break; Lawh breaks there too since 2026-12-11, so none are expected
#   dictionary CoreText ends it inside a Thai, Lao, Khmer or Myanmar word (dictionary breaking, gap B103)
#   width      both end at a UAX #14 break, one piece apart, and Lawh's line fills at least 98% of the box
#   break      anything else
# Carets, per line laid out alike: `caret` when an offset's x differs by more than the tolerance (`tab` in a tab
# line), `caret-set` when the offsets differ. Hits, per probe: `tab` in a tab line, `outside` for a probe left or
# right of the line, `tie` when Lawh places both answers at one x or the probe is at their midpoint (within the
# tolerance), `shaped-hit` when the line also has a caret difference, else `hit`.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[[ "$(uname)" == Darwin ]] || { echo "coretext-compare: macOS only (CoreText); skipped"; exit 0; }
bayan=${BAYAN:-}
[[ -n "$bayan" ]] || { echo "coretext-compare: set BAYAN to a bayan with extern c" >&2; exit 2; }

dir=tmp/coretext
mkdir -p "$dir/out" out/torture
"$bayan" build tools/native/reference.byn -o "$dir/reference" >"$dir/build.log" 2>&1 \
  || { tail -30 "$dir/build.log" >&2; echo "coretext-compare: cannot build tools/native/reference.byn" >&2; exit 1; }

texts=$(ls testdata/torture/corpus/*/*.txt)
run() {
  local f=$1 name
  name=$(basename "$(dirname "$f")")-$(basename "$f" .txt)
  "$dir/reference" "$f" >"$dir/out/$name.ct" && "$dir/reference" "$f" --lawh >"$dir/out/$name.lawh" \
    || { echo "coretext-compare: reference failed on $f" >&2; return 1; }
}
export -f run
export dir
echo "$texts" | xargs -P 4 -I{} bash -c 'run "$1"' _ {}

python3 -I - "$dir/out" testdata/torture/coretext-deviations.txt out/torture/coretext.txt <<'EOF'
import fnmatch, glob, os, sys
outdir, devpath, report = sys.argv[1:4]
TOL = 2  # hundredths of a pixel
BOX = 320.0
SA = [(0x0E00, 0x0EFF), (0x1000, 0x109F), (0x1780, 0x17FF), (0x19E0, 0x19FF), (0xA9E0, 0xA9FF), (0xAA60, 0xAA7F)]

devs = []
for n, line in enumerate(open(devpath, encoding='utf-8'), 1):
    line = line.strip()
    if not line or line.startswith('#'):
        continue
    parts = [p.strip() for p in line.split('|')]
    if len(parts) != 3 or not parts[2]:
        sys.exit(f'coretext-compare: {devpath}:{n}: want `kind | text globs | reason`')
    devs.append((parts[0], [g.strip() for g in parts[1].split(',')]))

def deliberate(kind, text):
    return any(k == kind and any(fnmatch.fnmatch(text, g) for g in globs) for k, globs in devs)

def parse(path):
    breaks, blocks, order, cur = set(), {}, [], None
    for l in open(path, encoding='utf-8'):
        l = l.rstrip('\n')
        if l.startswith('breaks'):
            breaks = set(int(x) for x in l.split()[1:])
        elif l.startswith('@'):
            cur = l[1:]; blocks[cur] = []; order.append(cur)
        elif l.startswith('line '):
            a, b = l[5:].split('-'); blocks[cur].append({'from': int(a), 'next': int(b)})
        else:
            k, _, v = l.strip().partition(' ')
            blocks[cur][-1][k] = v
    return breaks, blocks, order

def carets(row):
    out = {}
    for item in row.split():
        o, _, xs = item.partition('@')
        out[int(o)] = [int(x) for x in xs.split(',')]
    return out

def before(t, o):
    i = o - 1
    while i > 0 and (t[i] & 0xC0) == 0x80:
        i -= 1
    return ord(t[i:o].decode('utf-8', 'replace')[0]) if o > 0 else 0

def compare(t, ct, lw, breaks, width, em):
    kinds = {}
    def add(k, what):
        kinds.setdefault(k, what)
    i = j = 0
    while i < len(ct) and j < len(lw):
        a, b = ct[i], lw[j]
        tab = b'\t' in t[a['from']:max(a['next'], b['next'])]
        if a['from'] == b['from'] and a['next'] == b['next']:
            cc, lc = carets(a['carets']), carets(b['carets'])
            shaped = False
            if set(cc) != set(lc):
                add('caret-set', f'line {a["from"]}')
            else:
                for o in sorted(cc):
                    if any(abs(p - q) > TOL for p, q in zip(cc[o], lc[o])) or len(cc[o]) != len(lc[o]):
                        add('tab' if tab else 'caret', f'offset {o}: CoreText {cc[o]} Lawh {lc[o]}')
                        shaped = True
            for p, (x, y) in enumerate(zip(a['hits'].split(), b['hits'].split())):
                if x == y:
                    continue
                x, y = int(x), int(y)
                px = ((0.0613 + 0.3719 * p) * em - 0.5 * em) * 100
                right = max(v for xs in lc.values() for v in xs)
                if tab:
                    add('tab', f'line {a["from"]} probe {p}')
                elif px < 0 or px > right:
                    add('outside', f'line {a["from"]} probe {p}: CoreText {x} Lawh {y}')
                elif x in lc and y in lc and any(abs(u - v) <= TOL or abs(px - (u + v) / 2) <= TOL for u in lc[x] for v in lc[y]):
                    add('tie', f'line {a["from"]} probe {p}: CoreText {x} Lawh {y}')
                elif shaped:
                    add('shaped-hit', f'line {a["from"]} probe {p}: CoreText {x} Lawh {y}')
                else:
                    add('hit', f'line {a["from"]} probe {p}: CoreText {x} Lawh {y}')
            i += 1; j += 1
            continue
        if a['from'] == b['from']:
            e = a['next']
            fill, _, state = b['fill'].partition(' ')
            if tab:
                k = 'tab'
            elif e not in breaks and state == 'over' and e < b['next']:
                k = 'emergency'
            elif e not in breaks and any(lo <= before(t, e) <= hi for lo, hi in SA):
                k = 'dictionary'
            elif e in breaks and int(fill) >= width * 98 and not any(min(e, b['next']) < o < max(e, b['next']) for o in breaks):
                k = 'width'
            else:
                k = 'break'
            add(k, f'line {a["from"]}: CoreText ends {e}, Lawh {b["next"]}')
        else:
            add('tab' if tab else 'break', f'line {a["from"]}/{b["from"]}')
        # Go on from the next line both start at.
        i += 1; j += 1
        while i < len(ct) and j < len(lw) and ct[i]['from'] != lw[j]['from']:
            if ct[i]['from'] < lw[j]['from']:
                i += 1
            else:
                j += 1
    if i < len(ct) and j >= len(lw) or j < len(lw) and i >= len(ct):
        if not kinds:
            add('break', 'the line count')
    return kinds

rows, fails, counts = [], 0, {'pass': 0, 'deviation': 0, 'fail': 0}
for ctp in sorted(glob.glob(os.path.join(outdir, '*.ct'))):
    base = os.path.basename(ctp)[:-3]
    area, _, kind = base.rpartition('-')
    name = f'{area}/{kind}'
    t = open(f'testdata/torture/corpus/{area}/{kind}.txt', 'rb').read()
    _, cb, order = parse(ctp)
    breaks, lb, lorder = parse(ctp[:-3] + '.lawh')
    if order != lorder:
        sys.exit(f'coretext-compare: {name}: the two runs have different sizes')
    for key in order:
        size, scale = (float(v) for v in key.split(' x'))
        kinds = compare(t, cb[key], lb[key], breaks, BOX * scale, size * scale)
        bad = sorted(k for k in kinds if not deliberate(k, name))
        if not kinds:
            verdict = 'pass'
        elif bad:
            verdict = f'fail {" ".join(bad)} (' + '; '.join(f'{k} at {kinds[k]}' for k in bad) + ')'
            fails += 1
        else:
            verdict = f'deviation {" ".join(sorted(kinds))}'
        counts[verdict.split()[0]] += 1
        rows.append(f'{name} @{key} {verdict}')

with open(report, 'w', encoding='utf-8') as out:
    out.write('# CoreText against Lawh (scripts/coretext-compare.sh): text @size xscale verdict\n')
    out.write(f'# caret tolerance 0.0{TOL} px; deviations from testdata/torture/coretext-deviations.txt\n')
    out.write('\n'.join(rows) + '\n')
summary = f'coretext-compare: {len(rows)} rows: {counts["pass"]} pass, {counts["deviation"]} deviation, {counts["fail"]} fail ({report})'
print(summary)
for r in rows:
    if ' fail ' in r:
        print(r, file=sys.stderr)
sys.exit(1 if fails else 0)
EOF
