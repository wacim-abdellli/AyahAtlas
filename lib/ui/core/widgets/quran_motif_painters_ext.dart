part of 'quran_motif_icon.dart';

/// Paints the 35 extended Quranic motifs (total 60 motifs across `AyahCueKind`).
/// Every motif stays symbolic, geometric, crisp at 1x–4x DPI, and free of faces/figures.
void _paintExtendedMotif(Canvas canvas, Size size, AyahCueKind kind, MotifPalette palette) {
  final w = size.width;
  final h = size.height;
  final cx = w / 2;
  final cy = h / 2;
  final p = palette.primary;
  final a = palette.accent;

  Paint st([double sw = 1.55, Color? c]) => Paint()
    ..color = c ?? p
    ..style = PaintingStyle.stroke
    ..strokeWidth = sw
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint fl([Color? c, double alpha = 1.0]) => Paint()
    ..color = (c ?? p).withValues(alpha: alpha)
    ..style = PaintingStyle.fill;

  switch (kind) {
    case AyahCueKind.starNight:
      // 4-point radiant star (الطارق / النجم)
      final star = Path()
        ..moveTo(cx, h * 0.10)
        ..quadraticBezierTo(cx, cy, w * 0.90, cy)
        ..quadraticBezierTo(cx, cy, cx, h * 0.90)
        ..quadraticBezierTo(cx, cy, w * 0.10, cy)
        ..quadraticBezierTo(cx, cy, cx, h * 0.10);
      canvas.drawPath(star, fl(a, 0.85));
      canvas.drawPath(star, st(1.3));
      canvas.drawCircle(Offset(w * 0.80, h * 0.22), w * 0.06, fl(p));

    case AyahCueKind.dawnLight:
      // Soft dawn horizon bands (والفجر / الضحى)
      final glow = Rect.fromCircle(center: Offset(cx, h * 0.72), radius: w * 0.34);
      canvas.drawArc(glow, math.pi, math.pi, true, fl(a, 0.62));
      canvas.drawLine(Offset(w * 0.10, h * 0.72), Offset(w * 0.90, h * 0.72), st(1.6));
      canvas.drawLine(Offset(w * 0.22, h * 0.84), Offset(w * 0.78, h * 0.84), st(1.3, a));

    case AyahCueKind.seaWaves:
      // Layered ocean swells (البحر / موج)
      for (var i = 0; i < 3; i++) {
        final y = 0.32 + i * 0.22;
        final wave = Path()
          ..moveTo(w * 0.06, h * y)
          ..cubicTo(w * 0.28, h * (y - 0.16), w * 0.56, h * (y + 0.16), w * 0.94, h * (y - 0.04));
        canvas.drawPath(wave, st(1.65, i == 1 ? a : p));
      }

    case AyahCueKind.shipArk:
      // Simple hull + triangular sail (الفلك / السفينة)
      final sail = Path()
        ..moveTo(cx, h * 0.16)
        ..lineTo(w * 0.80, h * 0.58)
        ..lineTo(cx, h * 0.58)
        ..close();
      canvas.drawPath(sail, fl(a, 0.78));
      canvas.drawPath(sail, st(1.3));
      final hull = Path()
        ..moveTo(w * 0.12, h * 0.66)
        ..lineTo(w * 0.88, h * 0.66)
        ..lineTo(w * 0.74, h * 0.86)
        ..lineTo(w * 0.26, h * 0.86)
        ..close();
      canvas.drawPath(hull, fl(p, 0.35));
      canvas.drawPath(hull, st(1.5));

    case AyahCueKind.oliveFig:
      // Twin oval olives on curved twig (التين والزيتون)
      final twig = Path()
        ..moveTo(w * 0.18, h * 0.22)
        ..quadraticBezierTo(cx, h * 0.36, w * 0.82, h * 0.22);
      canvas.drawPath(twig, st(1.5));
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.34, h * 0.60), width: w * 0.26, height: h * 0.36), fl(p, 0.45));
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.34, h * 0.60), width: w * 0.26, height: h * 0.36), st(1.3));
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.66, h * 0.58), width: w * 0.24, height: h * 0.34), fl(a, 0.75));
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.66, h * 0.58), width: w * 0.24, height: h * 0.34), st(1.3));

    case AyahCueKind.palmDate:
      // Graceful date palm silhouette (النخل)
      canvas.drawLine(Offset(cx, h * 0.90), Offset(cx, h * 0.42), st(2.0, const Color(0xFF7C5535)));
      for (final dx in [-0.36, -0.22, 0.22, 0.36]) {
        final frond = Path()
          ..moveTo(cx, h * 0.42)
          ..quadraticBezierTo(cx + w * dx * 0.7, h * 0.14, cx + w * dx, h * 0.44);
        canvas.drawPath(frond, st(1.65, dx.abs() > 0.25 ? p : a));
      }

    case AyahCueKind.penScroll:
      // Calligraphic reed pen (القلم / اقرأ)
      final nib = Path()
        ..moveTo(w * 0.78, h * 0.14)
        ..quadraticBezierTo(w * 0.42, h * 0.34, w * 0.22, h * 0.78)
        ..lineTo(w * 0.34, h * 0.68)
        ..quadraticBezierTo(w * 0.66, h * 0.46, w * 0.78, h * 0.14);
      canvas.drawPath(nib, fl(a, 0.78));
      canvas.drawPath(nib, st(1.4));
      canvas.drawLine(Offset(w * 0.18, h * 0.84), Offset(w * 0.76, h * 0.84), st(1.4, p));

    case AyahCueKind.bookKitab:
      // Open Mushaf book (الكتاب / المصحف)
      final left = Path()
        ..moveTo(cx, h * 0.28)
        ..quadraticBezierTo(w * 0.28, h * 0.20, w * 0.10, h * 0.28)
        ..lineTo(w * 0.10, h * 0.78)
        ..quadraticBezierTo(w * 0.28, h * 0.70, cx, h * 0.80)
        ..close();
      final right = Path()
        ..moveTo(cx, h * 0.28)
        ..quadraticBezierTo(w * 0.72, h * 0.20, w * 0.90, h * 0.28)
        ..lineTo(w * 0.90, h * 0.78)
        ..quadraticBezierTo(w * 0.72, h * 0.70, cx, h * 0.80)
        ..close();
      canvas.drawPath(left, fl(a, 0.65));
      canvas.drawPath(right, fl(a, 0.45));
      canvas.drawPath(left, st(1.4));
      canvas.drawPath(right, st(1.4));

    case AyahCueKind.mosqueDome:
      // Serene dome + finial crescent (المسجد)
      final dome = Path()
        ..moveTo(w * 0.16, h * 0.84)
        ..lineTo(w * 0.16, h * 0.64)
        ..quadraticBezierTo(w * 0.16, h * 0.34, cx, h * 0.24)
        ..quadraticBezierTo(w * 0.84, h * 0.34, w * 0.84, h * 0.64)
        ..lineTo(w * 0.84, h * 0.84)
        ..close();
      canvas.drawPath(dome, fl(a, 0.68));
      canvas.drawPath(dome, st(1.45));
      canvas.drawLine(Offset(cx, h * 0.12), Offset(cx, h * 0.24), st(1.4));

    case AyahCueKind.kaabaHouse:
      // Minimal geometric cube with gold Kiswah band (البيت الحرام)
      final rect = Rect.fromLTWH(w * 0.20, h * 0.24, w * 0.60, h * 0.62);
      canvas.drawRect(rect, fl(p, 0.78));
      canvas.drawRect(rect, st(1.3));
      canvas.drawRect(Rect.fromLTWH(w * 0.20, h * 0.36, w * 0.60, h * 0.10), fl(const Color(0xFFE0B45C), 0.95));

    case AyahCueKind.shieldRefuge:
      // Dignified protective shield (المعوذات / أعوذ)
      final shield = Path()
        ..moveTo(cx, h * 0.14)
        ..lineTo(w * 0.82, h * 0.26)
        ..cubicTo(w * 0.82, h * 0.62, w * 0.68, h * 0.78, cx, h * 0.88)
        ..cubicTo(w * 0.32, h * 0.78, w * 0.18, h * 0.62, w * 0.18, h * 0.26)
        ..close();
      canvas.drawPath(shield, fl(a, 0.60));
      canvas.drawPath(shield, st(1.55));
      canvas.drawCircle(Offset(cx, h * 0.48), w * 0.09, fl(p, 0.8));

    case AyahCueKind.handsCharity:
      // Cupped giving symbol (الإنفاق / الدعاء)
      final l = Path()
        ..moveTo(w * 0.14, h * 0.56)
        ..quadraticBezierTo(w * 0.20, h * 0.84, cx, h * 0.84);
      final r = Path()
        ..moveTo(w * 0.86, h * 0.56)
        ..quadraticBezierTo(w * 0.80, h * 0.84, cx, h * 0.84);
      canvas.drawPath(l, st(1.7));
      canvas.drawPath(r, st(1.7));
      canvas.drawCircle(Offset(cx, h * 0.36), w * 0.16, fl(a, 0.85));
      canvas.drawCircle(Offset(cx, h * 0.36), w * 0.16, st(1.2));

    case AyahCueKind.lanternLight:
      // Islamic lantern silhouette (المصباح / النور)
      final body = Path()
        ..moveTo(w * 0.34, h * 0.28)
        ..lineTo(w * 0.66, h * 0.28)
        ..lineTo(w * 0.76, h * 0.56)
        ..lineTo(w * 0.64, h * 0.82)
        ..lineTo(w * 0.36, h * 0.82)
        ..lineTo(w * 0.24, h * 0.56)
        ..close();
      canvas.drawPath(body, fl(a, 0.75));
      canvas.drawPath(body, st(1.45));
      canvas.drawCircle(Offset(cx, h * 0.55), w * 0.10, fl(p, 0.75));
      canvas.drawLine(Offset(cx, h * 0.12), Offset(cx, h * 0.28), st(1.4));

    case AyahCueKind.pathStraight:
      // Clear straight illuminated path (الصراط المستقيم)
      final road = Path()
        ..moveTo(w * 0.42, h * 0.14)
        ..lineTo(w * 0.58, h * 0.14)
        ..lineTo(w * 0.82, h * 0.88)
        ..lineTo(w * 0.18, h * 0.88)
        ..close();
      canvas.drawPath(road, fl(a, 0.52));
      canvas.drawPath(road, st(1.4));
      canvas.drawLine(Offset(cx, h * 0.22), Offset(cx, h * 0.82), st(1.5, p));

    case AyahCueKind.seedGrowth:
      // Ground line + rising seed sprout
      canvas.drawLine(Offset(w * 0.12, h * 0.78), Offset(w * 0.88, h * 0.78), st(1.4));
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, h * 0.78), width: w * 0.26, height: h * 0.16), fl(p, 0.55));
      canvas.drawLine(Offset(cx, h * 0.72), Offset(cx, h * 0.28), st(1.65));
      canvas.drawCircle(Offset(w * 0.36, h * 0.34), w * 0.12, fl(a, 0.85));
      canvas.drawCircle(Offset(w * 0.64, h * 0.34), w * 0.12, fl(a, 0.85));

    case AyahCueKind.stormWind:
      // Sweeping wind ribbons (الرياح / العاصفات)
      for (var i = 0; i < 3; i++) {
        final y = 0.28 + i * 0.22;
        final wPath = Path()
          ..moveTo(w * 0.10, h * y)
          ..lineTo(w * (0.76 - i * 0.08), h * y)
          ..arcToPoint(
            Offset(w * (0.76 - i * 0.08), h * (y - 0.12)),
            radius: Radius.circular(w * 0.08),
            clockwise: i != 1,
          );
        canvas.drawPath(wPath, st(1.6, i == 1 ? a : p));
      }

    case AyahCueKind.honeyBee:
      // Hexagonal honeycomb (النحل)
      final hex = Path();
      for (var i = 0; i < 6; i++) {
        final rad = (i * 60 - 30) * math.pi / 180;
        final pt = Offset(cx + math.cos(rad) * w * 0.32, cy + math.sin(rad) * h * 0.32);
        if (i == 0) {
          hex.moveTo(pt.dx, pt.dy);
        } else {
          hex.lineTo(pt.dx, pt.dy);
        }
      }
      hex.close();
      canvas.drawPath(hex, fl(a, 0.76));
      canvas.drawPath(hex, st(1.5));

    case AyahCueKind.spiderWeb:
      // Minimal geometric concentric web (العنكبوت)
      for (final r in [0.16, 0.30, 0.42]) {
        canvas.drawCircle(Offset(cx, cy), w * r, st(1.0, r == 0.30 ? a : p));
      }
      for (var i = 0; i < 6; i++) {
        final rad = i * 60 * math.pi / 180;
        canvas.drawLine(Offset(cx, cy), Offset(cx + math.cos(rad) * w * 0.42, cy + math.sin(rad) * w * 0.42), st(1.0));
      }

    case AyahCueKind.mountainCave:
      // Mountain peak with dark arched cave entrance (الكهف)
      final m = Path()
        ..moveTo(w * 0.06, h * 0.86)
        ..lineTo(cx, h * 0.14)
        ..lineTo(w * 0.94, h * 0.86)
        ..close();
      canvas.drawPath(m, fl(a, 0.65));
      canvas.drawPath(m, st(1.5));
      final cave = Path()
        ..moveTo(w * 0.34, h * 0.86)
        ..quadraticBezierTo(cx, h * 0.42, w * 0.66, h * 0.86)
        ..close();
      canvas.drawPath(cave, fl(p, 0.75));

    case AyahCueKind.crescentMonth:
      final outer = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.44, cy), radius: w * 0.34));
      final cut = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.56, cy), radius: w * 0.28));
      canvas.drawPath(Path.combine(PathOperation.difference, outer, cut), fl(p, 0.85));
      canvas.drawCircle(Offset(w * 0.72, h * 0.34), w * 0.07, fl(a));

    case AyahCueKind.prayerMat:
      // Arched mihrab rug rectangle (الصلاة)
      final rect = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.22, h * 0.14, w * 0.56, h * 0.72), Radius.circular(w * 0.08));
      canvas.drawRRect(rect, fl(a, 0.55));
      canvas.drawRRect(rect, st(1.4));
      final arch = Path()
        ..moveTo(w * 0.34, h * 0.72)
        ..lineTo(w * 0.34, h * 0.46)
        ..quadraticBezierTo(cx, h * 0.24, w * 0.66, h * 0.46)
        ..lineTo(w * 0.66, h * 0.72);
      canvas.drawPath(arch, st(1.45, p));

    case AyahCueKind.waterSpring:
      // Fountain arcs from spring (العين / الكوثر)
      canvas.drawLine(Offset(w * 0.14, h * 0.84), Offset(w * 0.86, h * 0.84), st(1.5));
      for (final dx in [-0.26, 0.26]) {
        final jet = Path()
          ..moveTo(cx, h * 0.82)
          ..quadraticBezierTo(cx + w * dx * 0.3, h * 0.14, cx + w * dx, h * 0.60);
        canvas.drawPath(jet, st(1.7, p));
      }
      canvas.drawCircle(Offset(cx, h * 0.28), w * 0.09, fl(a, 0.88));

    case AyahCueKind.rockSplit:
      final rockL = Path()
        ..moveTo(w * 0.10, h * 0.84)
        ..lineTo(w * 0.28, h * 0.24)
        ..lineTo(w * 0.46, h * 0.84)
        ..close();
      final rockR = Path()
        ..moveTo(w * 0.54, h * 0.84)
        ..lineTo(w * 0.72, h * 0.24)
        ..lineTo(w * 0.90, h * 0.84)
        ..close();
      canvas.drawPath(rockL, fl(a, 0.72));
      canvas.drawPath(rockL, st(1.4));
      canvas.drawPath(rockR, fl(p, 0.42));
      canvas.drawPath(rockR, st(1.4));

    case AyahCueKind.crownKingdom:
    case AyahCueKind.crownHonor:
      final crown = Path()
        ..moveTo(w * 0.14, h * 0.74)
        ..lineTo(w * 0.14, h * 0.32)
        ..lineTo(w * 0.36, h * 0.50)
        ..lineTo(cx, h * 0.22)
        ..lineTo(w * 0.64, h * 0.50)
        ..lineTo(w * 0.86, h * 0.32)
        ..lineTo(w * 0.86, h * 0.74)
        ..close();
      canvas.drawPath(crown, fl(a, kind == AyahCueKind.crownHonor ? 0.86 : 0.66));
      canvas.drawPath(crown, st(1.5));

    case AyahCueKind.keyOpening:
      canvas.drawCircle(Offset(w * 0.30, cy), w * 0.18, fl(a, 0.70));
      canvas.drawCircle(Offset(w * 0.30, cy), w * 0.18, st(1.55));
      canvas.drawLine(Offset(w * 0.48, cy), Offset(w * 0.88, cy), st(1.8));
      canvas.drawLine(Offset(w * 0.72, cy), Offset(w * 0.72, h * 0.68), st(1.6));
      canvas.drawLine(Offset(w * 0.84, cy), Offset(w * 0.84, h * 0.68), st(1.6));

    case AyahCueKind.compassQibla:
      canvas.drawCircle(Offset(cx, cy), w * 0.40, fl(a, 0.36));
      canvas.drawCircle(Offset(cx, cy), w * 0.40, st(1.45));
      final needle = Path()
        ..moveTo(cx, h * 0.16)
        ..lineTo(w * 0.60, cy)
        ..lineTo(cx, h * 0.84)
        ..lineTo(w * 0.40, cy)
        ..close();
      canvas.drawPath(needle, fl(p, 0.78));

    case AyahCueKind.birdFlock:
      for (final pt in [Offset(w * 0.28, h * 0.40), Offset(w * 0.64, h * 0.32), Offset(w * 0.50, h * 0.64)]) {
        final b = Path()
          ..moveTo(pt.dx - w * 0.14, pt.dy)
          ..quadraticBezierTo(pt.dx - w * 0.06, pt.dy - h * 0.10, pt.dx, pt.dy + h * 0.02)
          ..quadraticBezierTo(pt.dx + w * 0.06, pt.dy - h * 0.10, pt.dx + w * 0.14, pt.dy);
        canvas.drawPath(b, st(1.55, pt.dy > h * 0.5 ? a : p));
      }

    case AyahCueKind.stonePebble:
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.36, h * 0.64), width: w * 0.36, height: h * 0.26), fl(p, 0.50));
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.66, h * 0.50), width: w * 0.30, height: h * 0.22), fl(a, 0.78));
      canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.36, h * 0.64), width: w * 0.36, height: h * 0.26), st(1.3));

    case AyahCueKind.camelDesert:
      // Rolling desert dunes (الأبل / الصحراء)
      final d1 = Path()
        ..moveTo(w * 0.06, h * 0.80)
        ..quadraticBezierTo(w * 0.34, h * 0.36, w * 0.68, h * 0.80)
        ..close();
      final d2 = Path()
        ..moveTo(w * 0.38, h * 0.80)
        ..quadraticBezierTo(w * 0.70, h * 0.44, w * 0.94, h * 0.80)
        ..close();
      canvas.drawPath(d1, fl(a, 0.72));
      canvas.drawPath(d2, fl(p, 0.42));
      canvas.drawPath(d1, st(1.3));

    case AyahCueKind.eclipseShadow:
      canvas.drawCircle(Offset(w * 0.42, cy), w * 0.30, fl(a, 0.78));
      canvas.drawCircle(Offset(w * 0.58, cy), w * 0.30, fl(p, 0.62));
      canvas.drawCircle(Offset(w * 0.42, cy), w * 0.30, st(1.3));

    case AyahCueKind.echoVoice:
      canvas.drawCircle(Offset(w * 0.26, cy), w * 0.12, fl(p, 0.88));
      for (final r in [0.26, 0.44, 0.60]) {
        canvas.drawArc(Rect.fromCircle(center: Offset(w * 0.26, cy), radius: w * r), -0.7, 1.4, false, st(1.5, r == 0.44 ? a : p));
      }

    case AyahCueKind.ropeHold:
      // Intertwined solid bond (حبل الله)
      final s1 = Path()
        ..moveTo(w * 0.14, h * 0.74)
        ..cubicTo(w * 0.36, h * 0.14, w * 0.64, h * 0.86, w * 0.86, h * 0.26);
      final s2 = Path()
        ..moveTo(w * 0.14, h * 0.26)
        ..cubicTo(w * 0.36, h * 0.86, w * 0.64, h * 0.14, w * 0.86, h * 0.74);
      canvas.drawPath(s1, st(2.0, p));
      canvas.drawPath(s2, st(2.0, a));

    case AyahCueKind.hourglassTime:
      // Minimal hourglass (العصر / الوقت)
      canvas.drawLine(Offset(w * 0.22, h * 0.14), Offset(w * 0.78, h * 0.14), st(1.6));
      canvas.drawLine(Offset(w * 0.22, h * 0.86), Offset(w * 0.78, h * 0.86), st(1.6));
      final glass = Path()
        ..moveTo(w * 0.26, h * 0.16)
        ..lineTo(w * 0.74, h * 0.16)
        ..lineTo(w * 0.50, cy)
        ..lineTo(w * 0.74, h * 0.84)
        ..lineTo(w * 0.26, h * 0.84)
        ..lineTo(w * 0.50, cy)
        ..close();
      canvas.drawPath(glass, fl(a, 0.52));
      canvas.drawPath(glass, st(1.4));

    case AyahCueKind.gateParadise:
      // Garden arch framed with twin green leaves (الجنة)
      final arch = Path()
        ..moveTo(w * 0.20, h * 0.86)
        ..lineTo(w * 0.20, h * 0.44)
        ..quadraticBezierTo(cx, h * 0.10, w * 0.80, h * 0.44)
        ..lineTo(w * 0.80, h * 0.86);
      canvas.drawPath(arch, fl(a, 0.56));
      canvas.drawPath(arch, st(1.6));
      canvas.drawCircle(Offset(w * 0.20, h * 0.74), w * 0.10, fl(p, 0.65));
      canvas.drawCircle(Offset(w * 0.80, h * 0.74), w * 0.10, fl(p, 0.65));

    case AyahCueKind.nidaCallBanner:
      // Brass heraldic banner & radiating call arcs (النداء المباشر)
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.18, h * 0.26, w * 0.64, h * 0.48),
        Radius.circular(w * 0.14),
      );
      canvas.drawRRect(rect, fl(a, 0.65));
      canvas.drawRRect(rect, st(1.6));
      canvas.drawLine(Offset(w * 0.34, h * 0.50), Offset(w * 0.66, h * 0.50), st(1.6));
      canvas.drawArc(Rect.fromCircle(center: Offset(cx, h * 0.26), radius: w * 0.16), math.pi, math.pi, false, st(1.2, a));

    case AyahCueKind.duaHands:
      // Symbolic open cupped cradle crescent with rising light beam (الدعاء)
      final bowl = Path()
        ..moveTo(w * 0.16, h * 0.60)
        ..quadraticBezierTo(cx, h * 0.88, w * 0.84, h * 0.60);
      canvas.drawPath(bowl, st(1.9));
      canvas.drawLine(Offset(cx, h * 0.56), Offset(cx, h * 0.18), st(1.4, a));
      canvas.drawCircle(Offset(cx, h * 0.22), w * 0.08, fl(a, 0.9));

    case AyahCueKind.familyHome:
      // Calm gabled home arch with doorway (الأسرة والرحم)
      final roof = Path()
        ..moveTo(w * 0.14, h * 0.48)
        ..lineTo(cx, h * 0.16)
        ..lineTo(w * 0.86, h * 0.48);
      canvas.drawPath(roof, st(1.75));
      canvas.drawRect(Rect.fromLTWH(w * 0.24, h * 0.46, w * 0.52, h * 0.38), fl(a, 0.45));
      canvas.drawRect(Rect.fromLTWH(w * 0.24, h * 0.46, w * 0.52, h * 0.38), st(1.4));
      canvas.drawRect(Rect.fromLTWH(w * 0.42, h * 0.60, w * 0.16, h * 0.24), st(1.3));

    case AyahCueKind.contractScroll:
      // Rolled parchment contract scroll with wax dot (العقود والمواثيق)
      final body = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.22, h * 0.18, w * 0.56, h * 0.64),
        Radius.circular(w * 0.08),
      );
      canvas.drawRRect(body, fl(a, 0.58));
      canvas.drawRRect(body, st(1.5));
      for (final y in [0.34, 0.48, 0.62]) {
        canvas.drawLine(Offset(w * 0.34, h * y), Offset(w * 0.66, h * y), st(1.15));
      }
      canvas.drawCircle(Offset(w * 0.66, h * 0.72), w * 0.075, fl(p, 0.85));

    case AyahCueKind.covenantSeal:
      // Circular octagram seal emblem (العهد والبيعة)
      canvas.drawCircle(Offset(cx, cy), w * 0.34, fl(a, 0.55));
      canvas.drawCircle(Offset(cx, cy), w * 0.34, st(1.6));
      canvas.drawCircle(Offset(cx, cy), w * 0.18, st(1.3));
      canvas.drawCircle(Offset(cx, cy), w * 0.06, fl(p, 0.9));

    case AyahCueKind.oliveBranch:
      // Diagonal olive twig with 4 calm leaves (السلام والبركة)
      canvas.drawLine(Offset(w * 0.20, h * 0.84), Offset(w * 0.82, h * 0.18), st(1.55));
      for (final (ox, oy) in [(0.36, 0.60), (0.50, 0.44), (0.64, 0.30)]) {
        canvas.drawCircle(Offset(w * (ox - 0.10), h * (oy - 0.04)), w * 0.08, fl(p, 0.7));
        canvas.drawCircle(Offset(w * (ox + 0.08), h * (oy + 0.06)), w * 0.07, fl(a, 0.85));
      }

    case AyahCueKind.lighthouseGuide:
      // Geometric beacon tower with two light rays (الهداية والنور)
      final tower = Path()
        ..moveTo(w * 0.38, h * 0.86)
        ..lineTo(w * 0.44, h * 0.34)
        ..lineTo(w * 0.56, h * 0.34)
        ..lineTo(w * 0.62, h * 0.86)
        ..close();
      canvas.drawPath(tower, fl(a, 0.58));
      canvas.drawPath(tower, st(1.5));
      canvas.drawCircle(Offset(cx, h * 0.24), w * 0.09, fl(p, 0.9));
      canvas.drawLine(Offset(w * 0.14, h * 0.18), Offset(w * 0.36, h * 0.24), st(1.4, a));
      canvas.drawLine(Offset(w * 0.86, h * 0.18), Offset(w * 0.64, h * 0.24), st(1.4, a));

    case AyahCueKind.thunderSign:
      // Crisp geometric bolt below minimal cloud line (الصاعقة والإنذار)
      canvas.drawLine(Offset(w * 0.20, h * 0.24), Offset(w * 0.80, h * 0.24), st(1.8));
      final bolt = Path()
        ..moveTo(w * 0.56, h * 0.26)
        ..lineTo(w * 0.36, h * 0.54)
        ..lineTo(w * 0.52, h * 0.54)
        ..lineTo(w * 0.42, h * 0.86);
      canvas.drawPath(bolt, st(2.0, p));

    case AyahCueKind.dawnStar:
      // 4-point luminous morning star above horizon (الفجر والبشرى)
      canvas.drawLine(Offset(w * 0.14, h * 0.78), Offset(w * 0.86, h * 0.78), st(1.4));
      final star = Path()
        ..moveTo(cx, h * 0.16)
        ..lineTo(w * 0.58, h * 0.40)
        ..lineTo(w * 0.80, h * 0.48)
        ..lineTo(w * 0.58, h * 0.56)
        ..lineTo(cx, h * 0.72)
        ..lineTo(w * 0.42, h * 0.56)
        ..lineTo(w * 0.20, h * 0.48)
        ..lineTo(w * 0.42, h * 0.40)
        ..close();
      canvas.drawPath(star, fl(a, 0.78));
      canvas.drawPath(star, st(1.2));

    case AyahCueKind.mercyDrop:
      // Soft single drop inside concentric calm ripple (الرحمة والمغفرة)
      final drop = Path()
        ..moveTo(cx, h * 0.18)
        ..cubicTo(w * 0.74, h * 0.48, w * 0.68, h * 0.70, cx, h * 0.70)
        ..cubicTo(w * 0.32, h * 0.70, w * 0.26, h * 0.48, cx, h * 0.18);
      canvas.drawPath(drop, fl(a, 0.78));
      canvas.drawPath(drop, st(1.4));
      canvas.drawArc(Rect.fromCenter(center: Offset(cx, h * 0.78), width: w * 0.64, height: h * 0.20), 0, math.pi * 2, false, st(1.2, a));

    case AyahCueKind.truthMirror:
      // Symmetrical split diamond illustrating contrast/truth (الموازنة والحق)
      final leftHalf = Path()
        ..moveTo(cx, h * 0.14)
        ..lineTo(w * 0.18, cy)
        ..lineTo(cx, h * 0.86)
        ..close();
      final rightHalf = Path()
        ..moveTo(cx, h * 0.14)
        ..lineTo(w * 0.82, cy)
        ..lineTo(cx, h * 0.86)
        ..close();
      canvas.drawPath(leftHalf, fl(p, 0.65));
      canvas.drawPath(rightHalf, fl(a, 0.55));
      canvas.drawLine(Offset(cx, h * 0.14), Offset(cx, h * 0.86), st(1.5));

    case AyahCueKind.communityCircle:
      // Three interlinked geometric rings symbolizing Ummah/brotherhood (الأمة والتآخي)
      canvas.drawCircle(Offset(w * 0.36, h * 0.56), w * 0.20, st(1.6));
      canvas.drawCircle(Offset(w * 0.64, h * 0.56), w * 0.20, st(1.6, a));
      canvas.drawCircle(Offset(cx, h * 0.34), w * 0.20, st(1.6));

    case AyahCueKind.lockedSeal:
      // Sealed heart / closed lock (ختم القلوب / النفاق)
      canvas.drawArc(Rect.fromLTWH(w * 0.30, h * 0.14, w * 0.40, h * 0.36), math.pi, math.pi, false, st(1.8));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.20, h * 0.42, w * 0.60, h * 0.44), Radius.circular(w * 0.10)), fl(p, 0.35));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.20, h * 0.42, w * 0.60, h * 0.44), Radius.circular(w * 0.10)), st(1.6));
      canvas.drawCircle(Offset(cx, h * 0.62), w * 0.07, fl(p));

    case AyahCueKind.warningStop:
      // Octagonal caution sign (التحذير / النهي عن الفساد)
      final oct = Path()
        ..moveTo(w * 0.32, h * 0.14)
        ..lineTo(w * 0.68, h * 0.14)
        ..lineTo(w * 0.86, h * 0.32)
        ..lineTo(w * 0.86, h * 0.68)
        ..lineTo(w * 0.68, h * 0.86)
        ..lineTo(w * 0.32, h * 0.86)
        ..lineTo(w * 0.14, h * 0.68)
        ..lineTo(w * 0.14, h * 0.32)
        ..close();
      canvas.drawPath(oct, fl(a, 0.55));
      canvas.drawPath(oct, st(1.6));
      canvas.drawLine(Offset(cx, h * 0.30), Offset(cx, h * 0.58), st(2.0));
      canvas.drawCircle(Offset(cx, h * 0.70), w * 0.055, fl(p));

    case AyahCueKind.ironForge:
      // Forged iron ingot (الحديد والبأس الشديد)
      final ingot = Path()
        ..moveTo(w * 0.22, h * 0.38)
        ..lineTo(w * 0.78, h * 0.38)
        ..lineTo(w * 0.88, h * 0.74)
        ..lineTo(w * 0.12, h * 0.74)
        ..close();
      canvas.drawPath(ingot, fl(p, 0.50));
      canvas.drawPath(ingot, st(1.6));
      canvas.drawLine(Offset(w * 0.30, h * 0.52), Offset(w * 0.70, h * 0.52), st(1.2, a));

    case AyahCueKind.coinWealth:
      // Stacked golden dinars (الأموال والتجارة والميراث)
      for (final y in [0.68, 0.52, 0.36]) {
        canvas.drawOval(Rect.fromCenter(center: Offset(cx, h * y), width: w * 0.58, height: h * 0.22), fl(a, 0.72));
        canvas.drawOval(Rect.fromCenter(center: Offset(cx, h * y), width: w * 0.58, height: h * 0.22), st(1.3));
      }

    case AyahCueKind.pearlTreasure:
      // Luminous pearl inside shell (اللؤلؤ والمرجان)
      canvas.drawArc(Rect.fromLTWH(w * 0.14, h * 0.42, w * 0.72, h * 0.44), 0, math.pi, true, fl(a, 0.48));
      canvas.drawArc(Rect.fromLTWH(w * 0.14, h * 0.42, w * 0.72, h * 0.44), 0, math.pi, false, st(1.5));
      canvas.drawCircle(Offset(cx, h * 0.44), w * 0.19, fl(Colors.white, 0.92));
      canvas.drawCircle(Offset(cx, h * 0.44), w * 0.19, st(1.4));

    case AyahCueKind.fruitHarvest:
      // Cluster of fruits / grapes & pomegranate (الفواكه والثمار)
      for (final (gx, gy) in [(0.38, 0.44), (0.62, 0.44), (0.50, 0.56), (0.34, 0.62), (0.66, 0.62), (0.50, 0.74)]) {
        canvas.drawCircle(Offset(w * gx, h * gy), w * 0.11, fl(a, 0.78));
        canvas.drawCircle(Offset(w * gx, h * gy), w * 0.11, st(1.2));
      }
      canvas.drawLine(Offset(cx, h * 0.32), Offset(w * 0.62, h * 0.16), st(1.5));

    case AyahCueKind.floodWave:
      // Towering deluge wave (الطوفان والغرق)
      final crest = Path()
        ..moveTo(w * 0.08, h * 0.78)
        ..cubicTo(w * 0.24, h * 0.16, w * 0.64, h * 0.14, w * 0.76, h * 0.44)
        ..cubicTo(w * 0.60, h * 0.38, w * 0.56, h * 0.54, w * 0.92, h * 0.78)
        ..close();
      canvas.drawPath(crest, fl(p, 0.45));
      canvas.drawPath(crest, st(1.6));

    case AyahCueKind.fortressWall:
      // Stone fortress battlements / barrier (السدّ والحصون والأعراف)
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
      canvas.drawPath(wall, fl(a, 0.58));
      canvas.drawPath(wall, st(1.5));

    case AyahCueKind.tableBounty:
      // Gracious sustenance bowl & bread (المائدة والرزق الطيب)
      canvas.drawArc(Rect.fromLTWH(w * 0.14, h * 0.38, w * 0.72, h * 0.44), 0, math.pi, true, fl(a, 0.72));
      canvas.drawArc(Rect.fromLTWH(w * 0.14, h * 0.38, w * 0.72, h * 0.44), 0, math.pi, false, st(1.6));
      canvas.drawLine(Offset(w * 0.12, h * 0.60), Offset(w * 0.88, h * 0.60), st(1.6));
      canvas.drawArc(Rect.fromLTWH(w * 0.28, h * 0.26, w * 0.44, h * 0.32), math.pi, math.pi, false, st(1.4, a));

    case AyahCueKind.desertTents:
      // Desert pavilion tent over sand horizon (الخيام والقوافل)
      final tent = Path()
        ..moveTo(w * 0.12, h * 0.80)
        ..lineTo(cx, h * 0.20)
        ..lineTo(w * 0.88, h * 0.80)
        ..close();
      canvas.drawPath(tent, fl(a, 0.60));
      canvas.drawPath(tent, st(1.55));
      canvas.drawLine(Offset(cx, h * 0.46), Offset(cx, h * 0.80), st(1.5));

    case AyahCueKind.openDoorMercy:
      // Open arched doorway of repentance & mercy (التوبة وباب الرحمة)
      final frame = Path()
        ..moveTo(w * 0.20, h * 0.86)
        ..lineTo(w * 0.20, h * 0.42)
        ..quadraticBezierTo(cx, h * 0.10, w * 0.80, h * 0.42)
        ..lineTo(w * 0.80, h * 0.86);
      canvas.drawPath(frame, fl(a, 0.45));
      canvas.drawPath(frame, st(1.65));
      canvas.drawCircle(Offset(cx, h * 0.52), w * 0.11, fl(a, 0.92));

    case AyahCueKind.shadowDark:
      // Layered darkness clouds / trial shadow (الظلمات والفتنة)
      canvas.drawCircle(Offset(w * 0.40, h * 0.50), w * 0.26, fl(p, 0.68));
      canvas.drawCircle(Offset(w * 0.62, h * 0.54), w * 0.24, fl(p, 0.42));
      canvas.drawCircle(Offset(w * 0.62, h * 0.54), w * 0.24, st(1.4));

    case AyahCueKind.deepWell || AyahCueKind.riverStream:
      final drop = Path()
        ..moveTo(cx, h * 0.18)
        ..quadraticBezierTo(w * 0.82, h * 0.56, cx, h * 0.84)
        ..quadraticBezierTo(w * 0.18, h * 0.56, cx, h * 0.18);
      canvas.drawPath(drop, fl(a, 0.55));
      canvas.drawPath(drop, st(1.5));

    case AyahCueKind.dreamStars || AyahCueKind.sunMoonOrbit:
      canvas.drawCircle(Offset(cx, cy), w * 0.24, fl(a, 0.65));
      canvas.drawCircle(Offset(cx, cy), w * 0.24, st(1.4));
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: w * 0.84, height: h * 0.30), st(1.3));

    case AyahCueKind.shirtGarment || AyahCueKind.throneCouch || AyahCueKind.giftChest:
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.20, h * 0.26, w * 0.60, h * 0.54), Radius.circular(w * 0.10)), fl(a, 0.52));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.20, h * 0.26, w * 0.60, h * 0.54), Radius.circular(w * 0.10)), st(1.5));

    case AyahCueKind.prisonGate || AyahCueKind.blindVeil || AyahCueKind.soundWaveBlock:
      for (final x in [0.28, 0.50, 0.72]) {
        canvas.drawLine(Offset(w * x, h * 0.18), Offset(w * x, h * 0.82), st(1.65));
      }
      canvas.drawLine(Offset(w * 0.16, h * 0.50), Offset(w * 0.84, h * 0.50), st(1.5, a));

    case AyahCueKind.dustScatter || AyahCueKind.fireAsh || AyahCueKind.brokenIdol || AyahCueKind.measureScale || AyahCueKind.ladderAscend || AyahCueKind.scrollOpen:
      canvas.drawLine(Offset(w * 0.20, h * 0.74), Offset(w * 0.80, h * 0.26), st(1.8));
      canvas.drawCircle(Offset(cx, cy), w * 0.24, fl(a, 0.42));
      canvas.drawCircle(Offset(cx, cy), w * 0.24, st(1.4));

    default:
      break;
  }
}
