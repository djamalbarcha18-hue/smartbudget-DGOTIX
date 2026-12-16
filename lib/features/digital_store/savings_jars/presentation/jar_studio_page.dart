import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/money/currency.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/print/print_layout.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/settings/islamic_features.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/components/currency_flag.dart';
import 'package:smartbudget/design_system/components/ds_back_button.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/latin_digits_formatter.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/backup/data/file_io.dart';
import 'package:smartbudget/features/digital_store/savings_jars/application/jar_cards_controller.dart';
import 'package:smartbudget/features/digital_store/savings_jars/data/jar_card_export.dart';
import 'package:smartbudget/features/digital_store/savings_jars/data/jar_card_pdf.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_allocator.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_card.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_cells.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_denominations.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_layout.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_texts.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';
import 'package:smartbudget/features/digital_store/savings_jars/presentation/cell_painter.dart';
import 'package:smartbudget/features/digital_store/savings_jars/presentation/jar_card_view.dart';
import 'package:smartbudget/features/reports/presentation/pdf_pages_view.dart';
import 'package:smartbudget/features/share/data/native_share.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The languages a card can be printed in: the app's offered languages
/// whose letters the PDF can set (AppLang.pdfInEnglish).
List<AppLang> jarCardLanguages() => <AppLang>[
      for (final AppLang x in AppLang.values)
        if (!x.hidden && !x.pdfInEnglish) x,
    ];

/// The card's language: its own choice, else the app's (English when the
/// app's language can't be printed).
AppLang jarCardLang(JarCard c, AppLang app) {
  final String? code = c.lang;
  if (code != null) {
    for (final AppLang x in jarCardLanguages()) {
      if (x.code == code) return x;
    }
  }
  return app.pdfInEnglish ? AppLang.en : app;
}

/// The title a card shows: its name, or one made from its target.
String jarTitleOf(AppLocalizations l, JarCard c, AppLang lang) =>
    c.name.trim().isNotEmpty
        ? c.name.trim()
        : l.jarTitleAuto(JarMoney.short(c.target, lang.code));

/// "100 jars · Goal: Car", or just "100 jars".
String _jarsWithGoal(AppLocalizations l, JarCard c) {
  final String goal = c.goal == JarGoal.other
      ? c.goalText.trim()
      : (c.goal == JarGoal.none ? '' : jarGoalName(l, c.goal));
  return goal.isEmpty
      ? l.jarJars(c.count)
      : '${l.jarJars(c.count)} · ${l.jarGoalLine(goal)}';
}

/// The words on the card, in the card's language [lang].
JarCardTexts jarTextsOf(JarCard c, AppLang lang) {
  final AppLocalizations l = lookupAppLocalizations(Locale(lang.code));
  return JarCardTexts(
    title: jarTitleOf(l, c, lang),
    toSave: l.jarToSave(JarMoney.inLine(c.target, rtl: lang.rtl)),
    jarsLabel: _jarsWithGoal(l, c),
    saved: l.jarSaved,
    remaining: l.jarRemaining,
    nameLine: l.jarNameLine,
    notesLine: l.jarNotesLine,
    footer: l.jarFooterWith,
    promo: l.jarPromo,
    tagline: l.jarTagline,
    rtl: lang.rtl,
  );
}

String jarThemeName(AppLocalizations l, String id) => switch (id) {
      'premiumDark' => l.jarThemePremiumDark,
      'minimalWhite' => l.jarThemeMinimalWhite,
      'kids' => l.jarThemeKids,
      'pink' => l.jarThemePink,
      'greenGrowth' => l.jarThemeGreenGrowth,
      'dgotix' => l.jarThemeDgotix,
      _ => l.jarThemeClassicBlue,
    };

/// Designs a savings card (currency, target, jars, split, look), shows it
/// live as it will print, exports the PDF, and tracks the jars saved.
///
/// [cardId] is `new` for a new card: it is stored once the user saves it,
/// prints it or ticks a jar; after that every change is kept as it is made.
class JarStudioPage extends ConsumerStatefulWidget {
  const JarStudioPage({super.key, required this.cardId});
  final String cardId;

  @override
  ConsumerState<JarStudioPage> createState() => _JarStudioPageState();
}

enum _Mode { design, track }

class _JarStudioPageState extends ConsumerState<JarStudioPage> {
  /// Currencies offered first (the rest are a tap away).
  static const List<String> _featured = <String>[
    'DZD', 'USD', 'EUR', 'GBP', 'SAR', 'AED', 'TRY', //
  ];

  JarCard? _card;
  bool _stored = false;
  bool _unlocked = false;
  bool _busy = false;
  JarSplitError? _error;
  _Mode _mode = _Mode.design;

  /// The wizard's step (0 use … 4 print); a saved card opens on print.
  int _step = 0;
  static const int _lastStep = 4;
  Timer? _saveTimer;

  final TextEditingController _name = TextEditingController();
  final TextEditingController _target = TextEditingController();
  final TextEditingController _custom = TextEditingController();
  final TextEditingController _owner = TextEditingController();
  final TextEditingController _note = TextEditingController();
  final TextEditingController _goalText = TextEditingController();

  /// Held from the start: a pending change is written in [dispose], when
  /// `ref` may no longer be used.
  late final JarCardActions _actions;

  @override
  void initState() {
    super.initState();
    _actions = ref.read(jarCardActionsProvider);
  }

  @override
  void dispose() {
    // A pending change is written now rather than lost.
    if (_saveTimer?.isActive ?? false) {
      _saveTimer!.cancel();
      if (_stored && _card != null) _actions.save(_card!);
    }
    _name.dispose();
    _target.dispose();
    _custom.dispose();
    _owner.dispose();
    _note.dispose();
    _goalText.dispose();
    super.dispose();
  }

  void _load(JarCard card, {required bool stored}) {
    _card = card;
    _stored = stored;
    _name.text = card.name;
    _target.text = '${card.targetMinor ~/ card.currency.minorPerUnit}';
    _custom.text = JarAllocator.presets.contains(card.count)
        ? ''
        : '${card.count}';
    _owner.text = card.owner;
    _note.text = card.note;
    _goalText.text = card.goalText;
  }

  JarCard _fresh() {
    final String base = ref.read(baseCurrencyProvider);
    final String code = Currencies.isKnown(base) ? base : 'USD';
    final int units = code == 'DZD' ? 1000000 : 10000;
    return JarCard.create(
      id: JarCardActions.newId(),
      name: '',
      currencyCode: code,
      targetMinor: units * Currencies.byCode(code).minorPerUnit,
      count: 100,
      split: JarSplit.equal,
      seed: JarCardActions.newSeed(),
      now: AppClock.now(),
      // Real-size 1 cm jars: cut out and stuck on a piggy bank.
      jarMm: 10,
    );
  }

  /// Applies an edit; a stored card is saved shortly after (one write for a
  /// burst of typing).
  void _set(JarCard next) {
    setState(() => _card = next);
    if (_stored) {
      _saveTimer?.cancel();
      _saveTimer = Timer(const Duration(milliseconds: 400),
          () => _actions.save(next));
    }
  }

  Future<void> _store() async {
    if (_card == null) return;
    _saveTimer?.cancel();
    await _actions.save(_card!);
    if (!_stored && mounted) {
      setState(() => _stored = true);
      // The address now names the card, so a reload opens it again.
      context.replace('/store/savings-jars/${_card!.id}');
    }
  }

  /// Lays the jars out again; an impossible split shows why and keeps the
  /// last valid card.
  void _resplit({int? target, int? count, String? currency, JarSplit? split, int? seed}) {
    final JarCard c = _card!;
    try {
      final JarCard next = c.resplit(
        targetMinor: target,
        count: count,
        currencyCode: currency,
        split: split,
        seed: seed,
        now: AppClock.now(),
      );
      _error = null;
      _set(next);
    } on JarSplitException catch (e) {
      setState(() => _error = e.error);
    }
  }

