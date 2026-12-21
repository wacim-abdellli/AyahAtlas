import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Custom vector AyahAtlas brand emblem: an 8-point Islamic geometric star
/// enclosing a minimal branching memory-tree silhouette in emerald & antique gold.
class AyahAtlasEmblem extends StatelessWidget {
  const AyahAtlasEmblem({
    super.key,
    required this.primaryColor,
    required this.accentColor,
    this.size = 64,
    this.fillColor,
  });

  final Color primaryColor;
  final Color accentColor;
  final Color? fillColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _EmblemPainter(
          primary: primaryColor,
          accent: accentColor,
          fill: fillColor ?? primaryColor,
        ),
      ),
    );
  }
}

class _EmblemPainter extends CustomPainter {
  _EmblemPainter({required this.primary, required this.accent, required this.fill});

  final Color primary;
  final Color accent;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final outerR = size.width * 0.46;

    // 1. 8-point star silhouette
    final sq1 = Path();
    final sq2 = Path();
    for (var i = 0; i < 4; i++) {
      final a1 = (i * 90 + 45) * math.pi / 180;
      final a2 = (i * 90) * math.pi / 180;
      final p1 = Offset(cx + math.cos(a1) * outerR, cy + math.sin(a1) * outerR);
      final p2 = Offset(cx + math.cos(a2) * outerR, cy + math.sin(a2) * outerR);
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
    canvas.drawPath(star, Paint()..color = fill);
    canvas.drawPath(
      star,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.032
        ..strokeJoin = StrokeJoin.round,
    );

    // 2. Minimal branching memory tree inside the star
    final branchPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.94)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.042
      ..strokeCap = StrokeCap.round;

    final rootY = cy + size.height * 0.24;
    final forkY = cy + size.height * 0.02;
    final topY = cy - size.height * 0.16;

    // Trunk
    canvas.drawLine(Offset(cx, rootY), Offset(cx, topY), branchPaint);

    // Left Bezier branch
    final leftPath = Path()
      ..moveTo(cx, forkY)
      ..cubicTo(
        cx,
        cy - size.height * 0.05,
        cx - size.width * 0.16,
        cy - size.height * 0.04,
        cx - size.width * 0.18,
        cy - size.height * 0.1,
      );
    canvas.drawPath(leftPath, branchPaint);

    // Right Bezier branch
    final rightPath = Path()
      ..moveTo(cx, forkY)
      ..cubicTo(
        cx,
        cy - size.height * 0.05,
        cx + size.width * 0.16,
        cy - size.height * 0.04,
        cx + size.width * 0.18,
        cy - size.height * 0.1,
      );
    canvas.drawPath(rightPath, branchPaint);

    // 3 glowing leaf nodes (gold top, white side leaves)
    final nodeR = size.width * 0.055;
    canvas.drawCircle(Offset(cx, topY - nodeR * 0.35), nodeR * 1.15, Paint()..color = accent);
    canvas.drawCircle(
      Offset(cx - size.width * 0.18, cy - size.height * 0.11),
      nodeR * 0.95,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(cx + size.width * 0.18, cy - size.height * 0.11),
      nodeR * 0.95,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _EmblemPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.accent != accent || oldDelegate.fill != fill;
}
