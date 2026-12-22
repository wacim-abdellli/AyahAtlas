part of 'quran_motif_icon.dart';

/// Hand-crafted single-weight antique-brass line engravings covering ALL
/// remaining Quranic motifs (total 100/100 bespoke Naqsh icons).
/// Zero solid dark blobs, zero faces, zero depictions of Allah/prophets/angels.
bool _paintBrassLineGlyphExt(
  Canvas canvas,
  Size size,
  AyahCueKind kind,
  Color ink,
) {
  final w = size.width;
  final h = size.height;
  final cx = w / 2;
  final cy = h / 2;
  final sw = (w * 0.056).clamp(1.2, 2.2);

  Paint st([double? width, double alpha = 1.0]) => Paint()
    ..color = ink.withValues(alpha: alpha)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width ?? sw
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint fl([double alpha = 0.85]) => Paint()
    ..color = ink.withValues(alpha: alpha)
    ..style = PaintingStyle.fill;

  switch (kind) {
    case AyahCueKind.question:
      final qp = Path()
        ..moveTo(w * 0.30, h * 0.32)
        ..cubicTo(w * 0.30, h * 0.10, w * 0.72, h * 0.10, w * 0.70, h * 0.34)
        ..cubicTo(w * 0.68, h * 0.50, cx, h * 0.48, cx, h * 0.64);
      canvas.drawPath(qp, st(sw * 1.15));
      canvas.drawCircle(Offset(cx, h * 0.82), w * 0.055, fl());
      return true;

    case AyahCueKind.emphasisCheck:
      canvas.drawCircle(Offset(cx, cy), w * 0.39, st(sw * 0.9, 0.72));
      final chk = Path()
        ..moveTo(w * 0.28, h * 0.52)
        ..lineTo(w * 0.44, h * 0.68)
        ..lineTo(w * 0.74, h * 0.32);
      canvas.drawPath(chk, st(sw * 1.2));
      return true;

    case AyahCueKind.grainSprout:
      canvas.drawLine(Offset(cx, h * 0.90), Offset(cx, h * 0.16), st());
      for (final y in [0.30, 0.48, 0.66]) {
        canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.34, h * y), width: w * 0.19, height: h * 0.12), st(sw * 0.88));
        canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.66, h * y), width: w * 0.19, height: h * 0.12), st(sw * 0.88));
      }
      return true;

    case AyahCueKind.gardenTree:
      canvas.drawLine(Offset(cx, h * 0.90), Offset(cx, h * 0.54), st(sw * 1.15));
      canvas.drawCircle(Offset(w * 0.34, h * 0.46), w * 0.17, st());
      canvas.drawCircle(Offset(w * 0.66, h * 0.46), w * 0.17, st());
      canvas.drawCircle(Offset(cx, h * 0.30), w * 0.20, st());
      canvas.drawLine(Offset(w * 0.22, h * 0.90), Offset(w * 0.78, h * 0.90), st(sw * 0.85, 0.65));
      return true;

    case AyahCueKind.trumpetHour:
      final horn = Path()
        ..moveTo(w * 0.12, h * 0.54)
        ..lineTo(w * 0.54, h * 0.26)
        ..lineTo(w * 0.54, h * 0.74)
        ..close();
      canvas.drawPath(horn, st());
      for (final r in [0.16, 0.30]) {
        canvas.drawArc(Rect.fromCircle(center: Offset(w * 0.56, cy), radius: w * r), -0.85, 1.7, false, st(sw * 0.85));
      }
      return true;

    case AyahCueKind.skyGates:
      final arch = Path()
        ..moveTo(w * 0.18, h * 0.86)
        ..lineTo(w * 0.18, h * 0.46)
        ..quadraticBezierTo(cx, h * 0.10, w * 0.82, h * 0.46)
        ..lineTo(w * 0.82, h * 0.86);
      canvas.drawPath(arch, st(sw * 1.05));
      canvas.drawLine(Offset(cx, h * 0.24), Offset(cx, h * 0.86), st(sw * 0.85));
      canvas.drawLine(Offset(w * 0.12, h * 0.86), Offset(w * 0.88, h * 0.86), st(sw * 0.85));
      return true;

    case AyahCueKind.mirageWaves:
      for (final y in [0.30, 0.52, 0.74]) {
        final wave = Path()
          ..moveTo(w * 0.10, h * y)
          ..quadraticBezierTo(w * 0.30, h * (y - 0.11), cx, h * y)
          ..quadraticBezierTo(w * 0.70, h * (y + 0.11), w * 0.90, h * y);
        canvas.drawPath(wave, st(sw * 0.95));
      }
      return true;

    case AyahCueKind.cupPure:
      final bowl = Path()
        ..moveTo(w * 0.22, h * 0.20)
        ..lineTo(w * 0.78, h * 0.20)
        ..quadraticBezierTo(w * 0.74, h * 0.60, cx, h * 0.60)
        ..quadraticBezierTo(w * 0.26, h * 0.60, w * 0.22, h * 0.20);
      canvas.drawPath(bowl, st());
      canvas.drawLine(Offset(w * 0.28, h * 0.38), Offset(w * 0.72, h * 0.38), st(sw * 0.75, 0.72));
      canvas.drawLine(Offset(cx, h * 0.60), Offset(cx, h * 0.84), st());
      canvas.drawLine(Offset(w * 0.30, h * 0.84), Offset(w * 0.70, h * 0.84), st());
      return true;

    case AyahCueKind.angelStream:
      for (final off in [0.0, 0.18, 0.34]) {
        final beam = Path()
          ..moveTo(w * 0.14, h * (0.86 - off * 0.6))
          ..cubicTo(w * 0.38, h * (0.82 - off * 0.7), w * 0.56, h * (0.40 - off * 0.4), w * 0.86, h * (0.34 - off * 0.55));
        canvas.drawPath(beam, st(sw * 0.88));
      }
      canvas.drawCircle(Offset(w * 0.84, h * 0.16), w * 0.048, fl());
      return true;

    case AyahCueKind.heartPulse:
      final pulse = Path()
        ..moveTo(w * 0.08, cy)
        ..lineTo(w * 0.26, cy)
        ..lineTo(w * 0.40, h * 0.22)
        ..lineTo(w * 0.54, h * 0.78)
        ..lineTo(w * 0.68, h * 0.36)
        ..lineTo(w * 0.78, cy)
        ..lineTo(w * 0.92, cy);
      canvas.drawPath(pulse, st(sw * 1.1));
      return true;

    case AyahCueKind.staffSign:
      canvas.drawLine(Offset(w * 0.24, h * 0.86), Offset(w * 0.74, h * 0.20), st(sw * 1.15));
      canvas.drawLine(Offset(w * 0.26, h * 0.20), Offset(w * 0.26, h * 0.36), st(sw * 0.85));
      canvas.drawLine(Offset(w * 0.18, h * 0.28), Offset(w * 0.34, h * 0.28), st(sw * 0.85));
      return true;

    case AyahCueKind.clockHour:
      canvas.drawCircle(Offset(cx, cy), w * 0.38, st());
      canvas.drawLine(Offset(cx, cy), Offset(cx, h * 0.24), st(sw * 1.05));
      canvas.drawLine(Offset(cx, cy), Offset(w * 0.70, cy), st(sw * 1.05));
      canvas.drawCircle(Offset(cx, cy), w * 0.045, fl());
      return true;

    case AyahCueKind.waterPasture:
      final drop = Path()
        ..moveTo(cx, h * 0.12)
        ..cubicTo(w * 0.76, h * 0.46, w * 0.72, h * 0.70, cx, h * 0.70)
        ..cubicTo(w * 0.28, h * 0.70, w * 0.24, h * 0.46, cx, h * 0.12);
      canvas.drawPath(drop, st());
      final wave = Path()
        ..moveTo(w * 0.14, h * 0.84)
        ..quadraticBezierTo(w * 0.34, h * 0.76, cx, h * 0.84)
        ..quadraticBezierTo(w * 0.66, h * 0.92, w * 0.86, h * 0.84);
      canvas.drawPath(wave, st(sw * 0.85));
      return true;

    case AyahCueKind.starNight:
      final star = Path()
        ..moveTo(cx, h * 0.10)
        ..quadraticBezierTo(cx, cy, w * 0.90, cy)
        ..quadraticBezierTo(cx, cy, cx, h * 0.90)
        ..quadraticBezierTo(cx, cy, w * 0.10, cy)
        ..quadraticBezierTo(cx, cy, cx, h * 0.10);
      canvas.drawPath(star, st());
      canvas.drawCircle(Offset(cx, cy), w * 0.045, fl());
      return true;

    case AyahCueKind.seaWaves:
      for (final y in [0.30, 0.52, 0.74]) {
        final wave = Path()
          ..moveTo(w * 0.08, h * y)
          ..cubicTo(w * 0.28, h * (y - 0.14), w * 0.56, h * (y + 0.14), w * 0.92, h * (y - 0.03));
        canvas.drawPath(wave, st());
      }
      return true;

    case AyahCueKind.shipArk:
      final sail = Path()
        ..moveTo(cx, h * 0.14)
        ..quadraticBezierTo(w * 0.82, h * 0.34, w * 0.78, h * 0.58)
        ..lineTo(cx, h * 0.58)
        ..close();
      canvas.drawPath(sail, st());
      final hull = Path()
        ..moveTo(w * 0.14, h * 0.64)
        ..lineTo(w * 0.86, h * 0.64)
        ..lineTo(w * 0.72, h * 0.82)
        ..lineTo(w * 0.28, h * 0.82)
        ..close();
      canvas.drawPath(hull, st());
      canvas.drawLine(Offset(w * 0.10, h * 0.88), Offset(w * 0.90, h * 0.88), st(sw * 0.78, 0.7));
      return true;

    case AyahCueKind.oliveFig:
      final twig = Path()
        ..moveTo(w * 0.16, h * 0.22)
        ..quadraticBezierTo(cx, h * 0.36, w * 0.84, h * 0.22);
      canvas.drawPath(twig, st());
      final fig = Path()
        ..moveTo(w * 0.34, h * 0.34)
        ..cubicTo(w * 0.16, h * 0.50, w * 0.16, h * 0.82, w * 0.34, h * 0.82)
        ..cubicTo(w * 0.52, h * 0.82, w * 0.52, h * 0.50, w * 0.34, h * 0.34);
      canvas.drawPath(fig, st());
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.68, h * 0.58), width: w * 0.26, height: h * 0.38), st());
      return true;

    case AyahCueKind.palmDate:
      final trunk = Path()
        ..moveTo(w * 0.46, h * 0.88)
        ..quadraticBezierTo(w * 0.54, h * 0.62, w * 0.48, h * 0.38);
      canvas.drawPath(trunk, st(sw * 1.1));
      for (final (tx, ty) in [(0.14, 0.40), (0.24, 0.20), (0.48, 0.12), (0.74, 0.20), (0.86, 0.40)]) {
        final f = Path()
          ..moveTo(w * 0.48, h * 0.38)
          ..quadraticBezierTo(w * ((0.48 + tx) / 2), h * (ty - 0.08), w * tx, h * ty);
        canvas.drawPath(f, st(sw * 0.9));
      }
      return true;

    case AyahCueKind.penScroll:
      final nib = Path()
        ..moveTo(w * 0.78, h * 0.14)
        ..quadraticBezierTo(w * 0.42, h * 0.34, w * 0.22, h * 0.78)
        ..lineTo(w * 0.36, h * 0.68)
        ..quadraticBezierTo(w * 0.68, h * 0.46, w * 0.78, h * 0.14);
      canvas.drawPath(nib, st());
      canvas.drawLine(Offset(w * 0.16, h * 0.86), Offset(w * 0.78, h * 0.86), st(sw * 0.85));
      return true;

    case AyahCueKind.mosqueDome:
      final dome = Path()
        ..moveTo(w * 0.16, h * 0.84)
        ..lineTo(w * 0.16, h * 0.62)
        ..quadraticBezierTo(w * 0.16, h * 0.32, cx, h * 0.24)
        ..quadraticBezierTo(w * 0.84, h * 0.32, w * 0.84, h * 0.62)
        ..lineTo(w * 0.84, h * 0.84)
        ..close();
      canvas.drawPath(dome, st());
      canvas.drawLine(Offset(cx, h * 0.12), Offset(cx, h * 0.24), st());
      final door = Path()
        ..moveTo(w * 0.40, h * 0.84)
        ..lineTo(w * 0.40, h * 0.68)
        ..quadraticBezierTo(cx, h * 0.56, w * 0.60, h * 0.68)
        ..lineTo(w * 0.60, h * 0.84);
      canvas.drawPath(door, st(sw * 0.85));
      return true;

    case AyahCueKind.shieldRefuge:
      final sh = Path()
        ..moveTo(cx, h * 0.12)
        ..lineTo(w * 0.82, h * 0.25)
        ..cubicTo(w * 0.82, h * 0.62, w * 0.68, h * 0.78, cx, h * 0.88)
        ..cubicTo(w * 0.32, h * 0.78, w * 0.18, h * 0.62, w * 0.18, h * 0.25)
        ..close();
      canvas.drawPath(sh, st());
      canvas.drawLine(Offset(cx, h * 0.26), Offset(cx, h * 0.74), st(sw * 0.75, 0.65));
      return true;

    case AyahCueKind.handsCharity:
      final bowl = Path()
        ..moveTo(w * 0.14, h * 0.58)
        ..quadraticBezierTo(cx, h * 0.88, w * 0.86, h * 0.58);
      canvas.drawPath(bowl, st(sw * 1.1));
      canvas.drawCircle(Offset(cx, h * 0.36), w * 0.14, st());
      return true;

    case AyahCueKind.lanternLight:
      canvas.drawLine(Offset(cx, h * 0.10), Offset(cx, h * 0.22), st());
      final body = Path()
        ..moveTo(w * 0.34, h * 0.26)
        ..lineTo(w * 0.66, h * 0.26)
        ..lineTo(w * 0.74, h * 0.56)
        ..lineTo(w * 0.62, h * 0.80)
        ..lineTo(w * 0.38, h * 0.80)
        ..lineTo(w * 0.26, h * 0.56)
        ..close();
      canvas.drawPath(body, st());
      canvas.drawCircle(Offset(cx, h * 0.54), w * 0.08, st(sw * 0.85));
      return true;

    case AyahCueKind.pathStraight:
      canvas.drawLine(Offset(w * 0.40, h * 0.16), Offset(w * 0.16, h * 0.86), st());
      canvas.drawLine(Offset(w * 0.60, h * 0.16), Offset(w * 0.84, h * 0.86), st());
      for (final y in [0.28, 0.48, 0.68]) {
        canvas.drawLine(Offset(cx, h * y), Offset(cx, h * (y + 0.10)), st(sw * 0.88));
      }
      return true;

    case AyahCueKind.seedGrowth:
      canvas.drawLine(Offset(w * 0.14, h * 0.80), Offset(w * 0.86, h * 0.80), st());
      canvas.drawLine(Offset(cx, h * 0.80), Offset(cx, h * 0.34), st());
      final l1 = Path()
        ..moveTo(cx, h * 0.56)
        ..quadraticBezierTo(w * 0.16, h * 0.50, w * 0.20, h * 0.26)
        ..quadraticBezierTo(w * 0.44, h * 0.34, cx, h * 0.56);
      final l2 = Path()
        ..moveTo(cx, h * 0.48)
        ..quadraticBezierTo(w * 0.84, h * 0.42, w * 0.80, h * 0.18)
        ..quadraticBezierTo(w * 0.56, h * 0.26, cx, h * 0.48);
      canvas.drawPath(l1, st(sw * 0.92));
      canvas.drawPath(l2, st(sw * 0.92));
      return true;

    case AyahCueKind.stormWind:
      for (final (y, len, up) in [(0.30, 0.72, true), (0.52, 0.82, false), (0.74, 0.66, true)]) {
        final wp = Path()
          ..moveTo(w * 0.10, h * y)
          ..lineTo(w * len, h * y)
          ..arcToPoint(Offset(w * len, h * (y + (up ? -0.14 : 0.14))), radius: Radius.circular(w * 0.08), clockwise: !up);
        canvas.drawPath(wp, st());
      }
      return true;

    case AyahCueKind.honeyBee:
      void hex(double hx, double hy, double r) {
        final hp = Path();
        for (var i = 0; i < 6; i++) {
          final a = (i * 60 - 30) * math.pi / 180;
          final pt = Offset(w * hx + math.cos(a) * w * r, h * hy + math.sin(a) * w * r);
          i == 0 ? hp.moveTo(pt.dx, pt.dy) : hp.lineTo(pt.dx, pt.dy);
        }
        hp.close();
        canvas.drawPath(hp, st(sw * 0.85));
      }
      hex(0.50, 0.30, 0.18);
      hex(0.32, 0.60, 0.18);
      hex(0.68, 0.60, 0.18);
      return true;

    case AyahCueKind.spiderWeb:
      for (final r in [0.16, 0.30, 0.42]) {
        canvas.drawCircle(Offset(cx, cy), w * r, st(sw * 0.72));
      }
      for (var i = 0; i < 6; i++) {
        final a = i * math.pi / 3;
        canvas.drawLine(Offset(cx, cy), Offset(cx + math.cos(a) * w * 0.42, cy + math.sin(a) * w * 0.42), st(sw * 0.68));
      }
      return true;

    case AyahCueKind.mountainCave:
      final m = Path()
        ..moveTo(w * 0.08, h * 0.84)
        ..lineTo(cx, h * 0.16)
        ..lineTo(w * 0.92, h * 0.84)
        ..close();
      canvas.drawPath(m, st());
      final cave = Path()
        ..moveTo(w * 0.36, h * 0.84)
        ..quadraticBezierTo(cx, h * 0.44, w * 0.64, h * 0.84);
      canvas.drawPath(cave, st(sw * 1.05));
      return true;

    case AyahCueKind.crescentMonth:
      final outer = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.44, cy), radius: w * 0.34));
      final cut = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.58, h * 0.42), radius: w * 0.28));
      canvas.drawPath(Path.combine(PathOperation.difference, outer, cut), st());
      canvas.drawCircle(Offset(w * 0.74, h * 0.30), w * 0.045, fl());
      return true;

    case AyahCueKind.prayerMat:
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.22, h * 0.16, w * 0.56, h * 0.68), Radius.circular(w * 0.06)),
        st(),
      );
      final mihrab = Path()
        ..moveTo(w * 0.34, h * 0.72)
        ..lineTo(w * 0.34, h * 0.48)
        ..quadraticBezierTo(cx, h * 0.28, w * 0.66, h * 0.48)
        ..lineTo(w * 0.66, h * 0.72);
      canvas.drawPath(mihrab, st(sw * 0.85));
      return true;

    case AyahCueKind.waterSpring:
      canvas.drawLine(Offset(w * 0.14, h * 0.84), Offset(w * 0.86, h * 0.84), st());
      for (final dx in [-0.26, 0.0, 0.26]) {
        final jet = Path()
          ..moveTo(cx, h * 0.82)
          ..quadraticBezierTo(cx + w * dx * 0.35, h * 0.16, cx + w * dx, h * 0.56);
        canvas.drawPath(jet, st(sw * 0.92));
      }
      return true;

    case AyahCueKind.rockSplit:
      final l = Path()
        ..moveTo(w * 0.10, h * 0.82)
        ..lineTo(w * 0.28, h * 0.24)
        ..lineTo(w * 0.45, h * 0.82)
        ..close();
      final r = Path()
        ..moveTo(w * 0.55, h * 0.82)
        ..lineTo(w * 0.72, h * 0.24)
        ..lineTo(w * 0.90, h * 0.82)
        ..close();
      canvas.drawPath(l, st());
      canvas.drawPath(r, st());
      return true;

    case AyahCueKind.crownKingdom:
      final cr = Path()
        ..moveTo(w * 0.16, h * 0.74)
        ..lineTo(w * 0.16, h * 0.32)
        ..lineTo(w * 0.36, h * 0.50)
        ..lineTo(cx, h * 0.22)
        ..lineTo(w * 0.64, h * 0.50)
        ..lineTo(w * 0.84, h * 0.32)
        ..lineTo(w * 0.84, h * 0.74)
        ..close();
      canvas.drawPath(cr, st());
      return true;

    case AyahCueKind.crownHonor:
      final gem = Path()
        ..moveTo(w * 0.26, h * 0.22)
        ..lineTo(w * 0.74, h * 0.22)
        ..lineTo(w * 0.88, h * 0.44)
        ..lineTo(cx, h * 0.84)
        ..lineTo(w * 0.12, h * 0.44)
        ..close();
      canvas.drawPath(gem, st());
      canvas.drawLine(Offset(w * 0.12, h * 0.44), Offset(w * 0.88, h * 0.44), st(sw * 0.78));
      return true;

    case AyahCueKind.keyOpening:
      canvas.drawCircle(Offset(w * 0.28, cy), w * 0.16, st());
      canvas.drawLine(Offset(w * 0.44, cy), Offset(w * 0.86, cy), st());
      canvas.drawLine(Offset(w * 0.68, cy), Offset(w * 0.68, h * 0.68), st());
      canvas.drawLine(Offset(w * 0.82, cy), Offset(w * 0.82, h * 0.68), st());
      return true;

    case AyahCueKind.compassQibla:
      canvas.drawCircle(Offset(cx, cy), w * 0.38, st());
      final needle = Path()
        ..moveTo(cx, h * 0.20)
        ..lineTo(w * 0.60, cy)
        ..lineTo(cx, h * 0.80)
        ..lineTo(w * 0.40, cy)
        ..close();
      canvas.drawPath(needle, st(sw * 0.92));
      return true;

    case AyahCueKind.birdFlock:
      for (final (bx, by, sc) in [(0.30, 0.38, 1.0), (0.68, 0.30, 0.9), (0.52, 0.64, 0.85)]) {
        final b = Path()
          ..moveTo(w * (bx - 0.14 * sc), h * by)
          ..quadraticBezierTo(w * (bx - 0.06 * sc), h * (by - 0.10 * sc), w * bx, h * (by + 0.02 * sc))
          ..quadraticBezierTo(w * (bx + 0.06 * sc), h * (by - 0.10 * sc), w * (bx + 0.14 * sc), h * by);
        canvas.drawPath(b, st(sw * 0.95));
      }
      return true;

    case AyahCueKind.stonePebble:
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.36, h * 0.64), width: w * 0.38, height: h * 0.26), st());
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.66, h * 0.46), width: w * 0.30, height: h * 0.22), st());
      return true;

    case AyahCueKind.camelDesert:
      final d1 = Path()
        ..moveTo(w * 0.06, h * 0.80)
        ..quadraticBezierTo(w * 0.34, h * 0.38, w * 0.68, h * 0.80);
      final d2 = Path()
        ..moveTo(w * 0.36, h * 0.80)
        ..quadraticBezierTo(w * 0.70, h * 0.46, w * 0.94, h * 0.80);
      canvas.drawPath(d1, st());
      canvas.drawPath(d2, st());
      canvas.drawCircle(Offset(w * 0.74, h * 0.24), w * 0.09, st(sw * 0.85));
      return true;

    case AyahCueKind.eclipseShadow:
      canvas.drawCircle(Offset(w * 0.42, cy), w * 0.29, st());
      canvas.drawCircle(Offset(w * 0.58, cy), w * 0.29, st(sw * 0.88));
      return true;

    case AyahCueKind.echoVoice:
      canvas.drawCircle(Offset(w * 0.26, cy), w * 0.09, fl());
      for (final r in [0.22, 0.38, 0.54]) {
        canvas.drawArc(Rect.fromCircle(center: Offset(w * 0.26, cy), radius: w * r), -0.75, 1.5, false, st(sw * 0.9));
      }
      return true;

    case AyahCueKind.ropeHold:
      final s1 = Path()
        ..moveTo(w * 0.16, h * 0.74)
        ..cubicTo(w * 0.36, h * 0.14, w * 0.64, h * 0.86, w * 0.84, h * 0.26);
      final s2 = Path()
        ..moveTo(w * 0.16, h * 0.26)
        ..cubicTo(w * 0.36, h * 0.86, w * 0.64, h * 0.14, w * 0.84, h * 0.74);
      canvas.drawPath(s1, st(sw * 1.1));
      canvas.drawPath(s2, st(sw * 1.1));
      return true;

    case AyahCueKind.hourglassTime:
      canvas.drawLine(Offset(w * 0.24, h * 0.16), Offset(w * 0.76, h * 0.16), st());
      canvas.drawLine(Offset(w * 0.24, h * 0.84), Offset(w * 0.76, h * 0.84), st());
      final glass = Path()
        ..moveTo(w * 0.28, h * 0.16)
        ..lineTo(w * 0.72, h * 0.16)
        ..lineTo(cx, cy)
        ..lineTo(w * 0.72, h * 0.84)
        ..lineTo(w * 0.28, h * 0.84)
        ..lineTo(cx, cy)
        ..close();
      canvas.drawPath(glass, st());
      return true;

    case AyahCueKind.gateParadise:
      final arch = Path()
        ..moveTo(w * 0.18, h * 0.86)
        ..lineTo(w * 0.18, h * 0.44)
        ..quadraticBezierTo(cx, h * 0.08, w * 0.82, h * 0.44)
        ..lineTo(w * 0.82, h * 0.86);
      canvas.drawPath(arch, st(sw * 1.05));
      canvas.drawLine(Offset(w * 0.42, h * 0.56), Offset(w * 0.32, h * 0.86), st(sw * 0.8));
      canvas.drawLine(Offset(w * 0.58, h * 0.56), Offset(w * 0.68, h * 0.86), st(sw * 0.8));
      return true;

    case AyahCueKind.nidaCallBanner:
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.16, h * 0.30, w * 0.68, h * 0.44), Radius.circular(w * 0.12)),
        st(),
      );
      canvas.drawLine(Offset(w * 0.30, h * 0.52), Offset(w * 0.70, h * 0.52), st(sw * 0.88));
      canvas.drawArc(Rect.fromCircle(center: Offset(cx, h * 0.26), radius: w * 0.14), math.pi * 1.1, math.pi * 0.8, false, st(sw * 0.85));
      return true;

    case AyahCueKind.duaHands:
      final bowl = Path()
        ..moveTo(w * 0.16, h * 0.58)
        ..quadraticBezierTo(cx, h * 0.88, w * 0.84, h * 0.58);
      canvas.drawPath(bowl, st(sw * 1.1));
      canvas.drawLine(Offset(cx, h * 0.56), Offset(cx, h * 0.20), st(sw * 0.92));
      canvas.drawCircle(Offset(cx, h * 0.18), w * 0.05, fl());
      return true;

    case AyahCueKind.familyHome:
      final roof = Path()
        ..moveTo(w * 0.14, h * 0.48)
        ..lineTo(cx, h * 0.16)
        ..lineTo(w * 0.86, h * 0.48);
      canvas.drawPath(roof, st(sw * 1.05));
      canvas.drawRect(Rect.fromLTWH(w * 0.24, h * 0.48, w * 0.52, h * 0.36), st());
      canvas.drawRect(Rect.fromLTWH(w * 0.42, h * 0.62, w * 0.16, h * 0.22), st(sw * 0.82));
      return true;

    case AyahCueKind.contractScroll:
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.20, h * 0.16, w * 0.60, h * 0.68), Radius.circular(w * 0.08)),
        st(),
      );
      for (final y in [0.34, 0.48, 0.62]) {
        canvas.drawLine(Offset(w * 0.32, h * y), Offset(w * 0.68, h * y), st(sw * 0.78));
      }
      return true;

    case AyahCueKind.covenantSeal:
      final s1 = Rect.fromCenter(center: Offset(cx, cy), width: w * 0.54, height: h * 0.54);
      canvas.drawRect(s1, st(sw * 0.92));
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(math.pi / 4);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: w * 0.54, height: h * 0.54), st(sw * 0.92));
      canvas.restore();
      canvas.drawCircle(Offset(cx, cy), w * 0.10, fl(0.65));
      return true;

    case AyahCueKind.oliveBranch:
      canvas.drawLine(Offset(w * 0.20, h * 0.84), Offset(w * 0.82, h * 0.18), st());
      for (final (ox, oy) in [(0.36, 0.60), (0.50, 0.44), (0.64, 0.30)]) {
        canvas.drawCircle(Offset(w * (ox - 0.10), h * (oy - 0.04)), w * 0.075, st(sw * 0.82));
        canvas.drawCircle(Offset(w * (ox + 0.08), h * (oy + 0.06)), w * 0.065, st(sw * 0.82));
      }
      return true;

    case AyahCueKind.lighthouseGuide:
      final tw = Path()
        ..moveTo(w * 0.36, h * 0.86)
        ..lineTo(w * 0.43, h * 0.34)
        ..lineTo(w * 0.57, h * 0.34)
        ..lineTo(w * 0.64, h * 0.86)
        ..close();
      canvas.drawPath(tw, st());
      canvas.drawCircle(Offset(cx, h * 0.22), w * 0.08, st());
      canvas.drawLine(Offset(w * 0.16, h * 0.18), Offset(w * 0.36, h * 0.22), st(sw * 0.8));
      canvas.drawLine(Offset(w * 0.84, h * 0.18), Offset(w * 0.64, h * 0.22), st(sw * 0.8));
      return true;

    case AyahCueKind.thunderSign:
      final cl = Path()
        ..moveTo(w * 0.22, h * 0.48)
        ..cubicTo(w * 0.08, h * 0.48, w * 0.10, h * 0.22, w * 0.32, h * 0.24)
        ..cubicTo(w * 0.40, h * 0.10, w * 0.66, h * 0.10, w * 0.72, h * 0.26)
        ..cubicTo(w * 0.90, h * 0.26, w * 0.92, h * 0.48, w * 0.76, h * 0.48)
        ..close();
      canvas.drawPath(cl, st());
      final bolt = Path()
        ..moveTo(w * 0.54, h * 0.50)
        ..lineTo(w * 0.38, h * 0.68)
        ..lineTo(w * 0.54, h * 0.68)
        ..lineTo(w * 0.42, h * 0.90);
      canvas.drawPath(bolt, st(sw * 1.1));
      return true;

    case AyahCueKind.dawnStar:
      final star = Path()
        ..moveTo(w * 0.68, h * 0.14)
        ..lineTo(w * 0.73, h * 0.30)
        ..lineTo(w * 0.88, h * 0.34)
        ..lineTo(w * 0.73, h * 0.38)
        ..lineTo(w * 0.68, h * 0.54)
        ..lineTo(w * 0.63, h * 0.38)
        ..lineTo(w * 0.48, h * 0.34)
        ..lineTo(w * 0.63, h * 0.30)
        ..close();
      canvas.drawPath(star, st(sw * 0.85));
      canvas.drawLine(Offset(w * 0.16, h * 0.80), Offset(w * 0.48, h * 0.48), st(sw * 0.82));
      canvas.drawLine(Offset(w * 0.28, h * 0.84), Offset(w * 0.52, h * 0.60), st(sw * 0.72, 0.7));
      return true;

    case AyahCueKind.mercyDrop:
      final drop = Path()
        ..moveTo(cx, h * 0.16)
        ..cubicTo(w * 0.72, h * 0.46, w * 0.66, h * 0.66, cx, h * 0.66)
        ..cubicTo(w * 0.34, h * 0.66, w * 0.28, h * 0.46, cx, h * 0.16);
      canvas.drawPath(drop, st());
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, h * 0.78), width: w * 0.64, height: h * 0.18), st(sw * 0.82, 0.75));
      return true;

    case AyahCueKind.communityCircle:
      canvas.drawCircle(Offset(w * 0.36, h * 0.58), w * 0.19, st());
      canvas.drawCircle(Offset(w * 0.64, h * 0.58), w * 0.19, st());
      canvas.drawCircle(Offset(cx, h * 0.34), w * 0.19, st());
      return true;

    case AyahCueKind.warningStop:
      final oct = Path()
        ..moveTo(w * 0.32, h * 0.12)
        ..lineTo(w * 0.68, h * 0.12)
        ..lineTo(w * 0.88, h * 0.32)
        ..lineTo(w * 0.88, h * 0.68)
        ..lineTo(w * 0.68, h * 0.88)
        ..lineTo(w * 0.32, h * 0.88)
        ..lineTo(w * 0.12, h * 0.68)
        ..lineTo(w * 0.12, h * 0.32)
        ..close();
      canvas.drawPath(oct, st());
      canvas.drawLine(Offset(w * 0.30, cy), Offset(w * 0.70, cy), st(sw * 1.25));
      return true;

    case AyahCueKind.ironForge:
      canvas.drawLine(Offset(w * 0.26, h * 0.82), Offset(w * 0.64, h * 0.36), st(sw * 1.15));
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.42, h * 0.16, w * 0.40, h * 0.22), Radius.circular(w * 0.05)),
        st(),
      );
      return true;

    case AyahCueKind.coinWealth:
      for (final y in [0.68, 0.50, 0.32]) {
        canvas.drawOval(Rect.fromCenter(center: Offset(cx, h * y), width: w * 0.58, height: h * 0.22), st());
      }
      return true;

    case AyahCueKind.pearlTreasure:
      canvas.drawArc(Rect.fromLTWH(w * 0.14, h * 0.44, w * 0.72, h * 0.42), 0, math.pi, false, st());
      canvas.drawLine(Offset(w * 0.14, h * 0.64), Offset(w * 0.86, h * 0.64), st(sw * 0.8));
      canvas.drawCircle(Offset(cx, h * 0.42), w * 0.18, st(sw * 1.05));
      return true;

    case AyahCueKind.fruitHarvest:
      for (final (gx, gy) in [(0.38, 0.42), (0.62, 0.42), (0.50, 0.56), (0.34, 0.62), (0.66, 0.62), (0.50, 0.76)]) {
        canvas.drawCircle(Offset(w * gx, h * gy), w * 0.10, st(sw * 0.88));
      }
      canvas.drawLine(Offset(cx, h * 0.32), Offset(w * 0.62, h * 0.16), st());
      return true;

    case AyahCueKind.floodWave:
      final crest = Path()
        ..moveTo(w * 0.10, h * 0.80)
        ..cubicTo(w * 0.24, h * 0.18, w * 0.64, h * 0.16, w * 0.74, h * 0.44)
        ..cubicTo(w * 0.58, h * 0.38, w * 0.56, h * 0.56, w * 0.90, h * 0.80)
        ..close();
      canvas.drawPath(crest, st());
      return true;

    case AyahCueKind.fortressWall:
      final wall = Path()
        ..moveTo(w * 0.14, h * 0.84)
        ..lineTo(w * 0.14, h * 0.32)
        ..lineTo(w * 0.30, h * 0.32)
        ..lineTo(w * 0.30, h * 0.44)
        ..lineTo(w * 0.44, h * 0.44)
        ..lineTo(w * 0.44, h * 0.32)
        ..lineTo(w * 0.56, h * 0.32)
        ..lineTo(w * 0.56, h * 0.44)
        ..lineTo(w * 0.70, h * 0.44)
        ..lineTo(w * 0.70, h * 0.32)
        ..lineTo(w * 0.86, h * 0.32)
        ..lineTo(w * 0.86, h * 0.84)
        ..close();
      canvas.drawPath(wall, st());
      return true;

    case AyahCueKind.tableBounty:
      canvas.drawArc(Rect.fromLTWH(w * 0.14, h * 0.40, w * 0.72, h * 0.44), 0, math.pi, false, st());
      canvas.drawLine(Offset(w * 0.12, h * 0.62), Offset(w * 0.88, h * 0.62), st());
      canvas.drawArc(Rect.fromLTWH(w * 0.24, h * 0.28, w * 0.52, h * 0.34), math.pi, math.pi, false, st(sw * 0.9));
      return true;

    case AyahCueKind.desertTents:
      final tent = Path()
        ..moveTo(w * 0.12, h * 0.82)
        ..lineTo(cx, h * 0.20)
        ..lineTo(w * 0.88, h * 0.82)
        ..close();
      canvas.drawPath(tent, st());
      canvas.drawLine(Offset(cx, h * 0.46), Offset(cx, h * 0.82), st(sw * 0.85));
      return true;

    case AyahCueKind.openDoorMercy:
      final frame = Path()
        ..moveTo(w * 0.20, h * 0.86)
        ..lineTo(w * 0.20, h * 0.42)
        ..quadraticBezierTo(cx, h * 0.10, w * 0.80, h * 0.42)
        ..lineTo(w * 0.80, h * 0.86);
      canvas.drawPath(frame, st());
      canvas.drawCircle(Offset(w * 0.64, h * 0.58), w * 0.045, fl());
      return true;

    case AyahCueKind.deepWell:
      final bucket = Path()
        ..moveTo(w * 0.24, h * 0.42)
        ..lineTo(w * 0.76, h * 0.42)
        ..lineTo(w * 0.68, h * 0.84)
        ..lineTo(w * 0.32, h * 0.84)
        ..close();
      canvas.drawPath(bucket, st());
      canvas.drawArc(Rect.fromLTWH(w * 0.24, h * 0.16, w * 0.52, h * 0.50), math.pi, math.pi, false, st(sw * 0.9));
      return true;

    case AyahCueKind.dreamStars:
      canvas.drawCircle(Offset(cx, cy), w * 0.39, st(sw * 0.85, 0.72));
      final o = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.40, h * 0.52), radius: w * 0.18));
      final c = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.49, h * 0.46), radius: w * 0.15));
      canvas.drawPath(Path.combine(PathOperation.difference, o, c), st(sw * 0.85));
      for (final (sx, sy) in [(0.68, 0.32), (0.72, 0.58), (0.52, 0.70), (0.34, 0.28)]) {
        canvas.drawCircle(Offset(w * sx, h * sy), w * 0.036, fl());
      }
      return true;

    case AyahCueKind.shirtGarment:
      final robe = Path()
        ..moveTo(w * 0.36, h * 0.18)
        ..quadraticBezierTo(cx, h * 0.30, w * 0.64, h * 0.18)
        ..lineTo(w * 0.86, h * 0.36)
        ..lineTo(w * 0.72, h * 0.48)
        ..lineTo(w * 0.68, h * 0.42)
        ..lineTo(w * 0.70, h * 0.86)
        ..lineTo(w * 0.30, h * 0.86)
        ..lineTo(w * 0.32, h * 0.42)
        ..lineTo(w * 0.28, h * 0.48)
        ..lineTo(w * 0.14, h * 0.36)
        ..close();
      canvas.drawPath(robe, st());
      return true;

    case AyahCueKind.prisonGate:
      for (final x in [0.24, 0.42, 0.58, 0.76]) {
        canvas.drawLine(Offset(w * x, h * 0.16), Offset(w * x, h * 0.84), st(sw * 0.95));
      }
      canvas.drawLine(Offset(w * 0.14, h * 0.28), Offset(w * 0.86, h * 0.28), st(sw * 1.05));
      canvas.drawLine(Offset(w * 0.14, h * 0.72), Offset(w * 0.86, h * 0.72), st(sw * 1.05));
      return true;

    case AyahCueKind.throneCouch:
      final arch = Path()
        ..moveTo(w * 0.18, h * 0.60)
        ..lineTo(w * 0.18, h * 0.44)
        ..quadraticBezierTo(cx, h * 0.16, w * 0.82, h * 0.44)
        ..lineTo(w * 0.82, h * 0.60);
      canvas.drawPath(arch, st());
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.14, h * 0.58, w * 0.72, h * 0.20), Radius.circular(w * 0.06)),
        st(),
      );
      canvas.drawLine(Offset(w * 0.24, h * 0.78), Offset(w * 0.24, h * 0.88), st());
      canvas.drawLine(Offset(w * 0.76, h * 0.78), Offset(w * 0.76, h * 0.88), st());
      return true;

    case AyahCueKind.dustScatter:
      canvas.drawArc(Rect.fromLTWH(w * 0.16, h * 0.26, w * 0.54, h * 0.24), math.pi * 0.9, math.pi * 1.1, false, st(sw * 0.88));
      canvas.drawArc(Rect.fromLTWH(w * 0.28, h * 0.50, w * 0.54, h * 0.24), 0, math.pi * 1.1, false, st(sw * 0.88));
      for (final (dx, dy) in [(0.24, 0.74), (0.76, 0.24), (0.82, 0.44), (0.16, 0.52)]) {
        canvas.drawCircle(Offset(w * dx, h * dy), w * 0.036, fl(0.75));
      }
      return true;

    case AyahCueKind.riverStream:
      final r1 = Path()
        ..moveTo(w * 0.34, h * 0.16)
        ..cubicTo(w * 0.68, h * 0.38, w * 0.18, h * 0.62, w * 0.52, h * 0.86);
      final r2 = Path()
        ..moveTo(w * 0.54, h * 0.16)
        ..cubicTo(w * 0.88, h * 0.38, w * 0.38, h * 0.62, w * 0.72, h * 0.86);
      canvas.drawPath(r1, st());
      canvas.drawPath(r2, st());
      return true;

    case AyahCueKind.blindVeil:
      canvas.drawCircle(Offset(cx, cy), w * 0.34, st(sw * 0.82, 0.55));
      for (final y in [0.28, 0.50, 0.72]) {
        final bar = Path()
          ..moveTo(w * 0.14, h * y)
          ..quadraticBezierTo(cx, h * (y + 0.08), w * 0.86, h * y);
        canvas.drawPath(bar, st(sw * 1.08));
      }
      return true;

    case AyahCueKind.brokenIdol:
      canvas.drawLine(Offset(w * 0.24, h * 0.82), Offset(w * 0.76, h * 0.24), st(sw * 1.1));
      canvas.drawLine(Offset(w * 0.76, h * 0.82), Offset(w * 0.24, h * 0.24), st(sw * 1.1));
      return true;

    case AyahCueKind.fireAsh:
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.32, h * 0.20, w * 0.36, h * 0.64), Radius.circular(w * 0.08)),
        st(),
      );
      canvas.drawLine(Offset(w * 0.32, h * 0.34), Offset(w * 0.68, h * 0.34), st(sw * 0.8));
      canvas.drawLine(Offset(w * 0.20, h * 0.58), Offset(w * 0.32, h * 0.52), st());
      canvas.drawLine(Offset(w * 0.68, h * 0.48), Offset(w * 0.80, h * 0.42), st());
      return true;

    case AyahCueKind.measureScale:
      canvas.drawRect(Rect.fromLTWH(w * 0.34, h * 0.14, w * 0.32, h * 0.72), st());
      for (final y in [0.28, 0.42, 0.56, 0.70]) {
        canvas.drawLine(Offset(w * 0.34, h * y), Offset(w * 0.52, h * y), st(sw * 0.85));
      }
      return true;

    case AyahCueKind.giftChest:
      canvas.drawRect(Rect.fromLTWH(w * 0.18, h * 0.36, w * 0.64, h * 0.48), st());
      canvas.drawLine(Offset(w * 0.14, h * 0.36), Offset(w * 0.86, h * 0.36), st(sw * 1.05));
      canvas.drawLine(Offset(cx, h * 0.36), Offset(cx, h * 0.84), st(sw * 0.85));
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.40, h * 0.26), width: w * 0.20, height: h * 0.16), st(sw * 0.82));
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.60, h * 0.26), width: w * 0.20, height: h * 0.16), st(sw * 0.82));
      return true;

    case AyahCueKind.ladderAscend:
      canvas.drawLine(Offset(w * 0.34, h * 0.14), Offset(w * 0.24, h * 0.86), st());
      canvas.drawLine(Offset(w * 0.76, h * 0.14), Offset(w * 0.66, h * 0.86), st());
      for (var i = 0; i < 4; i++) {
        final y = 0.28 + i * 0.16;
        final dx = -0.016 * i;
        canvas.drawLine(Offset(w * (0.33 + dx), h * y), Offset(w * (0.75 + dx), h * y), st(sw * 0.88));
      }
      return true;

    case AyahCueKind.sunMoonOrbit:
      canvas.drawCircle(Offset(cx, cy), w * 0.20, st());
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(-0.42);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: w * 0.84, height: h * 0.30), st(sw * 0.92));
      canvas.restore();
      return true;

    case AyahCueKind.scrollOpen:
      final pg = Path()
        ..moveTo(w * 0.22, h * 0.14)
        ..lineTo(w * 0.62, h * 0.14)
        ..lineTo(w * 0.78, h * 0.30)
        ..lineTo(w * 0.78, h * 0.86)
        ..lineTo(w * 0.22, h * 0.86)
        ..close();
      canvas.drawPath(pg, st());
      for (final y in [0.42, 0.56, 0.70]) {
        canvas.drawLine(Offset(w * 0.34, h * y), Offset(w * 0.66, h * y), st(sw * 0.78));
      }
      return true;

    default:
      return false;
  }
}