  int? _typedTarget(String code) {
    final int? units = int.tryParse(_target.text.replaceAll(RegExp(r'[^0-9]'), ''));
    if (units == null) return null;
    return units * Currencies.byCode(code).minorPerUnit;
  }

  bool get _locked => (_card?.done.isNotEmpty ?? false) && !_unlocked;

  Future<void> _unlock() async {
    final AppLocalizations l = AppLocalizations.of(context);
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l.jarUnlock),
        content: Text(l.jarResplitBody),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l.cancel)),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l.jarContinue)),
        ],
      ),
    );
    if (yes == true && mounted) setState(() => _unlocked = true);
  }

  Future<void> _toggle(int i) async {
    HapticFeedback.selectionClick();
    final JarCard next = _card!.toggle(i, AppClock.now());
    setState(() => _card = next);
    // Ticking a jar is real progress: the card is kept from now on.
    if (!_stored) {
      await _store();
    } else {
      await _actions.save(next);
    }
  }

  /// The sheet exactly as it will print (copies, cut lines), to look at
  /// before approving it: then download it, or print it.
  /// "A4 · 210 × 297 mm · Fit to page": the sheet as it will print.
  String _sheetLine(AppLocalizations l, JarCard card) {
    final PdfPageFormat f = JarCardPdf.formatOf(card);
    final String mm = '${(f.width / PrintLayout.ptPerMm).round()} × '
        '${(f.height / PrintLayout.ptPerMm).round()} mm';
    final String fit = card.jarMm == null
        ? l.jarFullPage
        : switch (card.layout.fit) {
            PrintFit.original => '${l.printFitOriginal} · 100 %',
            PrintFit.fitPage => l.printFitPage,
            PrintFit.custom => '${l.printFitCustom} · ${card.layout.scalePct} %',
          };
    // A tiled card too big for its paper goes on the next sheet up.
    final String paper = JarPaper.values
            .where((JarPaper p) {
              final PdfPageFormat q = JarCardPdf.paperFormat(p);
              final double a = f.width < f.height ? f.width : f.height;
              return (q.width - a).abs() < 1;
            })
            .firstOrNull
            ?.label ??
        card.paper.label;
    return '$paper · $mm · $fit';
  }

  Future<void> _previewSheet() async {
    final AppLocalizations l = AppLocalizations.of(context);
    final JarCard card =
        _card!.pen ? _card!.copyWith(done: const <int>{}) : _card!;
    final AppLang lang = jarCardLang(card, appLangOf(context));
    final JarCardTexts texts = jarTextsOf(card, lang);
    await _store();
    if (!mounted) return;
    final Future<Uint8List> bytes = JarCardExport.bytes(card, texts, lang);
    final int dpi = JarCardExport.dpiFor(JarCardPdf.formatOf(card));
    final _Out? out = await showDialog<_Out>(
      context: context,
      builder: (BuildContext ctx) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: Text(l.jarPreviewSheet),
            leading: IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () => Navigator.of(ctx).pop(),
            ),
            actions: <Widget>[
              PopupMenuButton<_Out>(
                tooltip: l.printDownloadAs,
                icon: const Icon(Icons.download_rounded),
                onSelected: (_Out o) => Navigator.of(ctx).pop(o),
                itemBuilder: (BuildContext _) => <PopupMenuEntry<_Out>>[
                  PopupMenuItem<_Out>(
                    value: _Out.pdf,
                    child: ListTile(
                      leading: const Icon(Icons.picture_as_pdf_rounded),
                      title: Text(l.printPdf),
                    ),
                  ),
                  PopupMenuItem<_Out>(
                    value: _Out.png,
                    child: ListTile(
                      leading: const Icon(Icons.image_rounded),
                      title: Text(l.printPng(dpi)),
                    ),
                  ),
                  PopupMenuItem<_Out>(
                    value: _Out.jpg,
                    child: ListTile(
                      leading: const Icon(Icons.photo_rounded),
                      title: Text(l.printJpeg(dpi)),
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.all(DsSpacing.md),
                child: Text(
                  '${l.jarPreviewHint} ${JarCardPdf.tiles(card) ? l.jarPrintActual : ''}',
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              ),
              Expanded(
                child: PdfPagesView(
                  bytes: bytes,
                  safeArea: JarCardPdf.safeArea(card),
                  caption: _sheetLine(l, card),
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(DsSpacing.md),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: DsButton(
                      label: l.jarPrintNow,
                      icon: Icons.print_rounded,
                      variant: DsButtonVariant.secondary,
                      expand: true,
                      onPressed: () => Navigator.of(ctx).pop(_Out.print),
                    ),
                  ),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(
                    child: DsButton(
                      label: l.printShare,
                      icon: Icons.share_rounded,
                      variant: DsButtonVariant.secondary,
                      expand: true,
                      onPressed: () => showModalBottomSheet<void>(
                        useRootNavigator: true,
                        context: ctx,
                        showDragHandle: true,
                        builder: (BuildContext _) => _ShareSheet(
                          pdf: bytes,
                          format: JarCardPdf.formatOf(card),
                          dpi: dpi,
                          title: texts.title,
                          fileName: (String ext) =>
                              JarCardExport.fileName(card, ext: ext),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(
                    child: DsButton(
                      label: l.jarApprove,
                      icon: Icons.check_circle_rounded,
                      expand: true,
                      onPressed: () => Navigator.of(ctx).pop(_Out.pdf),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (out == null || !mounted) return;
    await _export(out);
  }

  Future<void> _export(_Out out) async {
    final AppLocalizations ui = AppLocalizations.of(context);
    // A pen card prints blank, ready for the pen.
    final JarCard card =
        _card!.pen ? _card!.copyWith(done: const <int>{}) : _card!;
    final AppLang lang = jarCardLang(card, appLangOf(context));
    final JarCardTexts texts = jarTextsOf(card, lang);
    setState(() => _busy = true);
    try {
      await _store();
      switch (out) {
        case _Out.print:
          await JarCardExport.printPreview(card, texts, lang);
        case _Out.pdf:
          await JarCardExport.share(card, texts, lang);
        case _Out.png:
        case _Out.jpg:
          final Uint8List pdf = await JarCardExport.bytes(card, texts, lang);
          final PdfPageFormat f = JarCardPdf.formatOf(card);
          final bool png = out == _Out.png;
          final Uint8List data = png
              ? await JarCardExport.png(pdf, f)
              : await JarCardExport.jpeg(pdf, f);
          await downloadBytes(
            filename: JarCardExport.fileName(card, ext: png ? 'png' : 'jpg'),
            bytes: data,
            mime: png ? 'image/png' : 'image/jpeg',
          );
      }
    } catch (_) {
      AppNotify.error(ui.jarPdfFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    if (_card == null) {
      if (widget.cardId == 'new') {
        _load(_fresh(), stored: false);
      } else {
        final AsyncValue<List<JarCard>> all = ref.watch(jarCardsProvider);
        final JarCard? found = all.valueOrNull
            ?.where((JarCard c) => c.id == widget.cardId)
            .firstOrNull;
        if (found != null) {
          _load(found, stored: true);
          _step = _lastStep;
        } else if (all.hasValue) {
          // Not on this device (deleted, or another account's link).
          WidgetsBinding.instance.addPostFrameCallback(
              (_) => mounted ? context.go('/store/savings-jars') : null);
          return const SizedBox.shrink();
        } else {
          return const Center(child: CircularProgressIndicator());
        }
      }
    }
    final JarCard card = _card!;
    final AppLang cardLang = jarCardLang(card, appLangOf(context));
    final JarCardTexts texts = jarTextsOf(card, cardLang);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;

    final Widget top = Row(
      children: <Widget>[
        const DsBackButton(fallbackRoute: '/store/savings-jars'),
        const SizedBox(width: DsSpacing.sm),
        Expanded(
          child: Text(l.jarProductTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        ),
        if (!_stored)
          DsButton(
            label: l.jarSaveDraft,
            icon: Icons.bookmark_add_outlined,
            variant: DsButtonVariant.secondary,
            onPressed: () async {
              await _store();
              AppNotify.success(l.jarSavedNotice);
            },
          ),
      ],
    );

    final Widget modes = SegmentedButton<_Mode>(
      segments: <ButtonSegment<_Mode>>[
        ButtonSegment<_Mode>(
            value: _Mode.design,
            icon: const Icon(Icons.palette_outlined),
            label: Text(l.jarModeDesign)),
        ButtonSegment<_Mode>(
            value: _Mode.track,
            icon: const Icon(Icons.task_alt_rounded),
            label: Text(l.jarModeTrack)),
      ],
      selected: <_Mode>{_mode},
      onSelectionChanged: (Set<_Mode> s) => setState(() => _mode = s.first),
    );

    final Widget preview = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        JarCardView(
            card: card,
            texts: texts,
            onJarTap: card.pen ? null : _toggle,
            onJarLongPress: _editJar),
        const SizedBox(height: DsSpacing.sm),
        Text(card.pen
                ? l.jarLongPressHint
                : '${l.jarTapHint} ${l.jarLongPressHint}',
            textAlign: TextAlign.center,
            style: t.bodySmall?.copyWith(color: c.textMuted)),
      ],
    );

    return LayoutBuilder(builder: (BuildContext context, BoxConstraints box) {
      final bool wide = box.maxWidth >= 960;
      // The wizard: one step of fields (the last one prints), a step bar
      // above it, Back / Next below, the card beside or under it.
      final Widget stepFields = _step == _lastStep
          ? _ExportPanel(
          card: card,
          busy: _busy,
          onPaper: (JarPaper p) => _set(card.copyWith(
              paper: p,
              layout: _fitScale(card.copyWith(paper: p), card.layout),
              updatedAt: AppClock.now())),
          onLandscape: (bool v) => _set(card.copyWith(
              landscape: v,
              layout: _fitScale(card.copyWith(landscape: v), card.layout),
              updatedAt: AppClock.now())),
          onJarMm: (int? mm) => _set(mm == null
              ? card.copyWith(fullPage: true, updatedAt: AppClock.now())
              : card.copyWith(jarMm: mm, updatedAt: AppClock.now())),
          onLayout: (PrintSetup s) => _set(card.copyWith(
              layout: s, updatedAt: AppClock.now())),
          onPrint: _previewSheet,
          onShare: () => _export(_Out.pdf),
        )
          : _settings(l, card, _step);
      final Widget wizard = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _StepBar(
            step: _step,
            names: <String>[
              l.jarStepUse,
              l.jarStepMoney,
              l.jarStepLook,
              l.jarStepDetails,
              l.jarStepPrint,
            ],
            onStep: (int i) => setState(() => _step = i),
          ),
          const SizedBox(height: DsSpacing.md),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: KeyedSubtree(key: ValueKey<int>(_step), child: stepFields),
          ),
          const SizedBox(height: DsSpacing.md),
          Row(
            children: <Widget>[
              if (_step > 0)
                DsButton(
                  label: l.jarBack,
                  icon: Icons.arrow_back_rounded,
                  variant: DsButtonVariant.secondary,
                  onPressed: () => setState(() => _step--),
                ),
              const Spacer(),
              if (_step < _lastStep)
                DsButton(
                  label: l.jarNext,
                  icon: Icons.arrow_forward_rounded,
                  // An amount that can't be split stops the way on.
                  onPressed: _step == 1 && _error != null
                      ? null
                      : () => setState(() => _step++),
                ),
            ],
          ),
        ],
      );
      final Widget body = _mode == _Mode.track && !card.pen
          ? _Tracker(card: card, onToggle: _toggle, onEdit: _editJar)
          : wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SizedBox(width: 440, child: wizard),
                    const SizedBox(width: DsSpacing.xxl),
                    Expanded(child: preview),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    wizard,
                    const SizedBox(height: DsSpacing.xl),
                    preview,
                  ],
                );
      return SingleChildScrollView(
        padding: const EdgeInsets.all(DsSpacing.pageGutter),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                top,
                const SizedBox(height: DsSpacing.md),
                // The owl welcomes the user: the store's face.
                GlassCard(
                  padding: const EdgeInsets.all(DsSpacing.lg),
                  child: Row(
                    children: <Widget>[
                      Image.asset(BrandAssets.owlSaver, height: 92),
                      const SizedBox(width: DsSpacing.lg),
                      Expanded(
                        child: Text(l.jarProductDesc,
                            style: t.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: DsSpacing.lg),
                if (!card.pen) ...<Widget>[
                  const SizedBox(height: DsSpacing.lg),
                  Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: modes),
                ],
                const SizedBox(height: DsSpacing.lg),
                _Summary(card: card),
                const SizedBox(height: DsSpacing.lg),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: KeyedSubtree(key: ValueKey<_Mode>(_mode), child: body),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _label(String text, {int? step}) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Padding(
          padding: const EdgeInsets.only(top: DsSpacing.lg, bottom: DsSpacing.sm),
          child: Row(
            children: <Widget>[
              if (step != null) ...<Widget>[
                CircleAvatar(
                  radius: 11,
                  backgroundColor: c.brand,
                  child: Text('$step',
                      style: TextStyle(
                          color: c.onBrand,
                          fontSize: 12,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: DsSpacing.sm),
              ],
              Text(text,
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
        );
  }

  /// A value of [code] near [averageMinor] from its usual notes and coins,
  /// for a first "same value in every jar".
  int _suggestedValue(String code, int averageMinor) {
    final int per = Currencies.byCode(code).minorPerUnit;
    final List<int> d = JarDenominations.of(code);
    int pick = d.first;
    for (final int v in d) {
      if (v * per <= averageMinor) pick = v;
    }
    return pick * per;
  }

  /// Builds the jars from the user's own values; an impossible set shows
  /// why and keeps the last valid card.
  void _regroup({
    JarBuild? build,
    List<JarGroup>? groups,
    JarOrder? order,
    String? currency,
    int? seed,
  }) {
    final JarCard c = _card!;
    try {
      final JarCard next = c.regroup(
        build: build ?? c.build,
        groups: groups ?? c.groups,
        order: order,
        currencyCode: currency,
        seed: seed,
        now: AppClock.now(),
      );
      _error = null;
      _set(next);
    } on JarSplitException catch (e) {
      setState(() => _error = e.error);
    }
  }

  void _changeCurrency(String code) {
    final JarCard c = _card!;
    if (c.build == JarBuild.fromTarget) {
      _resplit(currency: code, target: _typedTarget(code) ?? c.targetIn(code));
      return;
    }
    // The same numbers in the new currency (only decimals can differ).
    _regroup(currency: code, groups: <JarGroup>[
      for (final JarGroup g in c.groups)
        g.copyWith(valueMinor: c.amountIn(g.valueMinor, code)),
    ]);
  }

  void _changeBuild(JarBuild build) {
    final JarCard c = _card!;
    if (build == c.build) return;
    switch (build) {
      case JarBuild.fromTarget:
        _target.text = '${c.targetMinor ~/ c.currency.minorPerUnit}';
        _resplit(target: c.targetMinor, count: c.count);
      case JarBuild.perJar:
        _regroup(build: build, groups: <JarGroup>[
          JarGroup(
              c.groups.length == 1
                  ? c.groups.first.valueMinor
                  : _suggestedValue(c.currencyCode, c.average.minorUnits),
              c.count),
        ]);
      case JarBuild.mix:
        final int v = _suggestedValue(c.currencyCode, c.average.minorUnits);
        _regroup(
            build: build,
            groups: c.groups.isNotEmpty
                ? c.groups
                : <JarGroup>[JarGroup(v, c.count)]);
    }
  }

  /// Asks for a whole number; null when cancelled or empty.
  Future<int?> _askNumber(String title, {int? initial, String? suffix}) async {
    final AppLocalizations l = AppLocalizations.of(context);
    final TextEditingController field =
        TextEditingController(text: initial == null ? '' : '$initial');
    final int? out = await showDialog<int>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: field,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[
            const LatinDigitsFormatter(),
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(12),
          ],
          decoration: InputDecoration(suffixText: suffix),
          onSubmitted: (String v) => Navigator.of(ctx).pop(int.tryParse(v)),
        ),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l.cancel)),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(int.tryParse(field.text)),
              child: Text(l.save)),
        ],
      ),
    );
    field.dispose();
    return (out == null || out <= 0) ? null : out;
  }

  /// A long-press on a jar: change its amount (the target follows).
  Future<void> _editJar(int i) async {
    final AppLocalizations l = AppLocalizations.of(context);
    final JarCard c = _card!;
    final int per = c.currency.minorPerUnit;
    final int? units = await _askNumber(l.jarEditJar(i + 1),
        initial: c.jars[i] ~/ per, suffix: c.currencyCode);
    if (units == null || !mounted) return;
    HapticFeedback.selectionClick();
    final JarCard next = _card!.withJar(i, units * per, AppClock.now());
    setState(() => _card = next);
    if (_stored) await _actions.save(next);
  }

  /// One-tap values of the card's currency, plus "other".
  Widget _valueChips(JarCard card, int? selectedMinor,
      ValueChanged<int> onPick, {required String otherLabel}) {
    final int per = card.currency.minorPerUnit;
    final List<int> d = JarDenominations.of(card.currencyCode);
    final bool custom =
        selectedMinor != null && !d.any((int v) => v * per == selectedMinor);
    return Wrap(
      spacing: DsSpacing.sm,
      runSpacing: DsSpacing.sm,
      children: <Widget>[
        for (final int v in d)
          ChoiceChip(
            label: Text(JarMoney.plain(Money(v * per, card.currencyCode))),
            selected: selectedMinor == v * per,
            onSelected: (_) => onPick(v * per),
          ),
        ChoiceChip(
          avatar: const Icon(Icons.edit_rounded, size: 16),
          label: Text(custom
              ? JarMoney.plain(Money(selectedMinor, card.currencyCode))
              : otherLabel),
          selected: custom,
          onSelected: (_) async {
            final int? units = await _askNumber(otherLabel,
                initial: selectedMinor == null ? null : selectedMinor ~/ per,
                suffix: card.currencyCode);
            if (units != null) onPick(units * per);
          },
        ),
      ],
    );
  }

  /// "Same value in every jar": the value, then how many jars.
  List<Widget> _perJarControls(AppLocalizations l, JarCard card) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final JarGroup g = card.groups.isEmpty
        ? JarGroup(_suggestedValue(card.currencyCode, card.average.minorUnits),
            card.count)
        : card.groups.first;
    void set({int? value, int? count}) => _regroup(groups: <JarGroup>[
          g.copyWith(valueMinor: value, count: count),
        ]);
    return <Widget>[
      _label(l.jarJarValue),
      _valueChips(card, g.valueMinor, (int v) => set(value: v),
          otherLabel: l.jarCustom),
      _label(l.jarCount),
      Wrap(
        spacing: DsSpacing.sm,
        runSpacing: DsSpacing.sm,
        children: <Widget>[
          for (final int n in JarAllocator.presets)
            ChoiceChip(
              label: Text('$n'),
              selected: g.count == n,
              onSelected: (_) => set(count: n),
            ),
          ChoiceChip(
            avatar: const Icon(Icons.edit_rounded, size: 16),
            label: Text(JarAllocator.presets.contains(g.count)
                ? l.jarCustom
                : '${g.count}'),
            selected: !JarAllocator.presets.contains(g.count),
            onSelected: (_) async {
              final int? n = await _askNumber(l.jarCount, initial: g.count);
              if (n != null) set(count: n);
            },
          ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.only(top: DsSpacing.md),
        child: Text(
          '${l.jarJars(g.count)} × ${JarMoney.withSymbol(Money(g.valueMinor, card.currencyCode))}'
          ' = ${JarMoney.withSymbol(Money(g.totalMinor, card.currencyCode))}',
          style: t.titleSmall
              ?.copyWith(fontWeight: FontWeight.w800, color: c.brand),
        ),
      ),
    ];
  }

  /// "Free mix": lines of value × number of jars, added together.
  List<Widget> _mixControls(AppLocalizations l, JarCard card) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final List<JarGroup> groups = card.groups;
    final int per = card.currency.minorPerUnit;

    void replace(int i, JarGroup? g) {
      final List<JarGroup> next = List<JarGroup>.of(groups);
      if (g == null || g.count <= 0) {
        next.removeAt(i);
      } else {
        next[i] = g;
      }
      _regroup(groups: next);
    }

    void add(int valueMinor) {
      final int at =
          groups.indexWhere((JarGroup g) => g.valueMinor == valueMinor);
      if (at >= 0) {
        replace(at, groups[at].copyWith(count: groups[at].count + 5));
      } else {
        _regroup(groups: <JarGroup>[...groups, JarGroup(valueMinor, 5)]
          ..sort((JarGroup a, JarGroup b) =>
              a.valueMinor.compareTo(b.valueMinor)));
      }
    }

    return <Widget>[
      _label(l.jarBuildMix),
      for (int i = 0; i < groups.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: DsSpacing.sm),
          child: Row(
            children: <Widget>[
              ActionChip(
                label: Text(JarMoney.withSymbol(
                    Money(groups[i].valueMinor, card.currencyCode))),
                onPressed: () async {
                  final int? units = await _askNumber(l.jarJarValue,
                      initial: groups[i].valueMinor ~/ per,
                      suffix: card.currencyCode);
                  if (units != null) {
                    replace(i, groups[i].copyWith(valueMinor: units * per));
                  }
                },
              ),
              const SizedBox(width: DsSpacing.xs),
              const Text('×'),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.remove_circle_outline_rounded),
                onPressed: () => replace(
                    i, groups[i].copyWith(count: groups[i].count - 1)),
              ),
              InkWell(
                onTap: () async {
                  final int? n =
                      await _askNumber(l.jarCount, initial: groups[i].count);
                  if (n != null) replace(i, groups[i].copyWith(count: n));
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text('${groups[i].count}',
                      style: t.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add_circle_outline_rounded),
                onPressed: () => replace(
                    i, groups[i].copyWith(count: groups[i].count + 1)),
              ),
              const Spacer(),
              IconButton(
                tooltip: l.delete,
                icon: Icon(Icons.close_rounded, color: c.textMuted),
                onPressed: groups.length > 1 ? () => replace(i, null) : null,
              ),
            ],
          ),
        ),
      Text(l.jarAddValue, style: t.labelLarge),
      const SizedBox(height: DsSpacing.sm),
      _valueChips(card, null, add, otherLabel: l.jarCustom),
      const SizedBox(height: DsSpacing.md),
      Text(
        '${l.jarJars(JarGroups.countOf(groups))} = '
        '${JarMoney.withSymbol(Money(JarGroups.totalOf(groups), card.currencyCode))}',
        style:
            t.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: c.brand),
      ),
      _label(l.jarOrder),
      SegmentedButton<JarOrder>(
        segments: <ButtonSegment<JarOrder>>[
          ButtonSegment<JarOrder>(
              value: JarOrder.ascending, label: Text(l.jarOrderAsc)),
          ButtonSegment<JarOrder>(
              value: JarOrder.mixed, label: Text(l.jarOrderMixed)),
        ],
        selected: <JarOrder>{card.order},
        onSelectionChanged: (Set<JarOrder> v) => _regroup(order: v.first),
      ),
      if (card.order == JarOrder.mixed)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => _regroup(seed: JarCardActions.newSeed()),
            icon: const Icon(Icons.shuffle_rounded, size: 18),
            label: Text(l.jarShuffle),
          ),
        ),
    ];
  }

  /// The fields of wizard [step] (0 use, 1 money, 2 look, 3 details).
  Widget _settings(AppLocalizations l, JarCard card, int step) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final bool locked = _locked;

    Widget label(String text, {int? step}) => _label(text, step: step);

    final String errorText = switch (_error) {
      JarSplitError.noTarget => l.jarErrNoTarget,
      JarSplitError.badCount =>
        l.jarErrCount(JarAllocator.minCount, JarAllocator.maxCount),
      JarSplitError.tooSmall => l.jarErrTooSmall,
      null => '',
    };

    final List<String> others = <String>[
      for (final Currency x in Currencies.all)
        if (!_featured.contains(x.code)) x.code,
    ];

    return GlassCard(
      padding: const EdgeInsets.all(DsSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ...switch (step) {
            0 => <Widget>[
          // How the card is followed: with a pen on paper, or here.
          Text(l.jarUse,
              style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: DsSpacing.sm),
          SegmentedButton<bool>(
            segments: <ButtonSegment<bool>>[
              ButtonSegment<bool>(
                  value: true,
                  icon: const Icon(Icons.edit_note_rounded),
                  label: Text(l.jarUsePen)),
              ButtonSegment<bool>(
                  value: false,
                  icon: const Icon(Icons.phone_iphone_rounded),
                  label: Text(l.jarUseApp)),
            ],
            selected: <bool>{card.pen},
            onSelectionChanged: (Set<bool> v) => _set(
                card.copyWith(pen: v.first, updatedAt: AppClock.now())),
          ),
          const SizedBox(height: DsSpacing.xs),
          Text(card.pen ? l.jarUsePenHint : l.jarUseAppHint,
              style: t.bodySmall?.copyWith(color: c.textMuted)),
          const SizedBox(height: DsSpacing.lg),
          TextField(
            controller: _name,
            maxLength: 40,
            decoration: InputDecoration(
              labelText: l.jarName,
              hintText: jarTitleOf(
                  lookupAppLocalizations(Locale(
                      jarCardLang(card, appLangOf(context)).code)),
                  card.copyWith(name: ''),
                  jarCardLang(card, appLangOf(context))),
              helperText: l.jarNameHint,
              counterText: '',
            ),
            onChanged: (String v) => _set(
                card.copyWith(name: v.trim(), updatedAt: AppClock.now())),
          ),
            ],
            1 => <Widget>[
          if (locked) ...<Widget>[
            const SizedBox(height: DsSpacing.lg),
            Container(
              padding: const EdgeInsets.all(DsSpacing.md),
              decoration: BoxDecoration(
                color: c.warning.withValues(alpha: 0.1),
                borderRadius: DsRadius.brMd,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l.jarLockedNotice, style: t.bodySmall),
                  const SizedBox(height: DsSpacing.sm),
                  DsButton(
                      label: l.jarUnlock,
                      icon: Icons.lock_open_rounded,
                      variant: DsButtonVariant.secondary,
                      onPressed: _unlock),
                ],
              ),
            ),
          ],
          IgnorePointer(
            ignoring: locked,
            child: Opacity(
              opacity: locked ? 0.45 : 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  label(l.jarCurrency),
                  Wrap(
                    spacing: DsSpacing.sm,
                    runSpacing: DsSpacing.sm,
                    children: <Widget>[
                      for (final String code in _featured)
                        ChoiceChip(
                          avatar: CurrencyFlag.code(code, width: 18),
                          label: Text(code),
                          selected: card.currencyCode == code,
                          onSelected: (_) => _changeCurrency(code),
                        ),
                      if (!_featured.contains(card.currencyCode))
                        ChoiceChip(
                          avatar: CurrencyFlag.code(card.currencyCode, width: 18),
                          label: Text(card.currencyCode),
                          selected: true,
                          onSelected: (_) {},
                        ),
                      PopupMenuButton<String>(
                        tooltip: l.jarMoreCurrencies,
                        onSelected: _changeCurrency,
                        itemBuilder: (BuildContext context) =>
                            <PopupMenuEntry<String>>[
                          for (final String code in others)
                            PopupMenuItem<String>(
                              value: code,
                              child: Row(children: <Widget>[
                                CurrencyFlag.code(code, width: 20),
                                const SizedBox(width: DsSpacing.sm),
                                Text(code),
                              ]),
                            ),
                        ],
                        child: Chip(
                          avatar: const Icon(Icons.public_rounded, size: 18),
                          label: Text(l.jarMoreCurrencies),
                        ),
                      ),
                    ],
                  ),
                  label(l.jarBuild),
                  SegmentedButton<JarBuild>(
                    showSelectedIcon: false,
                    segments: <ButtonSegment<JarBuild>>[
                      ButtonSegment<JarBuild>(
                          value: JarBuild.fromTarget,
                          label: Text(l.jarBuildTarget)),
                      ButtonSegment<JarBuild>(
                          value: JarBuild.perJar,
                          label: Text(l.jarBuildPerJar)),
                      ButtonSegment<JarBuild>(
                          value: JarBuild.mix, label: Text(l.jarBuildMix)),
                    ],
                    selected: <JarBuild>{card.build},
                    onSelectionChanged: (Set<JarBuild> v) =>
                        _changeBuild(v.first),
                  ),
                  if (card.build == JarBuild.fromTarget) ...<Widget>[
                    label(l.jarTarget),
                    TextField(
                      controller: _target,
                      keyboardType: TextInputType.number,
                      inputFormatters: <TextInputFormatter>[
                        const LatinDigitsFormatter(),
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(13),
                      ],
                      decoration: InputDecoration(
                        suffixText: card.currencyCode,
                        helperText: JarMoney.withSymbol(card.target),
                      ),
                      onChanged: (_) {
                        final int? minor = _typedTarget(card.currencyCode);
                        if (minor == null || minor <= 0) {
                          setState(() => _error = JarSplitError.noTarget);
                        } else {
                          _resplit(target: minor);
                        }
                      },
                    ),
                    label(l.jarCount),
                    Wrap(
                      spacing: DsSpacing.sm,
                      runSpacing: DsSpacing.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        for (final int n in JarAllocator.presets)
                          ChoiceChip(
                            label: Text('$n'),
                            selected: card.count == n && _custom.text.isEmpty,
                            onSelected: (_) {
                              _custom.clear();
                              _resplit(count: n);
                            },
                          ),
                        SizedBox(
                          width: 110,
                          child: TextField(
                            controller: _custom,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              const LatinDigitsFormatter(),
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(3),
                            ],
                            decoration: InputDecoration(
                                isDense: true, labelText: l.jarCustom),
                            onChanged: (String v) {
                              final int? n = int.tryParse(v);
                              if (n == null) return;
                              _resplit(count: n);
                            },
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: DsSpacing.xs),
                      child: Text(
                          l.jarCountRange(
                              JarAllocator.minCount, JarAllocator.maxCount),
                          style: t.labelSmall?.copyWith(color: c.textMuted)),
                    ),
                    label(l.jarSplit),
                    SegmentedButton<JarSplit>(
                      segments: <ButtonSegment<JarSplit>>[
                        ButtonSegment<JarSplit>(
                            value: JarSplit.equal, label: Text(l.jarSplitEqual)),
                        ButtonSegment<JarSplit>(
                            value: JarSplit.varied, label: Text(l.jarSplitVaried)),
                      ],
                      selected: <JarSplit>{card.split},
                      onSelectionChanged: (Set<JarSplit> s) =>
                          _resplit(split: s.first),
                    ),
                    if (card.split == JarSplit.varied)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: () =>
                              _resplit(seed: JarCardActions.newSeed()),
                          icon: const Icon(Icons.shuffle_rounded, size: 18),
                          label: Text(l.jarShuffle),
                        ),
                      ),
                  ] else if (card.build == JarBuild.perJar)
                    ..._perJarControls(l, card)
                  else
                    ..._mixControls(l, card),
                ],
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: DsSpacing.md),
              child: Text(errorText,
                  style: t.bodySmall?.copyWith(color: c.expense)),
            ),
            ],
            2 => <Widget>[
          label(l.jarTheme),
          Wrap(
            spacing: DsSpacing.sm,
            runSpacing: DsSpacing.sm,
            children: <Widget>[
              for (final JarTheme th in JarThemes.all)
                ChoiceChip(
                  avatar: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(th.header == th.page ? th.accent : th.header),
                      border: Border.all(color: Color(th.jarBorder)),
                    ),
                  ),
                  label: Text(jarThemeName(l, th.id)),
                  selected: card.themeId == th.id,
                  onSelected: (_) => _set(card.copyWith(
                      themeId: th.id, updatedAt: AppClock.now())),
                ),
            ],
          ),
          label(l.jarShape),
          Wrap(
            spacing: DsSpacing.sm,
            runSpacing: DsSpacing.sm,
            children: <Widget>[
              for (final JarCellShape sh in JarCellShape.values)
                ChoiceChip(
                  avatar: SizedBox(
                    width: 20,
                    height: 19,
                    child: CustomPaint(
                      painter: PiecesPainter(
                          CellArt.body(sh),
                          (InkRole r) => Color(CellInk.of(
                              JarThemes.resolve(card.themeId, card.accent),
                              r,
                              sh,
                              done: false))),
                    ),
                  ),
                  label: Text(_shapeName(l, sh)),
                  selected: card.cellShape == sh,
                  onSelected: (_) => _set(
                      card.copyWith(shape: sh, updatedAt: AppClock.now())),
                ),
            ],
          ),
          const SizedBox(height: DsSpacing.md),
          Text(l.jarAccent, style: t.labelLarge),
          const SizedBox(height: DsSpacing.sm),
          Wrap(
            spacing: DsSpacing.sm,
            runSpacing: DsSpacing.sm,
            children: <Widget>[
              _Swatch(
                colour: Color(JarThemes.byId(card.themeId).header),
                selected: card.accent == null,
                tooltip: l.jarAccentAuto,
                auto: true,
                onTap: () => _set(card.copyWith(
                    clearAccent: true, updatedAt: AppClock.now())),
              ),
              for (final int a in JarThemes.accents)
                _Swatch(
                  colour: Color(a),
                  selected: card.accent == a,
                  onTap: () => _set(
                      card.copyWith(accent: a, updatedAt: AppClock.now())),
                ),
            ],
          ),
          const SizedBox(height: DsSpacing.sm),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: card.decor,
            title: Text(l.jarShowDecor),
            onChanged: (bool v) =>
                _set(card.copyWith(decor: v, updatedAt: AppClock.now())),
          ),
            ],
            _ => <Widget>[
          label(l.jarGoal),
          Wrap(
            spacing: DsSpacing.sm,
            runSpacing: DsSpacing.sm,
            children: <Widget>[
              for (final JarGoal g in JarGoal.values)
                if (!g.islamic || IslamicFeatures.enabled.value)
                  ChoiceChip(
                    avatar: g == JarGoal.none
                        ? null
                        : SizedBox(
                            width: 18,
                            height: 18,
                            child: CustomPaint(
                              painter: PiecesPainter(
                                  g.art,
                                  (InkRole r) => goalInk(r,
                                      main: c.brand,
                                      gold: const Color(CellInk.coinGold))),
                            ),
                          ),
                    label: Text(jarGoalName(l, g)),
                    selected: card.goal == g,
                    onSelected: (_) => _set(
                        card.copyWith(goal: g, updatedAt: AppClock.now())),
                  ),
            ],
          ),
          // Not in the list: the user writes it.
          if (card.goal == JarGoal.other)
            Padding(
              padding: const EdgeInsets.only(top: DsSpacing.md),
              child: TextField(
                controller: _goalText,
                maxLength: 30,
                decoration: InputDecoration(
                  labelText: l.jarGoalHint,
                  prefixIcon: const Icon(Icons.flag_rounded),
                  counterText: '',
                ),
                onChanged: (String v) => _set(card.copyWith(
                    goalText: v.trim(), updatedAt: AppClock.now())),
              ),
            ),
          const SizedBox(height: DsSpacing.lg),
          DropdownButtonFormField<String>(
            initialValue: jarCardLang(card, appLangOf(context)).code,
            decoration: InputDecoration(
                labelText: l.jarCardLanguage,
                prefixIcon: const Icon(Icons.translate_rounded)),
            items: <DropdownMenuItem<String>>[
              for (final AppLang x in jarCardLanguages())
                DropdownMenuItem<String>(
                    value: x.code, child: Text(x.nativeName)),
            ],
            onChanged: (String? code) {
              if (code == null) return;
              _set(card.copyWith(lang: code, updatedAt: AppClock.now()));
            },
          ),
          const SizedBox(height: DsSpacing.lg),
          TextField(
            controller: _owner,
            maxLength: 40,
            decoration: InputDecoration(labelText: l.jarOwner, counterText: ''),
            onChanged: (String v) =>
                _set(card.copyWith(owner: v.trim(), updatedAt: AppClock.now())),
          ),
          const SizedBox(height: DsSpacing.md),
          TextField(
            controller: _note,
            maxLength: 80,
            decoration: InputDecoration(labelText: l.jarNote, counterText: ''),
            onChanged: (String v) =>
                _set(card.copyWith(note: v.trim(), updatedAt: AppClock.now())),
          ),
            ],
          },
        ],
      ),
    );
  }
}

