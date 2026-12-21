import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Semantic visual cue identifiers tied strictly to the literal meaning of each ayah.
/// Never decorative filler — each cue acts as a calm, dignified spatial memory anchor
/// (matching the spirit of the founder's Surah An-Naba reference while staying crisp at every DPI).
enum AyahCueKind {
  question,
  emphasisCheck,
  earthPath,
  mountains,
  pairs,
  sleepRest,
  nightMoon,
  dayDawn,
  heavensLayers,
  sunLamp,
  rainCloud,
  grainSprout,
  gardenTree,
  trumpetHour,
  skyGates,
  mirageWaves,
  warningFlame,
  scalesJustice,
  cupPure,
  ranksMajesty,
  angelStream,
  heartPulse,
  staffSign,
  clockHour,
  waterPasture,
}

/// Renders a rich two-tone custom vector illustration inside a luminous halo medallion.
/// Zero reliance on inconsistent OS emoji glyphs!
class AyahVisualCue extends StatelessWidget {
  const AyahVisualCue({
    super.key,
    required this.kind,
    required this.color,
    required this.backgroundColor,
    this.size = 32,
    this.caption,
  });

  final AyahCueKind kind;
  final Color color;
  final Color backgroundColor;
  final double size;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            backgroundColor,
            Color.alphaBlend(color.withValues(alpha: 0.14), backgroundColor),
          ],
        ),
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.55), width: 1.35),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.16),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: EdgeInsets.all(size * 0.18),
      child: CustomPaint(
        painter: _CuePainter(kind: kind, color: color),
      ),
    );

    if (caption == null || caption!.isEmpty) return badge;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        const SizedBox(height: 2),
        Text(
          caption!,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: color,
            height: 1.1,
          ),
        ),
      ],
    );
  }
}

class _CuePainter extends CustomPainter {
  _CuePainter({required this.kind, required this.color});

  final AyahCueKind kind;
  final Color color;

