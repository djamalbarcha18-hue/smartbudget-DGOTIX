import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter/painting.dart' show Canvas;
import 'package:flutter_svg/flutter_svg.dart';

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/features/digital_store/prints/data/print_pdf.dart';
import 'package:smartbudget/features/digital_store/prints/data/sticker_svg.dart';
import 'package:smartbudget/features/digital_store/prints/domain/print_design.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';

/// The sticker files besides the PDF: editable SVGs and transparent PNGs,
/// one file per sticker, zipped; in one colour or in every colour.
abstract final class PrintFiles {
  /// PNGs are drawn at print resolution.
  static const int dpi = 300;

  /// The app's own font for [lang] (drawing the PNGs and the preview).
  static String drawFont(AppLang lang) => lang == AppLang.ru
      ? 'SbPlexSans'
      : (lang.naskh ? 'SbNaskh' : 'SbPlexArabic');

  /// Fonts named in the SVG files, for whatever opens them.
  static String fileFonts(AppLang lang) => lang.naskh
      ? '"Noto Naskh Arabic", Tahoma, Arial, sans-serif'
      : '"IBM Plex Sans Arabic", "IBM Plex Sans", "Noto Sans Arabic", '
          'Arial, sans-serif';

  static List<JarTheme> _themes(PrintDesign d, bool allColours) => allColours
      ? JarThemes.all
      : <JarTheme>[JarThemes.byId(d.themeId)];

  /// Every sticker of [d] as an SVG, in folders by colour when [allColours].
  static Uint8List svgZip(PrintDesign d, PrintTexts texts, AppLang lang,
      {required bool allColours,
      Uint8List? owlPng,
      String? qrSvg,
      Map<OwlPose, Uint8List> poses = const <OwlPose, Uint8List>{}}) {
    final Archive zip = Archive();
    for (final JarTheme t in _themes(d, allColours)) {
      final StickerSvg svg = StickerSvg(
          texts: texts,
          theme: t,
          owlPng: owlPng,
          qrSvg: qrSvg,
          poses: poses,
          fontFamily: fileFonts(lang));
      for (final (String name, PrintPiece p) in StickerSvg.pieces(d)) {
        final List<int> bytes = utf8.encode(svg.of(p));
        zip.addFile(ArchiveFile(
            '${_folder(t, allColours)}$name.svg', bytes.length, bytes));
      }
    }
    return Uint8List.fromList(ZipEncoder().encode(zip));
  }

  /// Every sticker of [d] as a transparent PNG at [dpi].
  static Future<Uint8List> pngZip(PrintDesign d, PrintTexts texts,
      AppLang lang,
      {required bool allColours,
      Uint8List? owlPng,
      String? qrSvg,
      Map<OwlPose, Uint8List> poses = const <OwlPose, Uint8List>{}}) async {
    final Archive zip = Archive();
    // The owl expressions as they are, cut out (for chat apps and
    // GoodNotes), once whatever the colours.
    if (d.kinds.contains(StickerKind.owls)) {
      for (final OwlPose p in d.poses) {
        final Uint8List? png = poses[p];
        if (png != null) {
          zip.addFile(ArchiveFile('owl-cutouts/owl-${p.name}.png', png.length, png));
        }
      }
    }
    for (final JarTheme t in _themes(d, allColours)) {
      final StickerSvg svg = StickerSvg(
          texts: texts,
          theme: t,
          owlPng: owlPng,
          qrSvg: qrSvg,
          poses: poses,
          fontFamily: drawFont(lang),
          physicalSize: false);
      for (final (String name, PrintPiece p) in StickerSvg.pieces(d)) {
        final Uint8List png = await toPng(svg.of(p), p.w, p.h);
        zip.addFile(ArchiveFile(
            '${_folder(t, allColours)}$name.png', png.length, png));
      }
    }
    return Uint8List.fromList(ZipEncoder().encode(zip));
  }

  /// [svg] ([wMm] × [hMm], unitless) drawn to a PNG; transparent outside
  /// the sticker's shape.
  static Future<Uint8List> toPng(String svg, double wMm, double hMm,
      {int dpi = dpi}) async {
    final int pw = (wMm / 25.4 * dpi).round();
    final int ph = (hMm / 25.4 * dpi).round();
    final PictureInfo info =
        await vg.loadPicture(SvgStringLoader(svg), null);
    try {
      final ui.PictureRecorder rec = ui.PictureRecorder();
      Canvas(rec)
        ..scale(pw / info.size.width, ph / info.size.height)
        ..drawPicture(info.picture);
      final ui.Image img = await rec.endRecording().toImage(pw, ph);
      final ByteData? data =
          await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      return data!.buffer.asUint8List();
    } finally {
      info.picture.dispose();
    }
  }

  static String _folder(JarTheme t, bool all) => all ? '${t.id}/' : '';

  static String zipName(PrintDesign d, String kind, bool allColours) =>
      'SmartBudget-Owl-stickers-$kind${allColours ? '-all-colours' : '-${d.themeId}'}.zip';

  /// How many files a pack holds.
  static int count(PrintDesign d, bool allColours) =>
      PrintPdf.stickers(d).length * (allColours ? JarThemes.all.length : 1);

  /// The PNG pack also holds the owl cut-outs.
  static int pngCount(PrintDesign d, bool allColours) =>
      count(d, allColours) +
      (d.kinds.contains(StickerKind.owls) ? d.poses.length : 0);
}
