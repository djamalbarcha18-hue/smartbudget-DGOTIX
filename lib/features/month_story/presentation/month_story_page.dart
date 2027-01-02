import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/l10n/month_names.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/month_story/application/month_story_controller.dart';
import 'package:smartbudget/features/month_story/domain/month_story.dart';
import 'package:smartbudget/features/share/domain/share_qr.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/trips/data/trip_image_share.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// "Your month's story": a few full-screen pages about the month, tapped
/// through like a story, each of which can be shared as a 1080 × 1920
/// image carrying the brand. Amounts are hidden on the pages (percentages
/// only) until the user chooses to show them.
class MonthStoryPage extends ConsumerStatefulWidget {
  const MonthStoryPage({super.key, required this.year, required this.month});
  final int year;
  final int month;

  static Future<void> open(BuildContext context, WidgetRef ref,
      {required int year, required int month}) {
    ref.read(storySeenProvider.notifier).markSeen(year, month);
    return Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => MonthStoryPage(year: year, month: month),
      ),
    );
  }

  @override
  ConsumerState<MonthStoryPage> createState() => _MonthStoryPageState();
}

class _MonthStoryPageState extends ConsumerState<MonthStoryPage> {
  final PageController _pages = PageController();
  final List<GlobalKey> _keys = <GlobalKey>[];
  int _page = 0;
  bool _amounts = false;
  bool _busy = false;

