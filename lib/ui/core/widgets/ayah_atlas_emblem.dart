import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Refined, theme-adaptive Mathani (مَثاني) heirloom emblem:
/// a classical Kairouan ogee-pointed mihrab arch medallion enclosing a sculpted
/// two-layer open Mushaf cradle and a calligraphic paired memory tree with
/// botanical olive/almond leaves and a luminous crown bud.
///
/// Matches `tool/generate_brand_icons.py` 1:1. Zero pointed-star polygons;
/// adapts gracefully to Light (Kairouan Walnut & Antique Brass) and Dark
/// (Warm Burnished Walnut & Brushed Bronze, never harsh yellow).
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
            : const Color(0xFFFFF9F0));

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

  /// Classical Kairouan pointed mihrab arch with optically uniform geometric inset.
  Path _buildMihrabArch(Offset c, double w, double h, {double inset = 0.0}) {
    final hw = w * 0.405 - inset;
    final topY = c.dy - h * 0.475 + inset * 1.42;
    final shY = c.dy - h * 0.035 + inset * 0.12;
    final botY = c.dy + h * 0.445 - inset;
    final cr = math.max(1.5, w * 0.125 - inset * 0.85);
    final spanH = shY - topY;

    return Path()
      ..moveTo(c.dx, topY)
      ..cubicTo(
        c.dx + hw * 0.19,
        topY + spanH * 0.24,
        c.dx + hw,
        shY - spanH * 0.56,
        c.dx + hw,
        shY,
      )
      ..lineTo(c.dx + hw, botY - cr)
      ..quadraticBezierTo(c.dx + hw, botY, c.dx + hw - cr, botY)
      ..lineTo(c.dx - hw + cr, botY)
      ..quadraticBezierTo(c.dx - hw, botY, c.dx - hw, botY - cr)
      ..lineTo(c.dx - hw, shY)
      ..cubicTo(
        c.dx - hw,
        shY - spanH * 0.56,
        c.dx - hw * 0.19,
        topY + spanH * 0.24,
        c.dx,
        topY,
      )
      ..close();
  }

  /// Graceful botanical almond/olive leaf pointed smoothly at both base and tip.
  Path _buildLeafPath(Offset base, Offset tip, {double widthRatio = 0.40}) {
    final dx = tip.dx - base.dx;
    final dy = tip.dy - base.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 0.01) return Path();
    final ux = dx / len;
    final uy = dy / len;
    final nx = -uy;
    final ny = ux;
    final hw = len * widthRatio;

    return Path()
      ..moveTo(base.dx, base.dy)
      ..cubicTo(
        base.dx + ux * len * 0.28 + nx * hw * 0.92,
        base.dy + uy * len * 0.28 + ny * hw * 0.92,
        base.dx + ux * len * 0.72 + nx * hw * 0.66,
        base.dy + uy * len * 0.72 + ny * hw * 0.66,
        tip.dx,
        tip.dy,
      )
      ..cubicTo(
        base.dx + ux * len * 0.72 - nx * hw * 0.66,
        base.dy + uy * len * 0.72 - ny * hw * 0.66,
        base.dx + ux * len * 0.28 - nx * hw * 0.92,
        base.dy + uy * len * 0.28 - ny * hw * 0.92,
        base.dx,
        base.dy,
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

  /// Draws an optically uniform architectural arch band using even-odd fill
  /// so the pointed Kairouan crown stays razor-sharp at every size.
  void _drawArchBand(
    Canvas canvas,
    Offset c,
    double w,
    double h,
    double insetOuter,
    double insetInner,
    Color color,
  ) {
    final band = Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(_buildMihrabArch(c, w, h, inset: insetOuter), Offset.zero)
      ..addPath(_buildMihrabArch(c, w, h, inset: insetInner), Offset.zero);
    canvas.drawPath(band, Paint()..color = color);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final w = size.width;
    final h = size.height;
    final rimW = w * 0.031;

    // Optional soft ambient halo for Splash / Hero
    if (showAmbientRing) {
      final haloT = (drawProgress * 1.15).clamp(0.0, 1.0);
      canvas.drawCircle(
        c,
        w * 0.49 * (0.9 + 0.1 * haloT),
        Paint()
          ..color = accent.withValues(alpha: 0.20 * haloT)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.012,
      );
      canvas.drawCircle(
        c,
        w * 0.47,
        Paint()..color = accent.withValues(alpha: 0.055 * haloT),
      );
    }

    // 1. Warm embossed medallion body inside the Kairouan mihrab arch
    final fillAlpha = ((drawProgress - 0.08) / 0.52).clamp(0.0, 1.0);
    if (fillAlpha > 0.01) {
      final body = _buildMihrabArch(c, w, h, inset: rimW * 0.45);
      final highlight = Color.lerp(fill, accent, 0.24)!.withValues(alpha: fillAlpha);
      final deep = Color.lerp(fill, const Color(0xFF0C0704), 0.34)!.withValues(alpha: fillAlpha);
      canvas.drawPath(
        body,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0.0, -0.38),
            radius: 1.08,
            colors: [highlight, fill.withValues(alpha: fillAlpha), deep],
          ).createShader(Rect.fromCircle(center: c, radius: w * 0.52)),
      );
    }

    // 2. Outer Kairouan mihrab arch rim (progressive stroke during animation, razor-sharp band at rest)
    final strokeT = (drawProgress / 0.65).clamp(0.0, 1.0);
    if (strokeT >= 0.995) {
      _drawArchBand(canvas, c, w, h, 0.0, rimW, accent);
    } else {
      final strokeArch = _buildMihrabArch(c, w, h, inset: rimW * 0.5);
      _drawPartial(
        canvas,
        strokeArch,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = rimW
          ..strokeJoin = StrokeJoin.miter
          ..strokeMiterLimit = 5.0
          ..strokeCap = StrokeCap.round,
        strokeT,
      );
    }

    // 3. Delicate recessed inner manuscript filigree arch
    if (fillAlpha > 0.2) {
      _drawArchBand(
        canvas,
        c,
        w,
        h,
        w * 0.068,
        w * 0.078,
        trunk.withValues(alpha: 0.20 * fillAlpha),
      );
    }

    final spineY = c.dy + h * 0.278;

    // 4. Calligraphic tapered memory tree rising from behind the open Mushaf spine
    final treeT = ((drawProgress - 0.26) / 0.54).clamp(0.0, 1.0);
    if (treeT > 0.01) {
      final trunkT = (treeT * 1.25).clamp(0.0, 1.0);
      final trunkBotY = spineY - h * 0.008;
      final trunkTopY = trunkBotY - (trunkBotY - (c.dy - h * 0.162)) * trunkT;
      final baseHalf = w * 0.019;
      final topHalf = w * (0.019 - 0.0135 * trunkT);
      final taperedTrunk = Path()
        ..moveTo(c.dx - baseHalf, trunkBotY)
        ..lineTo(c.dx - topHalf, trunkTopY)
        ..lineTo(c.dx + topHalf, trunkTopY)
        ..lineTo(c.dx + baseHalf, trunkBotY)
        ..close();
      canvas.drawPath(taperedTrunk, Paint()..color = trunk.withValues(alpha: 0.96));

      // Two harmonious paired upward-sweeping branch tiers («مثاني»)
      final subT = ((treeT - 0.22) / 0.78).clamp(0.0, 1.0);
      if (subT > 0.01) {
        final lowPaint = Paint()
          ..color = trunk.withValues(alpha: 0.96)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.020
          ..strokeCap = StrokeCap.round;
        final upPaint = Paint()
          ..color = trunk.withValues(alpha: 0.96)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.017
          ..strokeCap = StrokeCap.round;

        for (final sx in const [-1.0, 1.0]) {
          final lowPath = Path()
            ..moveTo(c.dx, c.dy + h * 0.135)
            ..cubicTo(
              c.dx + sx * w * 0.018,
              c.dy + h * 0.048,
              c.dx + sx * w * 0.115,
              c.dy + h * 0.056,
              c.dx + sx * w * 0.168,
              c.dy - h * 0.004,
            );
          _drawPartial(canvas, lowPath, lowPaint, subT);

          final upPath = Path()
            ..moveTo(c.dx, c.dy - h * 0.010)
            ..cubicTo(
              c.dx + sx * w * 0.014,
              c.dy - h * 0.078,
              c.dx + sx * w * 0.076,
              c.dy - h * 0.088,
              c.dx + sx * w * 0.112,
              c.dy - h * 0.140,
            );
          _drawPartial(canvas, upPath, upPaint, subT);
        }
      }
    }

    // 5. Botanical almond/olive leaves blooming harmoniously inside the arch
    final leafT = ((drawProgress - 0.62) / 0.38).clamp(0.0, 1.0);
    if (leafT > 0.01) {
      final ivoryPaint = Paint()..color = trunk.withValues(alpha: 0.98 * leafT);
      for (final sx in const [-1.0, 1.0]) {
        final lowBase = Offset(c.dx + sx * w * 0.158, c.dy + h * 0.006);
        final lowTip = Offset.lerp(lowBase, Offset(c.dx + sx * w * 0.242, c.dy - h * 0.088), leafT)!;
        canvas.drawPath(_buildLeafPath(lowBase, lowTip, widthRatio: 0.39), ivoryPaint);

        final upBase = Offset(c.dx + sx * w * 0.105, c.dy - h * 0.130);
        final upTip = Offset.lerp(upBase, Offset(c.dx + sx * w * 0.158, c.dy - h * 0.228), leafT)!;
        canvas.drawPath(_buildLeafPath(upBase, upTip, widthRatio: 0.39), ivoryPaint);
      }

      // Luminous antique-gold crown apex leaf nestled right under the mihrab peak
      final crownBase = Offset(c.dx, c.dy - h * 0.150);
      final crownTip = Offset.lerp(crownBase, Offset(c.dx, c.dy - h * 0.312), leafT)!;
      canvas.drawPath(
        _buildLeafPath(crownBase, crownTip, widthRatio: 0.41),
        Paint()..color = accent.withValues(alpha: leafT),
      );
      final innerBase = Offset(c.dx, c.dy - h * 0.180);
      final innerTip = Offset.lerp(innerBase, Offset(c.dx, c.dy - h * 0.268), leafT)!;
      canvas.drawPath(
        _buildLeafPath(innerBase, innerTip, widthRatio: 0.37),
        Paint()..color = trunk.withValues(alpha: leafT),
      );
    }

    // 6. Sculpted two-layer Open Mushaf cradle drawn IN FRONT of the root spine
    if (treeT > 0.01) {
      final lowerPaint = Paint()
        ..color = accent.withValues(alpha: 0.68 * treeT)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.018
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final lowerBook = Path()
        ..moveTo(c.dx - w * 0.244, spineY - h * 0.010)
        ..quadraticBezierTo(
          c.dx - w * 0.118,
          spineY - h * 0.028,
          c.dx,
          spineY + h * 0.040,
        )
        ..quadraticBezierTo(
          c.dx + w * 0.118,
          spineY - h * 0.028,
          c.dx + w * 0.244,
          spineY - h * 0.010,
        );
      _drawPartial(canvas, lowerBook, lowerPaint, treeT);

      final upperPaint = Paint()
        ..color = accent.withValues(alpha: 0.98 * treeT)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final upperLeft = Path()
        ..moveTo(c.dx, spineY + h * 0.008)
        ..cubicTo(
          c.dx - w * 0.068,
          spineY - h * 0.060,
          c.dx - w * 0.166,
          spineY - h * 0.064,
          c.dx - w * 0.240,
          spineY - h * 0.038,
        );
      final upperRight = Path()
        ..moveTo(c.dx, spineY + h * 0.008)
        ..cubicTo(
          c.dx + w * 0.068,
          spineY - h * 0.060,
          c.dx + w * 0.166,
          spineY - h * 0.064,
          c.dx + w * 0.240,
          spineY - h * 0.038,
        );
      _drawPartial(canvas, upperLeft, upperPaint, treeT);
      _drawPartial(canvas, upperRight, upperPaint, treeT);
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

/// Convenience helper returning the dedicated warm burnished walnut brown logo
/// tones for dark mode (never harsh yellow!) and classic Kairouan walnut/brass
/// tones for light mode.
(Color fill, Color accent, Color trunk) ayahAtlasLogoColors({required bool isDark}) {
  if (isDark) {
    return (
      const Color(0xFF4B3121), // Deep burnished walnut brown
      const Color(0xFFC99866), // Warm brushed bronze rim
      const Color(0xFFF8EFE4), // Soft parchment ivory tree
    );
  }
  return (
    const Color(0xFF6B3E26), // Classic Kairouan walnut brown
    const Color(0xFFC4923E), // Warm antique brass rim
    const Color(0xFFFFFCF6), // Crisp vellum tree
  );
}