  Paint _stroke([double w = 1.6]) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint _fill([double alpha = 1.0]) => Paint()
    ..color = color.withValues(alpha: alpha)
    ..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    switch (kind) {
      case AyahCueKind.question:
        final p = Path()
          ..moveTo(w * 0.30, h * 0.32)
          ..cubicTo(w * 0.30, h * 0.08, w * 0.72, h * 0.08, w * 0.70, h * 0.34)
          ..cubicTo(w * 0.68, h * 0.50, w * 0.50, h * 0.48, w * 0.50, h * 0.64);
        canvas.drawPath(p, _stroke(1.8));
        canvas.drawCircle(Offset(cx, h * 0.84), w * 0.08, _fill());

      case AyahCueKind.emphasisCheck:
        final p = Path()
          ..moveTo(w * 0.16, h * 0.54)
          ..lineTo(w * 0.40, h * 0.78)
          ..lineTo(w * 0.84, h * 0.24);
        canvas.drawPath(p, _stroke(2.0));

      case AyahCueKind.earthPath:
        // Curved rolling ground with winding road
        final ground = Path()
          ..moveTo(w * 0.08, h * 0.78)
          ..quadraticBezierTo(cx, h * 0.56, w * 0.92, h * 0.78);
        canvas.drawPath(ground, _stroke(1.5));
        final road = Path()
          ..moveTo(w * 0.46, h * 0.22)
          ..quadraticBezierTo(w * 0.66, h * 0.46, w * 0.28, h * 0.84);
        canvas.drawPath(road, _stroke(1.7));
        final road2 = Path()
          ..moveTo(w * 0.56, h * 0.22)
          ..quadraticBezierTo(w * 0.80, h * 0.48, w * 0.58, h * 0.84);
        canvas.drawPath(road2, _stroke(1.3));

      case AyahCueKind.mountains:
        // Twin peaks anchored like pegs (أوتادًا / أرساها)
        final m1 = Path()
          ..moveTo(w * 0.06, h * 0.78)
          ..lineTo(w * 0.38, h * 0.20)
          ..lineTo(w * 0.68, h * 0.78)
          ..close();
        canvas.drawPath(m1, _fill(0.18));
        canvas.drawPath(m1, _stroke(1.5));
        final m2 = Path()
          ..moveTo(w * 0.42, h * 0.78)
          ..lineTo(w * 0.68, h * 0.34)
          ..lineTo(w * 0.94, h * 0.78)
          ..close();
        canvas.drawPath(m2, _fill(0.28));
        canvas.drawPath(m2, _stroke(1.5));
        // Subtle peg/root line underneath
        canvas.drawLine(Offset(w * 0.14, h * 0.88), Offset(w * 0.86, h * 0.88), _stroke(1.2));

      case AyahCueKind.pairs:
        // Two harmonious overlapping circles (أزواجًا)
        canvas.drawCircle(Offset(w * 0.36, cy), w * 0.24, _fill(0.14));
        canvas.drawCircle(Offset(w * 0.36, cy), w * 0.24, _stroke(1.5));
        canvas.drawCircle(Offset(w * 0.64, cy), w * 0.24, _fill(0.14));
        canvas.drawCircle(Offset(w * 0.64, cy), w * 0.24, _stroke(1.5));

      case AyahCueKind.sleepRest:
        // Gentle crescent + small stars (سباتًا)
        final z = Path()
          ..moveTo(w * 0.20, h * 0.30)
          ..lineTo(w * 0.50, h * 0.30)
          ..lineTo(w * 0.20, h * 0.62)
          ..lineTo(w * 0.50, h * 0.62);
        canvas.drawPath(z, _stroke(1.6));
        final z2 = Path()
          ..moveTo(w * 0.60, h * 0.52)
          ..lineTo(w * 0.82, h * 0.52)
          ..lineTo(w * 0.60, h * 0.78)
          ..lineTo(w * 0.82, h * 0.78);
        canvas.drawPath(z2, _stroke(1.3));

      case AyahCueKind.nightMoon:
        // Dignified crescent moon + tiny star
        final outer = Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.36));
        final cut = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.62, h * 0.40), radius: w * 0.30));
        final crescent = Path.combine(PathOperation.difference, outer, cut);
        canvas.drawPath(crescent, _fill(0.85));
        canvas.drawCircle(Offset(w * 0.76, h * 0.24), w * 0.06, _fill());

      case AyahCueKind.dayDawn:
        // Rising horizon sun rays (النهار معاشًا)
        canvas.drawLine(Offset(w * 0.08, h * 0.74), Offset(w * 0.92, h * 0.74), _stroke(1.6));
        final arc = Rect.fromCircle(center: Offset(cx, h * 0.74), radius: w * 0.26);
        canvas.drawArc(arc, math.pi, math.pi, true, _fill(0.25));
        canvas.drawArc(arc, math.pi, math.pi, false, _stroke(1.6));
        for (final deg in [210, 240, 270, 300, 330]) {
          final rad = deg * math.pi / 180;
          canvas.drawLine(
            Offset(cx + math.cos(rad) * w * 0.33, h * 0.74 + math.sin(rad) * w * 0.33),
            Offset(cx + math.cos(rad) * w * 0.44, h * 0.74 + math.sin(rad) * w * 0.44),
            _stroke(1.3),
          );
        }

      case AyahCueKind.heavensLayers:
        // Layered celestial domes (سبعًا شدادًا)
        for (var i = 0; i < 4; i++) {
          final pad = i * w * 0.095;
          final rect = Rect.fromLTRB(pad, h * 0.16 + i * h * 0.14, w - pad, h * 1.15);
          canvas.drawArc(rect, math.pi * 1.1, math.pi * 0.8, false, _stroke(1.4));
        }

      case AyahCueKind.sunLamp:
        // Radiant blazing lamp (سراجًا وهاجًا)
        canvas.drawCircle(Offset(cx, cy), w * 0.22, _fill(0.30));
        canvas.drawCircle(Offset(cx, cy), w * 0.22, _stroke(1.6));
        for (var i = 0; i < 8; i++) {
          final rad = (i * 45) * math.pi / 180;
          canvas.drawLine(
            Offset(cx + math.cos(rad) * w * 0.31, cy + math.sin(rad) * w * 0.31),
            Offset(cx + math.cos(rad) * w * 0.45, cy + math.sin(rad) * w * 0.45),
            _stroke(1.4),
          );
        }

      case AyahCueKind.rainCloud:
        // Crisp cloud with 3 diagonal pouring raindrops (ماءً ثجاجًا)
        final cloud = Path()
          ..moveTo(w * 0.22, h * 0.56)
          ..cubicTo(w * 0.04, h * 0.56, w * 0.06, h * 0.30, w * 0.28, h * 0.30)
          ..cubicTo(w * 0.34, h * 0.12, w * 0.64, h * 0.12, w * 0.68, h * 0.30)
          ..cubicTo(w * 0.90, h * 0.28, w * 0.94, h * 0.56, w * 0.76, h * 0.56)
          ..close();
        canvas.drawPath(cloud, _fill(0.20));
        canvas.drawPath(cloud, _stroke(1.5));
        for (final x in [0.28, 0.50, 0.70]) {
          canvas.drawLine(Offset(w * x, h * 0.68), Offset(w * (x - 0.08), h * 0.88), _stroke(1.6));
        }

      case AyahCueKind.grainSprout:
        // Delicate sprouting stem & dual leaves (حبًا ونباتًا)
        canvas.drawLine(Offset(cx, h * 0.88), Offset(cx, h * 0.36), _stroke(1.6));
        final left = Path()
          ..moveTo(cx, h * 0.66)
          ..quadraticBezierTo(w * 0.16, h * 0.60, w * 0.18, h * 0.38)
          ..quadraticBezierTo(w * 0.42, h * 0.42, cx, h * 0.66);
        final right = Path()
          ..moveTo(cx, h * 0.54)
          ..quadraticBezierTo(w * 0.84, h * 0.48, w * 0.82, h * 0.26)
          ..quadraticBezierTo(w * 0.58, h * 0.30, cx, h * 0.54);
        canvas.drawPath(left, _fill(0.28));
        canvas.drawPath(left, _stroke(1.3));
        canvas.drawPath(right, _fill(0.28));
        canvas.drawPath(right, _stroke(1.3));

      case AyahCueKind.gardenTree:
        // Lush intertwined canopy tree (جناتٍ ألفافًا)
        canvas.drawLine(Offset(cx, h * 0.88), Offset(cx, h * 0.56), _stroke(1.8));
        canvas.drawCircle(Offset(w * 0.34, h * 0.44), w * 0.20, _fill(0.22));
        canvas.drawCircle(Offset(w * 0.66, h * 0.44), w * 0.20, _fill(0.22));
        canvas.drawCircle(Offset(cx, h * 0.28), w * 0.22, _fill(0.32));
        canvas.drawCircle(Offset(cx, h * 0.36), w * 0.28, _stroke(1.2));

      case AyahCueKind.trumpetHour:
        // Expanding sound waves (يُنفخ في الصور)
        canvas.drawCircle(Offset(w * 0.22, cy), w * 0.10, _fill(0.75));
        for (final r in [0.24, 0.42, 0.60]) {
          final rect = Rect.fromCircle(center: Offset(w * 0.22, cy), radius: w * r);
          canvas.drawArc(rect, -0.8, 1.6, false, _stroke(1.4));
        }

      case AyahCueKind.skyGates:
        // Double arched celestial gate (فُتحت السماء فكانت أبوابًا)
        final gate = Path()
          ..moveTo(w * 0.16, h * 0.86)
          ..lineTo(w * 0.16, h * 0.44)
          ..quadraticBezierTo(cx, h * 0.08, w * 0.84, h * 0.44)
          ..lineTo(w * 0.84, h * 0.86);
        canvas.drawPath(gate, _fill(0.16));
        canvas.drawPath(gate, _stroke(1.6));
        canvas.drawLine(Offset(cx, h * 0.22), Offset(cx, h * 0.86), _stroke(1.3));

      case AyahCueKind.mirageWaves:
        // Shimmering wavy lines (سرابًا)
        for (final y in [0.30, 0.52, 0.74]) {
          final p = Path()
            ..moveTo(w * 0.10, h * y)
            ..quadraticBezierTo(w * 0.30, h * (y - 0.10), cx, h * y)
            ..quadraticBezierTo(w * 0.70, h * (y + 0.10), w * 0.90, h * y);
          canvas.drawPath(p, _stroke(1.4));
        }

      case AyahCueKind.warningFlame:
        // Calm dignified flame outline (جهنم / الجحيم)
        final f = Path()
          ..moveTo(cx, h * 0.12)
          ..cubicTo(w * 0.84, h * 0.40, w * 0.82, h * 0.86, cx, h * 0.88)
          ..cubicTo(w * 0.18, h * 0.86, w * 0.16, h * 0.42, cx, h * 0.12);
        canvas.drawPath(f, _fill(0.22));
        canvas.drawPath(f, _stroke(1.6));

      case AyahCueKind.scalesJustice:
        // Balanced justice scales (جزاءً وفاقًا / يوم الفصل)
        canvas.drawLine(Offset(cx, h * 0.18), Offset(cx, h * 0.84), _stroke(1.6));
        canvas.drawLine(Offset(w * 0.16, h * 0.30), Offset(w * 0.84, h * 0.30), _stroke(1.6));
        canvas.drawLine(Offset(w * 0.22, h * 0.30), Offset(w * 0.14, h * 0.58), _stroke(1.1));
        canvas.drawLine(Offset(w * 0.22, h * 0.30), Offset(w * 0.30, h * 0.58), _stroke(1.1));
        canvas.drawLine(Offset(w * 0.78, h * 0.30), Offset(w * 0.70, h * 0.58), _stroke(1.1));
        canvas.drawLine(Offset(w * 0.78, h * 0.30), Offset(w * 0.86, h * 0.58), _stroke(1.1));
        canvas.drawArc(Rect.fromLTRB(w * 0.08, h * 0.52, w * 0.36, h * 0.68), 0, math.pi, false, _stroke(1.4));
        canvas.drawArc(Rect.fromLTRB(w * 0.64, h * 0.52, w * 0.92, h * 0.68), 0, math.pi, false, _stroke(1.4));

      case AyahCueKind.cupPure:
        // Simple goblet cup (كأسًا دهاقًا)
        final cup = Path()
          ..moveTo(w * 0.24, h * 0.20)
          ..lineTo(w * 0.76, h * 0.20)
          ..quadraticBezierTo(w * 0.72, h * 0.62, cx, h * 0.62)
          ..quadraticBezierTo(w * 0.28, h * 0.62, w * 0.24, h * 0.20);
        canvas.drawPath(cup, _fill(0.22));
        canvas.drawPath(cup, _stroke(1.5));
        canvas.drawLine(Offset(cx, h * 0.62), Offset(cx, h * 0.84), _stroke(1.5));
        canvas.drawLine(Offset(w * 0.32, h * 0.84), Offset(w * 0.68, h * 0.84), _stroke(1.5));

      case AyahCueKind.ranksMajesty:
        // Dignified vertical ranks (يقوم الروح والملائكة صفًا)
        for (final x in [0.22, 0.40, 0.58, 0.76]) {
          canvas.drawCircle(Offset(w * x, h * 0.26), w * 0.06, _fill(0.8));
          canvas.drawLine(Offset(w * x, h * 0.38), Offset(w * x, h * 0.82), _stroke(1.5));
        }

      case AyahCueKind.angelStream:
        // Flowing upward arcs (النازعات / السابحات / المدبرات)
        for (final off in [0.0, 0.24]) {
          final p = Path()
            ..moveTo(w * 0.16, h * (0.76 - off))
            ..cubicTo(w * 0.40, h * (0.72 - off), w * 0.52, h * (0.36 - off * 0.6), w * 0.84, h * (0.30 - off * 0.4));
          canvas.drawPath(p, _stroke(1.6));
        }

      case AyahCueKind.heartPulse:
        // Trembling heartbeat line (قلوب يومئذ واجفة)
        final pulse = Path()
          ..moveTo(w * 0.08, cy)
          ..lineTo(w * 0.28, cy)
          ..lineTo(w * 0.40, h * 0.22)
          ..lineTo(w * 0.56, h * 0.78)
          ..lineTo(w * 0.68, h * 0.38)
          ..lineTo(w * 0.78, cy)
          ..lineTo(w * 0.92, cy);
        canvas.drawPath(pulse, _stroke(1.7));

      case AyahCueKind.staffSign:
        // Straight noble staff + sparkle star (قصة موسى / الآية الكبرى)
        canvas.drawLine(Offset(w * 0.26, h * 0.86), Offset(w * 0.74, h * 0.20), _stroke(2.0));
        canvas.drawCircle(Offset(w * 0.26, h * 0.28), w * 0.08, _fill(0.7));

      case AyahCueKind.clockHour:
        // Minimal serene clock (يسألونك عن الساعة)
        canvas.drawCircle(Offset(cx, cy), w * 0.38, _fill(0.14));
        canvas.drawCircle(Offset(cx, cy), w * 0.38, _stroke(1.6));
        canvas.drawLine(Offset(cx, cy), Offset(cx, h * 0.28), _stroke(1.6));
        canvas.drawLine(Offset(cx, cy), Offset(w * 0.70, cy), _stroke(1.6));

      case AyahCueKind.waterPasture:
        // Water droplet over lush wave (أخرج منها ماءها ومرعاها)
        final drop = Path()
          ..moveTo(cx, h * 0.14)
          ..cubicTo(w * 0.78, h * 0.46, w * 0.74, h * 0.70, cx, h * 0.70)
          ..cubicTo(w * 0.26, h * 0.70, w * 0.22, h * 0.46, cx, h * 0.14);
        canvas.drawPath(drop, _fill(0.28));
        canvas.drawPath(drop, _stroke(1.5));
        final wave = Path()
          ..moveTo(w * 0.12, h * 0.84)
          ..quadraticBezierTo(w * 0.32, h * 0.74, cx, h * 0.84)
          ..quadraticBezierTo(w * 0.68, h * 0.94, w * 0.88, h * 0.84);
        canvas.drawPath(wave, _stroke(1.4));
    }
  }

  @override
  bool shouldRepaint(covariant _CuePainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}
