// Screenshot of the new category icons, for review before merge.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/features/transactions/presentation/category_badge.dart';

Future<void> _loadFonts() async {
  final List<dynamic> manifest = json.decode(
      await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final dynamic f in manifest) {
    final FontLoader loader = FontLoader(f['family'] as String);
    for (final dynamic a in f['fonts'] as List<dynamic>) {
      loader.addFont(rootBundle.load(a['asset'] as String));
    }
    await loader.load();
  }
}


const Map<String, String> _ar = <String, String>{'fuel':'وقود','tire':'إطار','oil':'زيت','traffic':'مرور','roadworks':'أشغال','emergency':'طوارئ','lifebuoy':'طوق نجاة','anchor':'مرساة','boat':'قارب','accessible':'كرسي متحرك','vegetables':'خضر','fruit':'فواكه','bread':'خبز','eggs':'بيض','fish':'سمك','snacks':'وجبات خفيفة','milk':'حليب','juice':'عصير','tea':'شاي','tap':'ماء','ice':'ثلج','icecream':'مثلجات','cake':'كعك','drinks':'مشروبات','bar':'كأس','flowers':'زهور','lotus':'لوتس','garden':'حديقة','bird':'طيور','bee':'نحل','bugs':'حشرات','cleaning':'تنظيف'};

void main() {
  setUpAll(() async { await _loadFonts(); });

  testWidgets('new category icons', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    const Color blue = Color(0xFF2563EB);
    Widget tile(String k) => Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                  color: blue.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14)),
              child: Icon(pickableCategoryIcons[k], color: blue, size: 24),
            ),
            const SizedBox(height: 4),
            Text(_ar[k]!, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, color: Color(0xFF334155))),
          ],
        );
    Widget section(String title, List<String> keys) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: const TextStyle(fontSize: 13,
                  fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 5, shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 6, childAspectRatio: 0.92,
                children: <Widget>[for (final String k in keys) tile(k)],
              ),
            ],
          ),
        );
    final List<String> keys = _ar.keys.toList();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'SbTajawal'),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(height: 6),
                  const Text('أيقونات جديدة للفئات (32)', style: TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
                  section('الطريق والسيارة', keys.sublist(0, 10)),
                  section('الأكل والشرب', keys.sublist(10, 25)),
                  section('الطبيعة والمنزل', keys.sublist(25)),
                ],
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/new_category_icons.png'));
  });
}
