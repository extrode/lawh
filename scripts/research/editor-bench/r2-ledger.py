#!/usr/bin/env python3
# what: turn round-2 TSV rows into benchmarks/runs ledger rows (JSON lines on stdout; append them to
#       benchmarks/runs/<date>-editor.jsonl). Reads r2-bench.sh "open" and "type" rows and r2-act.sh "act" rows.
#       open: per (editor, file) the cold run (run 0, stat single) and the warm runs (runs >= 1: median and p95 of
#       window_ms and settled_ms, median footprint), and idle CPU from the last run. type: median, p95, max of the
#       screen-side key latency and the keys seen. act: the case's numbers, or its saved text for the checks.
#       --era a: the first open loop (user's own settings in Sublime, rhun, CotEditor, Lapce); b: Menlo 13 everywhere
#       the editor allows (r2-lib.sh fair_on).
# use:  python3 -I r2-ledger.py [--era a|b] [--only open|type|act] <tsv> <lawh-commit> > rows.jsonl
import json, re, sys, statistics
args = sys.argv[1:]; era = "a"; only = None
while args and args[0].startswith("--"):
    if args[0] == "--era": era = args[1]
    if args[0] == "--only": only = args[1]
    args = args[2:]
tsv, commit = args
APP = {"sublime": "sublime-text"}
VER = {"midad": "Midad 41eeb3c on Lawh e4abfad (scratch clone /tmp/midad-r2)", "zed": "Zed 1.33.0 release",
       "sublime-text": "Sublime Text 4215", "coteditor": "CotEditor 7.2.1", "textedit": "TextEdit (macOS 26, TextKit 2)",
       "lapce": "Lapce 0.4.6 release", "vscode": "VS Code 1.147", "rhun": "rhun 0.20.1", "xcode": "Xcode (installed)",
       "helix": "Helix 25.07.1 release, in Ghostty", "monaco": "monaco-editor 0.58.0 (npm), in headed Chromium"}
SET_A = {"midad": "defaults (15 pt built in, no highlighting), release build",
         "zed": "isolated --user-data-dir; Menlo 13, One Light, telemetry and auto-update off, no session restore",
         "vscode": "isolated --user-data-dir, --disable-extensions; Menlo 13, Light Modern, telemetry/updates/experiments off, hot exit off",
         "sublime-text": "user's own install and settings (font_size 16), no packages added",
         "coteditor": "user's defaults", "textedit": "defaults (plain text)", "lapce": "user's install, empty settings, no plugins",
         "rhun": "user's own config (editor font_size 14)", "xcode": "defaults"}
SET_B = dict(SET_A, **{
    "sublime-text": "Menlo 13, hot_exit off (user's settings backed up and restored around the run), no packages",
    "coteditor": "Menlo 13 (user's defaults exported and re-imported around the run)",
    "lapce": "Menlo 13 (user's settings.toml backed up and restored), no plugins",
    "rhun": "Menlo 13 (user's config backed up and restored), other settings the user's",
    "zed": SET_A["zed"] + ", trust_all_worktrees",
    "helix": "Ghostty with --config-default-files=false, Menlo 13, no blink; hx defaults. The terminal's cost is in the number",
    "textedit": "defaults (plain text, its default font); no setting for Menlo 13 without touching the user's"})
SET = SET_A if era == "a" else SET_B
out = []
def row(e, case, metric, value, unit, stat, n, load, notes):
    if value is None: return
    out.append({"run": "2026-12-18-r2", "date": "2026-12-18", "suite": "editor", "case": case, "app": e,
                "app_version": VER.get(e, e), "metric": metric, "value": round(value, 1), "unit": unit, "stat": stat, "n": n,
                "commit": commit, "host": "m1max-64g", "load1": load, "settings": SET.get(e, ""), "notes": notes})
def num(v):
    try: return float(v)
    except (ValueError, TypeError): return None
