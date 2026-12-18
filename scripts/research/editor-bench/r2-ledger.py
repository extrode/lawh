#!/usr/bin/env python3
# what: turn r2-bench.sh "open" TSV rows into benchmarks/runs ledger rows: per (editor, file) the cold run (run 0,
#       stat single) and the warm runs (runs >= 1: median and p95 of window_ms and settled_ms, median footprint), and
#       idle CPU from the last run. Prints JSON lines; append them to benchmarks/runs/<date>-editor.jsonl.
# use:  python3 -I r2-ledger.py <r2-open.tsv> <lawh-commit> > rows.jsonl
import json, sys, statistics
VER = {"midad": "Midad 41eeb3c on Lawh e4abfad (scratch clone /tmp/midad-r2)", "zed": "Zed 1.33.0 release",
       "sublime-text": "Sublime Text 4215", "coteditor": "CotEditor 7.2.1", "textedit": "TextEdit (macOS 26, TextKit 2)",
       "lapce": "Lapce 0.4.6 release", "vscode": "VS Code 1.147", "rhun": "rhun 0.20.1", "xcode": "Xcode (installed)"}
SET = {"midad": "defaults (Lawh's code font), release build",
       "zed": "isolated --user-data-dir; Menlo 13, One Light, telemetry and auto-update off, no session restore",
       "vscode": "isolated --user-data-dir, --disable-extensions; Menlo 13, Light Modern, telemetry/updates/experiments off, hot exit off",
       "sublime": "user's install, defaults (Menlo 12 default font), no packages added",
       "coteditor": "defaults (fresh install)", "textedit": "defaults (rich text off by .txt/.ts extension)",
       "lapce": "defaults (fresh install, no plugins)", "rhun": "defaults (installed app)", "xcode": "defaults"}
rows = {}
for line in open(sys.argv[1]):
    f = line.rstrip("\n").split("\t")
    if len(f) < 10 or f[0] != "open" or f[4] == "timeout": continue
    rows.setdefault((f[1], f[2]), []).append(f)
out = []
def num(v):
    try: return float(v)
    except ValueError: return None
for (e, fn), rs in rows.items():
    load = float(rs[0][9].split("=")[1])
    base = {"run": "2026-12-18-r2", "date": "2026-12-18", "suite": "editor", "case": "open-" + fn.rsplit(".", 1)[0], "app": e,
            "app_version": VER.get(e, e), "commit": sys.argv[2], "host": "m1max-64g", "load1": load, "settings": SET.get(e, ""),
            "notes": "r2-bench.sh open; title=" + rs[-1][8]}
    def add(metric, value, unit, stat, n, note=""):
        if value is None: return
        r = dict(base, metric=metric, value=round(value, 1), unit=unit, stat=stat, n=n)
        if note: r["notes"] += "; " + note
        out.append(r)
    cold = [r for r in rs if r[3] == "0"]; warm = [r for r in rs if r[3] != "0"]
    for r in cold:
        add("window_ms", num(r[4]), "ms", "single", 1); add("settled_ms", num(r[5]), "ms", "single", 1, "'>20000' means it never settled")
    for col, m in ((4, "window_ms"), (5, "settled_ms")):
        v = sorted(x for x in (num(r[col]) for r in warm) if x is not None)
        if v:
            add("warm_" + m, statistics.median(v), "ms", "median", len(v))
            add("warm_" + m, v[min(len(v) - 1, round(0.95 * (len(v) - 1)))], "ms", "p95", len(v))
    v = [num(r[6]) for r in warm if num(r[6]) is not None]
    if v: add("mem_mb", statistics.median(v), "MB", "median", len(v), "process tree footprint")
    idle = [num(r[7]) for r in rs if num(r[7]) is not None]
    if idle: add("idle_cpu_pct", idle[-1], "% of one core", "single", 1, "5 s after settling")
for r in out: print(json.dumps(r, ensure_ascii=False))
