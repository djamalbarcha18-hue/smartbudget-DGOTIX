import 'package:flutter/painting.dart';

import 'package:smartbudget/core/budget/budget_alert.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';

/// Budget alert colours, taken from the active theme so every theme (free
/// and Pro) keeps its own palette while the levels mean the same thing:
///
/// - normal      → the theme's income green
/// - approaching → the theme's warning amber
/// - warning     → the theme's expense red
/// - exceeded    → a deeper red of the same hue, darkened only as far as it
///                 stays clearly visible on that theme's cards (at least 3:1)
///
/// In the default dark theme this gives #10B981, #F59E0B and #EF4444.
extension DsBudgetAlertColors on DsColors {
  Color budgetAlert(BudgetAlertLevel level) => switch (level) {
        BudgetAlertLevel.normal => income,
        BudgetAlertLevel.approaching => warning,
        BudgetAlertLevel.warning => expense,
        BudgetAlertLevel.exceeded => budgetExceeded,
      };

  /// Over budget: deeper than [expense], never sinking into a dark card.
  /// Light themes have room to go much darker; dark themes only a little.
  Color get budgetExceeded {
    final bool darkSurface = bgElevated.computeLuminance() < 0.2;
    return Color.lerp(expense, const Color(0xFF000000), darkSurface ? 0.2 : 0.3)!;
  }
}
