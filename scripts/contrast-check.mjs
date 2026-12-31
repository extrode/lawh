#!/usr/bin/env node
// what: compute the WCAG 2.2 contrast ratios of the default look's color pairs from the tokens themselves
//       (src/kit/ui/control/look/tokens.css): each pair controls.css draws, in light, dark and both increased-contrast
//       sets, under each accent. Reads only; draws nothing.
// use:  node scripts/contrast-check.mjs           the pairs under WCAG AA (4.5 text, 3 non-text)
//       node scripts/contrast-check.mjs --all     every pair
//       node scripts/contrast-check.mjs --check   exit 1 when more pairs of a kind fail than `known` below says
import { readFileSync } from "node:fs";

const css = readFileSync(new URL("../src/kit/ui/control/look/tokens.css", import.meta.url), "utf8")
  .replace(/\/\*[^]*?\*\//g, "");

// Top-level blocks: `:root { … }`, or `@media <conditions> { :root { … } }`, in file order (a later one wins).
const blocks = [];
for (const m of css.matchAll(/(?:@media ([^{]+)\{\s*)?:root\s*\{([^}]*)\}/g)) {
  const vars = {};
  for (const d of m[2].matchAll(/--([\w-]+):\s*([^;]+);/g)) vars[d[1]] = d[2].trim();
  const q = m[1] ?? "";
  blocks.push({ dark: q.includes("dark"), more: q.includes("contrast: more"), mac: q.includes("platform: macos"), accent: q.match(/-lawh-accent: (\w+)/)?.[1], vars });
}
const accents = ["blue", ...new Set(blocks.map(b => b.accent).filter(Boolean))];
const modes = { light: [false, false], dark: [true, false], "hc-light": [false, true], "hc-dark": [true, true] };

// Off macOS there is one accent, blue; macOS has its own values, those of AppKit (standard contrast) or the kit's (increased).
let mac = false;
function tokens(dark, more, accent) {
  const v = {};
  for (const b of blocks) {
    if ((b.mac && !mac) || (b.dark && !dark) || (b.more && !more) || (b.accent && b.accent !== accent)) continue;
    Object.assign(v, b.vars);
  }
  return v;
}
const lum = hex => {
  const c = [1, 3, 5].map(i => parseInt(hex.slice(i, i + 2), 16) / 255).map(x => (x <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4));
  return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
};
const ratio = (a, b) => {
  const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p);
  return (x + 0.05) / (y + 0.05);
};

// [what it is, foregrounds, backgrounds, least ratio, options?]. A name starting with # is a literal color of controls.css.
// Options: macOnly, stdOnly, hcOnly, hcNeed (R24: 7 text, 4.5 edges/marks, 3 selection fills in increased contrast),
// hcFront (string or map from standard foreground to the token drawn in increased contrast, e.g. R25's border or on-accent).
const pairs = [
  ["text", ["text", "text-secondary"], ["bg-window", "bg-surface", "bg-sunken", "bg-raised", "fill-neutral", "fill-neutral-hover",
    "fill-neutral-pressed", "accent-subtle", "select-inactive"], 4.5, { hcNeed: 7 }],
  ["material fallback", ["text", "text-secondary"], ["bg-menu", "bg-popover", "bg-sheet"], 4.5, { macOnly: true, hcNeed: 7 }],
  ["tab title", ["text-secondary"], ["tab-hover"], 4.5, { hcNeed: 7 }],
  ["primary button, menu highlight", ["on-accent"], ["accent", "accent-hover", "accent-pressed"], 4.5, { hcNeed: 7 }],
  ["destructive menu highlight", ["on-accent"], ["danger"], 4.5, { hcNeed: 7 }],
  ["destructive text", ["danger"], ["bg-window", "bg-surface", "bg-raised", "fill-neutral", "fill-neutral-hover"], 4.5, { hcNeed: 7 }],
  ["grid cell", ["grid-text"], ["grid-row", "grid-stripe", "grid-hover", "grid-selection-inactive"], 4.5, { hcNeed: 7 }],
  ["grid disclosure arrow", ["text-secondary"], ["grid-row", "grid-stripe", "grid-hover"], 3, { hcNeed: 4.5 }],
  ["grid cell, selected", ["grid-selected-text"], ["grid-selection"], 4.5, { hcNeed: 7 }],
  ["grid header", ["grid-header-text"], ["grid-header"], 4.5, { hcNeed: 7 }],
  ["grid line", ["grid-line", "grid-header-divider"], ["grid-row", "grid-header"], 4.5, { hcOnly: true, hcNeed: 4.5 }],
  ["text view, text", ["text"], ["view-selection-inactive", "view-current-line", "mark-match", "mark-match-current",
    "mark-occurrence"], 4.5, { hcNeed: 7 }],
  ["text view, selected text", ["text"], ["view-selection"], 4.5, { hcNeed: 7, hcFront: "on-accent" }],
  ["text view, code", ["token-keyword", "token-string", "token-comment", "token-number", "token-type", "token-function",
    "token-property", "token-attribute", "mark-error", "mark-warning", "mark-info", "mark-added", "mark-changed", "mark-removed"],
    ["bg-surface", "view-current-line", "view-selection-inactive", "mark-match", "mark-occurrence"], 4.5, { hcNeed: 7 }],
  ["text view, code selected", ["token-keyword", "token-string", "token-comment", "token-number", "token-type", "token-function",
    "token-property", "token-attribute", "mark-error", "mark-warning", "mark-info", "mark-added", "mark-changed", "mark-removed"],
    ["view-selection"], 4.5, { stdOnly: true }],
  ["control edge", ["border-control"], ["bg-window", "bg-surface", "bg-sunken", "bg-raised", "fill-neutral"], 3, { hcNeed: 4.5 }],
  ["focus ring", ["focus"], ["bg-window", "bg-surface", "bg-sunken", "bg-raised", "accent-subtle", "grid-row"], 3, { hcNeed: 4.5 }],
  ["selected icon, split line", ["accent"], ["accent-subtle", "select-inactive", "bg-window"], 3, { hcNeed: 4.5 }],
  ["progress fill", ["accent"], ["track"], 3, { hcNeed: 4.5 }],
  ["scroll thumb", ["thumb", "thumb-hover", "thumb-pressed"], ["bg-window", "bg-surface", "track"], 3, { hcNeed: 4.5 }],
  ["grid's active row", ["grid-cursor"], ["grid-row", "grid-stripe"], 3, { hcNeed: 4.5 }],
  ["selected row or tab against the rest", ["accent-subtle", "select-inactive"], ["bg-surface"], 3, { hcNeed: 4.5, hcFront: "accent" }],
  ["selected tab", ["bg-raised"], ["fill-neutral-hover"], 3, { hcNeed: 4.5, hcFront: "accent" }],
  ["selected grid row", ["grid-selection", "grid-selection-inactive"], ["grid-row"], 3, { hcNeed: 3 }],
  ["selected text", ["view-selection", "view-selection-inactive", "accent-subtle"], ["bg-surface"], 3, { hcNeed: 3, hcFront: { "accent-subtle": "accent" } }],
  ["tag dot", ["border-control"], ["bg-raised"], 3, { hcNeed: 4.5 }],
  ["progress track", ["track"], ["bg-window"], 3, { hcNeed: 4.5, hcFront: "border-control" }],
];
// How many pairs of each kind fail today (standard mode soft tints; increased contrast passes R24's stricter bars).
// `--check` fails when a count grows.
const known = {
  "selected row or tab against the rest": 2,
  "selected tab": 1,
  "selected grid row": 1,
  "selected text": 3,
  "progress track": 1,
};
// The same on macOS: AppKit's own fills, accents and soft focus ring have less contrast than WCAG AA asks for (white on
// its blue is 4.1), and System Settings' Increase contrast brings the kit's strong colors back.
const knownMac = {
  "text": 6,
  "tab title": 1,
  "primary button, menu highlight": 3,
  "destructive menu highlight": 1,
  "control edge": 5,
  "focus ring": 6,
  "selected icon, split line": 3,
  "progress fill": 1,
  "selected row or tab against the rest": 2,
  "selected tab": 1,
  "selected grid row": 2,
  "grid cell, selected": 1,
  "selected text": 3,
  "tag dot": 1,
  "progress track": 1,
};

const all = process.argv.includes("--all");
let bad = 0;
const found = {};
for (mac of [false, true]) {
  for (const [what, fronts, backs, need, opts = {}] of pairs) {
    if (opts.macOnly && !mac) continue;
    const hcNeed = opts.hcNeed ?? need;
    const modeEntries = Object.entries(modes).filter(([, [, more]]) => !(opts.stdOnly && more) && !(opts.hcOnly && !more));
    for (const f of fronts)
      for (const b of backs) {
        const row = {};
        for (const [mode, [dark, more]] of modeEntries) {
          let worst = Infinity, at = "";
          const fTok = more && opts.hcFront ? (typeof opts.hcFront === "string" ? opts.hcFront : (opts.hcFront[f] ?? f)) : f;
          for (const a of mac ? accents : ["blue"]) {
            const t = tokens(dark, more, a);
            const color = (n, fallback) => {
              if (n.startsWith("#")) return n;
              const v = t[n];
              if (!v) throw new Error(`no token ${n}`);
              if (v === "transparent" && fallback) return t[fallback];
              return v;
            };
            const r = ratio(color(fTok), color(b, "grid-row"));
            if (r < worst - 0.005) { worst = r; at = a; }
          }
          row[mode] = { worst, at, need: more ? hcNeed : need };
        }
        const fails = Object.entries(row).filter(([, r]) => r.worst < r.need);
        if (fails.length) {
          bad += 1;
          const key = mac ? `macos ${what}` : what;
          found[key] = (found[key] ?? 0) + 1;
        }
        if (all || fails.length)
          console.log(`${mac ? "macos" : "other"} ${fails.length ? "FAIL" : "ok  "} ${need}/${hcNeed} | ${what} | ${f} on ${b} | ` + Object.entries(row)
            .map(([m, r]) => `${m} ${(Math.floor(r.worst * 100) / 100).toFixed(2)}${r.worst < r.need ? "*" : ""}${r.at !== "blue" ? ` (${r.at})` : ""}`).join(", "));
      }
  }
}
const grown = Object.keys(found).filter(k => found[k] > ((k.startsWith("macos ") ? knownMac[k.slice(6)] : known[k]) ?? 0));
console.log(`${bad} pairs under their least ratio; more than known in: ${grown.join("; ") || "none"}`);
process.exit(process.argv.includes("--check") && grown.length ? 1 : 0);