def base(fn): return fn.rsplit(".", 1)[0]
opens = {}
for line in open(tsv):
    f = line.rstrip("\n").split("\t")
    if not f or f[0] not in ("open", "type", "act") or (only and f[0] != only): continue
    e = APP.get(f[1], f[1])
    if f[0] == "open":
        if len(f) >= 10 and f[4] != "timeout": opens.setdefault((e, f[2]), []).append(f)
    elif f[0] == "type":
        load = num(f[3].split("=")[1])
        if len(f) < 11 or f[4] != "summary":
            row(e, "type-" + base(f[2]), "type_keys_seen", 0, "keys", "single", 1, load, "typeprobe failed: " + " ".join(f[4:])[:160]); continue
        seen, n = int(f[8]), int(f[9]); note = f"typeprobe (SCStream display times), locate={f[10]}, display {f[11]} Hz, {f[12] if len(f) > 12 else ''}; {seen}/{n} keys seen"
        if seen:
            row(e, "type-" + base(f[2]), "type_latency_ms", num(f[5]), "ms", "median", seen, load, note)
            row(e, "type-" + base(f[2]), "type_latency_ms", num(f[6]), "ms", "p95", seen, load, note)
            row(e, "type-" + base(f[2]), "type_latency_ms", num(f[7]), "ms", "max", seen, load, note)
        row(e, "type-" + base(f[2]), "type_keys_seen", seen, "keys", "single", n, load, note)
    else:
        load = num(f[3].split("=")[1]); case = f[2]; rest = f[4:]; txt = "\t".join(rest)
        def mrow(metric, v, unit, stat="single", n=1): row(e, case, metric, v, unit, stat, n, load, "r2-act.sh; raw: " + txt[:300])
        if case.startswith("scroll-") and (len(rest) < 6 or not num(rest[3])):
            row(e, case + "-" + base(re.search(r"file=(\S+)", txt).group(1) if "file=" in txt else "?"), "scroll_failed", 0, "", "single", 1, load, "r2-act.sh; raw: " + txt[:300]); continue
        if case == "replace-200m" and txt.startswith("find="):
            fm = re.search(r"find=\[([-\d.]+) ([-\d.]+)", txt.replace("\t", " ")); rm = re.search(r"replace=\[([-\d.]+) ([-\d.]+)", txt.replace("\t", " "))
            cm = re.search(r"WRN_lines_in_first_1MB=(\d+) of (\d+)", txt)
            if fm: mrow("find_last_frame_ms", num(fm.group(2)), "ms")
            if rm: mrow("replace_all_last_frame_ms", num(rm.group(2)), "ms")
            if cm: mrow("replaced_lines_first_1mb", num(cm.group(1)), "lines", "single", int(cm.group(2)))
            if not (fm or rm): mrow("failed", 0, "")
        elif case == "cursors-1000" and "cursors_effective=" in txt and "of" in txt:
            t = txt.replace("\t", " ")
            m = re.search(r"type_first_last_frames=([-\d.]+) ([-\d.]+)", t); c = re.search(r"cursors_effective=(-?\d+) of (\d+)", t)
            u = re.search(r"undo_last_frame_ms_per_press=([-\d. ]*?) restored=(\d+) of (\d+)", t)
            if m: mrow("type_all_cursors_last_frame_ms", num(m.group(2)), "ms")
            if c: mrow("cursors_effective", num(c.group(1)), "cursors", "single", int(c.group(2)))
            if u:
                presses = [num(x) for x in u.group(1).split() if num(x) is not None]
                mrow("undo_10k_presses", len(presses), "presses"); mrow("undo_10k_total_last_frame_ms", sum(x for x in presses if x > 0), "ms")
                mrow("undo_restored", num(u.group(2)), "occurrences", "single", int(u.group(3)))
        elif txt.startswith("n/a"):
            out.append({"run": "2026-12-18-r2", "date": "2026-12-18", "suite": "editor", "case": case, "app": e, "app_version": VER.get(e, e),
                        "metric": "n/a", "value": None, "unit": "", "stat": "single", "n": 0, "commit": commit, "host": "m1max-64g",
                        "load1": load, "settings": SET.get(e, ""), "notes": txt[:300]})
        elif case in ("search-200m", "replace-200m") and len(rest) >= 2 and num(rest[1]) is not None:
            mrow("first_frame_ms", num(rest[0]), "ms"); mrow("last_frame_ms", num(rest[1]), "ms")
        elif case.startswith("scroll-") and len(rest) >= 6 and num(rest[3]):
            fm = re.search(r"file=(\S+)", txt); case = case + "-" + base(fm.group(1)) if fm else case
            dm = re.search(r"dropped=(\d+)", txt); mf = re.search(r"moving_frames=(\d+)", txt); sp = re.search(r"span_ms=(\d+)", txt)
            for i, st in ((0, "median"), (1, "p95"), (2, "max")): mrow("frame_interval_ms", num(rest[i]), "ms", st, int(rest[3]))
            mrow("hitches", num(rest[4]), "frames")
            if dm: mrow("dropped_frames", num(dm.group(1)), "frames", "single", int(mf.group(1)) if mf else 1)
            if sp: mrow("moving_span_ms", num(sp.group(1)), "ms")
        elif case == "cursors-1000":
            m = re.search(r"type_first_last_frames=([-\d.]+) ([-\d.]+).*cursors_effective=(\d+).*undo_first_last_frames=([-\d.]+) ([-\d.]+)", txt.replace("\t", " "))
            if m:
                mrow("type_1000_cursors_last_frame_ms", num(m.group(2)), "ms"); mrow("cursors_effective", num(m.group(3)), "cursors")
                mrow("undo_10k_last_frame_ms", num(m.group(5)), "ms")
            else: mrow("cursors_effective", 0, "cursors")
        elif case == "memory-edit":
            m = re.search(r"footprint_before_mb=(\d+).*after_(\d+)min_mb=(\d+)", txt)
            if m: mrow("mem_before_edit_mb", num(m.group(1)), "MB"); mrow(f"mem_after_{m.group(2)}min_edit_mb", num(m.group(3)), "MB")
        else:
            out.append({"run": "2026-12-18-r2", "date": "2026-12-18", "suite": "editor", "case": "check-" + case, "app": e,
                        "app_version": VER.get(e, e), "metric": "saved_text", "value": None, "unit": "text", "stat": "single", "n": 1,
                        "commit": commit, "host": "m1max-64g", "load1": load, "settings": SET.get(e, ""), "notes": txt[:400]})
