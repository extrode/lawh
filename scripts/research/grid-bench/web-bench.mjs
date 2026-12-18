// what: data grid research (docs/architecture/015): benches each web grid under ~/Developer/research/grids/<name>/ in
//       Playwright's Chromium (headed, real vsync): first paint, fling and scrollbar-drag frame times, sort, filter,
//       edit, column resize and move, peak JS heap and renderer RSS, ARIA rows. One JSON line per candidate.
// use:  node scripts/research/grid-bench/web-bench.mjs [name ...] [--rows=1000000|10m] [--rtl]   (vite must be up:
//       scripts/research/grid-bench/web-serve.sh)
import { createRequire } from "node:module";
import { execSync } from "node:child_process";
import os from "node:os";
const GRIDS = process.env.GRIDS || `${os.homedir()}/Developer/research/grids`;
const require = createRequire(`${GRIDS}/package.json`);
const puppeteer = require("puppeteer-core");
const CHROME = process.env.CHROME ||
  `${os.homedir()}/Library/Caches/ms-playwright/chromium-1255/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing`;
const args = process.argv.slice(2);
const rows = (args.find((a) => a.startsWith("--rows=")) || "--rows=1000000").slice(7);
const rtl = args.includes("--rtl");
const names = args.filter((a) => !a.startsWith("--"));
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
  } catch (e) { out.error = String(e).slice(0, 200); }
  console.log(JSON.stringify(out));
  await browser.close();
}
