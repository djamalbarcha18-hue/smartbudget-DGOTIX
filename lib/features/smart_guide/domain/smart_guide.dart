/// SmartGuide: the interactive tour a new user is offered on first launch.
///
/// Pure Dart (no widgets) so the steps, the "who sees it" rule and the
/// placement of the explanation card are trivially testable.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

/// Places on the real screens a step can light up. A screen marks one with
/// `SmartGuideTarget`; a step names the anchors it wants, best first.
enum GuideAnchor {
  /// The dashboard's four headline figures (only once something is recorded).
  dashboardKpis,

  /// The dashboard's greeting and period (always there).
  dashboardHeader,

  /// The menu: the "DG" logo button on a phone, the side menu on a computer.
  navMenu,

  /// "Add income" on the transactions page.
  addIncome,

  /// "Add expense" on the transactions page.
  addExpense,

  /// Planned against spent, per category, on the monthly budget page.
  budgetSection,

  /// "Add a goal" on the goals page.
  addGoal,

  /// The top of the reports page.
  reportsBody,

  /// The currency chip in the top bar (on every page).
  currencyChip,

  /// The Home / Performance tabs on the dashboard.
  homeTabs,

  /// The floating "+" on the dashboard: every income and expense.
  addButton,

  /// The shortcuts card on the dashboard.
  shortcuts,

  /// The avatar in the top bar: share with friends, unlock Pro features.
  accountMenu,
}

/// What a step explains. The words come from the app's translations.
enum GuideStepId {
  welcome,
  currency,
  dashboard,
  tabs,
  add,
  shortcuts,
  navigation,
  share,
  done,
}

class GuideStep {
  const GuideStep({
    required this.id,
    this.route,
    this.anchors = const <GuideAnchor>[],
  });

  final GuideStepId id;

  /// The page the step is shown on; null keeps the page that is open.
  final String? route;

  /// What to light up, best first. None found (or none given): the card is
  /// shown in the middle of the screen, over the whole page dimmed.
  final List<GuideAnchor> anchors;

  bool get centered => anchors.isEmpty;
}

/// The tour, in order. All of it on the dashboard: no trip through the
/// pages; the shortcuts and the menu say where the rest is. The currency
/// comes first, before any amount is written.
const List<GuideStep> kSmartGuideSteps = <GuideStep>[
  GuideStep(id: GuideStepId.welcome, route: '/dashboard'),
  GuideStep(
      id: GuideStepId.currency,
      route: '/dashboard',
      anchors: <GuideAnchor>[GuideAnchor.currencyChip]),
  GuideStep(
      id: GuideStepId.dashboard,
      route: '/dashboard',
      anchors: <GuideAnchor>[
        GuideAnchor.dashboardKpis,
        GuideAnchor.dashboardHeader,
      ]),
  GuideStep(
      id: GuideStepId.tabs,
      route: '/dashboard',
      anchors: <GuideAnchor>[GuideAnchor.homeTabs]),
  GuideStep(
      id: GuideStepId.add,
      route: '/dashboard',
      anchors: <GuideAnchor>[GuideAnchor.addButton]),
  GuideStep(
      id: GuideStepId.shortcuts,
      route: '/dashboard',
      anchors: <GuideAnchor>[GuideAnchor.shortcuts]),
  GuideStep(
      id: GuideStepId.navigation,
      route: '/dashboard',
      anchors: <GuideAnchor>[GuideAnchor.navMenu]),
  GuideStep(
      id: GuideStepId.share,
      route: '/dashboard',
      anchors: <GuideAnchor>[GuideAnchor.accountMenu]),
  GuideStep(id: GuideStepId.done),
];

/// How long a step stays before the live tour moves on by itself: long
/// enough to read its words (longer languages get longer), the entry demo
/// long enough to play. The last card waits for the user (zero).
Duration guideStepDuration(GuideStepId id, int bodyChars) {
  switch (id) {
    case GuideStepId.add:
      return const Duration(milliseconds: 6500);
    case GuideStepId.done:
      return Duration.zero;
    default:
      final int ms = (1800 + 28 * bodyChars).clamp(2800, 4400);
      return Duration(milliseconds: ms);
  }
}