  /// The page is drawn at this size and exported at three times it.
  static const Size _canvas = Size(360, 640);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int i, int count) {
    if (i < 0 || i >= count) return;
    _pages.animateToPage(i,
        duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
  }

  Future<void> _share(AppLocalizations l) async {
    setState(() => _busy = true);
    try {
      final RenderRepaintBoundary b = _keys[_page]
          .currentContext!
          .findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 1080 / _canvas.width);
      final ByteData? data = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      final Uint8List? png = data?.buffer.asUint8List();
      if (png == null) {
        AppNotify.error(l.tripShareFailed);
        return;
      }
      final TripShareOutcome r = await shareTripImage(png,
          text: '${l.storyShareText} ${AppConfig.appShareUrl}',
          filename:
              'smartbudget-story-${widget.year}-${widget.month}-${_page + 1}.png');
      if (r == TripShareOutcome.failed) AppNotify.error(l.tripShareFailed);
    } catch (_) {
      AppNotify.error(l.tripShareFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final MonthStory? s =
        ref.watch(monthStoryProvider((widget.year, widget.month)));
    final String? name = ref.watch(authControllerProvider).user?.displayName;
    if (s == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l.storyTooFew)),
      );
    }
    // Each page its own colour and its own DGO, like a story should: the
    // eye sees the page change. The brand card stays the same on all.
    final List<_Look> pages = <_Look>[
      _Look(_Tone.blue, 'hello', _Cover(story: s, name: name)),
      if (s.hasIncome)
        _Look(_Tone.green, s.deficit ? 'thinking' : 'happy', _Saved(story: s)),
      if (s.top.isNotEmpty)
        _Look(
            _Tone.orange,
            'thinking',
            s.waterfall.isEmpty
                ? _Where(story: s, amounts: _amounts)
                : _Waterfall(story: s, amounts: _amounts)),
      if (s.hasHighlights)
        _Look(_Tone.purple, 'idea',
            _Highlights(story: s, amounts: _amounts)),
      if (s.hasWins) _Look(_Tone.gold, 'cheer', _Wins(story: s)),
      _Look(_Tone.blue, 'thumbsUp', _End(story: s)),
    ];
    while (_keys.length < pages.length) {
      _keys.add(GlobalKey());
    }
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Progress, one segment per page.
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < pages.length; i++)
                    Expanded(
                      child: Container(
                        height: 3,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: Colors.white
                              .withValues(alpha: i <= _page ? 0.95 : 0.3),
                          borderRadius: DsRadius.brPill,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: GestureDetector(
                // A tap on the reading side's start goes back, elsewhere on.
                onTapUp: (TapUpDetails d) {
                  final double w = context.size?.width ?? 1;
                  final bool startSide =
                      rtl ? d.localPosition.dx > w * 0.7 : d.localPosition.dx < w * 0.3;
                  _go(startSide ? _page - 1 : _page + 1, pages.length);
                },
                child: PageView(
                  controller: _pages,
                  onPageChanged: (int i) => setState(() => _page = i),
                  children: <Widget>[
                    for (int i = 0; i < pages.length; i++)
                      Center(
                        child: AspectRatio(
                          aspectRatio: _canvas.width / _canvas.height,
                          child: FittedBox(
                            child: RepaintBoundary(
                              key: _keys[i],
                              child: SizedBox.fromSize(
                                size: _canvas,
                                child: _Canvas(
                                    tone: pages[i].tone,
                                    pose: pages[i].pose,
                                    child: pages[i].page),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Row(
                      children: <Widget>[
                        Switch.adaptive(
                          value: _amounts,
                          onChanged: (bool v) => setState(() => _amounts = v),
                        ),
                        Flexible(
                          child: Text(l.storyShowAmounts,
                              style: const TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _share(l),
                    icon: const Icon(Icons.ios_share_rounded),
                    label: Text(l.storyShare),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const Color _navy = Color(0xFF0B1530);
const Color _navy2 = Color(0xFF10306B);
const Color _brand = Color(0xFF1680F7);

TextStyle _st(double size, {FontWeight w = FontWeight.w700, double a = 1}) =>
    TextStyle(
        fontSize: size,
        fontWeight: w,
        color: Colors.white.withValues(alpha: a),
        height: 1.25);

String _monthYear(BuildContext context, MonthStory s) =>
    '${MonthNames.full(lang: appLangOf(context))[s.month - 1]} ${s.year}';

/// A page's colour: deep, with the brand's white text readable on it.
enum _Tone {
  blue(<Color>[_navy2, _navy]),
  green(<Color>[Color(0xFF0E6B52), Color(0xFF062A24)]),
  orange(<Color>[Color(0xFFA9431A), Color(0xFF2B130A)]),
  purple(<Color>[Color(0xFF5B2DB0), Color(0xFF1C0D3D)]),
  gold(<Color>[Color(0xFF9C6A0E), Color(0xFF2C1B05)]);

  const _Tone(this.colors);
  final List<Color> colors;
}

/// A page of the story with its colour and DGO's pose.
class _Look {
  const _Look(this.tone, this.pose, this.page);
  final _Tone tone;
  final String pose;
  final Widget page;
}

/// The frame every page shares: its colour with two soft lights, DGO at the
/// top in the page's pose, the page, and the brand card at the bottom (the
/// logo and SmartBudget in the logo's own blue on white, dgotix.com and the
/// QR code).
class _Canvas extends StatelessWidget {
  const _Canvas({required this.tone, required this.pose, required this.child});
  final _Tone tone;
  final String pose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    Widget glow(double size, double alpha) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: <Color>[
              Colors.white.withValues(alpha: alpha),
              Colors.white.withValues(alpha: 0),
            ]),
          ),
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: tone.colors,
        ),
      ),
      child: Stack(
        children: <Widget>[
          PositionedDirectional(
              top: -60, end: -70, child: glow(260, 0.16)),
          PositionedDirectional(
              bottom: 90, start: -90, child: glow(220, 0.08)),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // DGO, the face of the brand, in the page's mood.
                SizedBox(
                  height: 150,
                  child: Image.asset(BrandAssets.owlPose(pose),
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) =>
                          Image.asset(BrandAssets.owlSaver)),
                ),
                Expanded(child: child),
                const _BrandFooter(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandFooter extends StatelessWidget {
  const _BrandFooter();

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      SvgPicture.asset(BrandAssets.dgotixColored, height: 18),
                      const SizedBox(height: 4),
                      const Text('SmartBudget · dgotix.com',
                          style: TextStyle(
                              color: _brand,
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SvgPicture.string(
                    ShareQr.svg(AppConfig.appShareUrl, size: 256),
                    width: 46,
                    height: 46,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.story, required this.name});
  final MonthStory story;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final AppLang lang = appLangOf(context);
    final String first = (name ?? '').trim().split(RegExp(r'\s+')).first;
    final int pct = (story.summary.savingsRate * 100).round();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
            first.isEmpty
                ? l.storyTitle
                : l.storyCoverName('\u2068$first\u2069'),
            style: _st(18, a: 0.8)),
        const SizedBox(height: 6),
        Text(_monthYear(context, story), style: _st(44, w: FontWeight.w800)),
        // A month still running says how far it goes.
        if (story.partial)
          Text(
              l.storyThrough(
                  '${story.throughDay} ${MonthNames.full(lang: lang)[story.month - 1]}'),
              style: _st(16, w: FontWeight.w600, a: 0.85)),
        const SizedBox(height: 16),
        // One figure to make the viewer want the next page (a share: no
        // amount in it).
        if (story.hasIncome && !story.deficit && pct > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(l.storyCoverTeaser(ltr('$pct%')), style: _st(16)),
          )
        else
          Text(l.storyCoverLine, style: _st(18, w: FontWeight.w400, a: 0.9)),
      ],
    );
  }
}

class _Saved extends StatelessWidget {
  const _Saved({required this.story});
  final MonthStory story;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final int pct = (story.summary.savingsRate * 100).round();
    final int? pts = story.ratePoints;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l.storySavedTitle, style: _st(18, a: 0.75)),
        const SizedBox(height: 16),
        if (story.deficit) ...<Widget>[
          Text(l.storyDeficit, style: _st(30, w: FontWeight.w800)),
        ] else ...<Widget>[
          Text(ltr('$pct%'),
              style: _st(88, w: FontWeight.w800)
                  .copyWith(color: const Color(0xFF34D399))),
          Text(l.storySavedLine, style: _st(20, w: FontWeight.w400)),
        ],
        if (pts != null && pts != 0) ...<Widget>[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
                pts > 0 ? l.storyBetter(pts) : l.storyWorse(-pts),
                style: _st(15)),
          ),
        ],
      ],
    );
  }
}

class _Where extends StatelessWidget {
  const _Where({required this.story, required this.amounts});
  final MonthStory story;
  final bool amounts;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final AppLang lang = appLangOf(context);
    const List<Color> tones = <Color>[
      Color(0xFFF97316),
      Color(0xFFF43F5E),
      Color(0xFFFBBF24),
    ];
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l.storyWhereTitle, style: _st(26, w: FontWeight.w800)),
        const SizedBox(height: 28),
        for (int i = 0; i < story.top.length; i++) ...<Widget>[
          _bar(Catalog.label(story.top[i].category, lang: lang),
              story.shareOf(story.top[i]), tones[i],
              amounts ? MoneyFormatter.format(story.top[i].amount) : null),
          const SizedBox(height: 18),
        ],
      ],
    );
  }

  Widget _bar(String label, double share, Color tone, String? amount) {
    final int pct = (share * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _st(18))),
            if (amount != null) ...<Widget>[
              Text(ltr(amount), style: _st(14, a: 0.8)),
              const SizedBox(width: 8),
            ],
            Text(ltr('$pct%'), style: _st(22, w: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: share.clamp(0, 1).toDouble(),
            minHeight: 10,
            color: tone,
            backgroundColor: Colors.white.withValues(alpha: 0.12),
          ),
        ),
      ],
    );
  }
}

