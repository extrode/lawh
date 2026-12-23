// what: drive the CodeMirror 6 harness in Playwright's Chromium (headed, so frames are real): per file, open time,
//       search scan, full TS parse, typing-to-frame p50/p95, 1000-cursor edit, scroll frame times, JS heap.
//       Serves $R/codemirror/app on 127.0.0.1:8765. Prints JSON lines, appends to $R/bench/results/web.jsonl.
// use:  PW=/path/to/node_modules/playwright-core node web-bench.mjs [file ...]   # after web-build.sh
import { createRequire } from "node:module";
import { spawn } from "node:child_process";
import { appendFileSync, readdirSync } from "node:fs";
import { homedir } from "node:os";
const R = process.env.R || homedir() + "/Developer/extrode.com/research/editors";
const { chromium } = createRequire(import.meta.url)(process.env.PW);
const cache = homedir() + "/Library/Caches/ms-playwright";
const ver = readdirSync(cache).filter((d) => /^chromium-\d+$/.test(d)).sort().pop();
const exe = `${cache}/${ver}/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing`;
const srv = spawn("python3", ["-I", "-m", "http.server", "8765", "--bind", "127.0.0.1", "-d", R + "/codemirror/app"], { stdio: "ignore" });
await new Promise((r) => setTimeout(r, 800));
const files = process.argv.slice(2).length ? process.argv.slice(2) : ["ts-100k.ts", "log-10m.log", "one-line-1m.json", "bidi-ar-en.txt", "emoji.txt", "big-200m.txt"];
const browser = await chromium.launch({ executablePath: exe, headless: false, args: ["--enable-precise-memory-info"] });
try {
  for (const f of files) {
    const page = await browser.newPage({ viewport: { width: 1200, height: 800 } });
    await page.goto("http://127.0.0.1:8765/index.html?bench=1");
    let r;
    try { r = await page.evaluate((f) => window.bench(f), f); } catch (e) { r = { file: f, error: String(e).slice(0, 120) }; }
    r.editor = "codemirror6";
    console.log(JSON.stringify(r)); appendFileSync(R + "/bench/results/web.jsonl", JSON.stringify(r) + "\n");
    await page.close();
  }
} finally { await browser.close(); srv.kill(); }
