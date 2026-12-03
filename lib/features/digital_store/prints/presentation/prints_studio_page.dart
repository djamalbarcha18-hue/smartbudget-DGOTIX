import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/settings/islamic_features.dart';
import 'package:smartbudget/design_system/components/ds_back_button.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/backup/data/file_io.dart';
import 'package:smartbudget/features/digital_store/prints/data/print_export.dart';
import 'package:smartbudget/features/digital_store/prints/data/print_files.dart';
import 'package:smartbudget/features/digital_store/prints/data/sticker_svg.dart';
import 'package:smartbudget/features/digital_store/prints/data/print_pdf.dart';
import 'package:smartbudget/features/digital_store/prints/domain/print_design.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_cells.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';
import 'package:smartbudget/features/digital_store/savings_jars/presentation/jar_studio_page.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The words of a print in [lang].
PrintTexts printTextsOf(AppLang lang) {
  final AppLocalizations l = lookupAppLocalizations(Locale(lang.code));
  return PrintTexts(
    rtl: lang.rtl,
    tagline: l.jarTagline,
    promo: l.jarPromo,
    cutHint: l.stkCutHint,
    goalNames: <JarGoal, String>{
      for (final JarGoal g in JarGoal.values) g: jarGoalName(l, g),
    },
    envelopeNames: <Envelope, String>{
      Envelope.rent: l.stkEnvRent,
      Envelope.bills: l.stkEnvBills,
      Envelope.food: l.stkEnvFood,
      Envelope.transport: l.stkEnvTransport,
      Envelope.school: l.stkEnvSchool,
      Envelope.health: l.stkEnvHealth,
      Envelope.phone: l.stkEnvPhone,
      Envelope.gifts: l.stkEnvGifts,
      Envelope.emergency: l.stkEnvEmergency,
      Envelope.savings: l.stkEnvSavings,
    },
    amount: l.stkAmount,
    month: l.stkMonth,
    phrases: <String>[
      l.stkPhrase1,
      l.stkPhrase2,
      l.stkPhrase3,
      l.stkPhrase4,
      l.stkPhrase5,
      l.stkPhrase6,
    ],
    milestones: <String>[l.stkMile25, l.stkMile50, l.stkMile75, l.stkMile100],
    labelName: l.stkLabelName,
    labelClass: l.stkLabelClass,
    labelSubject: l.stkLabelSubject,
    myGoal: l.stkMyGoal,
  );
}

/// The note printed at the top of a sheet, in the print's language.
String printSheetNote(PrintDesign d, AppLang lang) {
  final AppLocalizations l = lookupAppLocalizations(Locale(lang.code));
  return switch (d.format) {
    PrintFormat.phone => l.stkPhoneHint,
    PrintFormat.mug => l.stkMugHint,
    _ => l.stkCutHint,
  };
}

String printFormatName(AppLocalizations l, PrintFormat f) => switch (f) {
      PrintFormat.stickers => l.stkFmtStickers,
      PrintFormat.labels => l.stkFmtLabels,
      PrintFormat.bookmarks => l.stkFmtBookmarks,
      PrintFormat.mug => l.stkFmtMug,
      PrintFormat.phone => l.stkFmtPhone,
    };

IconData _formatIcon(PrintFormat f) => switch (f) {
      PrintFormat.stickers => Icons.auto_awesome_mosaic_rounded,
      PrintFormat.labels => Icons.menu_book_rounded,
      PrintFormat.bookmarks => Icons.bookmark_rounded,
      PrintFormat.mug => Icons.coffee_rounded,
      PrintFormat.phone => Icons.smartphone_rounded,
    };

String _kindName(AppLocalizations l, StickerKind k) => switch (k) {
      StickerKind.owls => l.stkKindOwls,
      StickerKind.brand => l.stkKindBrand,
      StickerKind.goals => l.stkKindGoals,
      StickerKind.envelopes => l.stkKindEnvelopes,
      StickerKind.motivation => l.stkKindMotivation,
      StickerKind.milestones => l.stkKindMilestones,
    };

