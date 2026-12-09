import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:smartbudget/features/trips/presentation/trip_share_card.dart';

void main() {
  Uint8List png(int r) {
    final img.Image i = img.Image(width: 8, height: 8);
    img.fill(i, color: img.ColorRgb8(r, 100, 200));
    return Uint8List.fromList(img.encodePng(i));
  }

  Future<void> pump(WidgetTester tester, int n, Size size) async {
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: TripCollage(
            photos: <Uint8List>[for (int i = 0; i < n; i++) png(i * 40)],
            gap: 2,
            line: Colors.white,
          ),
        ),
      ),
    ));
  }

  for (final Size box in <Size>[const Size(300, 500), const Size(500, 300)]) {
    testWidgets('1 to 4 pictures fill the box ($box)', (WidgetTester t) async {
      for (int n = 1; n <= 4; n++) {
        await pump(t, n, box);
        expect(find.byType(Image), findsNWidgets(n), reason: '$n photos');
        expect(t.takeException(), isNull, reason: '$n photos');
        // Every cell has room: none collapsed to nothing.
        for (final Element e in find.byType(Image).evaluate()) {
          final Size s = t.getSize(find.byWidget(e.widget));
          expect(s.width, greaterThan(40));
          expect(s.height, greaterThan(40));
        }
      }
    });
  }

  testWidgets('no pictures: nothing drawn', (WidgetTester t) async {
    await pump(t, 0, const Size(300, 300));
    expect(find.byType(Image), findsNothing);
  });
}
