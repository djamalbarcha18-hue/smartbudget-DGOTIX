import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/features/ramadan/domain/basket_link.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_basket.dart';
import 'package:smartbudget/features/ramadan/presentation/basket_share.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_text.dart';

/// The list sent as a link, and the page that opens it (web/list/).
void main() {
  const List<AppLang> langs = <AppLang>[
    AppLang.ar, AppLang.en, AppLang.fr, AppLang.id,
    AppLang.es, AppLang.tr, AppLang.ms, AppLang.ur,
  ];
  const RamadanBasket basket =
      RamadanBasket(region: BasketRegion.algeria, items: <BasketItem>[
    BasketItem(key: 'dish', group: BasketGroup.home, priceMinor: 20050),
    BasketItem(
        key: 'oil', group: BasketGroup.food, quantity: 2, priceMinor: 70000),
    BasketItem(key: 'sugar', group: BasketGroup.food, quantity: 1.5),
    BasketItem(
        key: 'own-abc', group: BasketGroup.food, name: 'عسل حر - 1 كغ #&'),
    BasketItem(key: 'tea', group: BasketGroup.food, state: BasketState.have),
    BasketItem(key: 'rice', group: BasketGroup.food, state: BasketState.bought),
  ]);

  final bool haveNode = () {
    try {
      return Process.runSync('node', <String>['--version']).exitCode == 0;
    } catch (_) {
      return false;
    }
  }();
  dynamic read(String hash) {
    final ProcessResult r = Process.runSync('node', <String>[
      '-e',
      "const r=require('./web/list/read.js'),n=require('./web/list/names.js');"
          'console.log(JSON.stringify(r(${jsonEncode(hash)}, n)));',
    ]);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    return jsonDecode(r.stdout as String);
  }

  String link(String message) => message.split('\n').last;

  test('the link stays in one piece, with the list after the "#"', () {
    final String url = link(
        basketAsLink(AppLang.ar, basket, 'DZD', prices: true));
    expect(url,
        matches(RegExp(r'^https://smartbudget\.dgotix\.com/list/#[a-z0-9.\-]+$')));
    // The whole ready-made list is still a short link.
    expect(
        link(basketAsLink(AppLang.ar,
                RamadanBasket.start(BasketRegion.algeria), 'DZD',
                prices: true))
            .length,
        lessThan(300));
  });

  test('prices go along only when asked for', () {
    expect(link(basketAsLink(AppLang.ar, basket, 'DZD', prices: false)),
        isNot(anyOf(contains('1400'), contains('200p5'))));
  });

  test('the page reads back what was sent, in every language', () {
    for (final AppLang l in langs) {
      final RamadanText r = RamadanText(l);
      final String url = link(basketAsLink(l, basket, 'DZD', prices: true));
      final Map<String, dynamic> got =
          read(Uri.parse(url).fragment) as Map<String, dynamic>;
      expect(got['lang'], l.code);
      expect(got['title'], r.basketTitle(BasketRegion.algeria));
      expect(got['symbol'], isNotEmpty);
      // Left to buy only, food first.
      expect(got['items'], <Map<String, dynamic>>[
        <String, dynamic>{
          'name': r.name('oil'), 'group': 'food', 'quantity': 2, 'price': 1400,
        },
        <String, dynamic>{
          'name': r.name('sugar'), 'group': 'food', 'quantity': 1.5,
          'price': null,
        },
        <String, dynamic>{
          'name': 'عسل حر - 1 كغ #&', 'group': 'food', 'quantity': 1,
          'price': null,
        },
        <String, dynamic>{
          'name': r.name('dish'), 'group': 'home', 'quantity': 1,
          'price': 200.5,
        },
      ]);
    }
  }, skip: haveNode ? false : 'node is not installed');

  test('a broken or made-up link shows no list and breaks nothing', () {
    for (final String bad in <String>[
      '', '1', '2-ar-61--oil', '1-ar-61--', '1-ar-61--__proto__-constructor',
      '1-ar-61--xzz-x6', '%E0%A4%A',
    ]) {
      expect(read(bad), isNull, reason: bad);
    }
    final Map<String, dynamic> many = read(
            '1-ar-${'61' * 500}--${List<String>.filled(1000, 'oil').join('-')}')
        as Map<String, dynamic>;
    expect((many['items'] as List<dynamic>).length, BasketLink.maxItems);
    expect((many['title'] as String).length, 80);
  }, skip: haveNode ? false : 'node is not installed');

  test('the page has the app\'s names for the ready-made items', () {
    final String js = File('web/list/names.js').readAsStringSync();
    final Map<String, dynamic> names = jsonDecode(js.substring(
            js.indexOf('= {') + 2, js.indexOf('};') + 1))
        as Map<String, dynamic>;
    final List<String> keys = <String>[
      ...RamadanBasket.commonFood,
      ...RamadanBasket.commonHome,
      ...RamadanBasket.algeriaFood,
      ...RamadanBasket.gulfFood,
    ];
    expect(names.keys.toSet(), keys.toSet());
    for (final String k in keys) {
      expect(names[k],
          <String>[for (final AppLang l in langs) RamadanText(l).name(k)],
          reason: k);
      // Never mistaken for the user's own words or the group's mark.
      expect(k, allOf(isNot(startsWith('x')), isNot('home')));
    }
  });

  test('the page sends nothing, shows plain text only, and is not indexed',
      () {
    final String html = File('web/list/index.html').readAsStringSync();
    final String csp = RegExp(r'Content-Security-Policy" content="([^"]*)"')
        .firstMatch(html)!
        .group(1)!;
    expect(csp, contains("default-src 'none'"));
    expect(csp, contains("script-src 'self'"));
    expect(csp, isNot(contains('connect-src')));
    expect(html, contains('content="noindex"'));
    for (final String f in <String>['ui.js', 'read.js']) {
      final String js = File('web/list/$f').readAsStringSync();
      for (final String no in <String>[
        'innerHTML', 'insertAdjacent', 'document.write', 'eval(', 'fetch(',
        'XMLHttpRequest', 'sendBeacon',
      ]) {
        expect(js, isNot(contains(no)), reason: f);
      }
    }
  });
}
