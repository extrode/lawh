# what: markdown tables from r2-bench.sh TSV rows: per file the "open" runs (cold, warm median (p95), footprint, idle),
#       then one table of "type" rows (screen-side key latency).
# use:  python3 -I r2-table.py <r2-open.tsv>
import sys, statistics
rows={}
for l in open(sys.argv[1]):
    f=l.rstrip("\n").split("\t")
    if len(f)<10 or f[0]!="open": continue
    rows.setdefault(f[2],{}).setdefault(f[1],[]).append(f)
for fn,eds in rows.items():
    print(f"\n#### {fn}\n\n| Editor | Cold window / settled | Warm window median (p95) | Warm settled median (p95) | Footprint | Idle CPU | load1 |\n|---|---|---|---|---|---|---|")
    for e,rs in eds.items():
        c=[r for r in rs if r[3]=="0"]; w=[r for r in rs if r[3]!="0"]
        def st(i):
            v=sorted(float(r[i]) for r in w if r[i].replace('.','').isdigit())
            return f"{statistics.median(v):.0f} ({v[round(.95*(len(v)-1))]:.0f})" if v else ">20000"
        cs=f"{c[0][4]} / {c[0][5]}" if c else "-"
        fp=statistics.median(float(r[6]) for r in w) if w else 0
        print(f"| {e} | {cs} ms | {st(4)} ms | {st(5)} ms | {fp:.0f} MB | {rs[-1][7]}% | {rs[0][9][5:]} |")
# typing rows (r2-bench.sh type): one table, editor x file, the last row per pair wins (earlier ones stay in the TSV)
ty = {}
for l in open(sys.argv[1]):
    f = l.rstrip("\n").split("\t")
    if f[0] == "type": ty[(f[1], f[2])] = f
if ty:
    print("\n| Editor | File | Median | p95 | Max | Keys seen | Located by | load1 |\n|---|---|---|---|---|---|---|---|")
    for (e, fn), f in ty.items():
        if len(f) > 10 and f[4] == "summary" and int(f[8]) > 0:
            print(f"| {e} | {fn} | {float(f[5]):.1f} ms | {float(f[6]):.1f} ms | {float(f[7]):.1f} ms | {f[8]}/{f[9]} | {f[10]} | {f[3][5:]} |")
        else:
            print(f"| {e} | {fn} | failed | | | {f[8] + '/' + f[9] if len(f) > 9 and f[4] == 'summary' else '0'} | {' '.join(f[4:])[:60]} | {f[3][5:]} |")
# scroll rows (r2-act.sh scroll-fling / scroll-drag): one table, last row per editor x case x file wins
sc = {}
for l in open(sys.argv[1]):
    f = l.rstrip("\n").split("\t")
    if f[0] == "act" and f[2].startswith("scroll-"):
        fm = [x for x in f if x.startswith("file=")]
        sc[(f[1], f[2], fm[0].split()[0][5:] if fm else "?")] = f
if sc:
    print("\n| Editor | Case | File | Frame interval median / p95 / max | Frames | Moving frames | Dropped frames | Hitches | load1 |\n|---|---|---|---|---|---|---|---|---|")
    for (e, c, fn), f in sorted(sc.items()):
        r = f[4:]
        if len(r) >= 9 and r[3].isdigit() and int(r[3]) > 0:
            mv = r[7].split("=")[1]; dr = r[6].split("=")[1]
            print(f"| {e} | {c} | {fn} | {r[0]} / {r[1]} / {r[2]} ms | {r[3]} | {mv} | {dr} | {r[4]} | {f[3][5:]} |")
        else:
            print(f"| {e} | {c} | {fn} | failed: {' '.join(r)[:70]} | | | | | {f[3][5:]} |")
# other action rows (r2-act.sh replace-200m, cursors-1000, memory-edit and the correctness checks): the raw result, last row per editor x case
oa = {}
for l in open(sys.argv[1]):
    f = l.rstrip("\n").split("\t")
    if f[0] == "act" and f[2] in ("replace-200m", "cursors-1000", "memory-edit", "bidi", "zwj", "crlf", "ax", "ime"): oa[(f[2], f[1])] = f
if oa:
    print("\n| Case | Editor | Result (raw: [first-frame last-frame changed-frames] ms) | load1 |\n|---|---|---|---|")
    for (c, e), f in sorted(oa.items()):
        print(f"| {c} | {e} | {' '.join(f[4:]).replace('|', '/')[:240]} | {f[3][5:]} |")