String _phoneName(AppLocalizations l, PhoneSize p) => switch (p) {
      PhoneSize.small => l.stkPhoneSmall,
      PhoneSize.medium => l.stkPhoneMedium,
      PhoneSize.large => l.stkPhoneLarge,
    };

/// Owl stickers and prints: choose what to print, see the sheet exactly as
/// it prints, then print or download it. Nothing is stored.
class PrintsStudioPage extends StatefulWidget {
  const PrintsStudioPage({super.key});

  @override
  State<PrintsStudioPage> createState() => _PrintsStudioPageState();
}

class _PrintsStudioPageState extends State<PrintsStudioPage> {
  PrintDesign _design = const PrintDesign();
  String? _lang;
  final TextEditingController _name = TextEditingController();
  Timer? _typing;

  /// Bumped on every change: the preview is redrawn for each version.
  int _version = 0;
  bool _busy = false;

  /// Every colour in the PNG and SVG packs.
  bool _allColours = false;
  Uint8List? _owl;

  /// The owl expressions, with and without the logo on the belly.
  Map<OwlPose, Uint8List> _posesLogo = const <OwlPose, Uint8List>{};
  Map<OwlPose, Uint8List> _posesPlain = const <OwlPose, Uint8List>{};

  @override
  void initState() {
    super.initState();
    PrintExport.owl().then((Uint8List? b) {
      if (mounted) setState(() => _owl = b);
    });
    PrintExport.poses(const PrintDesign()).then((Map<OwlPose, Uint8List> m) {
      if (mounted) setState(() => _posesLogo = m);
    });
    PrintExport.poses(const PrintDesign(owlLogo: false))
        .then((Map<OwlPose, Uint8List> m) {
      if (mounted) setState(() => _posesPlain = m);
    });
  }

  Map<OwlPose, Uint8List> _posesOf(PrintDesign d) =>
      d.owlLogo ? _posesLogo : _posesPlain;

  @override
  void dispose() {
    _typing?.cancel();
    _name.dispose();
    super.dispose();
  }

  AppLang _printLang(BuildContext context) {
    final List<AppLang> offered = jarCardLanguages();
    for (final AppLang x in offered) {
      if (x.code == _lang) return x;
    }
    final AppLang app = appLangOf(context);
    return app.pdfInEnglish ? AppLang.en : app;
  }

  void _set(PrintDesign d) => setState(() {
        _design = d;
        _version++;
      });

  PrintDesign _current() =>
      _design.copyWith(islamic: IslamicFeatures.enabled.value);

  Future<Uint8List> _bytes(AppLang lang) {
    final PrintDesign d = _current();
    return PrintExport.bytes(d, printTextsOf(lang), lang,
        sheetNote: printSheetNote(d, lang));
  }