for (e, fn), rs in opens.items():
    load = num(rs[0][9].split("=")[1]); case = "open-" + base(fn); note = "r2-bench.sh open; title=" + rs[-1][8]
    for r in rs:
        if r[3] == "0":
            row(e, case, "window_ms", num(r[4]), "ms", "single", 1, load, note + "; cold run")
            row(e, case, "settled_ms", num(r[5]), "ms", "single", 1, load, note + "; cold run; '>20000' never settled")
    warm = [r for r in rs if r[3] != "0"]
    for col, m in ((4, "warm_window_ms"), (5, "warm_settled_ms")):
        v = sorted(x for x in (num(r[col]) for r in warm) if x is not None)
        if v:
            row(e, case, m, statistics.median(v), "ms", "median", len(v), load, note)
            row(e, case, m, v[min(len(v) - 1, round(0.95 * (len(v) - 1)))], "ms", "p95", len(v), load, note)
    v = [num(r[6]) for r in warm if num(r[6]) is not None]
    if v: row(e, case, "mem_mb", statistics.median(v), "MB", "median", len(v), load, note + "; process tree footprint")
    idle = [num(r[7]) for r in rs if num(r[7]) is not None]
    if idle: row(e, case, "idle_cpu_pct", idle[-1], "% of one core", "single", 1, load, note + "; 5 s after settling")
for r in out: print(json.dumps(r, ensure_ascii=False, separators=(",", ":")))