/// Where the income went, step by step: each bar starts where the one above
/// left off. Still (not animated), so the shared image is always complete.
class _Waterfall extends StatelessWidget {
  const _Waterfall({required this.story, required this.amounts});
  final MonthStory story;
  final bool amounts;

  static const List<Color> _tones = <Color>[
    Color(0xFFF97316),
    Color(0xFFF43F5E),
    Color(0xFFFBBF24),
    Color(0xFF94A3B8),
  ];

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final AppLang lang = appLangOf(context);
    final List<StoryStep> steps = story.waterfall;
    final int income = steps.first.minor;
    int left = income;
    int tone = 0;
    final List<Widget> rows = <Widget>[];
    for (final StoryStep s in steps) {
      final String label;
      final Color color;
      final int start;
      switch (s.kind) {
        case StoryStepKind.income:
          label = l.kpiTotalIncome;
          color = const Color(0xFF38BDF8);
          start = 0;
        case StoryStepKind.category:
          label = Catalog.label(s.category!, lang: lang);
          color = _tones[tone++ % _tones.length];
          left -= s.minor;
          start = left;
        case StoryStepKind.remaining:
          label = l.perfNet;
          color = const Color(0xFF34D399);
          start = 0;
      }
      final String value = amounts
          ? MoneyFormatter.format(Money(s.minor, story.summary.income.currencyCode))
          : '${(s.minor / income * 100).round()}%';
      rows.add(_row(label, ltr(value), color, start / income, s.minor / income));
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l.storyWhereTitle, style: _st(22, w: FontWeight.w800)),
        const SizedBox(height: 14),
        ...rows,
      ],
    );
  }

  Widget _row(
      String label, String value, Color color, double start, double size) {
    // Thousandths of the income; a bar is never too thin to see.
    final int lead = (start.clamp(0, 1) * 1000).round();
    final int bar = math.max(8, (size.clamp(0, 1) * 1000).round());
    final int tail = math.max(0, 1000 - lead - bar);
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _st(14, w: FontWeight.w600, a: 0.9))),
              Text(value, style: _st(15, w: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: <Widget>[
              if (lead > 0) Spacer(flex: lead),
              Expanded(
                flex: bar,
                child: Container(
                  height: 9,
                  decoration: BoxDecoration(
                      color: color, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              if (tail > 0) Spacer(flex: tail),
            ],
          ),
        ],
      ),
    );
  }
}