  Future<void> _run(Future<void> Function(Uint8List) action) async {
    if (_busy) return;
    final AppLocalizations l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await action(await _bytes(_printLang(context)));
    } catch (_) {
      AppNotify.error(l.jarPdfFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Makes a file off the screen's frame and hands it to the browser.
  Future<void> _file(Future<void> Function() make) async {
    if (_busy) return;
    final AppLocalizations l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await make();
    } catch (_) {
      AppNotify.error(l.jarPdfFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _goodNotes(AppLang lang) => _file(() async {
        final PrintDesign d = _current();
        final AppLocalizations pl = lookupAppLocalizations(Locale(lang.code));
        final Uint8List bytes = await PrintExport.bytes(
            d, printTextsOf(lang), lang,
            sheetNote: pl.stkBookTitle, digital: true);
        await downloadBytes(
            filename: PrintExport.fileName(d, digital: true),
            bytes: bytes,
            mime: 'application/pdf');
      });

  Future<void> _zip(AppLang lang, {required bool png}) => _file(() async {
        final PrintDesign d = _current();
        final PrintTexts texts = printTextsOf(lang);
        final Uint8List bytes = png
            ? await PrintFiles.pngZip(d, texts, lang,
                allColours: _allColours,
                owlPng: _owl,
                qrSvg: PrintExport.qr(),
                poses: _posesOf(d))
            : PrintFiles.svgZip(d, texts, lang,
                allColours: _allColours,
                owlPng: _owl,
                qrSvg: PrintExport.qr(),
                poses: _posesOf(d));
        await downloadBytes(
            filename: PrintFiles.zipName(d, png ? 'png' : 'svg', _allColours),
            bytes: bytes,
            mime: 'application/zip');
      });

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLang lang = _printLang(context);
    final PrintDesign d = _current();
    final int pages =
        d.format == PrintFormat.mug ? 1 : PrintPdf.sheets(d).length;

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(
              top: DsSpacing.lg, bottom: DsSpacing.sm),
          child: Text(text,
              style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
        );

    final List<Widget> options = <Widget>[
      heading(l.stkFormat),
      Wrap(
        spacing: DsSpacing.sm,
        runSpacing: DsSpacing.sm,
        children: <Widget>[
          for (final PrintFormat f in PrintFormat.values)
            ChoiceChip(
              avatar: Icon(_formatIcon(f), size: 18),
              label: Text(printFormatName(l, f)),
              selected: d.format == f,
              onSelected: (_) => _set(_design.copyWith(format: f)),
            ),
        ],
      ),
      if (d.format == PrintFormat.stickers) ...<Widget>[
        heading(l.stkKinds),
        Wrap(
          spacing: DsSpacing.sm,
          runSpacing: DsSpacing.sm,
          children: <Widget>[
            for (final StickerKind k in StickerKind.values)
              FilterChip(
                label: Text(_kindName(l, k)),
                selected: d.kinds.contains(k),
                onSelected: (_) => _set(_design.toggle(k)),
              ),
          ],
        ),
        if (d.kinds.contains(StickerKind.owls))
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.stkOwlLogo),
            value: d.owlLogo,
            onChanged: (bool v) => _set(_design.copyWith(owlLogo: v)),
          ),
        heading(l.stkSize),
        Wrap(
          spacing: DsSpacing.sm,
          children: <Widget>[
            for (final int mm in PrintDesign.stickerSizes)
              ChoiceChip(
                label: Text(l.jarSizeCm('${mm ~/ 10}')),
                selected: d.stickerMm == mm,
                onSelected: (_) => _set(_design.copyWith(stickerMm: mm)),
              ),
          ],
        ),
      ],
      if (d.format == PrintFormat.phone) ...<Widget>[
        heading(l.stkPhoneSize),
        Wrap(
          spacing: DsSpacing.sm,
          children: <Widget>[
            for (final PhoneSize p in PhoneSize.values)
              ChoiceChip(
                label: Text(
                    '${_phoneName(l, p)} · ${(p.widthMm / 10).toStringAsFixed(1)} × ${(p.heightMm / 10).toStringAsFixed(1)}'),
                selected: d.phone == p,
                onSelected: (_) => _set(_design.copyWith(phone: p)),
              ),
          ],
        ),
      ],
      if (d.format != PrintFormat.stickers) ...<Widget>[
        heading(l.stkName),
        TextField(
          controller: _name,
          maxLength: 28,
          decoration: InputDecoration(
            hintText: l.stkName,
            prefixIcon: const Icon(Icons.badge_outlined),
          ),
          onChanged: (String v) {
            _typing?.cancel();
            _typing = Timer(const Duration(milliseconds: 450),
                () => _set(_design.copyWith(name: v)));
          },
        ),
      ],
      if (d.format == PrintFormat.mug ||
          d.format == PrintFormat.phone ||
          d.format == PrintFormat.bookmarks) ...<Widget>[
        heading(l.stkPhrase),
        DropdownButtonFormField<int>(
          key: ValueKey<String>('phrase-${lang.code}'),
          initialValue: d.phrase,
          isExpanded: true,
          items: <DropdownMenuItem<int>>[
            for (int i = 0; i < PrintDesign.phraseCount; i++)
              DropdownMenuItem<int>(
                value: i,
                child: Text(printTextsOf(lang).phrases[i],
                    overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (int? v) {
            if (v != null) _set(_design.copyWith(phrase: v));
          },
        ),
      ],
      if (d.format == PrintFormat.mug)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.stkMirror),
          value: d.mirror,
          onChanged: (bool v) => _set(_design.copyWith(mirror: v)),
        ),
      heading(l.jarTheme),
      Wrap(
        spacing: DsSpacing.sm,
        runSpacing: DsSpacing.sm,
        children: <Widget>[
          for (final JarTheme th in JarThemes.all)
            ChoiceChip(
              avatar: CircleAvatar(backgroundColor: Color(th.header)),
              label: Text(jarThemeName(l, th.id)),
              selected: d.themeId == th.id,
              onSelected: (_) => _set(_design.copyWith(themeId: th.id)),
            ),
        ],
      ),
      heading(l.stkLanguage),
      DropdownButtonFormField<String>(
        initialValue: lang.code,
        isExpanded: true,
        items: <DropdownMenuItem<String>>[
          for (final AppLang x in jarCardLanguages())
            DropdownMenuItem<String>(value: x.code, child: Text(x.nativeName)),
        ],
        onChanged: (String? v) => setState(() {
          _lang = v;
          _version++;
        }),
      ),
    ];

    final bool stickers = d.format == PrintFormat.stickers;
    final Widget printButtons = Row(
      children: <Widget>[
        Expanded(
          child: DsButton(
            label: l.jarPrintNow,
            icon: Icons.print_rounded,
            variant: DsButtonVariant.secondary,
            expand: true,
            onPressed: _busy
                ? null
                : () => _run((Uint8List b) => PrintExport.printNow(b, d)),
          ),
        ),
        const SizedBox(width: DsSpacing.md),
        Expanded(
          child: DsButton(
            label: l.jarShare,
            icon: Icons.download_rounded,
            expand: true,
            onPressed: _busy
                ? null
                : () => _run((Uint8List b) => PrintExport.share(b, d)),
          ),
        ),
      ],
    );

    Widget fileRow(IconData icon, String label, String sub, VoidCallback go) =>
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: c.brand.withValues(alpha: 0.12),
            child: Icon(icon, color: c.brand),
          ),
          title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(sub),
          trailing: const Icon(Icons.download_rounded),
          enabled: !_busy,
          onTap: go,
        );

    final int files = PrintFiles.count(d, _allColours);
    final Widget filesCard = GlassCard(
      padding: const EdgeInsets.all(DsSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l.stkFiles,
              style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: DsSpacing.sm),
          printButtons,
          const SizedBox(height: DsSpacing.sm),
          fileRow(Icons.menu_book_rounded, l.stkFileGoodnotes, 'PDF',
              () => _goodNotes(lang)),
          fileRow(Icons.image_rounded, l.stkFilePng,
              'ZIP · ${l.stkFilesCount(PrintFiles.pngCount(d, _allColours))} · 300 dpi',
              () => _zip(lang, png: true)),
          fileRow(Icons.draw_rounded, l.stkFileSvg,
              'ZIP · ${l.stkFilesCount(files)}', () => _zip(lang, png: false)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.stkAllColours),
            value: _allColours,
            onChanged: (bool v) => setState(() => _allColours = v),
          ),
          Text(l.stkFilesHint,
              style: t.bodySmall?.copyWith(color: c.textMuted)),
          if (_busy) ...<Widget>[
            const SizedBox(height: DsSpacing.sm),
            const LinearProgressIndicator(),
          ],
        ],
      ),
    );

    final Widget preview = stickers
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _StickerPreview(
                signature: '${d.kinds.map((StickerKind k) => k.name).join(',')}'
                    '|${d.stickerMm}|${d.themeId}|${d.islamic}|${lang.code}'
                    '|${_owl != null}|${d.owlLogo}|${_posesOf(d).length}',
                design: d,
                svg: StickerSvg(
                  texts: printTextsOf(lang),
                  theme: JarThemes.byId(d.themeId),
                  owlPng: _owl,
                  qrSvg: PrintExport.qr(),
                  poses: _posesOf(d),
                  fontFamily: PrintFiles.drawFont(lang),
                  physicalSize: false,
                ),
              ),
              const SizedBox(height: DsSpacing.lg),
              filesCard,
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                '${l.jarPreviewHint} · ${l.stkPages(pages)}',
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(color: c.textMuted),
              ),
              const SizedBox(height: DsSpacing.sm),
              SizedBox(
                height: 560,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: PdfPreview(
                    key: ValueKey<int>(_version),
                    build: (PdfPageFormat _) => _bytes(lang),
                    initialPageFormat: PrintPdf.formatOf(d),
                    useActions: false,
                    canChangePageFormat: false,
                    canChangeOrientation: false,
                    canDebug: false,
                    pdfFileName: PrintExport.fileName(d),
                  ),
                ),
              ),
              const SizedBox(height: DsSpacing.md),
              printButtons,
            ],
          );

    return LayoutBuilder(builder: (BuildContext context, BoxConstraints box) {
      final bool wide = box.maxWidth >= 960;
      final Widget settings = GlassCard(
        padding: const EdgeInsets.all(DsSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: options,
        ),
      );
      return SingleChildScrollView(
        padding: const EdgeInsets.all(DsSpacing.pageGutter),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1240),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const DsBackButton(fallbackRoute: '/store'),
                    const SizedBox(width: DsSpacing.sm),
                    Expanded(
                      child: Text(l.stkProductTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
                const SizedBox(height: DsSpacing.md),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SizedBox(width: 440, child: settings),
                      const SizedBox(width: DsSpacing.xl),
                      Expanded(child: preview),
                    ],
                  )
                else ...<Widget>[
                  settings,
                  const SizedBox(height: DsSpacing.xl),
                  preview,
                ],
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// The stickers drawn exactly as the PNG files are (the same SVGs, the same
/// drawing), about the size they print.
class _StickerPreview extends StatefulWidget {
  const _StickerPreview(
      {required this.design, required this.svg, required this.signature});
  final PrintDesign design;
  final StickerSvg svg;

  /// What the stickers depend on: redrawn only when it changes.
  final String signature;

  @override
  State<_StickerPreview> createState() => _StickerPreviewState();
}

class _StickerPreviewState extends State<_StickerPreview> {
  /// Logical pixels per millimetre, and the drawing's resolution.
  static const double _scale = 2.4;
  static const int _dpi = 160;

  late Future<List<(PrintPiece, Uint8List)>> _images = _draw();

  @override
  void didUpdateWidget(_StickerPreview old) {
    super.didUpdateWidget(old);
    if (old.signature != widget.signature) {
      _images = _draw();
    }
  }

  Future<List<(PrintPiece, Uint8List)>> _draw() async {
    final List<(PrintPiece, Uint8List)> out = <(PrintPiece, Uint8List)>[];
    for (final (String _, PrintPiece p) in StickerSvg.pieces(widget.design)) {
      out.add((
        p,
        await PrintFiles.toPng(widget.svg.of(p), p.w, p.h, dpi: _dpi),
      ));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Container(
      padding: const EdgeInsets.all(DsSpacing.lg),
      constraints: const BoxConstraints(minHeight: 200),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border),
      ),
      child: FutureBuilder<List<(PrintPiece, Uint8List)>>(
        future: _images,
        builder: (BuildContext context,
            AsyncSnapshot<List<(PrintPiece, Uint8List)>> snap) {
          final List<(PrintPiece, Uint8List)>? all = snap.data;
          if (all == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return Wrap(
            spacing: DsSpacing.md,
            runSpacing: DsSpacing.md,
            alignment: WrapAlignment.center,
            children: <Widget>[
              for (final (PrintPiece p, Uint8List png) in all)
                Image.memory(png,
                    width: p.w * _scale,
                    height: p.h * _scale,
                    gaplessPlayback: true),
            ],
          );
        },
      ),
    );
  }
}
