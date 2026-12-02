/// The shape of each jar on a card, and the small goal icon beside the
/// title: plain geometry in a unit box (y pointing down), drawn the same
/// way on screen and in the PDF, so it stays sharp at 1 cm.
library;

import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';

/// The shape of the jars.
enum JarCellShape {
  /// A glass jar with a numbered lid.
  jar,

  /// The DGOTIX owl: blue head and eyes, the amount on its belly.
  owl,

  /// A gold coin.
  coin,

  /// A heart.
  heart;

  /// Each template's own shape, until the user picks another.
  static JarCellShape defaultFor(String themeId) => switch (themeId) {
        'classicBlue' || 'dgotix' => JarCellShape.owl,
        'kids' => JarCellShape.coin,
        'pink' => JarCellShape.heart,
        _ => JarCellShape.jar,
      };
}

/// A box inside a jar, as fractions of its width and height.
class CellBox {
  const CellBox(this.x, this.y, this.w, this.h);
  final double x;
  final double y;
  final double w;
  final double h;
}

/// Where a shape puts the jar's number, amount, currency and mark.
class CellLayout {
  const CellLayout({
    required this.number,
    required this.amount,
    required this.symbol,
    required this.mark,
    this.numberOnColour = false,
  });

  final CellBox number;
  final CellBox amount;
  final CellBox symbol;

  /// The small heart (or the tick once saved).
  final CellBox mark;

  /// The number sits on the coloured part (lid, owl's head): drawn in the
  /// colour that reads on it.
  final bool numberOnColour;

  static CellLayout of(JarCellShape s) => switch (s) {
        JarCellShape.jar => const CellLayout(
            number: CellBox(0.08, 0, 0.84, 0.22),
            amount: CellBox(0.08, 0.3, 0.84, 0.34),
            symbol: CellBox(0.1, 0.6, 0.8, 0.18),
            mark: CellBox(0.3, 0.79, 0.4, 0.15),
            numberOnColour: true,
          ),
        JarCellShape.owl => const CellLayout(
            number: CellBox(0.22, 0.06, 0.56, 0.2),
            amount: CellBox(0.1, 0.5, 0.8, 0.26),
            symbol: CellBox(0.2, 0.75, 0.6, 0.11),
            mark: CellBox(0.35, 0.84, 0.3, 0.12),
            numberOnColour: true,
          ),
        JarCellShape.coin => const CellLayout(
            number: CellBox(0.25, 0.1, 0.5, 0.2),
            amount: CellBox(0.14, 0.3, 0.72, 0.28),
            symbol: CellBox(0.25, 0.57, 0.5, 0.14),
            mark: CellBox(0.35, 0.71, 0.3, 0.14),
          ),
        JarCellShape.heart => const CellLayout(
            number: CellBox(0.3, 0.17, 0.4, 0.17),
            amount: CellBox(0.15, 0.34, 0.7, 0.24),
            symbol: CellBox(0.28, 0.56, 0.44, 0.11),
            mark: CellBox(0.38, 0.67, 0.24, 0.12),
          ),
      };
}

/// What a piece of a drawing is painted with.
enum InkRole {
  /// The shape's main colour (lid, owl's head, the icon).
  main,

  /// The jar's inside (glass, belly).
  fill,

  /// The jar's outline.
  border,

  /// Gold: a coin, the owl's beak.
  gold,

  /// White: eyes, windows, cut-outs.
  white,

  /// Dark: pupils, wheels.
  dark,
}

/// One piece of a drawing in the unit box.
sealed class Piece {
  const Piece(this.role);
  final InkRole role;
}

/// A rounded rectangle; [r] as a fraction of the box width.
class RRectPiece extends Piece {
  const RRectPiece(this.x, this.y, this.w, this.h, this.r, InkRole role,
      {this.stroke = 0})
      : super(role);
  final double x, y, w, h, r;

  /// Outline only, this thick (fraction of the width); 0: filled.
  final double stroke;
}

class CirclePiece extends Piece {
  const CirclePiece(this.cx, this.cy, this.r, InkRole role, {this.stroke = 0})
      : super(role);
  final double cx, cy, r;
  final double stroke;
}

/// A filled polygon: x, y, x, y…
class PolyPiece extends Piece {
  const PolyPiece(this.points, InkRole role) : super(role);
  final List<double> points;
}

