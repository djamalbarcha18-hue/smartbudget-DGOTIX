/// The AI consent dialog names what the feature asking actually sends.
library;

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/features/ai/application/ai_consent.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

void main() {
  test('each feature has its own wording, in every language', () {
    for (final AppLang lang in AppLang.values) {
      final AppLocalizations l = lookupAppLocalizations(Locale(lang.code));
      final Set<String> bodies = <String>{
        for (final AiConsentUse u in AiConsentUse.values)
          AiConsent.bodyFor(u, l),
      };
      expect(bodies.length, AiConsentUse.values.length, reason: lang.code);
      for (final String b in bodies) {
        expect(b.trim(), isNotEmpty, reason: lang.code);
        expect(b, contains('Gemini'), reason: lang.code);
      }
    }
  });

  test('the report wording says only totals leave the device', () {
    final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
    expect(AiConsent.bodyFor(AiConsentUse.report, en), contains('totals'));
    expect(AiConsent.bodyFor(AiConsentUse.report, en),
        isNot(contains('receipt')));
    expect(AiConsent.bodyFor(AiConsentUse.receipt, en), contains('photo'));
  });
}
