import 'package:flutter/material.dart';

/// Refined, theme-adaptive AyahAtlas emblem:
/// a classic rounded Kairouan mihrab arch medallion enclosing a calligraphic
/// branching memory tree resting on an open manuscript base.
/// Zero pointed-star polygons; adapts gracefully to Light (Walnut & Brass)
/// and Dark (Warm Burnished Brown, never harsh yellow/gold).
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
            ? const Color(0xFF1F1610)
            : const Color(0xFFFFF8EE));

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

  /// Smooth Kairouan pointed-arch mihrab crest rounded gracefully at shoulders & base.
  Path _buildMihrabShield(Offset c, double w, double h) {
    final halfW = w * 0.46;
    final topY = c.dy - h * 0.46;
    final shoulderY = c.dy - h * 0.10;
    final botY = c.dy + h * 0.44;
    final cornerR = w * 0.14;

    return Path()
      ..moveTo(c.dx, topY)
      ..cubicTo(
        c.dx + halfW * 0.42,
        topY + h * 0.08,
        c.dx + halfW,
        shoulderY - h * 0.16,
        c.dx + halfW,
        shoulderY + h * 0.02,
      )
      ..lineTo(c.dx + halfW, botY - cornerR)
      ..quadraticBezierTo(c.dx + halfW, botY, c.dx + halfW - cornerR, botY)
      ..lineTo(c.dx - halfW + cornerR, botY)
      ..quadraticBezierTo(c.dx - halfW, botY, c.dx - halfW, botY - cornerR)
      ..lineTo(c.dx - halfW, shoulderY + h * 0.02)
      ..cubicTo(
        c.dx - halfW,
        shoulderY - h * 0.16,
        c.dx - halfW * 0.42,
        topY + h * 0.08,
        c.dx,
        topY,
      )
      ..close();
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
    final c = Offset(size.width / 2, size.height / 2);
    final shield = _buildMihrabShield(c, size.width, size.height);

    // Optional soft ambient circular halo for Splash / Hero
    if (showAmbientRing) {
      final haloT = (drawProgress * 1.15).clamp(0.0, 1.0);
      canvas.drawCircle(
        c,
        size.width * 0.49 * (0.9 + 0.1 * haloT),
        Paint()
          ..color = accent.withValues(alpha: 0.22 * haloT)
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.014,
      );
      canvas.drawCircle(
        c,
        size.width * 0.47,
        Paint()..color = accent.withValues(alpha: 0.06 * haloT),
      );
    }

    // 1. Warm burnished medallion body with subtle embossed radial sheen
    final fillAlpha = ((drawProgress - 0.1) / 0.55).clamp(0.0, 1.0);
    if (fillAlpha > 0.01) {
      final highlight = Color.lerp(fill, accent, 0.22)!.withValues(alpha: fillAlpha);
      final deep = Color.lerp(fill, Colors.black, 0.22)!.withValues(alpha: fillAlpha);
      canvas.drawPath(
        shield,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0.0, -0.35),
            radius: 1.05,
            colors: [highlight, fill.withValues(alpha: fillAlpha), deep],
          ).createShader(Rect.fromCircle(center: c, radius: size.width * 0.5)),
      );
    }

    // 2. Outer refined arch border
    final strokeT = (drawProgress / 0.68).clamp(0.0, 1.0);
    _drawPartial(
      canvas,
      shield,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.030
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
      strokeT,
    );

    // Subtle inner concentric arch filigree
    if (fillAlpha > 0.2) {
      final inner = _buildMihrabShield(
        Offset(c.dx, c.dy + size.height * 0.006),
        size.width * 0.80,
        size.height * 0.80,
      );
      canvas.drawPath(
        inner,
        Paint()
          ..color = trunk.withValues(alpha: 0.16 * fillAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.012,
      );
    }

    // 3. Calligraphic memory-tree rising from an open-book base curve
    final treeT = ((drawProgress - 0.30) / 0.55).clamp(0.0, 1.0);
    if (treeT > 0.01) {
      final branchPaint = Paint()
        ..color = trunk.withValues(alpha: 0.94)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.038
        ..strokeCap = StrokeCap.round;

      final rootY = c.dy + size.height * 0.24;
      final forkY = c.dy + size.height * 0.05;
      final topY = c.dy - size.height * 0.14;

      final trunkPath = Path()
        ..moveTo(c.dx, rootY)
        ..lineTo(c.dx, topY);
      _drawPartial(canvas, trunkPath, branchPaint, (treeT * 1.25).clamp(0.0, 1.0));

      final subT = ((treeT - 0.25) / 0.75).clamp(0.0, 1.0);
      if (subT > 0.01) {
        final leftPath = Path()
          ..moveTo(c.dx, forkY)
          ..cubicTo(
            c.dx,
            c.dy - size.height * 0.03,
            c.dx - size.width * 0.15,
            c.dy - size.height * 0.02,
            c.dx - size.width * 0.175,
            c.dy - size.height * 0.075,
          );
        final rightPath = Path()
          ..moveTo(c.dx, forkY)
          ..cubicTo(
            c.dx,
            c.dy - size.height * 0.03,
            c.dx + size.width * 0.15,
            c.dy - size.height * 0.02,
            c.dx + size.width * 0.175,
            c.dy - size.height * 0.075,
          );
        _drawPartial(canvas, leftPath, branchPaint, subT);
        _drawPartial(canvas, rightPath, branchPaint, subT);
      }

      // Open-book / manuscript cradle curve at base of tree
      final bookPath = Path()
        ..moveTo(c.dx - size.width * 0.20, rootY - size.height * 0.015)
        ..quadraticBezierTo(
          c.dx - size.width * 0.08,
          rootY - size.height * 0.04,
          c.dx,
          rootY + size.height * 0.01,
        )
        ..quadraticBezierTo(
          c.dx + size.width * 0.08,
          rootY - size.height * 0.04,
          c.dx + size.width * 0.20,
          rootY - size.height * 0.015,
        );
      _drawPartial(
        canvas,
        bookPath,
        Paint()
          ..color = accent.withValues(alpha: 0.92 * treeT)
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.026
          ..strokeCap = StrokeCap.round,
        treeT,
      );
    }

    // 4. Three calm oval leaf buds blooming at the branch tips
    final nodeT = ((drawProgress - 0.65) / 0.35).clamp(0.0, 1.0);
    if (nodeT > 0.01) {
      final nodeR = size.width * 0.046 * nodeT;
      final topCy = c.dy - size.height * 0.168;
      canvas.drawCircle(Offset(c.dx, topCy), nodeR * 1.02, Paint()..color = accent);
      canvas.drawCircle(Offset(c.dx, topCy), nodeR * 0.38, Paint()..color = trunk);
      canvas.drawCircle(
        Offset(c.dx - size.width * 0.178, c.dy - size.height * 0.086),
        nodeR * 0.80,
        Paint()..color = trunk,
      );
      canvas.drawCircle(
        Offset(c.dx + size.width * 0.178, c.dy - size.height * 0.086),
        nodeR * 0.80,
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

/// Convenience helper returning the dedicated warm brown logo tones for dark mode
/// (never harsh yellow/gold!) and walnut/antique-brass tones for light mode.
(Color fill, Color accent, Color trunk) ayahAtlasLogoColors({required bool isDark}) {
  if (isDark) {
    return (
      const Color(0xFF4B3121), // Deep roasted walnut brown
      const Color(0xFFA07452), // Warm cinnamon-bronze rim
      const Color(0xFFF6EBE0), // Soft parchment ivory tree
    );
  }
  return (
    const Color(0xFF6B3E26), // Classic Kairouan walnut brown
    const Color(0xFFB58430), // Muted antique brass rim
    const Color(0xFFFFFCF6), // Crisp vellum tree
  );
}
