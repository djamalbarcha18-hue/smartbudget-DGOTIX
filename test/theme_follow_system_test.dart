import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartbudget/core/theme/theme_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('nothing chosen: the app follows the phone', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final ProviderContainer c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(themeModeProvider), ThemeMode.system);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(themeModeProvider), ThemeMode.system);
  });

  test('a saved choice is kept', () async {
    SharedPreferences.setMockInitialValues(
        <String, Object>{'sb_theme_mode': 'light'});
    final ProviderContainer c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(themeModeProvider);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(c.read(themeModeProvider), ThemeMode.light);
  });

  testWidgets('toggling while following a dark phone turns it light',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final ProviderContainer c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(themeModeProvider);
    await tester.pump();
    await c.read(themeModeProvider.notifier).toggle();
    expect(c.read(themeModeProvider), ThemeMode.light);
  });
}
