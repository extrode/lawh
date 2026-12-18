/* Inline, in the head, and before anything paints. A saved preference applied
   from nav.js would arrive after the first frame, and the reader would watch
   the page flash the wrong theme on every navigation. */
(function () {
  var d = document.documentElement;
  var KEYS = ['theme', 'fs', 'nav-w', 'toc', 'nav'];
  /* Over file:// Firefox gives every page its own empty localStorage, so the link
     that brought the reader here carries the preferences too: ?dg=nav-w:336,ts:…
     The newer of the two wins, by the ts each side records at its last change, so
     a reload after a change keeps the change and a stale bookmark loses to storage. */
  var fromLink = {};
  var m = /[?&]dg=([^&#]*)/.exec(location.search);
  if (m) decodeURIComponent(m[1]).split(',').forEach(function (kv) {
    var i = kv.indexOf(':');
    if (i > 0) fromLink[kv.slice(0, i)] = kv.slice(i + 1);
  });
  var pref = {};
  try {
    var stored = parseInt(localStorage.getItem('dg-ts'), 10) || 0;
    var linked = parseInt(fromLink.ts, 10) || 0;
    if (m && linked >= stored) {
      KEYS.forEach(function (k) {
        pref[k] = fromLink[k] || null;
        if (pref[k]) localStorage.setItem('dg-' + k, pref[k]); else localStorage.removeItem('dg-' + k);
      });
      localStorage.setItem('dg-ts', String(linked));
    } else {
      KEYS.forEach(function (k) { pref[k] = localStorage.getItem('dg-' + k); });
    }
  } catch (e) { /* private mode, file:// with storage denied -- the link still counts */
    KEYS.forEach(function (k) { pref[k] = fromLink[k] || null; });
  }
  if (pref.theme === 'light' || pref.theme === 'dark') d.setAttribute('data-theme', pref.theme);
  var s = parseFloat(pref.fs);
  if (s >= 0.75 && s <= 1.75) d.style.setProperty('--fs-scale', String(s));
  var w = parseInt(pref['nav-w'], 10);
  if (w >= 180 && w <= 480) d.style.setProperty('--nav-w', w + 'px');
  if (pref.toc === 'hidden') d.setAttribute('data-toc', 'hidden');
  if (pref.nav === 'hidden') d.setAttribute('data-nav', 'hidden');
})();