class _Highlights extends StatelessWidget {
  const _Highlights({required this.story, required this.amounts});
  final MonthStory story;
  final bool amounts;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    Widget fact(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: _st(14, w: FontWeight.w400, a: 0.8)),
                const SizedBox(height: 4),
                Text(value, style: _st(24, w: FontWeight.w800)),
              ],
            ),
          ),
        );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l.storyHighlightsTitle, style: _st(26, w: FontWeight.w800)),
        const SizedBox(height: 24),
        if (story.biggestDay != null)
          fact(
              l.storyBiggestDay,
              amounts && story.biggestDayAmount != null
                  ? '${shortDayText(locale, story.biggestDay!)} · '
                      '${ltr(MoneyFormatter.format(story.biggestDayAmount!))}'
                  : shortDayText(locale, story.biggestDay!)),
        if (story.noSpendDays > 0)
          fact(l.storyNoSpend, ltr('${story.noSpendDays}')),
        if ((story.streak ?? 0) > 1)
          fact(l.storyStreak, ltr('${story.streak}')),
      ],
    );
  }
}

class _Wins extends StatelessWidget {
  const _Wins({required this.story});
  final MonthStory story;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final List<(IconData, String)> wins = <(IconData, String)>[
      if (story.budgetsKept > 0)
        (
          Icons.verified_rounded,
          l.storyBudgetsKept(story.budgetsKept, story.budgetsTotal)
        ),
      for (final StoryGoalWin g in story.goalWins)
        (
          Icons.flag_rounded,
          g.reached >= 100 ? l.alertGoalReached(g.name) : l.alertGoalHalf(g.name)
        ),
      if (story.noSpendDays >= MonthStory.calmDaysWin)
        (Icons.spa_rounded, l.storyWinCalmDays(ltr('${story.noSpendDays}'))),
      if ((story.ratePoints ?? 0) > 0 && !story.deficit)
        (Icons.trending_up_rounded, l.storyBetter(story.ratePoints!)),
    ];
    // A single win gets the page to itself, large.
    if (wins.length == 1) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(l.storyWinsTitle, style: _st(20, a: 0.8)),
          const SizedBox(height: 18),
          Icon(wins.first.$1, color: const Color(0xFF34D399), size: 54),
          const SizedBox(height: 12),
          Text(wins.first.$2, style: _st(28, w: FontWeight.w800)),
        ],
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l.storyWinsTitle, style: _st(26, w: FontWeight.w800)),
        const SizedBox(height: 20),
        for (final (IconData icon, String text) in wins)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: <Widget>[
                  Icon(icon, color: const Color(0xFF34D399), size: 28),
                  const SizedBox(width: 12),
                  Expanded(child: Text(text, style: _st(17))),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _End extends StatelessWidget {
  const _End({required this.story});
  final MonthStory story;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final AppLang lang = appLangOf(context);
    final List<(String, String)> rows = <(String, String)>[
      if (story.hasIncome && !story.deficit)
        (l.storySavedTitle, ltr('${(story.summary.savingsRate * 100).round()}%')),
      if (story.top.isNotEmpty)
        (
          l.storyTopCategory,
          Catalog.label(story.top.first.category, lang: lang)
        ),
    ];
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(_monthYear(context, story), style: _st(18, a: 0.75)),
        const SizedBox(height: 8),
        // A month still running: the rest of it is ahead, not a new one.
        Text(story.partial ? l.storyEndPartial : l.storyEndTitle,
            style: _st(30, w: FontWeight.w800)),
        const SizedBox(height: 24),
        for (final (String k, String v) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: <Widget>[
                Expanded(child: Text(k, style: _st(16, w: FontWeight.w400, a: 0.85))),
                Text(v, style: _st(20, w: FontWeight.w800)),
              ],
            ),
          ),
        const SizedBox(height: 12),
        Text(l.storyEndBody, style: _st(15, w: FontWeight.w400, a: 0.85)),
      ],
    );
  }
}

