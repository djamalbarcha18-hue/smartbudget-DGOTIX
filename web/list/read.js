// Reads the list carried by the link (lib/features/ramadan/domain/
// basket_link.dart writes it). Whatever is in there is only ever shown as
// plain text, with a limit on its length and on the number of items.
(function (root) {
  'use strict';
  var LANGS = ['ar', 'en', 'fr', 'id', 'es', 'tr', 'ms', 'ur'];
  var MAX_ITEMS = 150, MAX_TEXT = 80;

  function text(hex) {
    if (!/^([0-9a-f]{2})*$/.test(hex)) return '';
    try {
      return decodeURIComponent(hex.replace(/../g, '%$&'))
        .replace(/[\u0000-\u001f\u007f\u202a-\u202e\u2066-\u2069]/g, ' ')
        .trim().slice(0, MAX_TEXT);
    } catch (_) { return ''; }
  }
  function num(s) {
    return /^\d{1,12}(p\d{1,3})?$/.test(s || '') ? Number(s.replace('p', '.')) : null;
  }

  // Null when the link carries no list.
  function read(hash, names) {
    var f = String(hash || '').replace(/^#/, '').split('-');
    if (f.length < 5 || f[0] !== '1') return null;
    var at = LANGS.indexOf(f[1]);
    if (at < 0) at = 1;
    var group = 'food', items = [];
    for (var n = 4; n < f.length && items.length < MAX_ITEMS; n++) {
      if (f[n] === 'home') { group = 'home'; continue; }
      var p = f[n].split('.');
      var own = p[0].charAt(0) === 'x';
      var name = own ? text(p[0].slice(1))
        : Object.prototype.hasOwnProperty.call(names, p[0]) ? names[p[0]][at] : '';
      if (!name) continue;
      var q = num(p[1]);
      items.push({ name: name, group: group, quantity: q === null ? 1 : q, price: num(p[2]) });
    }
    if (!items.length) return null;
    return { lang: LANGS[at], title: text(f[2]), symbol: text(f[3]), items: items };
  }

  root.sbReadList = read;
  if (typeof module !== 'undefined') module.exports = read;
})(typeof window === 'undefined' ? {} : window);
