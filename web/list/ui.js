// The list on /list/: tick what goes in the trolley. The ticks stay in this
// browser; nothing is sent anywhere except by the user's own "tell" button.
(function () {
  'use strict';
  var T = {
    ar: { title: 'قائمة مشتريات', food: 'مواد غذائية', home: 'تنظيف ولوازم', of: '{a} من {b}', total: 'المجموع', done: 'اشتريت كل شيء', left: 'بقي للشراء', tell: 'أخبر من أرسلها', keep: 'علاماتك محفوظة على هاتفك فقط، ولا يراها من أرسل القائمة.', empty: 'لا توجد قائمة في هذا الرابط', emptyHint: 'اطلب من المرسل أن يعيد إرساله كاملًا.', make: 'جهّز قائمتك مجانًا', copied: 'نُسخ النص' },
    en: { title: 'Shopping list', food: 'Food', home: 'Cleaning and supplies', of: '{a} of {b}', total: 'Total', done: 'Everything is bought', left: 'Still to buy', tell: 'Tell the sender', keep: 'Your ticks stay on this phone only; the sender does not see them.', empty: 'There is no list in this link', emptyHint: 'Ask the sender to send the whole link again.', make: 'Make your list for free', copied: 'Text copied' },
    fr: { title: 'Liste de courses', food: 'Alimentation', home: 'Entretien et ustensiles', of: '{a} sur {b}', total: 'Total', done: 'Tout est acheté', left: 'Reste à acheter', tell: 'Prévenir l’expéditeur', keep: 'Vos coches restent sur ce téléphone ; l’expéditeur ne les voit pas.', empty: 'Ce lien ne contient pas de liste', emptyHint: 'Demandez à l’expéditeur de renvoyer le lien complet.', make: 'Faites votre liste gratuitement', copied: 'Texte copié' },
    id: { title: 'Daftar belanja', food: 'Makanan', home: 'Kebersihan dan perlengkapan', of: '{a} dari {b}', total: 'Total', done: 'Semua sudah dibeli', left: 'Belum dibeli', tell: 'Kabari pengirim', keep: 'Tanda Anda hanya tersimpan di ponsel ini; pengirim tidak melihatnya.', empty: 'Tidak ada daftar di tautan ini', emptyHint: 'Minta pengirim mengirim ulang tautan lengkapnya.', make: 'Buat daftar Anda gratis', copied: 'Teks disalin' },
    es: { title: 'Lista de la compra', food: 'Alimentos', home: 'Limpieza y menaje', of: '{a} de {b}', total: 'Total', done: 'Todo comprado', left: 'Falta comprar', tell: 'Avisar a quien la envió', keep: 'Tus marcas se quedan en este teléfono; quien la envió no las ve.', empty: 'Este enlace no lleva ninguna lista', emptyHint: 'Pide que te envíen de nuevo el enlace completo.', make: 'Haz tu lista gratis', copied: 'Texto copiado' },
    tr: { title: 'Alışveriş listesi', food: 'Gıda', home: 'Temizlik ve malzeme', of: '{a} / {b}', total: 'Toplam', done: 'Her şey alındı', left: 'Alınacaklar', tell: 'Gönderene haber ver', keep: 'İşaretlerin yalnızca bu telefonda kalır; gönderen görmez.', empty: 'Bu bağlantıda liste yok', emptyHint: 'Gönderenden bağlantının tamamını yeniden iste.', make: 'Listeni ücretsiz hazırla', copied: 'Metin kopyalandı' },
    ms: { title: 'Senarai belian', food: 'Makanan', home: 'Pembersihan dan kelengkapan', of: '{a} daripada {b}', total: 'Jumlah', done: 'Semua sudah dibeli', left: 'Belum dibeli', tell: 'Beritahu penghantar', keep: 'Tanda anda kekal di telefon ini sahaja; penghantar tidak melihatnya.', empty: 'Tiada senarai dalam pautan ini', emptyHint: 'Minta penghantar menghantar semula pautan penuh.', make: 'Buat senarai anda percuma', copied: 'Teks disalin' },
    ur: { title: 'خریداری کی فہرست', food: 'کھانے کی اشیا', home: 'صفائی اور لوازمات', of: '{b} میں سے {a}', total: 'کل', done: 'سب کچھ خرید لیا', left: 'ابھی خریدنا ہے', tell: 'بھیجنے والے کو بتائیں', keep: 'آپ کے نشان صرف اسی فون پر رہتے ہیں؛ بھیجنے والا انہیں نہیں دیکھتا۔', empty: 'اس لنک میں کوئی فہرست نہیں', emptyHint: 'بھیجنے والے سے پورا لنک دوبارہ منگوائیں۔', make: 'اپنی فہرست مفت بنائیں', copied: 'متن کاپی ہو گیا' }
  };
  var LIST_KEY = 'sb-list:', KEEP = 20;
  function $(id) { return document.getElementById(id); }
  function el(tag, cls, txt) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (txt !== undefined) e.textContent = txt;
    return e;
  }
  function amount(n, symbol) {
    var s = n.toLocaleString('en-US', { maximumFractionDigits: 3 });
    return symbol ? s + ' ' + symbol : s;
  }
  function label(i) {
    return i.quantity === 1 ? i.name
      : i.name + ' × ' + i.quantity.toLocaleString('en-US', { maximumFractionDigits: 3 });
  }

  // The ticks of the last lists opened here: { t: when, d: [positions] }.
  function load(key) {
    try {
      var d = JSON.parse(localStorage.getItem(key) || '{}').d;
      return Array.isArray(d) ? d : [];
    } catch (_) { return []; }
  }
  function save(key, done) {
    try {
      localStorage.setItem(key, JSON.stringify({ t: Date.now(), d: done }));
      var all = [];
      for (var n = 0; n < localStorage.length; n++) {
        var k = localStorage.key(n);
        if (k && k.indexOf(LIST_KEY) === 0) {
          var t = 0;
          try { t = JSON.parse(localStorage.getItem(k)).t || 0; } catch (_) {}
          all.push([t, k]);
        }
      }
      all.sort(function (a, b) { return b[0] - a[0]; });
      all.slice(KEEP).forEach(function (o) { localStorage.removeItem(o[1]); });
    } catch (_) { /* private mode: the ticks last while the page is open */ }
  }
  function hash(s) {
    var h = 5381;
    for (var n = 0; n < s.length; n++) h = ((h * 33) ^ s.charCodeAt(n)) >>> 0;
    return h.toString(36) + '-' + s.length;
  }

  function show() {
    var list = window.sbReadList(location.hash, window.SB_LIST_NAMES || {});
    var lang = list ? list.lang : (navigator.language || 'ar').slice(0, 2);
    if (!T[lang]) lang = 'en';
    var t = T[lang];
    var html = document.documentElement;
    html.lang = lang;
    html.dir = lang === 'ar' || lang === 'ur' ? 'rtl' : 'ltr';
    $('make').textContent = t.make;
    var box = $('items');
    box.textContent = '';
    $('list').hidden = !list;
    $('status').hidden = !list;
    $('empty').hidden = !!list;
    if (!list) {
      $('title').textContent = t.title;
      $('empty-title').textContent = t.empty;
      $('empty-hint').textContent = t.emptyHint;
      return;
    }
    var title = list.title || t.title;
    $('title').textContent = title;
    document.title = title + ' | SmartBudget';
    $('keep').textContent = t.keep;
    $('tell').textContent = t.tell;

    var key = LIST_KEY + hash(location.hash);
    var done = {};
    load(key).forEach(function (n) { if (list.items[n]) done[n] = true; });

    function refresh() {
      var a = 0, b = list.items.length;
      for (var n = 0; n < b; n++) if (done[n]) a++;
      $('count').textContent = a === b ? t.done : t.of.replace('{a}', a).replace('{b}', b);
      $('bar').max = b;
      $('bar').value = a;
      $('list').classList.toggle('all', a === b);
    }

    ['food', 'home'].forEach(function (g) {
      var card = null;
      list.items.forEach(function (i, n) {
        if (i.group !== g) return;
        if (!card) {
          box.appendChild(el('h2', '', t[g]));
          card = box.appendChild(el('ul', 'card'));
        }
        var row = card.appendChild(el('li'));
        var lab = row.appendChild(el('label'));
        var c = lab.appendChild(el('input'));
        c.type = 'checkbox';
        c.checked = !!done[n];
        lab.appendChild(el('span', 'name', label(i)));
        if (i.price !== null && list.symbol) {
          lab.appendChild(el('bdi', 'price', amount(i.price, list.symbol)));
        }
        c.addEventListener('change', function () {
          if (c.checked) done[n] = true; else delete done[n];
          save(key, Object.keys(done).map(Number));
          refresh();
        });
      });
    });

    var priced = list.items.filter(function (i) { return i.price !== null; });
    $('total').hidden = !priced.length || !list.symbol;
    if (priced.length) {
      $('total-label').textContent = t.total + (priced.length === list.items.length ? ''
        : ' (' + t.of.replace('{a}', priced.length).replace('{b}', list.items.length) + ')');
      $('total-value').textContent = amount(priced.reduce(function (s, i) {
        return s + i.price;
      }, 0), list.symbol);
    }

    // What the ticks don't tell the sender by themselves.
    $('tell').onclick = function () {
      var left = list.items.filter(function (_, n) { return !done[n]; });
      var msg = title + '\n' + (left.length
        ? t.left + ':\n' + left.map(function (i) { return '- ' + label(i); }).join('\n')
        : t.done + ' ✓');
      if (navigator.share) {
        navigator.share({ text: msg }).catch(function () {});
      } else if (navigator.clipboard) {
        navigator.clipboard.writeText(msg).then(function () {
          $('tell').textContent = t.copied;
          setTimeout(function () { $('tell').textContent = t.tell; }, 2000);
        }, function () {});
      }
    };
    refresh();
  }

  window.addEventListener('hashchange', show);
  show();
  // A shop often has no signal: the page opens again without it.
  if ('serviceWorker' in navigator) navigator.serviceWorker.register('sw.js').catch(function () {});
})();
