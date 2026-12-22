part of 'quran_motif_icon.dart';

/// Paints delicate, single-weight antique-brass Islamic manuscript line-art
/// glyphs inspired by fine Mushaf ornamentation (zero cartoon fill, zero faces).
/// Covers the signature Quranic motifs prominently; returns `false` to fall back
/// to the standard monochrome stroke painter for remaining motifs.
bool _paintBrassLineGlyph(
  Canvas canvas,
  Size size,
  AyahCueKind kind,
  Color ink,
) {
  final w = size.width;
  final h = size.height;
  final cx = w / 2;
  final cy = h / 2;
  final sw = (w * 0.052).clamp(1.15, 2.1);

  Paint st([double? width, double alpha = 1.0]) => Paint()
    ..color = ink.withValues(alpha: alpha)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width ?? sw
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint fl([double alpha = 1.0]) => Paint()
    ..color = ink.withValues(alpha: alpha)
    ..style = PaintingStyle.fill;

  switch (kind) {
    case AyahCueKind.earthPath:
      // Gentle arched earth horizon with small dome hill & distant sun dot (78:6)
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, h * 0.90), width: w * 0.96, height: h * 0.68),
        math.pi * 1.12,
        math.pi * 0.76,
        false,
        st(),
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(w * 0.34, h * 0.72), width: w * 0.44, height: h * 0.34),
        math.pi,
        math.pi,
        false,
        st(sw * 0.85, 0.78),
      );
      canvas.drawCircle(Offset(w * 0.68, h * 0.34), w * 0.11, st(sw * 0.9));
      return true;

    case AyahCueKind.mountains:
      // Crisp overlapping twin line peaks grounded on a fine horizon (78:7)
      final p1 = Path()
        ..moveTo(w * 0.06, h * 0.78)
        ..lineTo(w * 0.36, h * 0.24)
        ..lineTo(w * 0.66, h * 0.78);
      final p2 = Path()
        ..moveTo(w * 0.42, h * 0.78)
        ..lineTo(w * 0.68, h * 0.34)
        ..lineTo(w * 0.94, h * 0.78);
      canvas.drawPath(p1, st());
      canvas.drawPath(p2, st());
      // Fine ridge lines for manuscript engraving feel
      final ridge = Path()
        ..moveTo(w * 0.28, h * 0.40)
        ..lineTo(w * 0.36, h * 0.46)
        ..lineTo(w * 0.44, h * 0.40);
      canvas.drawPath(ridge, st(sw * 0.75, 0.75));
      canvas.drawLine(Offset(w * 0.06, h * 0.78), Offset(w * 0.94, h * 0.78), st());
      return true;

    case AyahCueKind.pairs:
      // Elegant interlocking twin fine rings (78:8)
      canvas.drawCircle(Offset(w * 0.36, h * 0.56), w * 0.23, st());
      canvas.drawCircle(Offset(w * 0.64, h * 0.56), w * 0.23, st());
      canvas.drawCircle(Offset(w * 0.36, h * 0.22), w * 0.055, st(sw * 0.85));
      canvas.drawCircle(Offset(w * 0.64, h * 0.22), w * 0.055, st(sw * 0.85));
      return true;

    case AyahCueKind.sleepRest:
      // Serene closed-rest arc with fine radiating lashes (78:9 — zero face!)
      final arc = Rect.fromLTRB(w * 0.14, h * 0.22, w * 0.86, h * 0.64);
      canvas.drawArc(arc, 0.12, math.pi - 0.24, false, st(sw * 1.15));
      for (final (x0, y0, x1, y1) in [
        (0.24, 0.54, 0.18, 0.68),
        (0.36, 0.61, 0.33, 0.76),
        (0.50, 0.64, 0.50, 0.79),
        (0.64, 0.61, 0.67, 0.76),
        (0.76, 0.54, 0.82, 0.68),
      ]) {
        canvas.drawLine(Offset(w * x0, h * y0), Offset(w * x1, h * y1), st(sw * 0.82, 0.88));
      }
      return true;

    case AyahCueKind.nightMoon:
      // Delicate crescent outline with two tiny four-point stars (78:10)
      final outer = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.46, cy), radius: w * 0.35));
      final cut = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.60, h * 0.40), radius: w * 0.29));
      canvas.drawPath(Path.combine(PathOperation.difference, outer, cut), st(sw * 1.05));
      void tinyStar(double x, double y, double r) {
        final s = Path()
          ..moveTo(w * x, h * (y - r))
          ..lineTo(w * x, h * (y + r))
          ..moveTo(w * (x - r), h * y)
          ..lineTo(w * (x + r), h * y);
        canvas.drawPath(s, st(sw * 0.8));
      }
      tinyStar(0.76, 0.28, 0.08);
      tinyStar(0.64, 0.16, 0.045);
      return true;

    case AyahCueKind.dayDawn:
    case AyahCueKind.dawnLight:
      // Fine rising half-sun over twin horizon lines (78:11)
      canvas.drawLine(Offset(w * 0.08, h * 0.68), Offset(w * 0.92, h * 0.68), st());
      canvas.drawLine(Offset(w * 0.18, h * 0.80), Offset(w * 0.82, h * 0.80), st(sw * 0.85, 0.78));
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, h * 0.68), radius: w * 0.24),
        math.pi,
        math.pi,
        false,
        st(sw * 1.05),
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, h * 0.68), radius: w * 0.12),
        math.pi,
        math.pi,
        false,
        st(sw * 0.75, 0.65),
      );
      for (final deg in [205, 228, 250, 270, 290, 312, 335]) {
        final rad = deg * math.pi / 180;
        canvas.drawLine(
          Offset(cx + math.cos(rad) * w * 0.31, h * 0.68 + math.sin(rad) * w * 0.31),
          Offset(cx + math.cos(rad) * w * 0.43, h * 0.68 + math.sin(rad) * w * 0.43),
          st(sw * 0.82),
        );
      }
      return true;

    case AyahCueKind.heavensLayers:
      // Seven delicate nested concentric sky arches (78:12)
      for (var i = 0; i < 6; i++) {
        final r = w * (0.62 - i * 0.08);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, h * 0.96), radius: r),
          math.pi * 1.18,
          math.pi * 0.64,
          false,
          st(sw * 0.85, 1.0 - i * 0.06),
        );
      }
      return true;

    case AyahCueKind.sunLamp:
      // Authentic 8-point Islamic geometric rub'-el-hizb sun medallion (78:13)
      final s1 = Rect.fromCenter(center: Offset(cx, cy), width: w * 0.54, height: h * 0.54);
      canvas.drawRect(s1, st(sw * 1.0));
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(math.pi / 4);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: w * 0.54, height: h * 0.54), st(sw * 1.0));
      canvas.restore();
      canvas.drawCircle(Offset(cx, cy), w * 0.14, st(sw * 0.9));
      return true;

    case AyahCueKind.rainCloud:
      // Serene fine-line rain cloud with 3 neat teardrop streaks (78:14)
      final cloud = Path()
        ..moveTo(w * 0.24, h * 0.54)
        ..cubicTo(w * 0.08, h * 0.54, w * 0.08, h * 0.30, w * 0.28, h * 0.30)
        ..cubicTo(w * 0.34, h * 0.14, w * 0.62, h * 0.14, w * 0.66, h * 0.30)
        ..cubicTo(w * 0.88, h * 0.28, w * 0.92, h * 0.54, w * 0.74, h * 0.54)
        ..close();
      canvas.drawPath(cloud, st(sw * 1.05));
      for (final x in [0.30, 0.49, 0.68]) {
        final drop = Path()
          ..moveTo(w * x, h * 0.66)
          ..quadraticBezierTo(w * (x + 0.06), h * 0.80, w * x, h * 0.84)
          ..quadraticBezierTo(w * (x - 0.06), h * 0.80, w * x, h * 0.66);
        canvas.drawPath(drop, fl(0.75));
      }
      return true;

    case AyahCueKind.bookKitab:
      final left = Path()
        ..moveTo(cx, h * 0.26)
        ..quadraticBezierTo(w * 0.28, h * 0.18, w * 0.10, h * 0.26)
        ..lineTo(w * 0.10, h * 0.78)
        ..quadraticBezierTo(w * 0.28, h * 0.70, cx, h * 0.80)
        ..close();
      final right = Path()
        ..moveTo(cx, h * 0.26)
        ..quadraticBezierTo(w * 0.72, h * 0.18, w * 0.90, h * 0.26)
        ..lineTo(w * 0.90, h * 0.78)
        ..quadraticBezierTo(w * 0.72, h * 0.70, cx, h * 0.80)
        ..close();
      canvas.drawPath(left, st());
      canvas.drawPath(right, st());
      for (final y in [0.40, 0.52, 0.64]) {
        canvas.drawLine(Offset(w * 0.20, h * y), Offset(w * 0.41, h * y), st(sw * 0.7, 0.65));
        canvas.drawLine(Offset(w * 0.59, h * y), Offset(w * 0.80, h * y), st(sw * 0.7, 0.65));
      }
      return true;

    case AyahCueKind.lockedSeal:
      // Solid-tinted brass heart-seal padlock (clear symbol of sealed hearts / barrier)
      canvas.drawArc(
        Rect.fromLTWH(w * 0.30, h * 0.13, w * 0.40, h * 0.36),
        math.pi,
        math.pi,
        false,
        st(sw * 1.2),
      );
      final lockBody = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.19, h * 0.42, w * 0.62, h * 0.44),
        Radius.circular(w * 0.12),
      );
      canvas.drawRRect(lockBody, fl(0.18));
      canvas.drawRRect(lockBody, st(sw * 1.15));
      canvas.drawCircle(Offset(cx, h * 0.60), w * 0.075, fl(0.92));
      canvas.drawLine(Offset(cx, h * 0.65), Offset(cx, h * 0.74), st(sw * 1.05));
      return true;

    case AyahCueKind.warningFlame:
      final outer = Path()
        ..moveTo(cx, h * 0.12)
        ..cubicTo(w * 0.86, h * 0.42, w * 0.82, h * 0.86, cx, h * 0.88)
        ..cubicTo(w * 0.18, h * 0.86, w * 0.14, h * 0.42, cx, h * 0.12);
      final inner = Path()
        ..moveTo(cx, h * 0.44)
        ..cubicTo(w * 0.66, h * 0.58, w * 0.62, h * 0.84, cx, h * 0.86)
        ..cubicTo(w * 0.38, h * 0.84, w * 0.34, h * 0.58, cx, h * 0.44);
      canvas.drawPath(outer, st(sw * 1.05));
      canvas.drawPath(inner, st(sw * 0.82, 0.72));
      return true;

    case AyahCueKind.kaabaHouse:
      canvas.drawRect(Rect.fromLTWH(w * 0.20, h * 0.22, w * 0.60, h * 0.62), st(sw * 1.05));
      canvas.drawLine(Offset(w * 0.20, h * 0.38), Offset(w * 0.80, h * 0.38), st(sw * 1.1));
      canvas.drawLine(Offset(w * 0.20, h * 0.45), Offset(w * 0.80, h * 0.45), st(sw * 0.75, 0.72));
      canvas.drawRect(Rect.fromLTWH(w * 0.54, h * 0.56, w * 0.14, h * 0.28), st(sw * 0.85));
      return true;

    case AyahCueKind.scalesJustice:
      canvas.drawLine(Offset(cx, h * 0.16), Offset(cx, h * 0.86), st());
      canvas.drawLine(Offset(w * 0.30, h * 0.86), Offset(w * 0.70, h * 0.86), st());
      canvas.drawLine(Offset(w * 0.14, h * 0.28), Offset(w * 0.86, h * 0.28), st());
      for (final bx in [0.22, 0.78]) {
        canvas.drawLine(Offset(w * bx, h * 0.28), Offset(w * (bx - 0.10), h * 0.56), st(sw * 0.8));
        canvas.drawLine(Offset(w * bx, h * 0.28), Offset(w * (bx + 0.10), h * 0.56), st(sw * 0.8));
        canvas.drawArc(Rect.fromLTRB(w * (bx - 0.13), h * 0.50, w * (bx + 0.13), h * 0.68), 0, math.pi, false, st());
      }
      return true;

    case AyahCueKind.shadowDark:
      // Shaded eclipse-crescent & veil bands (unmistakable darkness/concealment vs plain cloud)
      final veilCircle = Rect.fromCircle(center: Offset(cx, h * 0.46), radius: w * 0.28);
      canvas.drawOval(veilCircle, fl(0.16));
      canvas.drawArc(veilCircle, math.pi * 0.22, math.pi * 1.56, false, st(sw * 1.12));
      // Darkened inner crescent slice
      final shadowArc = Path()
        ..addArc(veilCircle, -math.pi * 0.48, math.pi * 0.96)
        ..quadraticBezierTo(w * 0.44, h * 0.46, cx + w * 0.02, h * 0.18);
      canvas.drawPath(shadowArc, fl(0.38));
      canvas.drawLine(Offset(w * 0.20, h * 0.80), Offset(w * 0.80, h * 0.80), st(sw * 1.0, 0.85));
      canvas.drawLine(Offset(w * 0.32, h * 0.90), Offset(w * 0.68, h * 0.90), st(sw * 0.85, 0.60));
      return true;

    case AyahCueKind.ranksMajesty:
      for (final x in [0.16, 0.39, 0.62]) {
        final arch = Path()
          ..moveTo(w * x, h * 0.82)
          ..lineTo(w * x, h * 0.44)
          ..quadraticBezierTo(w * (x + 0.11), h * 0.20, w * (x + 0.22), h * 0.44)
          ..lineTo(w * (x + 0.22), h * 0.82);
        canvas.drawPath(arch, st(sw * 0.95));
      }
      canvas.drawLine(Offset(w * 0.10, h * 0.82), Offset(w * 0.90, h * 0.82), st());
      return true;

    case AyahCueKind.truthMirror:
      // Clear framed standing hand-mirror with diagonal gleam lines (zero hollow diamond!)
      final mirrorGlass = Rect.fromCenter(center: Offset(cx, h * 0.40), width: w * 0.52, height: h * 0.56);
      canvas.drawOval(mirrorGlass, fl(0.18));
      canvas.drawOval(mirrorGlass, st(sw * 1.15));
      // Inner bevel ring
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, h * 0.40), width: w * 0.36, height: h * 0.40),
        st(sw * 0.72, 0.58),
      );
      // Gleaming reflection diagonal slashes
      canvas.drawLine(Offset(w * 0.40, h * 0.30), Offset(w * 0.56, h * 0.46), st(sw * 0.92, 0.92));
      canvas.drawLine(Offset(w * 0.49, h * 0.25), Offset(w * 0.61, h * 0.37), st(sw * 0.75, 0.75));
      // Mirror handle & base collar
      canvas.drawLine(Offset(cx, h * 0.68), Offset(cx, h * 0.90), st(sw * 1.35));
      canvas.drawLine(Offset(w * 0.38, h * 0.90), Offset(w * 0.62, h * 0.90), st(sw * 1.05));
      return true;

    case AyahCueKind.soundWaveBlock:
      final cone = Path()
        ..moveTo(w * 0.18, h * 0.40)
        ..lineTo(w * 0.34, h * 0.40)
        ..lineTo(w * 0.54, h * 0.22)
        ..lineTo(w * 0.54, h * 0.78)
        ..lineTo(w * 0.34, h * 0.60)
        ..lineTo(w * 0.18, h * 0.60)
        ..close();
      canvas.drawPath(cone, st());
      canvas.drawLine(Offset(w * 0.66, h * 0.36), Offset(w * 0.86, h * 0.64), st(sw * 1.05));
      canvas.drawLine(Offset(w * 0.86, h * 0.36), Offset(w * 0.66, h * 0.64), st(sw * 1.05));
      return true;

    default:
      return _paintBrassLineGlyphExt(canvas, size, kind, ink);
  }
}