/// A heart filling the box ([JarShapes] in jar_layout.dart).
class HeartPiece extends Piece {
  const HeartPiece(InkRole role, {this.stroke = 0}) : super(role);
  final double stroke;
}

abstract final class CellArt {
  /// The body of a jar of [shape], under its words.
  static List<Piece> body(JarCellShape shape) => switch (shape) {
        JarCellShape.jar => const <Piece>[
            RRectPiece(0, 0.17, 1, 0.83, 0.2, InkRole.fill),
            RRectPiece(0, 0.17, 1, 0.83, 0.2, InkRole.border, stroke: 0.03),
            RRectPiece(0.08, 0, 0.84, 0.22, 0.08, InkRole.main),
          ],
        JarCellShape.owl => const <Piece>[
            // Ears.
            PolyPiece(<double>[0.06, 0.3, 0.12, 0.0, 0.36, 0.14], InkRole.main),
            PolyPiece(<double>[0.94, 0.3, 0.88, 0.0, 0.64, 0.14], InkRole.main),
            // Belly, then the head over it.
            RRectPiece(0.04, 0.08, 0.92, 0.92, 0.3, InkRole.fill),
            RRectPiece(0.04, 0.08, 0.92, 0.92, 0.3, InkRole.border,
                stroke: 0.03),
            RRectPiece(0.04, 0.08, 0.92, 0.4, 0.3, InkRole.main),
            // Eyes, pupils and beak.
            CirclePiece(0.27, 0.35, 0.09, InkRole.white),
            CirclePiece(0.73, 0.35, 0.09, InkRole.white),
            CirclePiece(0.28, 0.36, 0.042, InkRole.dark),
            CirclePiece(0.72, 0.36, 0.042, InkRole.dark),
            PolyPiece(<double>[0.44, 0.41, 0.56, 0.41, 0.5, 0.48], InkRole.gold),
          ],
        JarCellShape.coin => const <Piece>[
            CirclePiece(0.5, 0.5, 0.48, InkRole.gold),
            CirclePiece(0.5, 0.5, 0.48, InkRole.border, stroke: 0.035),
            CirclePiece(0.5, 0.5, 0.39, InkRole.main, stroke: 0.025),
          ],
        JarCellShape.heart => const <Piece>[
            HeartPiece(InkRole.fill),
            HeartPiece(InkRole.border, stroke: 0.035),
          ],
      };
}

/// A small picture of what the user saves for, beside the title.
enum JarGoal {
  none,
  car,
  house,
  travel,
  wedding,
  phone,
  study,
  gold,
  laptop,
  motorbike,
  baby,
  business,
  emergency,

  /// Shown only while the Islamic features are on (Settings).
  umrah,
  hajj,
  adha,

  /// The user's own goal, written in [JarCard.goalText].
  other;

  bool get islamic =>
      this == JarGoal.umrah || this == JarGoal.hajj || this == JarGoal.adha;

