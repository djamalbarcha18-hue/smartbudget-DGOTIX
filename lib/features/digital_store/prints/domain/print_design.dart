import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_cells.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';

/// The theme's colour for icons and words on a white or pale sticker: the
/// header colour, or the highlight when the header is too pale to read
/// (the pink theme).
int printStrong(JarTheme t) {
  final int c = t.header;
  final double lum = (0.299 * ((c >> 16) & 0xFF) +
          0.587 * ((c >> 8) & 0xFF) +
          0.114 * (c & 0xFF)) /
      255;
  return lum > 0.6 ? t.highlight : c;
}

/// What the owl prints go on: a sheet of stickers, name labels for
/// notebooks and books, bookmarks, a mug wrap, a phone back.
enum PrintFormat { stickers, labels, bookmarks, mug, phone }

/// The groups a sticker sheet can hold.
enum StickerKind { owls, brand, goals, envelopes, motivation, milestones }

/// The owl's expressions (the DGOTIX mascot sticker set).
enum OwlPose {
  hello,
  thinking,
  cool,
  phone,
  thumbsUp,
  idea,
  cheer,
  travel,
  happy,
  reading,
  sad,
  sleep,
  love,
  laptop,
  angry,
  sign,
  // DGOTIX / SmartBudget signs: drawn only with the logo.
  promoSign,
  proHeart,
  megaphone;

  /// The poses that also exist with a plain belly (no logo on it).
  bool get hasPlain => index <= OwlPose.sign.index;

  /// The bundled picture; [logo] false picks the plain-belly owl.
  String asset({required bool logo}) =>
      'assets/brand/owl-pose-$name${!logo && hasPlain ? '-plain' : ''}.png';
}

/// The categories of the cash-envelope labels.
enum Envelope {
  rent,
  bills,
  food,
  transport,
  school,
  health,
  phone,
  gifts,
  emergency,
  savings;

  /// The label's icon, in the same pieces as the goal icons.
  List<Piece> get art => switch (this) {
        Envelope.rent => JarGoal.house.art,
        Envelope.transport => JarGoal.car.art,
        Envelope.school => JarGoal.study.art,
        Envelope.phone => JarGoal.phone.art,
        Envelope.emergency => JarGoal.emergency.art,
        Envelope.savings => JarGoal.gold.art,
        Envelope.bills => const <Piece>[
            // A lightning bolt.
            PolyPiece(<double>[
              0.58, 0.04, 0.2, 0.56, 0.46, 0.56, 0.38, 0.96, //
              0.8, 0.4, 0.54, 0.4, 0.66, 0.04,
            ], InkRole.gold),
          ],
        Envelope.food => const <Piece>[
            // A bowl with steam.
            PolyPiece(<double>[
              0.06, 0.48, 0.94, 0.48, 0.86, 0.66, 0.7, 0.8, //
              0.3, 0.8, 0.14, 0.66,
            ], InkRole.main),
            RRectPiece(0.34, 0.8, 0.32, 0.08, 0.03, InkRole.main),
            RRectPiece(0.3, 0.14, 0.07, 0.26, 0.035, InkRole.gold),
            RRectPiece(0.465, 0.08, 0.07, 0.32, 0.035, InkRole.gold),
            RRectPiece(0.63, 0.14, 0.07, 0.26, 0.035, InkRole.gold),
          ],
        Envelope.health => const <Piece>[
            CirclePiece(0.5, 0.5, 0.46, InkRole.main),
            RRectPiece(0.41, 0.2, 0.18, 0.6, 0.03, InkRole.white),
            RRectPiece(0.2, 0.41, 0.6, 0.18, 0.03, InkRole.white),
          ],
        Envelope.gifts => const <Piece>[
            RRectPiece(0.1, 0.4, 0.8, 0.52, 0.06, InkRole.main),
            RRectPiece(0.04, 0.28, 0.92, 0.16, 0.04, InkRole.main),
            RRectPiece(0.44, 0.28, 0.12, 0.64, 0.0, InkRole.gold),
            CirclePiece(0.38, 0.2, 0.1, InkRole.gold),
            CirclePiece(0.62, 0.2, 0.1, InkRole.gold),
          ],
      };
}

