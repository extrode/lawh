// what: data grid research (docs/architecture/015): benches each web grid under ~/Developer/extrode.com/research/grids/<name>/ in
//       Playwright's Chromium (headed, real vsync): first paint, fling and scrollbar-drag frame times, sort, filter,
//       edit, column resize and move, peak JS heap and renderer RSS, ARIA rows. One JSON line per candidate.
// use:  node scripts/research/grid-bench/web-bench.mjs [name ...] [--rows=1000000|10m] [--rtl] [--append=<runs.jsonl>
//       --run=<id>]   (the server must be up: scripts/research/grid-bench/web-serve.sh). --append adds rows in the
//       benchmarks/README.md format, suite "grid".
import { createRequire } from "node:module";
import { execSync } from "node:child_process";
import os from "node:os";
import fs from "node:fs";
const GRIDS = process.env.GRIDS || `${os.homedir()}/Developer/extrode.com/research/grids`;
const require = createRequire(`${GRIDS}/package.json`);
const puppeteer = require("puppeteer-core");
const CHROME = process.env.CHROME ||
  `${os.homedir()}/Library/Caches/ms-playwright/chromium-1255/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing`;
const args = process.argv.slice(2);
const rows = (args.find((a) => a.startsWith("--rows=")) || "--rows=1000000").slice(7);
const rtl = args.includes("--rtl");
const names = args.filter((a) => !a.startsWith("--"));
const opt = (k) => (args.find((a) => a.startsWith(`--${k}=`)) || "").slice(k.length + 3);
const appendTo = opt("append"), runId = opt("run") || new Date().toISOString().slice(0, 16);
const PKG = { "ag-grid": "ag-grid-community", glide: "@glideapps/glide-data-grid", slickgrid: "slickgrid", revogrid: "@revolist/revogrid",
  tanstack: "@tanstack/table-core", handsontable: "handsontable", perspective: "@finos/perspective" };
const version = (n) => { try { return JSON.parse(fs.readFileSync(`${GRIDS}/node_modules/${PKG[n]}/package.json`)).version; } catch { return "?"; } };
const sh = (c) => { try { return execSync(c).toString().trim(); } catch { return ""; } };
function append(o) {
  if (!appendTo) return;
  const base = { run: runId, date: new Date().toISOString().slice(0, 10), commit: sh("git rev-parse --short HEAD"), host: "m1max-64g",
    load1: Number(sh("sysctl -n vm.loadavg").split(" ")[1]) || null, suite: "grid", case: o.rows === "10m" ? "rows-10m" : o.rows === "1000000" ? "rows-1m" : `rows-${o.rows}`,
    app: o.name, app_version: `${PKG[o.name]} ${version(o.name)}`,
    settings: `production build (vite build + preview), Chrome for Testing headed, window 1400x900, 60 Hz; ${o.settings || ""}`.trim(), n: 1 };
  const rows = [];
  const put = (metric, value, unit, stat, notes = "") => typeof value === "number" && rows.push({ ...base, metric, value, unit, stat, notes });
  put("first_paint_ms", o.firstPaintMs, "ms", "single", "navigation start to 2 rAFs after the grid's first rows");
  for (const k of ["fling", "drag"]) if (o[k]) {
    put(`${k}_p50_ms`, o[k].p50, "ms", "p50"); put(`${k}_p99_ms`, o[k].p99, "ms", "p99");
    put(`${k}_dropped_frames`, o[k].dropped, "frames", "single", "rAF intervals: sum of round(d/16.7)-1");
  }
  if (o.drag) put("drag_reach", o.drag.reach, "fraction", "single", "scrollTop/max at the end of the drag; 1 = reached the bottom");
  for (const [m, k] of [["sort_ms", "sortMs"], ["filter_ms", "filterMs"], ["edit_ms", "editMs"], ["resize_ms", "resizeMs"], ["move_ms", "moveMs"]])
    put(m, o[k], "ms", "single", "API call to 2 rAFs later" +
      (m === "sort_ms" && o.probes?.sorted ? `; after: ${JSON.stringify(o.probes.sorted)}` : m === "filter_ms" && o.probes?.filtered ? `; after: ${JSON.stringify(o.probes.filtered)}` : ""));
  put("peak_mem_mb", o.peakRendererRssMB, "MB", "max", "renderer process RSS, sampled every 200 ms");
  put("peak_js_heap_mb", o.peakHeapMB, "MB", "max", "JSHeapUsedSize, sampled every 200 ms");
  if (o.error) rows.push({ ...base, metric: "error", value: null, unit: "", stat: "single", notes: o.error });
  fs.appendFileSync(appendTo, rows.map((r) => JSON.stringify(r)).join("\n") + "\n");
}
const all = ["ag-grid", "glide", "slickgrid", "revogrid", "tanstack", "handsontable", "perspective"];
const PORT = process.env.PORT || 5199;

