#!/usr/bin/env bash
# what: generate the editor-research test files (outside the repo): 100 KB TypeScript, 10 MB log, 200 MB text,
#       one 1 MB line, mixed Arabic+English, emoji. Deterministic (fixed seeds), skips files that already exist.
# use:  scripts/research/editor-bench/gen-files.sh [DIR]   # DIR defaults to ~/Developer/research/editors/files
set -euo pipefail
dir="${1:-$HOME/Developer/research/editors/files}"
mkdir -p "$dir"
cd "$dir"
python3 -I - <<'PY'
import os, random
def w(name, fn):
    if os.path.exists(name): return
    with open(name + ".tmp", "w", encoding="utf-8") as f: fn(f)
    os.replace(name + ".tmp", name)
def ts(f):
    r = random.Random(1); n = 0; i = 0
    while n < 100_000:
        s = (f"// Section {i}: generated for editor benchmarks\n"
             f"export interface Item{i} {{ id: number; name: string; tags: string[]; }}\n"
             f"export class Store{i}<T extends Item{i}> {{\n"
             f"  private items = new Map<number, T>();\n"
             f"  add(item: T): void {{ this.items.set(item.id, item); }}\n"
             f"  find(q: string): T[] {{\n"
             f"    return [...this.items.values()].filter((x) => x.name.includes(q) && x.id > {r.randint(0,999)});\n"
             f"  }}\n"
             f"  /* total */ get size(): number {{ return this.items.size * {r.random():.4f}; }}\n"
             f"}}\n\n")
        f.write(s); n += len(s.encode()); i += 1
def log(f, size, seed):
    r = random.Random(seed); n = 0; i = 0
    lv = ["INFO", "WARN", "DEBUG", "ERROR"]
    while n < size:
        s = (f"2026-12-18T{(i//3600)%24:02d}:{(i//60)%60:02d}:{i%60:02d}.{i%1000:03d}Z "
             f"{r.choice(lv):5} [worker-{r.randint(1,32)}] request id={r.getrandbits(48):012x} "
             f"path=/api/v1/items/{r.randint(1,99999)} status={r.choice([200,200,200,404,500])} "
             f"took={r.randint(1,900)}ms\n")
        f.write(s); n += len(s); i += 1
    if seed == 3: f.write("NEEDLE-AT-THE-END unique marker\n")
w("ts-100k.ts", ts)
w("log-10m.log", lambda f: log(f, 10 * 2**20, 2))
w("big-200m.txt", lambda f: log(f, 200 * 2**20, 3))
def longline(f):
    r = random.Random(4)
    f.write(",".join(f'{{"k{i}":{r.randint(0,10**6)}}}' for i in range(70_000))[:2**20] + "\n")
w("one-line-1m.json", longline)
def bidi(f):
    lines = [
        "Hello مرحبا بالعالم world — mixed direction.",
        "السعر هو 42.50 دولار (USD) فقط.",
        "const greeting = \"مرحبا\"; // تعليق عربي in code",
        "عنوان: https://example.com/path?q=كلمة",
        "English first, ثم العربية، then English again.",
        "الأرقام ١٢٣ و 456 معًا، and [brackets (nested)] هنا.",
        "שלום עולם mixed with English and عربي too.",
        "‏RLM-led line: abc def‏",
        "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ — with harakat.",
        "لا إله: lam-alef ligature check لا لا لا",
    ]
    for i in range(50):
        for l in lines: f.write(f"{i:03d} {l}\n")
w("bidi-ar-en.txt", bidi)
def emoji(f):
    lines = [
        "Faces: 😀 😃 😄 😁 😆 😅 🤣 😂 🙂 🙃",
        "ZWJ families: 👨‍👩‍👧‍👦 👩‍👩‍👦 🧑‍🤝‍🧑 👨‍👨‍👧",
        "Skin tones: 👍🏻 👍🏼 👍🏽 👍🏾 👍🏿 🧑🏽‍💻",
        "Flags: 🇸🇦 🇸🇬 🇯🇵 🇺🇸 🏳️‍🌈 🏴‍☠️",
        "Keycaps: 1️⃣ 2️⃣ #️⃣ *️⃣  VS16: ❤️ vs ❤︎",
        "Mixed: code(😀) = \"✅\"; // emoji in code, مرحبا 👋",
        "Wide CJK next to emoji: 漢字🀄️かな🍣",
    ]
    for i in range(100):
        for l in lines: f.write(f"{i:03d} {l}\n")
w("emoji.txt", emoji)
PY
ls -la "$dir"
