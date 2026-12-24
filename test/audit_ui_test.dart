// The four interface faults of the pre-release audit (24 Dec 2026).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/design_system/components/ds_text_field.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_glass.dart';
import 'package:smartbudget/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:smartbudget/features/shell/app_shell.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

final ThemeData _theme = ThemeData(extensions: const <ThemeExtension<dynamic>>[
  DsColors.light,
  DsGlass.light,
]);

Widget _app(Widget home) => ProviderScope(
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: _theme,
        home: home,
      ),
    );

/// Every label a screen reader can reach.
List<String> _labels(WidgetTester tester) {
  final List<String> out = <String>[];
  void walk(SemanticsNode n) {
    if (n.label.isNotEmpty) out.add(n.label);
    if (n.tooltip.isNotEmpty) out.add(n.tooltip);
    n.visitChildren((SemanticsNode c) {
      walk(c);
      return true;
    });
  }

  walk(tester.binding.rootPipelineOwner.semanticsOwner?.rootSemanticsNode ??
      tester.getSemantics(find.byType(Scaffold).first));
  return out;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets('the back button goes back to signing in, not out of the app',
      (WidgetTester tester) async {
    int back = 0;
    await tester.pumpWidget(_app(AuthScaffold(
      title: 'Create your account',
      subtitle: '',
      onBack: () => back++,
      children: const <Widget>[],
    )));
    await tester.pump();
    expect(await tester.binding.handlePopRoute(), isTrue);
    expect(back, 1);
  });

  testWidgets('a field tells screen readers its name',
      (WidgetTester tester) async {
    final SemanticsHandle h = tester.ensureSemantics();
    await tester.pumpWidget(_app(const Scaffold(
      body: Column(children: <Widget>[
        DsTextField(label: 'Email'),
        DsTextField(label: 'Password', obscure: true),
      ]),
    )));
    await tester.pump();
    for (final (int i, String name) in <(int, String)>[
      (0, 'Email'),
      (1, 'Password'),
    ]) {
      final SemanticsNode n =
          tester.getSemantics(find.byType(EditableText).at(i));
      expect(n.label, contains(name));
    }
    h.dispose();
  });

  testWidgets('screen readers reach the top bar of a phone',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final SemanticsHandle h = tester.ensureSemantics();
    final GoRouter router = GoRouter(
      initialLocation: '/dashboard',
      routes: <RouteBase>[
        ShellRoute(
          builder: (_, __, Widget child) => AppShell(child: child),
          routes: <RouteBase>[
            GoRoute(
              path: '/dashboard',
              builder: (_, __) => const Material(child: Text('the page')),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp.router(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: _theme,
        routerConfig: router,
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
    final String all = _labels(tester).join('\n');
    expect(all, contains('the page'));
    expect(all, contains('Open navigation menu'));
    h.dispose();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  });

  test('a tall sheet never goes under the phone\'s clock', () {
    final List<String> bad = <String>[];
    for (final File f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart'))) {
      final String s = f.readAsStringSync();
      for (final Match m in RegExp('isScrollControlled: true,').allMatches(s)) {
        final String near = s.substring(
            (m.start - 200).clamp(0, s.length), (m.end + 200).clamp(0, s.length));
        if (!near.contains('useSafeArea: true')) bad.add(f.path);
      }
    }
    expect(bad, isEmpty);
  });
}
