#!/usr/bin/env node
// what: compute the WCAG 2.2 contrast ratios of the default look's color pairs from the tokens themselves
//       (src/kit/ui/control/look/tokens.css): each pair controls.css draws, in light, dark and both increased-contrast
//       sets, under each compiled accent and under the live OS accents, with alpha composited. Reads only; draws nothing.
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

// Off macOS there is one compiled accent, blue; macOS has its own values, those of AppKit (standard contrast) or the kit's
// (increased). A live accent is the OS's RGB, whose palette replaces the accent tokens of the nearest compiled accent:
// macOS's eight are those of `PlatformSettings.nearestAccent`, the Windows one is its default blue.
const looks = [
  { look: "other", mac: false, accents: ["blue"] },
  { look: "macos", mac: true, accents },
  { look: "macos-live", mac: true, accents, live: { blue: "#007AFF", purple: "#953D96", pink: "#F74F9E", red: "#E0383E",
    orange: "#F7821B", yellow: "#FFC700", green: "#62BA46", graphite: "#8C8C8C" } },
  { look: "windows-live", mac: false, accents: ["blue"], live: { blue: "#0078D4" } },
];
function tokens(mac, dark, more, accent) {
  const v = {};
  for (const b of blocks) {
    if ((b.mac && !mac) || (b.dark && !dark) || (b.more && !more) || (b.accent && b.accent !== accent)) continue;
    Object.assign(v, b.vars);
  }
  return v;
}
const bytes = hex => [1, 3, 5, 7].map(i => parseInt(hex.slice(i, i + 2) || "FF", 16));
const toHex = c => "#" + c.map(x => Math.round(x).toString(16).padStart(2, "0")).join("").toUpperCase();
// `top` drawn on the opaque `under`, blended in sRGB as the renderer does.
const over = (top, under) => {
  const [t, u] = [bytes(top), bytes(under)];
  return toHex([0, 1, 2].map(i => u[i] + (t[i] - u[i]) * t[3] / 255));
};
const lum = hex => {
  const c = [1, 3, 5].map(i => parseInt(hex.slice(i, i + 2), 16) / 255).map(x => (x <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4));
  return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
};
const ratio = (a, b) => {
  const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p);
  return (x + 0.05) / (y + 0.05);
};

// The live palette: `AccentPalette.derive` of src/kit/ui/style/accent.byn, by token name. Keep the two the same.
const clamp = x => Math.min(1, Math.max(0, x));
function toHsl(hex) {
  const [r, g, b] = bytes(hex).map(x => x / 255);
  const hi = Math.max(r, g, b), lo = Math.min(r, g, b), l = (hi + lo) / 2, d = hi - lo;
  if (d <= 0.000001) return [0, 0, l];
  const h = hi === r ? (g - b) / d + (g < b ? 6 : 0) : hi === g ? (b - r) / d + 2 : (r - g) / d + 4;
  return [h / 6, l > 0.5 ? d / (2 - hi - lo) : d / (hi + lo), l];
}
function fromHsl(h, s, rawL) {
  const l = clamp(rawL), q = l < 0.5 ? l * (1 + s) : l + s - l * s, p = 2 * l - q;
  return toHex([h + 1 / 3, h, h - 1 / 3].map(x => {
    const t = x < 0 ? x + 1 : x > 1 ? x - 1 : x;
    return 255 * (t < 1 / 6 ? p + (q - p) * 6 * t : t < 1 / 2 ? q : t < 2 / 3 ? p + (q - p) * (2 / 3 - t) * 6 : p);
  }));
}
function ensureContrast(base, dark) {
  const surface = dark ? "#1E1E1E" : "#FFFFFF";
  if (ratio(base, surface) >= 4.5) return base;
  const [h, s, l] = toHsl(base);
  let pass = dark ? 1 : 0, fail = l;
  for (let i = 0; i < 18; i++) {
    const mid = (pass + fail) / 2;
    if (ratio(fromHsl(h, s, mid), surface) >= 4.5) pass = mid;
    else fail = mid;
  }
  return fromHsl(h, s, pass);
}
function livePalette(rgb, dark, more) {
  const accent = more ? ensureContrast(rgb, dark) : rgb;
  const [h, s, l] = toHsl(accent);
  const on = ratio(accent, "#FFFFFF") >= ratio(accent, "#000000") ? "#FFFFFF" : "#000000";
  const pressed = fromHsl(h, s, l - (dark ? 0.08 : 0.12));
  const alpha = a => toHex([...bytes(accent).slice(0, 3), a]);
  return {
    "accent": accent, "accent-hover": fromHsl(h, s, l + (dark ? 0.06 : -0.06)), "accent-pressed": pressed, "on-accent": on,
    "focus": alpha(more ? 255 : 128), "accent-subtle": alpha(dark ? (more ? 72 : 56) : (more ? 48 : 38)),
    "select-active": accent, "grid-selection": accent, "grid-selected-text": on,
    "switch-on": accent, "switch-on-pressed": pressed, "switch-on-disabled": alpha(115), "switch-ring": alpha(more ? 255 : 115),
  };
}

