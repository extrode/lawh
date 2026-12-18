// what: check every internal link in the built site: each href and src that is not external names a file in the
//       site, and a #fragment names an id on that page.
// use:  node scripts/site-check-links.mjs [dist/site]   (after the build)
// Exits 1 on any broken link. External links (http, https, mailto) are not fetched.
import { readFileSync, readdirSync, existsSync, statSync } from 'fs';
import { fileURLToPath } from 'url';
import { join, resolve, dirname, relative } from 'path';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const SITE = resolve(process.argv[2] || join(ROOT, 'dist', 'site'));

const pages = [];
(function walk(dir) {
  for (const f of readdirSync(dir)) {
    const p = join(dir, f);
    if (statSync(p).isDirectory()) walk(p);
    else if (f.endsWith('.html')) pages.push(p);
  }
})(SITE);

const ids = new Map();
const idsOf = (file) => {
  if (!ids.has(file)) {
    const html = readFileSync(file, 'utf8');
    ids.set(file, new Set([...html.matchAll(/\sid="([^"]+)"/g)].map((m) => m[1])));
  }
  return ids.get(file);
};

let broken = 0, checked = 0;
for (const page of pages) {
  const html = readFileSync(page, 'utf8');
  // A page with <base href="/"> (the 404 page) resolves its links from the site root.
  const base = /<base href="\/">/.test(html) ? SITE : dirname(page);
  for (const m of html.matchAll(/\s(?:href|src)="([^"]*)"/g)) {
    const link = m[1].replace(/&amp;/g, '&');
    if (/^(https?:|mailto:|javascript:)/.test(link) || link === '/') continue;
    checked++;
    const [path, frag] = link.split('#');
    const target = path === '' ? page : resolve(path.startsWith('/') ? SITE : base, path.replace(/^\//, ''));
    let why = '';
    if (!target.startsWith(SITE)) why = 'leaves the site';
    else if (!existsSync(target)) why = 'no such file';
    else if (frag && target.endsWith('.html') && !idsOf(target).has(decodeURIComponent(frag))) why = `no id "${frag}"`;
    if (why) {
      console.log(`${relative(SITE, page)} -> ${link}: ${why}`);
      broken++;
    }
  }
}
console.log(`site-check-links: ${checked} internal links in ${pages.length} pages, ${broken} broken`);
process.exit(broken ? 1 : 0);