/// DGO's pose for a step (an `owl-pose-<name>` picture).
String guideStepPose(GuideStepId id) => switch (id) {
      GuideStepId.welcome => 'hello',
      GuideStepId.currency => 'idea',
      GuideStepId.dashboard => 'happy',
      GuideStepId.tabs => 'thinking',
      GuideStepId.add => 'phone',
      GuideStepId.shortcuts => 'cool',
      GuideStepId.navigation => 'reading',
      GuideStepId.share => 'love',
      GuideStepId.done => 'cheer',
    };

/// The tour's state: whether this device has finished (or skipped) it, and
/// the step on screen while it runs.
class SmartGuideState {
  const SmartGuideState({
    this.loaded = false,
    this.done = false,
    this.index,
  });

  /// False until the saved flag has been read (nothing starts before).
  final bool loaded;

  /// Finished or skipped on this device: never offered on its own again
  /// (Settings can replay it).
  final bool done;

  /// The step shown, or null when the tour is not running.
  final int? index;

  bool get active => index != null;

  SmartGuideState copyWith({bool? loaded, bool? done, int? Function()? index}) =>
      SmartGuideState(
        loaded: loaded ?? this.loaded,
        done: done ?? this.done,
        index: index != null ? index() : this.index,
      );
}

/// Records from which someone is plainly not new: an existing user who
/// updates the app, or signs in on a new device, is not toured.
const int kGuideEstablishedTransactions = 5;

/// Whether the tour may start on its own now. Only for a new user, once,
/// and never while the data is loading or something else is on screen.
bool shouldAutoStartGuide({
  required SmartGuideState state,
  required int? transactionCount,
  required bool dataPending,
  required bool locked,
  required bool onDashboard,
  required bool nothingOver,
}) {
  if (!state.loaded || state.done || state.active) return false;
  if (transactionCount == null || dataPending || locked) return false;
  if (transactionCount >= kGuideEstablishedTransactions) return false;
  return onDashboard && nothingOver;
}

/// The lit-up hole around a target of [target] in an [area]: a little room
/// around it, kept inside the area, and no taller than [maxShare] of it (a
/// long section shows its top, where its title is).
Rect? spotlightHole(Rect? target, Size area,
    {double pad = 8, double maxShare = 0.45}) {
  if (target == null || target.isEmpty) return null;
  final Rect bounds = Offset.zero & area;
  Rect r = target.inflate(pad).intersect(bounds);
  if (r.width <= 0 || r.height <= 0) return null;
  final double maxH = area.height * maxShare;
  if (r.height > maxH) r = Rect.fromLTWH(r.left, r.top, r.width, maxH);
  return r;
}

/// Where the explanation card goes: under the hole if it fits, else above,
/// else at the bottom of the screen (over the hole's lower part rather than
/// off screen). Centred on the hole across, kept inside the [area] less its
/// [margin]. With no hole the card sits in the middle.
Offset placeGuideCard({
  required Size area,
  required Size card,
  Rect? hole,
  double margin = 16,
  double gap = 14,
  double insetTop = 0,
  double insetBottom = 0,
}) {
  final double top0 = margin + insetTop;
  final double bottom0 = area.height - margin - insetBottom;
  double clampX(double x) =>
      x.clamp(margin, math.max(margin, area.width - margin - card.width));
  double clampY(double y) =>
      y.clamp(top0, math.max(top0, bottom0 - card.height));
  if (hole == null) {
    return Offset(clampX((area.width - card.width) / 2),
        clampY((area.height - card.height) / 2));
  }
  final double x = clampX(hole.center.dx - card.width / 2);
  final double below = bottom0 - (hole.bottom + gap);
  final double above = (hole.top - gap) - top0;
  if (card.height <= below) return Offset(x, hole.bottom + gap);
  if (card.height <= above) return Offset(x, hole.top - gap - card.height);
  return Offset(x, clampY(bottom0 - card.height));
}
