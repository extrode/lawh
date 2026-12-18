// what: build the website (lawh.extrode.com) from site/content/ into an output directory, default dist/site/.
// use:  node scripts/site-build.mjs [out-dir]   (scripts/site-build.sh runs it, then the link check).
// Plain Node, no packages: the site must build from a bare checkout.
//
// The design (site/theme/: site.css, nav.js, fonts) is copied from the jaunty docs site; this file is the small
// generator that fills its page template. Content rules:
//   - site/content/index.md is the home page. Every other page is site/content/<NN>-<section>/<NN>-<page>.md and
//     becomes <section>-<page>.html, or <section>.html for a page named index; the numbers only order the sidebar.
//   - A page's title is its first `# ` heading.
//   - A link to another content page is written as the .md path and becomes the .html one. A link to any other repo
//     file becomes its GitHub URL. A local image is copied to assets/. Anything that does not resolve fails the build.
//   - ```swift fences are Bayān code: Bayān has no highlighter of its own, Swift's is close, and GitHub renders them.
import { readFileSync, writeFileSync, mkdirSync, readdirSync, statSync, existsSync, copyFileSync, rmSync } from 'fs';
import { fileURLToPath } from 'url';
import { join, dirname, resolve, relative, basename, sep } from 'path';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const CONTENT = join(ROOT, 'site', 'content');
const THEME = join(ROOT, 'site', 'theme');
const OUT = resolve(process.argv[2] || join(ROOT, 'dist', 'site'));
const REPO = 'https://github.com/extrode/lawh';
const BRANCH = 'main';
const VERSION = /version:\s*"([^"]+)"/.exec(readFileSync(join(ROOT, 'package.byn'), 'utf8'))[1];

const errors = [];
const fail = (msg) => errors.push(msg);

// ---------- pages ----------

const unnumber = (name) => name.replace(/^\d+-/, '').replace(/\.md$/, '');
const labelOf = (slug) => { const s = slug.replace(/-/g, ' '); return s[0].toUpperCase() + s.slice(1); };

function collectPages() {
  const pages = [{ src: join(CONTENT, 'index.md'), out: 'index.html', section: 'Lawh' }];
  for (const dir of readdirSync(CONTENT).sort()) {
    const full = join(CONTENT, dir);
    if (!statSync(full).isDirectory()) continue;
    const section = unnumber(dir);
    for (const f of readdirSync(full).sort()) {
      if (!f.endsWith('.md')) continue;
      const slug = unnumber(f);
      const out = slug === 'index' ? `${section}.html` : `${section}-${slug}.html`;
      pages.push({ src: join(full, f), out, section: labelOf(section) });
    }
  }
  return pages;
}

// ---------- markdown ----------

const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

function slugify(text, used) {
  let s = text.toLowerCase().replace(/<[^>]+>/g, '').replace(/&[a-z]+;/g, '')
    .replace(/[^\p{L}\p{N}\s-]/gu, '').trim().replace(/\s/g, '-');
  if (!s) s = 'section';
  let id = s, n = 1;
  while (used.has(id)) id = `${s}-${n++}`;
  used.add(id);
  return id;
}

// Turns a link target written in a page into the URL the site uses.
function mapTarget(target, page, ctx, isImage) {
  if (/^(https?:|mailto:)/.test(target)) return target;
  if (target.startsWith('#')) return target;
  const [path, frag] = target.split('#');
  const abs = resolve(dirname(page.src), decodeURIComponent(path));
  if (!existsSync(abs)) { fail(`${relative(ROOT, page.src)}: link target not found: ${target}`); return target; }
  if (isImage) {
    const name = basename(abs);
    const prev = ctx.assets.get(name);
    if (prev && prev !== abs) fail(`two images named ${name}: ${prev} and ${abs}`);
    ctx.assets.set(name, abs);
    return `assets/${name}`;
  }
  const other = ctx.bySrc.get(abs);
  if (other) return other.out + (frag ? `#${frag}` : '');
  const rel = relative(ROOT, abs).split(sep).join('/');
  if (rel.startsWith('..')) { fail(`${relative(ROOT, page.src)}: link leaves the repo: ${target}`); return target; }
  const kind = statSync(abs).isDirectory() ? 'tree' : 'blob';
  return `${REPO}/${kind}/${BRANCH}/${rel}` + (frag ? `#${frag}` : '');
}