// [what it is, foregrounds, backgrounds, least ratio, options?]. A name starting with # is a literal color of controls.css.
// Options: macOnly, stdOnly, hcOnly, hcNeed (R24: 7 text, 4.5 edges/marks, 3 selection fills in increased contrast),
// hcFront (string or map from standard foreground to the token drawn in increased contrast, e.g. R25's border or on-accent).
const pairs = [
  ["text", ["text", "text-secondary"], ["bg-window", "bg-surface", "bg-sunken", "bg-raised", "fill-neutral", "fill-neutral-hover",
    "fill-neutral-pressed", "accent-subtle", "select-inactive"], 4.5, { hcNeed: 7 }],
  ["material fallback", ["text", "text-secondary"], ["bg-menu", "bg-popover", "bg-sheet"], 4.5, { macOnly: true, opaque: true, hcNeed: 7 }],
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
  ["switch focus ring", ["switch-ring"], ["bg-window", "bg-surface", "bg-sunken", "bg-raised"], 3, { macOnly: true, hcNeed: 4.5 }],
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
  "switch focus ring": 4,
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

// The same under a live accent: the palette's ring is half transparent, its hover and pressed fills keep the text chosen for
// the rest one, and in increased contrast it aims at 4.5 against the surface, under R24's 7 for text. (Windows' own high
// contrast draws the forced system colors instead.)
const knownLive = {
  "text": 1,
  "primary button, menu highlight": 3,
  "destructive menu highlight": 1,
  "grid cell, selected": 1,
  "text view, selected text": 1,
  "focus ring": 6,
  "switch focus ring": 4,
  "selected icon, split line": 3,
  "progress fill": 1,
  "selected row or tab against the rest": 1,
  "selected tab": 1,
  "selected grid row": 1,
  "selected text": 1,
};
const knownWindows = {
  "primary button, menu highlight": 3,
  "destructive menu highlight": 1,
  "grid cell, selected": 1,
  "text view, selected text": 1,
  "focus ring": 6,
  "selected icon, split line": 2,
  "progress fill": 1,
  "selected row or tab against the rest": 1,
  "selected tab": 1,
  "selected text": 1,
};
const knownOf = { "other": known, "macos": knownMac, "macos-live": knownLive, "windows-live": knownWindows };

const all = process.argv.includes("--all");
let bad = 0;
const grown = [];
for (const { look, mac, accents: names, live } of looks) {
  const found = {};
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
          for (const a of names) {
            const palette = live ? livePalette(live[a], dark, more) : {};
            // A pair without an accent color is the compiled look's, counted there.
            if (live && !(fTok in palette) && !(b in palette)) continue;
            const t = { ...tokens(mac, dark, more, a), ...palette };
            const color = (n, fallback) => {
              if (n.startsWith("#")) return n;
              const v = t[n];
              if (!v) throw new Error(`no token ${n}`);
              if (v === "transparent" && fallback) return t[fallback];
              return v;
            };
            // A tint lies on the surface; a material's fallback is its own color, opaque.
            const back = opts.opaque ? color(b).slice(0, 7) : over(color(b, "grid-row"), color("bg-surface"));
            const r = ratio(over(color(fTok), back), back);
            if (r < worst - 0.005) { worst = r; at = a; }
          }
          if (at) row[mode] = { worst, at, need: more ? hcNeed : need };
        }
        if (!Object.keys(row).length) continue;
        const fails = Object.entries(row).filter(([, r]) => r.worst < r.need);
        if (fails.length) {
          bad += 1;
          found[what] = (found[what] ?? 0) + 1;
        }
        if (all || fails.length)
          console.log(`${look} ${fails.length ? "FAIL" : "ok  "} ${need}/${hcNeed} | ${what} | ${f} on ${b} | ` + Object.entries(row)
            .map(([m, r]) => `${m} ${(Math.floor(r.worst * 100) / 100).toFixed(2)}${r.worst < r.need ? "*" : ""}${r.at !== "blue" ? ` (${r.at})` : ""}`).join(", "));
      }
  }
  for (const k of Object.keys(found)) if (found[k] > (knownOf[look][k] ?? 0)) grown.push(`${look} ${k}`);
}
console.log(`${bad} pairs under their least ratio; more than known in: ${grown.join("; ") || "none"}`);
process.exit(process.argv.includes("--check") && grown.length ? 1 : 0);