/// The figures of the challenge, live.
class _Summary extends StatelessWidget {
  const _Summary({required this.card});
  final JarCard card;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final int allocated = card.jars.fold<int>(0, (int a, int b) => a + b);
    final List<(String, String, Color?)> items = <(String, String, Color?)>[
      (l.jarTarget, JarMoney.withSymbol(card.target), null),
      (l.jarCount, '${card.count}', null),
      (l.jarAverage, JarMoney.withSymbol(card.average), null),
      (l.jarCurrency, '${card.currencyCode} · ${card.currency.symbol}', null),
      (l.jarAllocated, JarMoney.withSymbol(Money(allocated, card.currencyCode)),
          null),
      (l.jarSaved, JarMoney.withSymbol(card.saved), c.income),
      (l.jarRemaining, JarMoney.withSymbol(card.remaining), c.expense),
    ];
    return GlassCard(
      padding: const EdgeInsets.all(DsSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l.jarSummary,
              style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: DsSpacing.md),
          Wrap(
            spacing: DsSpacing.xl,
            runSpacing: DsSpacing.md,
            children: <Widget>[
              for (final (String k, String v, Color? tone) in items)
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(k, style: t.labelSmall?.copyWith(color: c.textMuted)),
                      const SizedBox(height: 2),
                      Text(v,
                          style: t.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800, color: tone)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: DsSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: card.progress.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: c.surfaceMuted,
              color: c.saving,
            ),
          ),
          const SizedBox(height: DsSpacing.xs),
          Text(
              card.complete
                  ? l.jarComplete
                  : l.jarProgress(JarMoney.percent(card.progress)),
              style: t.labelMedium?.copyWith(
                  color: card.complete ? c.income : c.textMuted,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// Big jars for ticking off on a phone: the card's own look, tile size
/// suited to a finger.
class _Tracker extends StatelessWidget {
  const _Tracker(
      {required this.card, required this.onToggle, required this.onEdit});
  final JarCard card;
  final ValueChanged<int> onToggle;
  final ValueChanged<int> onEdit;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final JarTheme theme = JarThemes.resolve(card.themeId, card.accent);
    return GlassCard(
      padding: const EdgeInsets.all(DsSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('${l.jarTapHint} ${l.jarLongPressHint}',
              style: t.bodySmall?.copyWith(color: c.textMuted)),
          const SizedBox(height: DsSpacing.md),
          Container(
            padding: const EdgeInsets.all(DsSpacing.md),
            decoration: BoxDecoration(
              color: Color(theme.page),
              borderRadius: DsRadius.brLg,
            ),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) {
                final int cols = JarLayout.columnsFor(card.count, box.maxWidth);
                const double gap = 6;
                final double w = (box.maxWidth - gap * (cols - 1)) / cols - 0.05;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: <Widget>[
                    for (int i = 0; i < card.count; i++)
                      SizedBox(
                        width: w,
                        height: w * JarLayout.jarAspect,
                        child: JarTile(
                          number: i + 1,
                          amount: JarMoney.jar(card, i),
                          symbol: card.currency.symbol,
                          done: card.done.contains(i),
                          theme: theme,
                          shape: card.cellShape,
                          decor: card.decor,
                          onTap: () => onToggle(i),
                          onLongPress: () => onEdit(i),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ExportPanel extends StatelessWidget {
  const _ExportPanel({
    required this.card,
    required this.busy,
    required this.onPaper,
    required this.onLandscape,
    required this.onJarMm,
    required this.onLayout,
    required this.onPrint,
    required this.onShare,
  });

  final JarCard card;
  final bool busy;
  final ValueChanged<JarPaper> onPaper;
  final ValueChanged<bool> onLandscape;
  final ValueChanged<int?> onJarMm;
  final ValueChanged<PrintSetup> onLayout;
  final VoidCallback onPrint;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    return GlassCard(
      padding: const EdgeInsets.all(DsSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l.jarSize,
              style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: DsSpacing.sm),
          Wrap(
            spacing: DsSpacing.sm,
            runSpacing: DsSpacing.sm,
            children: <Widget>[
              for (final int mm in JarCard.jarSizesMm)
                Tooltip(
                  message: JarCardPdf.sizeFits(card, mm) ? '' : l.jarTooBig,
                  child: ChoiceChip(
                    label: Text(l.jarSizeCm(_cm(mm / 10))),
                    selected: card.jarMm == mm,
                    // Bigger than an A3 sheet with these many jars: off.
                    onSelected: JarCardPdf.sizeFits(card, mm)
                        ? (_) => onJarMm(mm)
                        : null,
                  ),
                ),
              ChoiceChip(
                avatar: const Icon(Icons.description_outlined, size: 16),
                label: Text(l.jarFullPage),
                selected: card.jarMm == null,
                onSelected: (_) => onJarMm(null),
              ),
            ],
          ),
          const SizedBox(height: DsSpacing.sm),
          if (card.jarMm != null) ...<Widget>[
            Builder(builder: (BuildContext context) {
              final JarPageMetrics m = JarCardPdf.metricsOf(card);
              const double ptCm = 72 / 2.54;
              return Text(
                '${l.jarCardSize(_cm(m.widthPt / ptCm), _cm(m.heightPt / ptCm))}'
                '${JarCardPdf.tiles(card) ? '\n${l.jarPrintActual}' : ''}',
                style: t.bodySmall?.copyWith(color: context.dsColors.textMuted),
              );
            }),
            const SizedBox(height: DsSpacing.md),
            Text(l.printFit,
                style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: DsSpacing.sm),
            Wrap(
              spacing: DsSpacing.sm,
              runSpacing: DsSpacing.sm,
              children: <Widget>[
                for (final (PrintFit f, String label, IconData icon)
                    in <(PrintFit, String, IconData)>[
                  (PrintFit.original, l.printFitOriginal,
                      Icons.straighten_rounded),
                  (PrintFit.fitPage, l.printFitPage, Icons.fit_screen_rounded),
                  (PrintFit.custom, l.printFitCustom, Icons.tune_rounded),
                ])
                  ChoiceChip(
                    avatar: Icon(icon, size: 16),
                    label: Text(label),
                    selected: card.layout.fit == f,
                    onSelected: (_) => onLayout(_withFit(card, f)),
                  ),
              ],
            ),
            if (card.layout.fit == PrintFit.fitPage)
              Padding(
                padding: const EdgeInsets.only(top: DsSpacing.xs),
                child: Text(l.printFitPageHint,
                    style: t.bodySmall
                        ?.copyWith(color: context.dsColors.textMuted)),
              ),
            if (card.layout.fit == PrintFit.custom)
              Builder(builder: (BuildContext context) {
                final int max = JarCardPdf.maxScalePct(card)
                    .clamp(PrintSetup.minScale, PrintSetup.maxScale);
                final int now =
                    card.layout.scalePct.clamp(PrintSetup.minScale, max);
                return Row(
                  children: <Widget>[
                    Expanded(
                      child: Slider(
                        min: PrintSetup.minScale.toDouble(),
                        max: max.toDouble(),
                        divisions: max > PrintSetup.minScale
                            ? (max - PrintSetup.minScale) ~/ 5 + 1
                            : null,
                        value: now.toDouble(),
                        label: '$now %',
                        onChanged: max > PrintSetup.minScale
                            ? (double v) => onLayout(
                                card.layout.copyWith(scalePct: v.round()))
                            : null,
                      ),
                    ),
                    SizedBox(
                      width: 56,
                      child: Text('$now %',
                          textAlign: TextAlign.end,
                          style: t.labelLarge
                              ?.copyWith(fontWeight: FontWeight.w700)),
                    ),
                  ],
                );
              }),
          ],
          const SizedBox(height: DsSpacing.md),
          Text(l.jarPaper,
              style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: DsSpacing.sm),
          Wrap(
            spacing: DsSpacing.sm,
            runSpacing: DsSpacing.sm,
            children: <Widget>[
              for (final JarPaper p in JarPaper.values)
                  Tooltip(
                    message: JarCardPdf.fits(card, p) ? '' : l.jarTooBig,
                    child: ChoiceChip(
                      label: Text(p.label),
                      selected: card.paper == p,
                      // The card doesn't fit this paper: off.
                      onSelected:
                          JarCardPdf.fits(card, p) ? (_) => onPaper(p) : null,
                    ),
                  ),
            ],
          ),
          if (JarCardPdf.tiles(card) && JarCardPdf.fits(card, card.paper))
            Padding(
              padding: const EdgeInsets.only(top: DsSpacing.xs),
              child: Builder(builder: (BuildContext context) {
                final (int cols, int rows) = JarCardPdf.copiesOn(
                    JarCardPdf.formatOf(card), JarCardPdf.metricsOf(card));
                return Text(l.jarCopiesOnSheet(cols * rows),
                    style: t.bodySmall
                        ?.copyWith(color: context.dsColors.textMuted));
              }),
            ),
          if (!JarCardPdf.tiles(card)) ...<Widget>[
            const SizedBox(height: DsSpacing.sm),
            SegmentedButton<bool>(
              segments: <ButtonSegment<bool>>[
                ButtonSegment<bool>(
                    value: false,
                    icon: const Icon(Icons.crop_portrait_rounded),
                    label: Text(l.jarPortrait)),
                ButtonSegment<bool>(
                    value: true,
                    icon: const Icon(Icons.crop_landscape_rounded),
                    label: Text(l.jarLandscape)),
              ],
              selected: <bool>{card.landscape},
              onSelectionChanged: (Set<bool> s) => onLandscape(s.first),
            ),
            const SizedBox(height: DsSpacing.md),
            Text(l.printMargins,
                style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: DsSpacing.sm),
            Wrap(
              spacing: DsSpacing.sm,
              runSpacing: DsSpacing.sm,
              children: <Widget>[
                for (final int mm in PrintSetup.margins)
                  ChoiceChip(
                    label: Text(mm == 0 ? l.printMarginNone : '$mm mm'),
                    selected: card.layout.marginMm == mm,
                    onSelected: (_) => onLayout(_fitScale(
                        card, card.layout.copyWith(marginMm: mm))),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: DsSpacing.xs),
              child: Text(l.printMarginsHint,
                  style:
                      t.bodySmall?.copyWith(color: context.dsColors.textMuted)),
            ),
          ],
          const SizedBox(height: DsSpacing.lg),
          Wrap(
            spacing: DsSpacing.md,
            runSpacing: DsSpacing.sm,
            children: <Widget>[
              DsButton(
                label: l.jarPreviewSheet,
                icon: Icons.preview_rounded,
                onPressed: busy ? null : onPrint,
              ),
              if (busy)
                const Padding(
                  padding: EdgeInsets.all(DsSpacing.sm),
                  child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A colour to pick; [auto] is the template's own.
class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.colour,
    required this.selected,
    required this.onTap,
    this.tooltip,
    this.auto = false,
  });

  final Color colour;
  final bool selected;
  final VoidCallback onTap;
  final String? tooltip;
  final bool auto;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final Widget dot = InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 34,
        height: 34,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
              color: selected ? c.textPrimary : Colors.transparent, width: 2),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, color: colour),
          child: auto
              ? const Icon(Icons.auto_awesome_rounded,
                  size: 14, color: Colors.white)
              : selected
                  ? const Icon(Icons.check_rounded,
                      size: 16, color: Colors.white)
                  : null,
        ),
      ),
    );
    return tooltip == null ? dot : Tooltip(message: tooltip!, child: dot);
  }
}

/// A length in centimetres with one decimal when needed ("1", "1.5", "12.3").
/// [c]'s print settings with fit [f]; a custom scale starts at 100 % or
/// the biggest that fits.
PrintSetup _withFit(JarCard c, PrintFit f) =>
    _fitScale(c, c.layout.copyWith(fit: f));

/// [s] with its custom scale lowered to what fits the sheet.
PrintSetup _fitScale(JarCard c, PrintSetup s) {
  if (s.fit != PrintFit.custom) return s;
  final int max = JarCardPdf.maxScalePct(c.copyWith(layout: s))
      .clamp(PrintSetup.minScale, PrintSetup.maxScale);
  return s.copyWith(scalePct: s.scalePct > max ? max : s.scalePct);
}

String _cm(double v) {
  final double r = (v * 10).round() / 10;
  return r == r.roundToDouble() ? '${r.round()}' : r.toStringAsFixed(1);
}

String _shapeName(AppLocalizations l, JarCellShape s) => switch (s) {
      JarCellShape.jar => l.jarShapeJar,
      JarCellShape.owl => l.jarShapeOwl,
      JarCellShape.coin => l.jarShapeCoin,
      JarCellShape.heart => l.jarShapeHeart,
    };

String jarGoalName(AppLocalizations l, JarGoal g) => switch (g) {
      JarGoal.none => l.jarGoalNone,
      JarGoal.car => l.jarGoalCar,
      JarGoal.house => l.jarGoalHouse,
      JarGoal.travel => l.jarGoalTravel,
      JarGoal.wedding => l.jarGoalWedding,
      JarGoal.phone => l.jarGoalPhone,
      JarGoal.study => l.jarGoalStudy,
      JarGoal.gold => l.jarGoalGold,
      JarGoal.laptop => l.jarGoalLaptop,
      JarGoal.motorbike => l.jarGoalMotorbike,
      JarGoal.baby => l.jarGoalBaby,
      JarGoal.business => l.jarGoalBusiness,
      JarGoal.emergency => l.jarGoalEmergency,
      JarGoal.umrah => l.jarGoalUmrah,
      JarGoal.hajj => l.jarGoalHajj,
      JarGoal.adha => l.jarGoalAdha,
      JarGoal.other => l.jarGoalOther,
    };

/// The wizard's steps: numbered, the current one highlighted, done ones
/// ticked; any can be opened.
class _StepBar extends StatelessWidget {
  const _StepBar(
      {required this.step, required this.names, required this.onStep});
  final int step;
  final List<String> names;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < names.length; i++) ...<Widget>[
            if (i > 0)
              Container(
                width: 18,
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: i <= step ? c.brand : c.border,
              ),
            InkWell(
              borderRadius: DsRadius.brPill,
              onTap: () => onStep(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: DsSpacing.xs, vertical: DsSpacing.xs),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: i <= step ? c.brand : c.surfaceMuted,
                      child: i < step
                          ? Icon(Icons.check_rounded, size: 15, color: c.onBrand)
                          : Text('${i + 1}',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: i == step ? c.onBrand : c.textMuted)),
                    ),
                    if (i == step) ...<Widget>[
                      const SizedBox(width: 6),
                      Text(names[i],
                          style: t.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800, color: c.brand)),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// What the print preview hands on.
enum _Out { print, pdf, png, jpg }

/// Share the sheet as a file: to WhatsApp, email, Messenger, Facebook (a
/// picture), a printer's app… through the system share sheet (the app on
/// Android and iOS, the browser on a phone). Where a browser cannot share
/// files (most computers) the file is downloaded instead.
///
/// A picture takes a moment to draw at 300 DPI; it is shared with a second
/// tap once ready, because browsers only open the share sheet straight
/// after a tap.
class _ShareSheet extends StatefulWidget {
  const _ShareSheet({
    required this.pdf,
    required this.format,
    required this.dpi,
    required this.title,
    required this.fileName,
  });

  final Future<Uint8List> pdf;
  final PdfPageFormat format;
  final int dpi;
  final String title;
  final String Function(String ext) fileName;

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  /// Pictures drawn so far, by extension.
  final Map<String, Uint8List> _ready = <String, Uint8List>{};
  String? _drawing;

  static String _mime(String ext) => switch (ext) {
        'pdf' => 'application/pdf',
        'png' => 'image/png',
        _ => 'image/jpeg',
      };

  Future<void> _send(String ext, Uint8List data) async {
    final String name = widget.fileName(ext);
    final NativeShareResult r = await shareNatively(
      title: widget.title,
      pngBytes: data,
      filename: name,
      mime: _mime(ext),
    );
    if (r == NativeShareResult.unsupported) {
      await downloadBytes(filename: name, bytes: data, mime: _mime(ext));
    }
    if (mounted && r != NativeShareResult.cancelled) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _pick(String ext) async {
    final Uint8List? done = _ready[ext];
    if (done != null) return _send(ext, done);
    if (ext == 'pdf') {
      // Built when the preview opened: shared on this same tap.
      return _send(ext, await widget.pdf);
    }
    setState(() => _drawing = ext);
    try {
      final Uint8List pdf = await widget.pdf;
      final Uint8List data = ext == 'png'
          ? await JarCardExport.png(pdf, widget.format)
          : await JarCardExport.jpeg(pdf, widget.format);
      if (!mounted) return;
      setState(() => _ready[ext] = data);
    } catch (_) {
      if (mounted) AppNotify.error(AppLocalizations.of(context).jarPdfFailed);
    } finally {
      if (mounted) setState(() => _drawing = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    Widget tile(String ext, IconData icon, String label) {
      final bool ready = _ready.containsKey(ext);
      final bool drawing = _drawing == ext;
      return ListTile(
        leading: Icon(icon),
        title: Text(label),
        subtitle: ready ? Text(l.printFileReady) : null,
        trailing: drawing
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(ready ? Icons.send_rounded : Icons.share_rounded,
                color: ready ? Theme.of(context).colorScheme.primary : null),
        enabled: _drawing == null,
        onTap: () => _pick(ext),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: DsSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DsSpacing.lg),
              child: Text(l.printShareAs,
                  style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  DsSpacing.lg, DsSpacing.xs, DsSpacing.lg, DsSpacing.sm),
              child: Text(l.printShareHint,
                  style: t.bodySmall
                      ?.copyWith(color: context.dsColors.textMuted)),
            ),
            tile('pdf', Icons.picture_as_pdf_rounded, l.printPdf),
            tile('png', Icons.image_rounded, l.printPng(widget.dpi)),
            tile('jpg', Icons.photo_rounded, l.printJpeg(widget.dpi)),
          ],
        ),
      ),
    );
  }
}