/** RSS in MB of the renderer processes the browser `pid` started (the page's renderer holds the grid). */
const rendererRss = (pid) => { try {
  return execSync("ps -A -o ppid=,rss=,command=").toString().split("\n").map((l) => l.trim().split(/\s+/))
    .filter((f) => Number(f[0]) === pid && f.slice(2).join(" ").includes("--type=renderer"))
    .reduce((m, f) => Math.max(m, Number(f[1]) / 1024), 0);
} catch { return 0; } };
function stats(d) {
  const s = [...d].sort((a, b) => a - b), q = (p) => s[Math.min(s.length - 1, Math.floor(s.length * p))];
  const period = 1000 / 60;
  return { frames: s.length, p50: +q(0.5).toFixed(1), p95: +q(0.95).toFixed(1), p99: +q(0.99).toFixed(1), max: +s.at(-1).toFixed(1),
    dropped: d.reduce((n, x) => n + Math.max(0, Math.round(x / period) - 1), 0) };
}

for (const name of names.length ? names : all) {
  const browser = await puppeteer.launch({ executablePath: CHROME, headless: false, protocolTimeout: 600_000,
    args: ["--window-size=1400,900", "--disable-renderer-backgrounding", "--disable-background-timer-throttling", "--js-flags=--max-old-space-size=8192"] });
  const out = { name, rows };
  try {
    const page = await browser.newPage();
    await page.setViewport({ width: 1400, height: 860 });
    const cdp = await page.createCDPSession();
    await cdp.send("Performance.enable");
    let peakHeap = 0, peakRss = 0, stop = false;
    const sample = async () => { while (!stop) {
      const m = await cdp.send("Performance.getMetrics").catch(() => null);
      const h = m?.metrics.find((x) => x.name === "JSHeapUsedSize")?.value || 0; peakHeap = Math.max(peakHeap, h / 1048576);
      peakRss = Math.max(peakRss, rendererRss(browser.process().pid));
      await new Promise((r) => setTimeout(r, 200)); } };
    const t0 = Date.now();
    await page.goto(`http://localhost:${PORT}/${name}/?rows=${rows}${rtl ? "&rtl" : ""}`, { waitUntil: "domcontentloaded", timeout: 600_000 });
    const sampling = sample();
    await page.waitForFunction(() => window.__bench && window.__bench.readyMs > 0, { timeout: 600_000, polling: 100 });
    out.firstPaintMs = await page.evaluate(() => window.__bench.readyMs);
    out.wallFirstPaintMs = Date.now() - t0;
    // a scroll that never moved would look perfectly smooth: keep how far the drag got (1 = bottom) and the range
    const f = await page.evaluate(() => window.__bench.scroll("fling")), d = await page.evaluate(() => window.__bench.scroll("drag"));
    out.fling = stats(f.deltas ?? f);
    out.drag = { ...stats(d.deltas ?? d), reach: +(d.reach ?? NaN).toFixed(3), rangePx: Math.round(d.max ?? NaN) };
    for (const op of ["sort", "filter", "unfilter", "edit", "resize", "move"])
      out[op + "Ms"] = await page.evaluate(async (o) => { try { return await window.__bench[o](); } catch (e) { return "err " + String(e).slice(0, 80); } }, op);
    const ax = await cdp.send("Accessibility.getFullAXTree").catch(() => ({ nodes: [] }));
    const roles = {}; for (const n of ax.nodes) { const r = n.role?.value; if (["grid", "table", "treegrid", "row", "gridcell", "cell", "columnheader"].includes(r)) roles[r] = (roles[r] || 0) + 1; }
    out.ax = roles;
    if (rtl) await page.screenshot({ path: `${GRIDS}/shots/${name}-rtl.png` });
    else await page.screenshot({ path: `${GRIDS}/shots/${name}.png` });
    stop = true; await sampling;
    out.peakHeapMB = +peakHeap.toFixed(0); out.peakRendererRssMB = +peakRss.toFixed(0);
    out.features = await page.evaluate(() => window.__bench.features);
    out.settings = await page.evaluate(() => window.__bench.settings || "");
    out.probes = await page.evaluate(() => window.__bench.probes);
  } catch (e) { out.error = String(e).slice(0, 200); }
  console.log(JSON.stringify(out));
  append(out);
  await browser.close();
}
