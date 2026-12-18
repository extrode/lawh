// what: compare two runs of one benchmark suite from benchmarks/runs/*-<suite>.jsonl. Per case, a table of app,
//       metric, value A, value B and the change in percent; a `noisy` flag when either row's load1 is over 8.
// use:  node scripts/bench-compare.mjs <suite> [run-a] [run-b]   (no run ids: the two latest runs, older as A)
//       node scripts/bench-compare.mjs --list <suite>            (the runs: id, date, rows, apps)
// Plain Node, no packages. BENCH_DIR=<dir> reads another benchmarks/ directory (for trying it on a copy).
import { readdirSync, readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const NOISY_LOAD = 8;
const dir = process.env.BENCH_DIR ?? join(dirname(fileURLToPath(import.meta.url)), "..", "benchmarks");

function die(msg) { console.error(msg); process.exit(2); }

function load(suite) {
  const runsDir = join(dir, "runs");
  const files = readdirSync(runsDir).filter((f) => f.endsWith(`-${suite}.jsonl`)).sort();
  if (!files.length) die(`no runs for suite "${suite}" in ${runsDir}`);
  const rows = [];
  for (const f of files) {
    readFileSync(join(runsDir, f), "utf8").split("\n").forEach((line, i) => {
      if (!line.trim()) return;
      try { rows.push(JSON.parse(line)); } catch { die(`${f}:${i + 1}: not JSON`); }
    });
  }
  return rows;
}

// Runs ordered by id (ids start with the date, so the order is chronological).
function runIds(rows) { return [...new Set(rows.map((r) => r.run))].sort(); }

const args = process.argv.slice(2);
const list = args[0] === "--list";
if (list) args.shift();
const [suite, idA, idB] = args;
if (!suite) die("usage: bench-compare.mjs [--list] <suite> [run-a] [run-b]");
const rows = load(suite);
const ids = runIds(rows);

if (list) {
  for (const id of ids) {
    const rs = rows.filter((r) => r.run === id);
    const apps = [...new Set(rs.map((r) => r.app))].join(", ");
    console.log(`${id}\t${rs[0].date}\t${rs.length} rows\t${apps}`);
  }
  process.exit(0);
}

const a = idA ?? ids[ids.length - 2];
const b = idB ?? ids[ids.length - 1];
if (idA === undefined && ids.length < 2) die(`suite "${suite}" has one run (${ids[0]}); need two to compare`);
for (const id of [a, b]) if (!ids.includes(id)) die(`no run "${id}" in suite "${suite}"; runs: ${ids.join(", ")}`);

const key = (r) => [r.case, r.app, r.metric].join("\u0000");
const index = (id) => new Map(rows.filter((r) => r.run === id).map((r) => [key(r), r]));
const ra = index(a), rb = index(b);
const keys = [...new Set([...ra.keys(), ...rb.keys()])];
const cases = [...new Set(keys.map((k) => k.split("\u0000")[0]))];

const fmt = (r) => (r ? `${r.value}${r.unit ? " " + r.unit : ""}` : "-");
console.log(`suite ${suite}: A = ${a}, B = ${b}`);
for (const c of cases) {
  const table = [["app", "metric", "A", "B", "change", ""]];
  for (const k of keys.filter((k) => k.startsWith(c + "\u0000"))) {
    const [, app, metric] = k.split("\u0000");
    const x = ra.get(k), y = rb.get(k);
    let change = "-";
    if (x && y && typeof x.value === "number" && typeof y.value === "number" && x.value !== 0) {
      const p = ((y.value - x.value) / x.value) * 100;
      change = `${p > 0 ? "+" : ""}${p.toFixed(1)}%`;
    }
    const noisy = [x, y].some((r) => r && r.load1 > NOISY_LOAD);
    table.push([app, metric, fmt(x), fmt(y), change, noisy ? "noisy" : ""]);
  }
  const w = table[0].map((_, i) => Math.max(...table.map((r) => r[i].length)));
  console.log(`\n${c}`);
  for (const r of table) console.log("  " + r.map((s, i) => s.padEnd(w[i])).join("  ").trimEnd());
}