function inline(text, page, ctx) {
  // Code spans first, held aside so nothing inside them is touched.
  const held = [];
  const hold = (html) => `\u0000${held.push(html) - 1}\u0000`;
  text = text.replace(/(`+)([\s\S]+?)\1/g, (_, __, code) => hold(`<code>${esc(code.trim())}</code>`));
  // Inline HTML the pages use on purpose (<kbd>, <br>): kept as written.
  text = text.replace(/<\/?(kbd|br|span|sup|sub)\b[^>]*>/g, (m) => hold(m));
  text = esc(text);
  text = text.replace(/!\[([^\]]*)\]\(([^)\s]+)\)/g, (_, alt, src) =>
    hold(`<img src="${esc(mapTarget(src.replace(/&amp;/g, '&'), page, ctx, true))}" alt="${alt}" loading="lazy">`));
  text = text.replace(/\[([^\]]+)\]\(([^)\s]+)\)/g, (_, label, href) => {
    const url = mapTarget(href.replace(/&amp;/g, '&'), page, ctx, false);
    const ext = /^https?:/.test(url) ? ' rel="noopener"' : '';
    return `<a href="${esc(url)}"${ext}>${label}</a>`;
  });
  text = text.replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>');
  text = text.replace(/(^|[^\w*])\*([^*\s][^*]*?)\*(?!\w)/g, '$1<em>$2</em>');
  text = text.replace(/(^|[^\w])_([^_\s][^_]*?)_(?!\w)/g, '$1<em>$2</em>');
  return text.replace(/\u0000(\d+)\u0000/g, (_, i) => held[i]);
}

const CALLOUTS = { NOTE: '', TIP: ' callout-tip', WARNING: ' callout-warn', IMPORTANT: ' callout-warn' };

function blocks(lines, page, ctx) {
  const out = [];
  let i = 0;
  const isBlank = (l) => l.trim() === '';
  while (i < lines.length) {
    const line = lines[i];
    if (isBlank(line)) { i++; continue; }

    let m;
    if ((m = /^(`{3,})\s*([\w-]*)/.exec(line))) {
      const fence = m[1], lang = m[2].toLowerCase();
      const body = [];
      i++;
      while (i < lines.length && !lines[i].startsWith(fence)) body.push(lines[i++]);
      i++;
      out.push(codeBlock(body.join('\n'), lang));
      continue;
    }
    if ((m = /^(#{1,4})\s+(.*)$/.exec(line))) {
      const level = m[1].length;
      const html = inline(m[2], page, ctx);
      const id = slugify(html, ctx.ids);
      if (level === 1 && !ctx.title) ctx.title = html.replace(/<[^>]+>/g, '');
      if (level === 2 || level === 3) ctx.toc.push({ level, id, text: html.replace(/<[^>]+>/g, '') });
      out.push(`<h${level} id="${id}">${html}</h${level}>`);
      i++;
      continue;
    }
    if (/^(-{3,}|\*{3,})\s*$/.test(line)) { out.push('<hr>'); i++; continue; }
    if (/^<\/?[a-zA-Z]/.test(line)) {
      // An HTML block runs to the next blank line. Markdown inside it is not read.
      const body = [];
      while (i < lines.length && !isBlank(lines[i])) body.push(lines[i++]);
      // Its .md links and local images are mapped as in markdown; .html and external links are left as written.
      out.push(body.join('\n').replace(/(src|href)="([^"#][^"]*)"/g, (m, attr, v) =>
        /^https?:|\.html(#|$)/.test(v) ? m : `${attr}="${esc(mapTarget(v, page, ctx, attr === 'src'))}"`));
      continue;
    }
    if (line.startsWith('>')) {
      const body = [];
      while (i < lines.length && lines[i].startsWith('>')) body.push(lines[i++].replace(/^>\s?/, ''));
      const kind = /^\[!(\w+)\]\s*$/.exec(body[0] || '');
      if (kind && kind[1] in CALLOUTS) {
        out.push(`<div class="callout${CALLOUTS[kind[1]]}">${blocks(body.slice(1), page, ctx)}</div>`);
      } else {
        out.push(`<blockquote>${blocks(body, page, ctx)}</blockquote>`);
      }
      continue;
    }
    if (line.startsWith('|') && i + 1 < lines.length && /^\|[\s:|-]+\|\s*$/.test(lines[i + 1])) {
      const cells = (l) => l.trim().replace(/^\||\|$/g, '').split('|').map((c) => inline(c.trim(), page, ctx));
      const head = cells(line);
      i += 2;
      const rows = [];
      while (i < lines.length && lines[i].startsWith('|')) rows.push(cells(lines[i++]));
      const thead = head.every((c) => c === '') ? '' :
        `<thead><tr>${head.map((c) => `<th>${c}</th>`).join('')}</tr></thead>`;
      out.push(`<table>${thead}<tbody>${rows.map((r) => `<tr>${r.map((c) => `<td>${c}</td>`).join('')}</tr>`).join('')}</tbody></table>`);
      continue;
    }
    if ((m = /^(\s*)([-*]|\d+\.)\s+/.exec(line))) {
      const ordered = /\d/.test(m[2]);
      const indent = m[1].length;
      const items = [];
      while (i < lines.length) {
        const l = lines[i];
        const im = /^(\s*)([-*]|\d+\.)\s+(.*)$/.exec(l);
        if (im && im[1].length === indent) { items.push([im[3]]); i++; continue; }
        if (isBlank(l)) {
          const next = lines[i + 1] || '';
          const nm = /^(\s*)([-*]|\d+\.)\s+/.exec(next);
          if (nm && nm[1].length === indent) { i++; continue; }
          if (next.startsWith(' '.repeat(indent + 2)) && !isBlank(next)) { items[items.length - 1].push(''); i++; continue; }
          break;
        }
        if (l.startsWith(' '.repeat(indent + 1)) || (!im && items.length && !/^\s*$/.test(l) && !/^[#>|`<]/.test(l.trim()))) {
          items[items.length - 1].push(l.slice(Math.min(indent + 2, l.length - l.trimStart().length)));
          i++;
          continue;
        }
        break;
      }
      const tag = ordered ? 'ol' : 'ul';
      out.push(`<${tag}>${items.map((it) => {
        const nested = it.slice(1).some((l) => /^\s*([-*]|\d+\.)\s+|^```/.test(l));
        if (!nested) return `<li>${inline(it.join(' ').replace(/\s+/g, ' ').trim(), page, ctx)}</li>`;
        const first = [];
        let k = 0;
        while (k < it.length && !/^\s*([-*]|\d+\.)\s+|^```/.test(it[k]) && !(k > 0 && it[k] === '')) first.push(it[k++]);
        return `<li>${inline(first.join(' '), page, ctx)}${blocks(it.slice(k), page, ctx)}</li>`;
      }).join('')}</${tag}>`);
      continue;
    }
    const para = [];
    while (i < lines.length && !isBlank(lines[i]) && !/^(#{1,4}\s|```|>|\||\s*[-*]\s|\s*\d+\.\s|<\/?[a-zA-Z])/.test(lines[i])) {
      para.push(lines[i++]);
    }
    if (para.length === 0) { para.push(lines[i++]); }
    out.push(`<p>${inline(para.join('\n'), page, ctx)}</p>`);
  }
  return out.join('\n');
}

// ---------- highlighting ----------

const BAYAN_KEYWORDS = new Set(('import public private static struct enum union interface unique let var if else while ' +
  'for in return break continue true false null test assert uses ref move fails catch try spawn scope match switch ' +
  'case default unless this void bool string i8 i16 i32 i64 u8 u16 u32 u64 f32 f64 comptime extern dyn').split(' '));

const span = (cls, s) => `<span class="tok-${cls}">${esc(s)}</span>`;

function highlightBayan(code) {
  let out = '';
  const re = /(\/\/[^\n]*)|(\/\*[\s\S]*?\*\/)|(\$?"(?:[^"\\\n]|\\.)*")|(\b\d+(?:\.\d+)?\b)|([A-Za-z_][A-Za-z0-9_]*)|([\s\S])/g;
  let m;
  while ((m = re.exec(code))) {
    if (m[1] || m[2]) out += span('com', m[0]);
    else if (m[3]) out += span('str', m[0]);
    else if (m[4]) out += span('num', m[0]);
    else if (m[5]) {
      const w = m[5];
      const prev = code[m.index - 1];
      if (prev === '.') out += esc(w);
      else if (BAYAN_KEYWORDS.has(w)) out += span('kw', w);
      else if (/^[A-Z]/.test(w)) out += span('type', w);
      else if (code[m.index + w.length] === '(') out += span('fn', w);
      else out += esc(w);
    } else out += esc(m[0]);
  }
  return out;
}

function highlightShell(code) {
  return code.split('\n').map((line) => {
    let out = '';
    let first = true;
    const re = /(\s#[^\n]*|^#[^\n]*)|("(?:[^"\\]|\\.)*"|'[^']*')|(\$\{?[A-Za-z_][A-Za-z0-9_]*\}?|\$\()|(\s--?[A-Za-z][\w-]*)|([^\s"'$#]+)|(\s+|[\s\S])/g;
    let m;
    while ((m = re.exec(line))) {
      if (m[1]) out += span('com', m[0]);
      else if (m[2]) out += span('str', m[0]);
      else if (m[3]) out += span('var', m[0]);
      else if (m[4]) out += esc(m[0].match(/^\s*/)[0]) + span('attr', m[0].trim());
      else if (m[5]) {
        if (first && !/^[|&;)]+$/.test(m[5])) { out += span('fn', m[5]); first = false; }
        else { out += esc(m[5]); if (/^(\||&&|;|\(|\$\()$/.test(m[5])) first = true; }
      } else out += esc(m[0]);
    }
    return out;
  }).join('\n');
}

const LANGS = {
  swift: ['Bayān', highlightBayan], bayan: ['Bayān', highlightBayan],
  sh: ['shell', highlightShell], bash: ['shell', highlightShell], shell: ['shell', highlightShell],
  css: ['CSS', esc], text: ['text', esc], '': ['text', esc],
};

function codeBlock(code, lang) {
  const [label, hl] = LANGS[lang] || [lang, esc];
  return `<div class="code-block">
  <div class="code-header">
    <span class="code-lang">${esc(label)}</span>
    <button class="copy-btn" type="button" onclick="copyCode(this)">copy</button>
  </div>
  <pre data-lang="${esc(lang || 'text')}"><code>${hl(code)}\n</code></pre>
</div>`;
}

// ---------- template ----------

const HEAD_SCRIPT = readFileSync(join(THEME, 'head.js'), 'utf8').trim();

function navHtml(pages, current) {
  const groups = [];
  for (const p of pages) {
    let g = groups[groups.length - 1];
    if (!g || g.label !== p.section) groups.push(g = { label: p.section, pages: [] });
    g.pages.push(p);
  }
  return groups.map((g) => `<div class="nav-group" data-group data-open="true">
  <div class="nav-group-header" onclick="toggleGroup(this)">
    <span class="nav-chev">›</span>
    <span class="nav-group-label">${esc(g.label)}</span>
  </div>
  <div class="nav-group-items">${g.pages.map((p) =>
    `<a href="${p.out}"${p === current ? ' class="active"' : ''}>${esc(p.navTitle)}</a>`).join('')}</div>
</div>`).join('\n');
}

function tocHtml(toc) {
  if (toc.length < 2) return '';
  return `<nav class="toc" aria-label="On this page"><button class="toc-tab" type="button" onclick="toggleToc()" title="Show on this page (o)">On this page</button><div class="toc-title"><span>On this page</span><button class="toc-toggle" type="button" onclick="toggleToc()" title="Hide or show (o)"></button></div>${
    toc.map((t) => `<a class="toc-l${t.level}" href="#${t.id}">${esc(t.text)}</a>`).join('')}</nav>`;
}

function pageHtml(page, pages, idx) {
  const prev = idx > 0 ? pages[idx - 1] : null, next = idx >= 0 ? pages[idx + 1] : null;
  const crumb = page.out === 'index.html' ? 'Home' : `${esc(page.section)} &#8250; ${esc(page.title)}`;
  const pn = (p, cls, label) => p ? `<a class="${cls}" href="${p.out}">
  <span class="pn-label">${label}</span>
  <span class="pn-title">${esc(p.navTitle)}</span>
</a>` : '';
  const toc = tocHtml(page.toc);
  const title = page.out === 'index.html' ? 'Lawh — a native UI kit for Bayān' : `${esc(page.title)} — Lawh`;
  return `<!DOCTYPE html>
<html lang="en" class="jt">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>${title}</title>
<meta name="description" content="${esc(page.description)}">${idx < 0 ? '\n<base href="/">' : ''}
<link rel="stylesheet" href="site.css">
<script>
${HEAD_SCRIPT}
</script>
</head>
<body class="jt${page.out === 'index.html' ? ' home' : ''}">
<div class="jt-shell">

  <header class="jt-header">
    <button class="hamburger" aria-label="Toggle navigation" onclick="toggleNav()">&#9776;</button>
    <a class="header-brand" href="index.html">
      <span class="brand-mark" lang="ar" dir="rtl">لوح</span>
      <span class="brand-name">lawh</span>
      <span class="brand-crumb">${crumb}</span>
    </a>
    <div class="header-spacer"></div>
    <div class="header-tools">
      <a class="tool-btn" href="${REPO}" rel="noopener" title="Source on GitHub">github</a>
      <button class="tool-btn search-btn" type="button" onclick="openSearch()" title="Search (/)">
        <span class="search-word">search</span><kbd>/</kbd>
      </button>
      <div class="fs-group" role="group" aria-label="Text size">
        <button class="tool-btn" onclick="fontSize(-1)" title="Smaller text">A&#8722;</button>
        <button class="tool-btn" onclick="fontSize(0)" title="Reset text size">A</button>
        <button class="tool-btn" onclick="fontSize(1)" title="Larger text">A+</button>
      </div>
      <button class="tool-btn theme-btn" id="theme-btn" onclick="cycleTheme()"
              title="Colour scheme" aria-live="polite">auto</button>
    </div>
  </header>

  <div class="jt-body">
    <div class="nav-backdrop" id="nav-backdrop" onclick="toggleNav()"></div>
    <nav class="jt-sidebar" id="jt-sidebar" aria-label="Documentation navigation">
      <div class="sidebar-filter">
        <span class="filter-icon">/</span>
        <input type="text" id="nav-filter" placeholder="filter nav" oninput="filterNav(this.value)" autocomplete="off">
      </div>
      <div class="sidebar-scroll" id="sidebar-scroll">
${navHtml(pages, page)}
      </div>
      <div class="nav-resizer" id="nav-resizer" title="Drag to resize, double-click to reset"></div>
    </nav>

    <main class="jt-content${toc ? ' has-toc' : ''}" id="jt-content">
      ${toc}
      <div class="content-inner">
        <nav class="breadcrumb" aria-label="Breadcrumb">${crumb}</nav>
        <article>
${page.body}
        </article>
        <div class="page-nav" id="page-nav">
          <div class="prev-next">${pn(prev, 'pn-prev', '&#8592; prev')}${pn(next, 'pn-next', 'next &#8594;')}</div>
        </div>
      </div>
    </main>
  </div>

  <footer class="jt-statusbar">
    <span class="status-dot">&#9679; lawh ${esc(VERSION)} · ISL-NC 1.2 · © Extrode</span>
    <span class="status-spacer"></span>
    <button class="status-kbd" type="button" onclick="toggleHelp()"><kbd>?</kbd> shortcuts</button>
  </footer>
</div>

<div class="search-overlay" id="search-overlay" hidden>
  <div class="search-box" role="dialog" aria-label="Search the docs">
    <input type="search" id="search-input" placeholder="search the docs" autocomplete="off"
           spellcheck="false" oninput="runSearch(this.value)">
    <div class="search-results" id="search-results" role="listbox"></div>
    <div class="search-foot"><kbd>&#8593;</kbd><kbd>&#8595;</kbd> move <kbd>Enter</kbd> open <kbd>Esc</kbd> close</div>
  </div>
</div>

<div class="kbd-help" id="kbd-help" hidden>
  <div class="kbd-box" role="dialog" aria-label="Keyboard shortcuts">
    <div class="kbd-title">Keyboard shortcuts</div>
    <table>
      <tr><td><kbd>/</kbd> <kbd>Ctrl</kbd>+<kbd>K</kbd></td><td>search</td></tr>
      <tr><td><kbd>f</kbd></td><td>filter the sidebar; <kbd>Enter</kbd> opens the first match, <kbd>Esc</kbd> clears</td></tr>
      <tr><td><kbd>h</kbd></td><td>home</td></tr>
      <tr><td><kbd>[</kbd> <kbd>]</kbd></td><td>previous / next page</td></tr>
      <tr><td><kbd>j</kbd> <kbd>k</kbd></td><td>next / previous heading</td></tr>
      <tr><td><kbd>b</kbd></td><td>toggle the sidebar</td></tr>
      <tr><td><kbd>w</kbd></td><td>reset the sidebar width</td></tr>
      <tr><td><kbd>o</kbd></td><td>toggle "on this page"</td></tr>
      <tr><td><kbd>t</kbd></td><td>colour scheme: auto, light, dark</td></tr>
      <tr><td><kbd>-</kbd> <kbd>=</kbd> <kbd>0</kbd></td><td>text smaller / larger / reset</td></tr>
      <tr><td><kbd>?</kbd></td><td>this panel</td></tr>
      <tr><td><kbd>Esc</kbd></td><td>close</td></tr>
    </table>
  </div>
</div>
<script src="nav.js"></script>
</body>
</html>
`;
}

// ---------- build ----------

function copyDir(from, to) {
  mkdirSync(to, { recursive: true });
  for (const f of readdirSync(from)) {
    const a = join(from, f), b = join(to, f);
    if (statSync(a).isDirectory()) copyDir(a, b); else copyFileSync(a, b);
  }
}

const pages = collectPages();
const ctx = { bySrc: new Map(pages.map((p) => [p.src, p])), assets: new Map() };

for (const page of pages) {
  const text = readFileSync(page.src, 'utf8').replace(/\r\n/g, '\n');
  const c = { ...ctx, ids: new Set(), toc: [], title: '' };
  page.body = blocks(text.split('\n'), page, c);
  page.toc = c.toc;
  page.title = c.title || fail(`${relative(ROOT, page.src)}: no "# " title`) || 'Untitled';
  page.navTitle = page.out === 'index.html' ? 'Home' : page.title;
  const firstPara = /<p>([\s\S]*?)<\/p>/.exec(page.body);
  page.description = firstPara ? firstPara[1].replace(/<[^>]+>/g, '').replace(/\s+/g, ' ').trim().slice(0, 200) : '';
}

if (errors.length) {
  for (const e of errors) console.error(`site-build: ${e}`);
  process.exit(1);
}

rmSync(OUT, { recursive: true, force: true });
mkdirSync(join(OUT, 'assets'), { recursive: true });
copyDir(join(THEME, 'fonts'), join(OUT, 'fonts'));
copyFileSync(join(THEME, 'site.css'), join(OUT, 'site.css'));
copyFileSync(join(THEME, 'nav.js'), join(OUT, 'nav.js'));
copyFileSync(join(ROOT, 'site', 'CNAME'), join(OUT, 'CNAME'));
writeFileSync(join(OUT, '.nojekyll'), '');
for (const [name, abs] of ctx.assets) copyFileSync(abs, join(OUT, 'assets', name));

const index = [];
pages.forEach((page, idx) => {
  writeFileSync(join(OUT, page.out), pageHtml(page, pages, idx));
  index.push({
    u: page.out, t: page.title, s: page.section,
    h: page.toc.map((t) => ({ i: t.id, t: t.text })),
    b: page.body.replace(/<[^>]+>/g, ' ').replace(/&[a-z#0-9]+;/g, ' ').replace(/\s+/g, ' ').trim(),
  });
});
writeFileSync(join(OUT, 'search-index.js'), `window.__docsIndex=${JSON.stringify(index)};\n`);
writeFileSync(join(OUT, '404.html'), pageHtml({
  out: '404.html', section: 'Lawh', title: 'Page not found', navTitle: 'Page not found', toc: [],
  description: 'This page does not exist.',
  body: '<h1 id="page-not-found">Page not found</h1>\n<p>That page is not here. Try the <a href="index.html">home page</a> or search with <kbd>/</kbd>.</p>',
}, pages, -1));

console.log(`site-build: ${pages.length} pages, ${ctx.assets.size} images -> ${relative(process.cwd(), OUT) || '.'}`);
