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


const Map<String, String> _ar = <String, String>{'cart':'تسوق','food':'مطعم','coffee':'قهوة','home':'سكن','car':'سيارة','bus':'حافلة','health':'صحة','school':'تعليم','child':'أطفال','gift':'هدية','shirt':'ملابس','phone':'هاتف','wifi':'إنترنت','bolt':'كهرباء','water':'ماء','fitness':'لياقة','movie':'ترفيه','game':'ألعاب','book':'كتب','pets':'حيوانات','plane':'سفر','tools':'صيانة','work':'عمل','star':'أخرى','fuel':'وقود','carRepair':'إصلاح السيارة','parking':'موقف','taxi':'تاكسي','vegetables':'خضر وفواكه','bread':'خبز','fish':'سمك','snacks':'وجبات خفيفة','sweets':'حلويات','gasBottle':'قارورة غاز','furniture':'أثاث','renovation':'ترميم','cleaning':'تنظيف','laundry':'غسيل','garden':'حديقة','pharmacy':'صيدلية','barber':'حلاق','beauty':'تجميل','sports':'رياضة','emergency':'طوارئ','celebration':'مناسبات','flowers':'زهور','mosque':'مسجد','charity':'صدقة','loan':'قرض','insurance':'تأمين','savings':'ادخار','subscription':'اشتراك','hotel':'فندق','luggage':'أمتعة','salary':'راتب','business':'تجارة','freelance':'عمل حر','rent':'إيجار','invest':'استثمار','bonus':'مكافأة','sell':'بيع'};

void main() {
  setUpAll(() async { await _loadFonts(); });

  testWidgets('new category icons', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 3300);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    const Color blue = Color(0xFF2563EB);
    Widget tile(String k) => Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                  color: blue.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14)),
              child: Icon(pickableCategoryIcons[k], color: blue, size: 21),
            ),
            const SizedBox(height: 4),
            Text(_ar[k]!, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 9.5, color: Color(0xFF334155))),
          ],
        );
    Widget section(String title, List<String> keys) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: const TextStyle(fontSize: 13,
                  fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
              const SizedBox(height: 4),
              GridView.count(
                crossAxisCount: 7, shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 6, childAspectRatio: 0.76,
                children: <Widget>[for (final String k in keys) tile(k)],
              ),
            ],
          ),
        );
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'SbPlexArabic'),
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
                                    const Text('أيقونات جديدة للفئات (37)', style: TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
                  section('الموجودة حاليا (24)', <String>['cart', 'food', 'coffee', 'home', 'car', 'bus', 'health', 'school', 'child', 'gift', 'shirt', 'phone', 'wifi', 'bolt', 'water', 'fitness', 'movie', 'game', 'book', 'pets', 'plane', 'tools', 'work', 'star']),
                  section('النقل والسيارة', <String>['fuel', 'carRepair', 'parking', 'taxi']),
                  section('الأكل', <String>['vegetables', 'bread', 'fish', 'snacks', 'sweets']),
                  section('المنزل', <String>['gasBottle', 'furniture', 'renovation', 'cleaning', 'laundry', 'garden']),
                  section('العناية والصحة', <String>['pharmacy', 'barber', 'beauty', 'sports', 'emergency']),
                  section('المناسبات والعطاء', <String>['celebration', 'flowers', 'mosque', 'charity']),
                  section('المال والاشتراكات', <String>['loan', 'insurance', 'savings', 'subscription']),
                  section('السفر', <String>['hotel', 'luggage']),
                  section('الدخل', <String>['salary', 'business', 'freelance', 'rent', 'invest', 'bonus', 'sell']),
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
