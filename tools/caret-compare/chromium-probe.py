# what: Chromium reference for the caret (decision 010): headless Chromium, a pre-wrap contenteditable with
#       unicode-bidi: plaintext; per case the glyph boxes and each step (byte, x, line, visual slot) for arrows and
#       option-arrows. use: python3 tools/caret-compare/chromium-probe.py [--out testdata/caret] [<css>] (Playwright,
#       headless shell); --out writes <dir>/<case>.json, else one JSON object goes to stdout. A text ending in "\n" gets
#       the <br> Chromium's own editing puts there, so its empty last line is drawn and reachable, as in a field.
import json, sys
from playwright.sync_api import sync_playwright
EXE = "/Users/sy/Library/Caches/ms-playwright/chromium_headless_shell-1255/chrome-headless-shell-mac-arm64/chrome-headless-shell"
CASES = [("ltr-nested", "ab سلام 123 عربي cd"), ("rtl-nested", "سلام abc 123 def عربي"), ("mixed", "ab سلام cd"), ("rtl", "سلام abc عربي"), ("digits", "سلام 123 عربي"),
         ("ltr-end", "ab سلام"), ("rtl-end", "سلام ab"), ("rtl-start-digits", "123 سلام"),
         ("empty", "سلام\n"), ("two", "سلام\nHow are you?"), ("empty-mid", "سلام\n\nab")]
PAGE = """<!doctype html><meta charset=utf-8><style>body{font:28px -apple-system,system-ui;margin:20px}
#e{width:600px;border:1px solid #ccc;padding:0;white-space:pre-wrap;unicode-bidi:plaintext;mode}</style>
<div id=e contenteditable dir=auto></div>"""
JS = r"""()=>{const e=document.getElementById('e');const s=getSelection();const r=s.getRangeAt(0);
let rect=r.getBoundingClientRect(); if(!rect.height){const rs=r.getClientRects(); if(rs.length) rect=rs[0]}
const pre=document.createRange();pre.selectNodeContents(e);pre.setEnd(r.startContainer,r.startOffset);
const er=e.getBoundingClientRect();
return {off:pre.toString().length, x:rect.left-er.left, y:Math.round(rect.top-er.top), h:rect.height}}"""
GLYPHS = r"""()=>{const e=document.getElementById('e');const t=e.firstChild;const out=[];
for(let i=0;i<t.length;i++){const r=document.createRange();r.setStart(t,i);r.setEnd(t,i+1);const b=r.getBoundingClientRect();
const er=e.getBoundingClientRect(); out.push([i,b.left-er.left,b.right-er.left,Math.round(b.top-er.top)])}return out}"""
SET = r"""(k)=>{const e=document.getElementById('e');const r=document.createRange();r.setStart(e.firstChild,k);r.collapse(true);
const s=getSelection();s.removeAllRanges();s.addRange(r)}"""

def b(s, k): return len(s[:k].encode())

def run(pg, text, start, keys):
    pg.evaluate("(t)=>{const e=document.getElementById('e');e.textContent=t;if(t.endsWith('\\n'))e.appendChild(document.createElement('br'))}", text)
    pg.focus("#e"); pg.evaluate(SET, start)
    g = pg.evaluate(GLYPHS)
    lines = {}
    for i, l, r, y in g:
        if text[i] == "\n": continue
        lines.setdefault(y, []).append((l, r, i))
    ys = sorted(lines)
    def slot(x, y):
        # line index by nearest y, slot index = number of glyphs on that line whose centre is left of x
        if not ys: return (0, None)
        li = min(range(len(ys)), key=lambda j: abs(ys[j] - y))
        if abs(ys[li] - y) > 5: return (None, None)
        gl = lines[ys[li]]
        return (li, sum(1 for l, r, i in gl if (l + r) / 2 < x))
    steps = []
    def rec(k):
        st = pg.evaluate(JS); li, sl = slot(st["x"], st["y"])
        steps.append({"key": k, "byte": b(text, st["off"]), "x": round(st["x"], 1), "y": st["y"], "line": li, "slot": sl})
    rec("start")
    for k in keys:
        pg.keyboard.press({"right": "ArrowRight", "left": "ArrowLeft", "aright": "Alt+ArrowRight", "aleft": "Alt+ArrowLeft"}[k]); rec(k)
    return {"glyphs": [[b(text, i), round(l, 1), round(r, 1), y] for i, l, r, y in g], "steps": steps}

args = sys.argv[1:]
outdir = None
if args[:1] == ["--out"]: outdir, args = args[1], args[2:]
out = {}
with sync_playwright() as p:
    br = p.chromium.launch(executable_path=EXE)
    pg = br.new_page(); pg.set_content(PAGE.replace("mode", args[0] if args else ""))
    for name, text in CASES:
        n = len(text)
        out[name] = {"text": text, "right": run(pg, text, 0, ["right"] * (n + 1) + ["left"] * (n + 1)),
                     "words": run(pg, text, 0, ["aright"] * 5 + ["aleft"] * 5)}
        out[name]["fromEnd"] = run(pg, text, n, ["left"] * (n + 1) + ["right"] * (n + 1))
    br.close()
if outdir:
    for name, case in out.items():
        with open(f"{outdir}/{name}.json", "w") as f: f.write(json.dumps(case, ensure_ascii=False, indent=1))
else:
    print(json.dumps(out, ensure_ascii=False))
