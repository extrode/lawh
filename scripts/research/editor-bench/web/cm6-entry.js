// what: CodeMirror 6 harness: opens ?file=<name> from ./files, exposes window.bench() for web-bench.mjs.
// use:  bundled by web-build.sh into $R/codemirror/app/bundle.js; served by play.sh / web-bench.mjs
import { EditorState, EditorSelection } from "@codemirror/state";
import { EditorView, lineNumbers, drawSelection, highlightActiveLine } from "@codemirror/view";
import { defaultKeymap, history, historyKeymap } from "@codemirror/commands";
import { keymap } from "@codemirror/view";
import { javascript } from "@codemirror/lang-javascript";
import { syntaxHighlighting, defaultHighlightStyle, ensureSyntaxTree } from "@codemirror/language";

const raf = () => new Promise((r) => requestAnimationFrame(() => r()));
const params = new URLSearchParams(location.search);
const file = params.get("file") || "ts-100k.ts";
let view;
async function open(name) {
  const t0 = performance.now();
  const text = await (await fetch((name.startsWith("../") ? "" : "files/") + name)).text();
  const t1 = performance.now();
  const ext = [lineNumbers(), drawSelection(), highlightActiveLine(), history(), keymap.of([...defaultKeymap, ...historyKeymap]),
    EditorState.allowMultipleSelections.of(true), syntaxHighlighting(defaultHighlightStyle)];
  if (name.endsWith(".ts")) ext.push(javascript({ typescript: true }));
  if (view) view.destroy();
  view = new EditorView({ state: EditorState.create({ doc: text, extensions: ext }), parent: document.getElementById("ed") });
  await raf(); await raf();
  const t2 = performance.now();
  document.title = `CM6 ${name} open ${(t2 - t1).toFixed(0)} ms (+fetch ${(t1 - t0).toFixed(0)})`;
  return { fetch_ms: t1 - t0, open_ms: t2 - t1, bytes: text.length };
}
window.bench = async (name) => {
  const r = { file: name, ...(await open(name)) };
  const doc = view.state.doc;
  // search: scan the Text's chunks for a needle
  let t = performance.now(), pos = -1, off = 0;
  for (const ch of doc.iter()) { const i = ch.indexOf("NEEDLE-AT"); if (i >= 0) { pos = off + i; break; } off += ch.length; }
  r.search_ms = performance.now() - t; r.found = pos >= 0;
  // syntax: full parse cost (ts only)
  if (name.endsWith(".ts")) { t = performance.now(); ensureSyntaxTree(view.state, doc.length, 1e9); r.parse_full_ms = performance.now() - t; }
  // typing: 50 single-char inserts, each timed to the next painted frame
  const lat = [];
  view.dispatch({ selection: { anchor: Math.min(1000, doc.length) } }); view.focus();
  for (let i = 0; i < 50; i++) { t = performance.now(); view.dispatch(view.state.replaceSelection("a")); await raf(); lat.push(performance.now() - t); }
  lat.sort((a, b) => a - b); r.type_p50_ms = lat[25]; r.type_p95_ms = lat[47];
  // multi-cursor: 1000 cursors on the first 1000 lines, type one char
  const n = Math.min(1000, view.state.doc.lines);
  const sel = EditorSelection.create(Array.from({ length: n }, (_, i) => EditorSelection.cursor(view.state.doc.line(i + 1).from)));
  t = performance.now(); view.dispatch({ selection: sel }); view.dispatch(view.state.replaceSelection("x")); await raf(); r.multicursor1000_ms = performance.now() - t;
  // scroll: 300 frames, 40 px a frame, frame deltas
  const sc = view.scrollDOM, fr = []; let last = performance.now();
  for (let i = 0; i < 300; i++) { sc.scrollTop += 40; await raf(); const now = performance.now(); fr.push(now - last); last = now; }
  fr.sort((a, b) => a - b); r.scroll_p50_ms = fr[150]; r.scroll_p99_ms = fr[297]; r.scroll_over_20ms = fr.filter((x) => x > 20).length;
  r.heap_mb = performance.memory ? performance.memory.usedJSHeapSize / 1048576 : null;
  return r;
};
if (!params.has("bench")) open(file);