  List<Piece> get art => switch (this) {
        JarGoal.none => const <Piece>[],
        JarGoal.car => const <Piece>[
            PolyPiece(<double>[0.22, 0.48, 0.33, 0.26, 0.67, 0.26, 0.78, 0.48],
                InkRole.main),
            RRectPiece(0.05, 0.45, 0.9, 0.3, 0.08, InkRole.main),
            PolyPiece(<double>[0.3, 0.46, 0.37, 0.32, 0.48, 0.32, 0.48, 0.46],
                InkRole.white),
            PolyPiece(<double>[0.52, 0.46, 0.52, 0.32, 0.63, 0.32, 0.7, 0.46],
                InkRole.white),
            CirclePiece(0.27, 0.77, 0.11, InkRole.dark),
            CirclePiece(0.73, 0.77, 0.11, InkRole.dark),
          ],
        JarGoal.house => const <Piece>[
            PolyPiece(<double>[0.5, 0.06, 0.04, 0.46, 0.96, 0.46], InkRole.main),
            RRectPiece(0.16, 0.42, 0.68, 0.5, 0.02, InkRole.main),
            RRectPiece(0.42, 0.6, 0.16, 0.32, 0.03, InkRole.white),
            RRectPiece(0.22, 0.52, 0.14, 0.13, 0.02, InkRole.gold),
          ],
        JarGoal.travel => const <Piece>[
            RRectPiece(0.06, 0.44, 0.88, 0.12, 0.06, InkRole.main),
            PolyPiece(<double>[0.4, 0.45, 0.6, 0.45, 0.44, 0.1, 0.32, 0.1],
                InkRole.main),
            PolyPiece(<double>[0.4, 0.55, 0.6, 0.55, 0.44, 0.9, 0.32, 0.9],
                InkRole.main),
            PolyPiece(<double>[0.06, 0.45, 0.18, 0.45, 0.12, 0.26, 0.04, 0.26],
                InkRole.main),
          ],
        JarGoal.wedding => const <Piece>[
            CirclePiece(0.5, 0.62, 0.3, InkRole.main, stroke: 0.09),
            PolyPiece(<double>[0.5, 0.06, 0.64, 0.2, 0.5, 0.34, 0.36, 0.2],
                InkRole.gold),
          ],
        JarGoal.phone => const <Piece>[
            RRectPiece(0.26, 0.04, 0.48, 0.92, 0.09, InkRole.main),
            RRectPiece(0.32, 0.14, 0.36, 0.62, 0.02, InkRole.white),
            CirclePiece(0.5, 0.85, 0.045, InkRole.white),
          ],
        JarGoal.study => const <Piece>[
            PolyPiece(<double>[0.5, 0.14, 0.96, 0.36, 0.5, 0.58, 0.04, 0.36],
                InkRole.main),
            RRectPiece(0.26, 0.44, 0.48, 0.24, 0.06, InkRole.main),
            RRectPiece(0.82, 0.36, 0.04, 0.34, 0.01, InkRole.gold),
            CirclePiece(0.84, 0.72, 0.05, InkRole.gold),
          ],
        JarGoal.gold => const <Piece>[
            PolyPiece(<double>[0.04, 0.9, 0.48, 0.9, 0.42, 0.66, 0.1, 0.66],
                InkRole.gold),
            PolyPiece(<double>[0.52, 0.9, 0.96, 0.9, 0.9, 0.66, 0.58, 0.66],
                InkRole.gold),
            PolyPiece(<double>[0.28, 0.6, 0.72, 0.6, 0.66, 0.36, 0.34, 0.36],
                InkRole.gold),
            RRectPiece(0.04, 0.9, 0.92, 0.05, 0.02, InkRole.main),
          ],
        JarGoal.laptop => const <Piece>[
            RRectPiece(0.16, 0.16, 0.68, 0.52, 0.05, InkRole.main),
            RRectPiece(0.22, 0.22, 0.56, 0.4, 0.02, InkRole.white),
            PolyPiece(<double>[0.04, 0.72, 0.96, 0.72, 0.88, 0.86, 0.12, 0.86],
                InkRole.main),
          ],
        JarGoal.motorbike => const <Piece>[
            CirclePiece(0.2, 0.72, 0.17, InkRole.dark),
            CirclePiece(0.8, 0.72, 0.17, InkRole.dark),
            CirclePiece(0.2, 0.72, 0.07, InkRole.white),
            CirclePiece(0.8, 0.72, 0.07, InkRole.white),
            PolyPiece(<double>[0.22, 0.62, 0.42, 0.42, 0.7, 0.42, 0.82, 0.64,
                0.56, 0.68], InkRole.main),
            RRectPiece(0.3, 0.34, 0.26, 0.08, 0.03, InkRole.dark),
            RRectPiece(0.64, 0.22, 0.07, 0.24, 0.02, InkRole.main),
          ],
        JarGoal.baby => const <Piece>[
            PolyPiece(<double>[0.42, 0.3, 0.58, 0.3, 0.55, 0.08, 0.45, 0.08],
                InkRole.gold),
            RRectPiece(0.32, 0.28, 0.36, 0.08, 0.03, InkRole.main),
            RRectPiece(0.34, 0.36, 0.32, 0.58, 0.1, InkRole.main),
            RRectPiece(0.4, 0.52, 0.12, 0.04, 0.02, InkRole.white),
            RRectPiece(0.4, 0.66, 0.12, 0.04, 0.02, InkRole.white),
          ],
        JarGoal.business => const <Piece>[
            RRectPiece(0.33, 0.12, 0.34, 0.26, 0.07, InkRole.main,
                stroke: 0.07),
            RRectPiece(0.06, 0.3, 0.88, 0.58, 0.09, InkRole.main),
            RRectPiece(0.06, 0.5, 0.88, 0.06, 0.0, InkRole.white),
            RRectPiece(0.43, 0.45, 0.14, 0.16, 0.03, InkRole.gold),
          ],
        JarGoal.emergency => const <Piece>[
            PolyPiece(<double>[0.5, 0.05, 0.9, 0.2, 0.84, 0.6, 0.5, 0.95,
                0.16, 0.6, 0.1, 0.2], InkRole.main),
            RRectPiece(0.44, 0.28, 0.12, 0.42, 0.02, InkRole.white),
            RRectPiece(0.29, 0.43, 0.42, 0.12, 0.02, InkRole.white),
          ],
        JarGoal.hajj => const <Piece>[
            PolyPiece(<double>[0.5, 0.08, 0.94, 0.88, 0.06, 0.88], InkRole.main),
            PolyPiece(<double>[0.5, 0.42, 0.65, 0.88, 0.35, 0.88],
                InkRole.white),
            RRectPiece(0.04, 0.88, 0.92, 0.05, 0.02, InkRole.gold),
          ],
        JarGoal.adha => const <Piece>[
            CirclePiece(0.32, 0.52, 0.19, InkRole.main),
            CirclePiece(0.52, 0.44, 0.21, InkRole.main),
            CirclePiece(0.66, 0.55, 0.17, InkRole.main),
            CirclePiece(0.44, 0.62, 0.19, InkRole.main),
            CirclePiece(0.84, 0.42, 0.12, InkRole.dark),
            RRectPiece(0.3, 0.72, 0.08, 0.2, 0.02, InkRole.dark),
            RRectPiece(0.58, 0.72, 0.08, 0.2, 0.02, InkRole.dark),
          ],
        // A target: the user's own goal.
        JarGoal.other => const <Piece>[
            CirclePiece(0.5, 0.5, 0.46, InkRole.main),
            CirclePiece(0.5, 0.5, 0.33, InkRole.white),
            CirclePiece(0.5, 0.5, 0.2, InkRole.main),
            CirclePiece(0.5, 0.5, 0.08, InkRole.gold),
          ],
        JarGoal.umrah => const <Piece>[
            RRectPiece(0.14, 0.18, 0.72, 0.74, 0.02, InkRole.dark),
            RRectPiece(0.14, 0.36, 0.72, 0.09, 0.0, InkRole.gold),
            RRectPiece(0.44, 0.58, 0.12, 0.34, 0.01, InkRole.gold),
          ],
      };
}

