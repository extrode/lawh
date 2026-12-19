#!/usr/bin/env python3
# what: ui-fuzz-macos.py [runs] (default 50): drives the caret demo's real window with seeded random scripts (keys and typed text,
# visible and invisible, from tests/edit-fuzz.test.byn's pieces plus long runs) and checks each run as
# scripts/ui-check-macos.sh does: no crash, the window got the script's events, its frame equals the snapshot's.
# Needs BAYAN set to a bayan with extern c. Builds into tmp/ui-fuzz/; a failing script is kept there as fail-<n>.txt.
# Exit 1 when any run fails.
import random, subprocess, sys, filecmp, os, re
# The `event` lines of a run, a key line's ` code <n>` dropped: a window's key lines carry it, a script's don't.
def events(out): return [re.sub(r"^(event key .*) code [0-9]+$", r"\1", l) for l in out.splitlines() if l.startswith("event ")]
pieces = ["a","Z","7","é","é","́","ً","ا","لا","א","١","中","가","ᄀ","ᅡ","ᆨ","กำ","क्ष",
 "\U0001F469‍\U0001F4BB","\U0001F44D\U0001F3FB","\U0001F1F8","\U0001F1E6","#️⃣","\U0001F3F4\U000E0067\U000E0062\U000E0073\U000E0063\U000E0074\U000E007F",
 "‍","‌","​","⁠","­","﻿","‎","‏","؜","‪","‫","‭","‮","‬","⁦","⁧","⁨","⁩",
 "️","︎","͏","᠎","ㅤ","￹","￼","￿","","","\U0010FFFF"," ","　"," ","(",")","\u0085"," "," ",
 "ฺ"*30, "́"*40, "\U0001F468‍\U0001F469‍\U0001F467‍\U0001F466"*5, "x"*300]
keys = ["left","right","up","down","home","end","cmd-left","cmd-right","shift-left","shift-right","shift-home","shift-end","shift-cmd-left","shift-cmd-right","backspace","delete","cmd-z","shift-cmd-z","backspace"]
d = "tmp/ui-fuzz"; bad = 0
os.makedirs(d, exist_ok=True)
if not os.environ.get("BAYAN"): sys.exit("ui-fuzz: set BAYAN to a bayan with extern c")
b = subprocess.run([os.environ["BAYAN"], "build", "demo/bidi-caret/main.byn", "-o", f"{d}/bidi-caret"], capture_output=True, text=True)
if b.returncode: sys.exit("ui-fuzz: cannot build demo/bidi-caret/main.byn\n" + (b.stdout + b.stderr)[-2000:])
runs = int(sys.argv[1]) if len(sys.argv) > 1 else 50
for run in range(runs):
    r = random.Random(run * 7919 + 13)
    steps = []
    for _ in range(r.randint(5, 50)):
        steps.append("text:" + r.choice(pieces).encode().hex() if r.random() < 0.55 else r.choice(keys))
    script = ",".join(steps)
    res = {}
    for how, flag in (("window", "--ui-script"), ("snap", "--keys")):
        p = subprocess.run([f"{d}/bidi-caret", "--size", "900x240", flag, script, "--snapshot", f"{os.getcwd()}/{d}/{how}.png", "--log-events"], capture_output=True, text=True, timeout=60)
        res[how] = p
    w, s = res["window"], res["snap"]
    problem = None
    if w.returncode or s.returncode: problem = f"exit window {w.returncode} snap {s.returncode}: {(w.stderr + s.stderr).strip()[-300:]}"
    elif events(w.stdout) != events(s.stdout):
        we=events(w.stdout); se=events(s.stdout)
        i=next((k for k in range(min(len(we),len(se))) if we[k]!=se[k]), min(len(we),len(se)))
        problem = f"event logs differ at {i}: window {we[i] if i<len(we) else '-'} snap {se[i] if i<len(se) else '-'}"
    elif not filecmp.cmp(f"{d}/window.png", f"{d}/snap.png", shallow=False): problem = "window and snapshot PNGs differ"
    if problem:
        bad += 1
        print(f"run {run}: {problem}\n  script: {script}")
        open(f"{d}/fail-{run}.txt", "w").write(script)
print(f"ui-fuzz: {runs} runs, {bad} failed")
sys.exit(1 if bad else 0)
