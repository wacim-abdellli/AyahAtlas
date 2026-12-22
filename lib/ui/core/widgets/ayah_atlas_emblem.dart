import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Refined, theme-adaptive AyahAtlas emblem:
/// an 8-point Kairouan geometric star enclosing a calligraphic branching memory tree.
/// Uses palette-derived foreground, inner rim, and leaf accents (never hardcoded white)
/// so it adapts effortlessly to both Warm Vellum (Light) and Candlelit Cedar (Dark).
class AyahAtlasEmblem extends StatelessWidget {
  const AyahAtlasEmblem({
    super.key,
    required this.primaryColor,
    required this.accentColor,
    this.size = 64,
    this.fillColor,
    this.trunkColor,
    this.drawProgress = 1.0,
    this.showAmbientRing = false,
  });

  final Color primaryColor;
  final Color accentColor;
  final Color? fillColor;
  final Color? trunkColor;
  final double size;
  final double drawProgress;
  final bool showAmbientRing;

  @override
  Widget build(BuildContext context) {
    final effectiveFill = fillColor ?? primaryColor;
    final autoTrunk = trunkColor ??
        (effectiveFill.computeLuminance() > 0.45
            ? const Color(0xFF1B140E)
            : const Color(0xFFFFFCF6));

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _EmblemPainter(
          primary: primaryColor,
          accent: accentColor,
          fill: effectiveFill,
          trunk: autoTrunk,
          drawProgress: drawProgress.clamp(0.0, 1.0),
          showAmbientRing: showAmbientRing,
        ),
      ),
    );
  }
}

class _EmblemPainter extends CustomPainter {
  _EmblemPainter({
    required this.primary,
    required this.accent,
    required this.fill,
    required this.trunk,
    required this.drawProgress,
    required this.showAmbientRing,
  });

  final Color primary;
  final Color accent;
  final Color fill;
  final Color trunk;
  final double drawProgress;
  final bool showAmbientRing;

  Path _buildOctagram(Offset center, double radius) {
    final sq1 = Path();
    final sq2 = Path();
    for (var i = 0; i < 4; i++) {
      final a1 = (i * 90 + 45) * math.pi / 180;
      final a2 = (i * 90) * math.pi / 180;
      final p1 = Offset(center.dx + math.cos(a1) * radius, center.dy + math.sin(a1) * radius);
      final p2 = Offset(center.dx + math.cos(a2) * radius, center.dy + math.sin(a2) * radius);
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
    return Path.combine(PathOperation.union, sq1, sq2);
  }

  void _drawPartial(Canvas canvas, Path path, Paint paint, double progress) {
    if (progress >= 0.999) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width * 0.44;
    final star = _buildOctagram(center, outerR);

    // Optional soft ambient compass halo for Splash / Hero
    if (showAmbientRing) {
      final haloT = (drawProgress * 1.15).clamp(0.0, 1.0);
      canvas.drawCircle(
        center,
        size.width * 0.49 * (0.9 + 0.1 * haloT),
        Paint()
          ..color = accent.withValues(alpha: 0.22 * haloT)
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.016,
      );
      canvas.drawCircle(
        center,
        size.width * 0.47,
        Paint()..color = accent.withValues(alpha: 0.06 * haloT),
      );
    }

    // 1. Star body fade-in with subtle embossed metallic radial gradient
    final fillAlpha = ((drawProgress - 0.1) / 0.55).clamp(0.0, 1.0);
    if (fillAlpha > 0.01) {
      final highlight = Color.lerp(fill, accent, 0.24)!.withValues(alpha: fillAlpha);
      final deep = Color.lerp(fill, Colors.black, 0.18)!.withValues(alpha: fillAlpha);
      canvas.drawPath(
        star,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.22, -0.28),
            radius: 1.05,
            colors: [highlight, fill.withValues(alpha: fillAlpha), deep],
          ).createShader(Rect.fromCircle(center: center, radius: outerR)),
      );
    }