/// The colours of a jar's drawing and words (ARGB), for its template.
abstract final class CellInk {
  /// A gold coin, whatever the template.
  static const int coinGold = 0xFFF5C542;
  static const int coinEdge = 0xFFC99416;
  static const int coinInk = 0xFF3B2412;

  /// [pen]: the card is crossed out with a pen, so the inside of every
  /// jar is white (a pen mark shows on it, even on the dark template).
  static int of(JarTheme t, InkRole role, JarCellShape shape,
          {required bool done, bool pen = false}) =>
      switch (role) {
        InkRole.fill when pen => 0xFFFFFFFF,
        InkRole.main => shape == JarCellShape.coin
            ? (done ? t.onDone : coinEdge)
            : t.jarLid,
        InkRole.fill => done ? t.doneFill : t.jarFill,
        InkRole.border => shape == JarCellShape.coin
            ? (done ? t.doneFill : coinEdge)
            : (done ? t.doneFill : t.jarBorder),
        InkRole.gold => shape == JarCellShape.coin
            ? (done ? t.doneFill : coinGold)
            : coinGold,
        InkRole.white => 0xFFFFFFFF,
        InkRole.dark => 0xFF0B1B3F,
      };

  /// The amount and currency.
  static int text(JarTheme t, JarCellShape shape,
          {required bool done, bool pen = false}) =>
      done
          ? t.onDone
          : (shape == JarCellShape.coin || (pen && t.dark)
              ? (shape == JarCellShape.coin ? coinInk : 0xFF0B1B3F)
              : t.ink);

  /// The number: on the lid or the owl's head, else like the amount.
  static int number(JarTheme t, JarCellShape shape, {required bool done}) =>
      CellLayout.of(shape).numberOnColour
          ? t.onLid
          : (done ? t.onDone : (t.dark ? 0xFF0B1B3F : t.ink));
}
