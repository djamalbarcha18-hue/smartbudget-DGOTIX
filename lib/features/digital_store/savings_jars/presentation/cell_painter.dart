import 'package:flutter/material.dart';

import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_cells.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_layout.dart';

/// Paints [pieces] ([CellArt]) into its size, each in the colour [ink]
/// gives its role.
class PiecesPainter extends CustomPainter {
  PiecesPainter(this.pieces, this.ink);

  final List<Piece> pieces;
  final Color Function(InkRole role) ink;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    for (final Piece p in pieces) {
      final Paint paint = Paint()..color = ink(p.role);
      switch (p) {
        case RRectPiece():
          final Rect r = Rect.fromLTWH(p.x * w, p.y * h, p.w * w, p.h * h);
          if (p.stroke > 0) {
            final double sw = p.stroke * w;
            paint
              ..style = PaintingStyle.stroke
              ..strokeWidth = sw;
            canvas.drawRRect(
                RRect.fromRectAndRadius(
                    r.deflate(sw / 2), Radius.circular(p.r * w)),
                paint);
          } else {
            canvas.drawRRect(
                RRect.fromRectAndRadius(r, Radius.circular(p.r * w)), paint);
          }
        case CirclePiece():
          final Offset c = Offset(p.cx * w, p.cy * h);
          final double radius = p.r * (w < h ? w : h);
          if (p.stroke > 0) {
            final double sw = p.stroke * w;
            paint
              ..style = PaintingStyle.stroke
              ..strokeWidth = sw;
            canvas.drawCircle(c, radius - sw / 2, paint);
          } else {
            canvas.drawCircle(c, radius, paint);
          }
        case PolyPiece():
          final Path path = Path();
          for (int i = 0; i + 1 < p.points.length; i += 2) {
            final Offset o = Offset(p.points[i] * w, p.points[i + 1] * h);
            if (i == 0) {
              path.moveTo(o.dx, o.dy);
            } else {
              path.lineTo(o.dx, o.dy);
            }
          }
          canvas.drawPath(path..close(), paint);
        case HeartPiece():
          final Path path = Path()
            ..moveTo(JarShapes.heartStart[0] * w, JarShapes.heartStart[1] * h);
          for (final List<double> c in JarShapes.heartCurves) {
            path.cubicTo(
                c[0] * w, c[1] * h, c[2] * w, c[3] * h, c[4] * w, c[5] * h);
          }
          path.close();
          if (p.stroke > 0) {
            paint
              ..style = PaintingStyle.stroke
              ..strokeWidth = p.stroke * w
              ..strokeJoin = StrokeJoin.round;
          }
          canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(PiecesPainter old) =>
      old.pieces != pieces || old.ink != ink;
}

/// The colours a goal icon is drawn with, inside its white badge.
Color goalInk(InkRole role, {required Color main, required Color gold}) =>
    switch (role) {
      InkRole.main || InkRole.border => main,
      InkRole.fill || InkRole.white => Colors.white,
      InkRole.gold => gold,
      InkRole.dark => const Color(0xFF0F172A),
    };