    // 2. Outer geometric brass stroke (traces cleanly on entrance)
    final strokeT = (drawProgress / 0.68).clamp(0.0, 1.0);
    final borderPaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.032
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    _drawPartial(canvas, star, borderPaint, strokeT);

    // Inner quiet filigree octagon ring
    if (fillAlpha > 0.2) {
      final innerStar = _buildOctagram(center, outerR * 0.80);
      canvas.drawPath(
        innerStar,
        Paint()
          ..color = trunk.withValues(alpha: 0.16 * fillAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.013
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // 3. Calligraphic memory-tree silhouette (grows upward from root)
    final treeT = ((drawProgress - 0.30) / 0.55).clamp(0.0, 1.0);
    if (treeT > 0.01) {
      final branchPaint = Paint()
        ..color = trunk.withValues(alpha: 0.94)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.040
        ..strokeCap = StrokeCap.round;

      final rootY = center.dy + size.height * 0.22;
      final forkY = center.dy + size.height * 0.03;
      final topY = center.dy - size.height * 0.16;

      final trunkPath = Path()
        ..moveTo(center.dx, rootY)
        ..lineTo(center.dx, topY);
      _drawPartial(canvas, trunkPath, branchPaint, (treeT * 1.25).clamp(0.0, 1.0));

      final subT = ((treeT - 0.25) / 0.75).clamp(0.0, 1.0);
      if (subT > 0.01) {
        final leftPath = Path()
          ..moveTo(center.dx, forkY)
          ..cubicTo(
            center.dx,
            center.dy - size.height * 0.05,
            center.dx - size.width * 0.15,
            center.dy - size.height * 0.04,
            center.dx - size.width * 0.175,
            center.dy - size.height * 0.095,
          );
        final rightPath = Path()
          ..moveTo(center.dx, forkY)
          ..cubicTo(
            center.dx,
            center.dy - size.height * 0.05,
            center.dx + size.width * 0.15,
            center.dy - size.height * 0.04,
            center.dx + size.width * 0.175,
            center.dy - size.height * 0.095,
          );
        _drawPartial(canvas, leftPath, branchPaint, subT);
        _drawPartial(canvas, rightPath, branchPaint, subT);
      }

      // Grounding subtle root base curve + secondary ornament dot
      canvas.drawLine(
        Offset(center.dx - size.width * 0.088, rootY),
        Offset(center.dx + size.width * 0.088, rootY),
        Paint()
          ..color = accent.withValues(alpha: 0.90 * treeT)
          ..strokeWidth = size.width * 0.026
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        Offset(center.dx, rootY + size.height * 0.042),
        size.width * 0.015 * treeT,
        Paint()..color = accent.withValues(alpha: 0.85 * treeT),
      );
    }

    // 4. Three glowing leaf nodes blooming at the end of entrance
    final nodeT = ((drawProgress - 0.65) / 0.35).clamp(0.0, 1.0);
    if (nodeT > 0.01) {
      final nodeR = size.width * 0.048 * nodeT;
      final topY = center.dy - size.height * 0.145;
      final topCy = topY - nodeR * 0.65;
      canvas.drawCircle(
        Offset(center.dx, topCy),
        nodeR * 1.04,
        Paint()..color = accent,
      );
      canvas.drawCircle(
        Offset(center.dx, topCy),
        nodeR * 0.36,
        Paint()..color = trunk,
      );
      canvas.drawCircle(
        Offset(center.dx - size.width * 0.178, center.dy - size.height * 0.104),
        nodeR * 0.84,
        Paint()..color = trunk,
      );
      canvas.drawCircle(
        Offset(center.dx + size.width * 0.178, center.dy - size.height * 0.104),
        nodeR * 0.84,
        Paint()..color = trunk,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EmblemPainter oldDelegate) =>
      oldDelegate.primary != primary ||
      oldDelegate.accent != accent ||
      oldDelegate.fill != fill ||
      oldDelegate.trunk != trunk ||
      oldDelegate.drawProgress != drawProgress ||
      oldDelegate.showAmbientRing != showAmbientRing;
}
