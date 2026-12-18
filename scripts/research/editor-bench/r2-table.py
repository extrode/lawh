# what: markdown tables (one per file) from r2-bench.sh "open" TSV rows: cold run, warm median (p95), footprint, idle.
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
