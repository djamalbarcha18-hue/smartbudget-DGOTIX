import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartbudget/features/dashboard/presentation/dashboard_page.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

void main() {
  late AppLocalizations ar;
  late AppLocalizations en;
  setUpAll(() async {
    ar = await AppLocalizations.delegate.load(const Locale('ar'));
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  test('the greeting follows the time of day', () {
    DateTime at(int h) => DateTime(2026, 11, 29, h, 30);
    expect(greetingFor(ar, at(8)), 'صباح الخير');
    expect(greetingFor(ar, at(15)), 'مساء الخير');
    expect(greetingFor(en, at(4)), 'Good evening');
    expect(greetingFor(en, at(5)), 'Good morning');
    expect(greetingFor(en, at(12)), 'Good afternoon');
    expect(greetingFor(en, at(18)), 'Good evening');
  });

  test('only the first name is shown', () {
    expect(firstNameOf('Djamal eddine'), 'Djamal');
    expect(firstNameOf('  Djamal  '), 'Djamal');
    expect(firstNameOf(''), isNull);
    expect(firstNameOf(null), isNull);
  });

  test('a first visit welcomes to SmartBudget', () {
    expect(ar.welcomeFirst, 'مرحباً بك في SmartBudget');
    expect(en.welcomeFirst, 'Welcome to SmartBudget');
  });
}