/// The phone backs offered (cut to the phone afterwards).
enum PhoneSize {
  small(65, 135),
  medium(72, 150),
  large(78, 162);

  const PhoneSize(this.widthMm, this.heightMm);
  final double widthMm;
  final double heightMm;
}

/// One owl print as the user sets it up. Nothing is stored: the PDF is made
/// on the device whenever it is needed.
class PrintDesign {
  const PrintDesign({
    this.format = PrintFormat.stickers,
    this.kinds = const <StickerKind>{...StickerKind.values},
    this.stickerMm = 40,
    this.themeId = 'classicBlue',
    this.name = '',
    this.phrase = 0,
    this.mirror = false,
    this.phone = PhoneSize.medium,
    this.islamic = false,
    this.owlLogo = true,
  });

  final PrintFormat format;
  final Set<StickerKind> kinds;

  /// A round sticker's diameter; the others are drawn in proportion.
  final int stickerMm;
  final String themeId;

  /// Printed on the labels, the mug and the phone back ('' = a blank line
  /// to write on, or nothing).
  final String name;

  /// Which motivation phrase the mug and phone back carry.
  final int phrase;

  /// The mug wrap mirrored, for sublimation transfer paper.
  final bool mirror;
  final PhoneSize phone;

  /// Umrah, hajj and Eid al-Adha among the goal stickers (the app's
  /// Islamic features setting).
  final bool islamic;

  /// The owl expressions with the DGOTIX logo on the belly (and the extra
  /// DGOTIX sign poses); false = the plain owl.
  final bool owlLogo;

  /// The owl expressions this design prints.
  List<OwlPose> get poses => <OwlPose>[
        for (final OwlPose p in OwlPose.values)
          if (owlLogo || p.hasPlain) p,
      ];

  static const List<int> stickerSizes = <int>[30, 40, 50];

  /// Six motivation phrases ([PrintTexts.phrases]).
  static const int phraseCount = 6;

  /// The goals a sheet carries, in order ([JarGoal.other] is the blank one).
  List<JarGoal> get goals => <JarGoal>[
        for (final JarGoal g in JarGoal.values)
          if (g != JarGoal.none && (!g.islamic || islamic)) g,
      ];

  PrintDesign copyWith({
    PrintFormat? format,
    Set<StickerKind>? kinds,
    int? stickerMm,
    String? themeId,
    String? name,
    int? phrase,
    bool? mirror,
    PhoneSize? phone,
    bool? islamic,
    bool? owlLogo,
  }) =>
      PrintDesign(
        format: format ?? this.format,
        kinds: kinds ?? this.kinds,
        stickerMm: stickerMm ?? this.stickerMm,
        themeId: themeId ?? this.themeId,
        name: name ?? this.name,
        phrase: phrase ?? this.phrase,
        mirror: mirror ?? this.mirror,
        phone: phone ?? this.phone,
        islamic: islamic ?? this.islamic,
        owlLogo: owlLogo ?? this.owlLogo,
      );

  /// [kind] switched on or off (at least one group stays on).
  PrintDesign toggle(StickerKind kind) {
    final Set<StickerKind> next = <StickerKind>{...kinds};
    if (!next.remove(kind)) next.add(kind);
    return next.isEmpty ? this : copyWith(kinds: next);
  }
}

/// The words a print carries, in the print's language.
class PrintTexts {
  const PrintTexts({
    required this.rtl,
    required this.tagline,
    required this.promo,
    required this.cutHint,
    required this.goalNames,
    required this.envelopeNames,
    required this.amount,
    required this.month,
    required this.phrases,
    required this.milestones,
    required this.labelName,
    required this.labelClass,
    required this.labelSubject,
    required this.myGoal,
  });

  final bool rtl;
  final String tagline;
  final String promo;
  final String cutHint;
  final Map<JarGoal, String> goalNames;
  final Map<Envelope, String> envelopeNames;
  final String amount;
  final String month;

  /// [PrintDesign.phraseCount] phrases.
  final List<String> phrases;

  /// 25 %, 50 %, 75 % and 100 %.
  final List<String> milestones;
  final String labelName;
  final String labelClass;
  final String labelSubject;

  /// The blank goal sticker's heading.
  final String myGoal;
}