/// Home: "Your November story is ready", the first week of the month, until
/// opened or put away.
class MonthStoryHomeCard extends ConsumerWidget {
  const MonthStoryHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MonthStory? s = ref.watch(homeStoryProvider);
    if (s == null) return const SizedBox.shrink();
    final AppLocalizations l = AppLocalizations.of(context);
    final String month = MonthNames.full(lang: appLangOf(context))[s.month - 1];
    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpacing.gridGap),
      child: Material(
        color: _navy2,
        borderRadius: DsRadius.brLg,
        child: InkWell(
          borderRadius: DsRadius.brLg,
          onTap: () => MonthStoryPage.open(context, ref,
              year: s.year, month: s.month),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
                DsSpacing.md, DsSpacing.md, DsSpacing.xs, DsSpacing.md),
            child: Row(
              children: <Widget>[
                Image.asset(BrandAssets.owlSaver, height: 44),
                const SizedBox(width: DsSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(l.storyReady(month),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(l.storyReadySub,
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 13)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l.dashFocusHide,
                  icon: Icon(Icons.close_rounded,
                      size: 18, color: Colors.white.withValues(alpha: 0.7)),
                  onPressed: () => ref
                      .read(storySeenProvider.notifier)
                      .markSeen(s.year, s.month),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Your month's story" for the month picked in the top bar, from the
/// Performance tab (only with enough entries).
class MonthStoryButton extends ConsumerWidget {
  const MonthStoryButton({super.key, required this.year, required this.month});
  final int year;
  final int month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final MonthStory? s = ref.watch(monthStoryProvider((year, month)));
    if (s == null) return const SizedBox.shrink();
    final AppLocalizations l = AppLocalizations.of(context);
    final String m = MonthNames.full(lang: appLangOf(context))[month - 1];
    return Center(
      child: OutlinedButton.icon(
        onPressed: () =>
            MonthStoryPage.open(context, ref, year: year, month: month),
        icon: const Icon(Icons.auto_stories_outlined),
        label: Text(l.storyOpenMonth(m)),
      ),
    );
  }
}
