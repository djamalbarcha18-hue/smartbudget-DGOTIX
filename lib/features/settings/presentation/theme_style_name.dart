import 'package:smartbudget/core/theme/theme_controller.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// A theme's name in the person's language.
String themeStyleName(AppLocalizations l, AppThemeStyle s) => switch (s) {
      AppThemeStyle.classic => l.themeClassic,
      AppThemeStyle.beige => l.themeBeige,
      AppThemeStyle.aurora => l.themeAurora,
      AppThemeStyle.blush => l.themeBlush,
      AppThemeStyle.emerald => l.themeEmerald,
    };
