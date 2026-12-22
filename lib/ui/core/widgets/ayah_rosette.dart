import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Authentic rounded 12-petal scalloped Mushaf verse medallion badge
/// (smooth circular petals inspired by Ottoman/Maghribi Quran manuscripts —
/// zero sharp star polygons) anchoring every ayah number in the tree.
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
        painter: _ScallopedSealPainter(strokeColor: strokeColor, fillColor: fillColor),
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

class _ScallopedSealPainter extends CustomPainter {
  _ScallopedSealPainter({required this.strokeColor, required this.fillColor});

  final Color strokeColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final baseR = size.width * 0.40;
    const petals = 12;
    const amp = 0.085;

    final path = Path();
    const steps = 96;
    for (var i = 0; i <= steps; i++) {
      final theta = (i / steps) * 2 * math.pi;
      final r = baseR * (1.0 + amp * math.cos(petals * theta));
      final x = cx + math.cos(theta) * r;
      final y = cy + math.sin(theta) * r;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35,
    );
    // Subtle inner manuscript ring
    canvas.drawCircle(
      Offset(cx, cy),
      baseR * 0.78,
      Paint()
        ..color = strokeColor.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75,
    );
  }

  @override
  bool shouldRepaint(covariant _ScallopedSealPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor || oldDelegate.fillColor != fillColor;
}
