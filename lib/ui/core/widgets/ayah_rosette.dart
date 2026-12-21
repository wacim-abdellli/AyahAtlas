import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Dignified 8-point Islamic geometric star rosette badge (Rub el Hizb inspired)
/// anchoring every ayah number in the Surah Mind-Map Tree.
class AyahRosette extends StatelessWidget {
  const AyahRosette({
    super.key,
    required this.label,
    required this.strokeColor,
    required this.fillColor,
    required this.textColor,
    this.size = 28,
  });

  final String label;
  final Color strokeColor;
  final Color fillColor;
  final Color textColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _OctagramPainter(strokeColor: strokeColor, fillColor: fillColor),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: size * 0.36,
              fontWeight: FontWeight.w700,
              color: textColor,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

class _OctagramPainter extends CustomPainter {
  _OctagramPainter({required this.strokeColor, required this.fillColor});

  final Color strokeColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.42;

    // Two concentric squares rotated by 0 and 45 degrees -> classic 8-point star
    final sq1 = Path();
    final sq2 = Path();
    for (var i = 0; i < 4; i++) {
      final a1 = (i * 90 + 45) * math.pi / 180;
      final a2 = (i * 90) * math.pi / 180;
      final p1 = Offset(cx + math.cos(a1) * r * 1.08, cy + math.sin(a1) * r * 1.08);
      final p2 = Offset(cx + math.cos(a2) * r * 1.08, cy + math.sin(a2) * r * 1.08);
      if (i == 0) {
        sq1.moveTo(p1.dx, p1.dy);
        sq2.moveTo(p2.dx, p2.dy);
      } else {
        sq1.lineTo(p1.dx, p1.dy);
        sq2.lineTo(p2.dx, p2.dy);
      }
    }
    sq1.close();
    sq2.close();

    final star = Path.combine(PathOperation.union, sq1, sq2);
    canvas.drawPath(star, Paint()..color = fillColor);
    canvas.drawPath(
      star,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _OctagramPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor || oldDelegate.fillColor != fillColor;
}
