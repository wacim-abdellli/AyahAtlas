part of 'quran_motif_icon.dart';

/// Paints rich, frameless, multi-tone storybook scene illustrations for the 25
/// highest-frequency Quranic visual anchors when `stickerMode` is true.
/// Strict Islamic visual integrity: ZERO depictions of Allah, prophets, angels,
/// or human faces/figures. Returns `true` if handled, `false` to fall back to
/// the standard vector motif rendered inside a soft frameless aura.
bool _paintStorybookScene(
  Canvas canvas,
  Size size,
  AyahCueKind kind,
  MotifPalette palette,
  bool isDark,
) {
  final w = size.width;
  final h = size.height;
  final cx = w / 2;
  final cy = h / 2;

  Paint fl(Color c, [double a = 1.0]) => Paint()
    ..color = c.withValues(alpha: a)
    ..style = PaintingStyle.fill;

  Paint st(Color c, double sw) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = sw
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  final outline = isDark ? const Color(0xFF2B211A) : const Color(0xFF4A3728);

  switch (kind) {
    case AyahCueKind.rainCloud:
      // Fluffy sky-blue rain cloud with soft highlight + diagonal rain streaks (78:14)
      for (final (x0, y0) in [(0.26, 0.62), (0.44, 0.65), (0.62, 0.62), (0.76, 0.66), (0.36, 0.78), (0.56, 0.79)]) {
        canvas.drawLine(
          Offset(w * x0, h * y0),
          Offset(w * (x0 - 0.08), h * (y0 + 0.16)),
          st(isDark ? const Color(0xFF60A5FA) : const Color(0xFF2B82C9), w * 0.055),
        );
      }
      final cloud = Path()
        ..moveTo(w * 0.20, h * 0.56)
        ..cubicTo(w * 0.02, h * 0.56, w * 0.04, h * 0.26, w * 0.26, h * 0.28)
        ..cubicTo(w * 0.31, h * 0.08, w * 0.63, h * 0.06, w * 0.69, h * 0.26)
        ..cubicTo(w * 0.94, h * 0.24, w * 0.96, h * 0.56, w * 0.78, h * 0.56)
        ..close();
      canvas.drawPath(
        cloud,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [const Color(0xFFCBD5E1), const Color(0xFF64748B)]
                : [const Color(0xFFE0F2FE), const Color(0xFF7CC4FA)],
          ).createShader(Rect.fromLTWH(0, 0, w, h * 0.6)),
      );
      canvas.drawPath(cloud, st(isDark ? const Color(0xFF93C5FD) : const Color(0xFF3B82B6), w * 0.028));
      // Sunlit cloud puff highlight
      canvas.drawArc(
        Rect.fromCircle(center: Offset(w * 0.45, h * 0.26), radius: w * 0.16),
        math.pi * 1.1,
        math.pi * 0.65,
        false,
        st(Colors.white.withValues(alpha: 0.75), w * 0.04),
      );
      return true;

    case AyahCueKind.gardenTree:
      // Lush multi-layered emerald canopy tree on warm cedar trunk (78:16)
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, h * 0.90), width: w * 0.56, height: h * 0.12),
        fl(isDark ? const Color(0xFF1E3A2F) : const Color(0xFFA7D7A9), 0.72),
      );
      final trunk = Path()
        ..moveTo(w * 0.43, h * 0.90)
        ..quadraticBezierTo(w * 0.45, h * 0.68, w * 0.44, h * 0.52)
        ..lineTo(w * 0.56, h * 0.52)
        ..quadraticBezierTo(w * 0.55, h * 0.68, w * 0.57, h * 0.90)
        ..close();
      canvas.drawPath(trunk, fl(const Color(0xFF6E4427)));
      canvas.drawCircle(Offset(w * 0.30, h * 0.48), w * 0.20, fl(const Color(0xFF237043)));
      canvas.drawCircle(Offset(w * 0.70, h * 0.48), w * 0.20, fl(const Color(0xFF237043)));
      canvas.drawCircle(Offset(w * 0.50, h * 0.46), w * 0.26, fl(const Color(0xFF2F8F56)));
      canvas.drawCircle(Offset(w * 0.36, h * 0.32), w * 0.21, fl(const Color(0xFF39A462)));
      canvas.drawCircle(Offset(w * 0.64, h * 0.31), w * 0.20, fl(const Color(0xFF2E8C54)));
      canvas.drawCircle(Offset(w * 0.49, h * 0.22), w * 0.19, fl(const Color(0xFF5EC26F)));
      // Warm sunlit leaf speckles
      for (final (lx, ly, lr) in [(0.42, 0.20, 0.045), (0.31, 0.34, 0.04), (0.59, 0.30, 0.038), (0.48, 0.39, 0.04)]) {
        canvas.drawCircle(Offset(w * lx, h * ly), w * lr, fl(const Color(0xFFBBF7A8), 0.72));
      }
      return true;

    case AyahCueKind.sunLamp:
      // Radiant golden sun with soft glow corona + alternating rays (78:13)
      canvas.drawCircle(
        Offset(cx, cy),
        w * 0.47,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFDE047).withValues(alpha: isDark ? 0.48 : 0.62),
              const Color(0xFFF59E0B).withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.47)),
      );
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6;
        final inner = w * 0.29;
        final outer = i.isEven ? w * 0.46 : w * 0.39;
        canvas.drawLine(
          Offset(cx + math.cos(a) * inner, cy + math.sin(a) * inner),
          Offset(cx + math.cos(a) * outer, cy + math.sin(a) * outer),
          st(i.isEven ? const Color(0xFFF59E0B) : const Color(0xFFFBBF24), i.isEven ? w * 0.055 : w * 0.038),
        );
      }
      canvas.drawCircle(
        Offset(cx, cy),
        w * 0.25,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.28, -0.32),
            colors: [Color(0xFFFEF08A), Color(0xFFF59E0B)],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.25)),
      );
      canvas.drawCircle(Offset(cx, cy), w * 0.25, st(const Color(0xFFD97706), w * 0.025));
      return true;

    case AyahCueKind.mountains:
      // Layered snow-capped mountains with sunlit & shadowed faces (78:7)
      final back = Path()
        ..moveTo(w * 0.36, h * 0.84)
        ..lineTo(w * 0.70, h * 0.26)
        ..lineTo(w * 0.96, h * 0.84)
        ..close();
      canvas.drawPath(back, fl(const Color(0xFF9E7B5B)));
      final backShade = Path()
        ..moveTo(w * 0.70, h * 0.26)
        ..lineTo(w * 0.78, h * 0.84)
        ..lineTo(w * 0.96, h * 0.84)
        ..close();
      canvas.drawPath(backShade, fl(const Color(0xFF755238)));
      final snowBack = Path()
        ..moveTo(w * 0.70, h * 0.26)
        ..lineTo(w * 0.59, h * 0.45)
        ..lineTo(w * 0.66, h * 0.41)
        ..lineTo(w * 0.73, h * 0.46)
        ..lineTo(w * 0.79, h * 0.45)
        ..close();
      canvas.drawPath(snowBack, fl(const Color(0xFFFFFCF6)));

      final front = Path()
        ..moveTo(w * 0.04, h * 0.84)
        ..lineTo(w * 0.39, h * 0.14)
        ..lineTo(w * 0.74, h * 0.84)
        ..close();
      canvas.drawPath(front, fl(const Color(0xFF8C6240)));
      final frontShade = Path()
        ..moveTo(w * 0.39, h * 0.14)
        ..lineTo(w * 0.49, h * 0.84)
        ..lineTo(w * 0.74, h * 0.84)
        ..close();
      canvas.drawPath(frontShade, fl(const Color(0xFF5D3A21)));
      final snowFront = Path()
        ..moveTo(w * 0.39, h * 0.14)
        ..lineTo(w * 0.27, h * 0.38)
        ..lineTo(w * 0.34, h * 0.34)
        ..lineTo(w * 0.40, h * 0.40)
        ..lineTo(w * 0.46, h * 0.35)
        ..lineTo(w * 0.51, h * 0.38)
        ..close();
      canvas.drawPath(snowFront, fl(Colors.white));
      canvas.drawLine(Offset(w * 0.04, h * 0.84), Offset(w * 0.96, h * 0.84), st(const Color(0xFF5C3A21), w * 0.045));
      return true;

    case AyahCueKind.earthPath:
      // Rolling hills with curving scenic road & crisp lane dashes (78:6)
      final hillL = Path()
        ..moveTo(w * 0.04, h * 0.84)
        ..quadraticBezierTo(w * 0.30, h * 0.26, w * 0.66, h * 0.84)
        ..close();
      canvas.drawPath(hillL, fl(isDark ? const Color(0xFF3E6B48) : const Color(0xFF7CB67D)));
      final hillR = Path()
        ..moveTo(w * 0.38, h * 0.84)
        ..quadraticBezierTo(w * 0.72, h * 0.36, w * 0.96, h * 0.84)
        ..close();
      canvas.drawPath(hillR, fl(isDark ? const Color(0xFF2E5438) : const Color(0xFF5A965E)));
      final road = Path()
        ..moveTo(w * 0.46, h * 0.16)
        ..cubicTo(w * 0.64, h * 0.38, w * 0.18, h * 0.56, w * 0.20, h * 0.86)
        ..lineTo(w * 0.76, h * 0.86)
        ..cubicTo(w * 0.56, h * 0.56, w * 0.78, h * 0.36, w * 0.54, h * 0.16)
        ..close();
      canvas.drawPath(road, fl(isDark ? const Color(0xFF475569) : const Color(0xFF6B7280)));
      final dash = Path()
        ..moveTo(w * 0.50, h * 0.24)
        ..cubicTo(w * 0.64, h * 0.42, w * 0.38, h * 0.58, w * 0.48, h * 0.82);
      canvas.drawPath(dash, st(const Color(0xFFFEF3C7), w * 0.032));
      return true;

    case AyahCueKind.skyGates:
      // Golden shafts of radiant light streaming through parted sky clouds (78:19)
      final beam = Path()
        ..moveTo(w * 0.34, h * 0.34)
        ..lineTo(w * 0.66, h * 0.34)
        ..lineTo(w * 0.88, h * 0.90)
        ..lineTo(w * 0.12, h * 0.90)
        ..close();
      canvas.drawPath(
        beam,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFDE047).withValues(alpha: 0.92),
              const Color(0xFFF59E0B).withValues(alpha: 0.12),
            ],
          ).createShader(Rect.fromLTWH(0, h * 0.32, w, h * 0.6)),
      );
      for (final (bx, tx) in [(0.42, 0.28), (0.50, 0.50), (0.58, 0.72)]) {
        canvas.drawLine(
          Offset(w * bx, h * 0.36),
          Offset(w * tx, h * 0.88),
          st(const Color(0xFFFEF9C3).withValues(alpha: 0.8), w * 0.03),
        );
      }
      final cloud = Path()
        ..moveTo(w * 0.18, h * 0.38)
        ..cubicTo(w * 0.04, h * 0.38, w * 0.08, h * 0.14, w * 0.28, h * 0.18)
        ..cubicTo(w * 0.36, h * 0.06, w * 0.64, h * 0.06, w * 0.72, h * 0.18)
        ..cubicTo(w * 0.92, h * 0.14, w * 0.96, h * 0.38, w * 0.82, h * 0.38)
        ..close();
      canvas.drawPath(cloud, fl(isDark ? const Color(0xFFE2E8F0) : const Color(0xFFDCEEFB)));
      canvas.drawPath(cloud, st(isDark ? const Color(0xFF94A3B8) : const Color(0xFF7FA6C4), w * 0.025));
      return true;

    case AyahCueKind.heavensLayers:
      // 7 stacked glowing sky arches / firmament tiers (78:12)
      const colors = [
        Color(0xFF3B82F6),
        Color(0xFF60A5FA),
        Color(0xFFD97706),
        Color(0xFFF59E0B),
        Color(0xFFEA580C),
        Color(0xFFB45309),
        Color(0xFF78350F),
      ];
      for (var i = 0; i < 7; i++) {
        final y = h * (0.14 + i * 0.105);
        final inset = w * (0.04 + i * 0.02);
        canvas.drawLine(
          Offset(inset, y + h * 0.03),
          Offset(w - inset, y + h * 0.03),
          st(colors[i], w * 0.068),
        );
      }
      canvas.drawCircle(Offset(w * 0.82, h * 0.16), w * 0.05, fl(const Color(0xFFFEF08A)));
      return true;

    case AyahCueKind.question:
      // Twin vibrant tilted question marks (coral + golden amber) (78:1)
      void drawQ(Offset center, double sc, double angle, Color fillC, Color strokeC) {
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(angle);
        final qp = Path()
          ..moveTo(-w * 0.12 * sc, -h * 0.16 * sc)
          ..cubicTo(-w * 0.12 * sc, -h * 0.34 * sc, w * 0.16 * sc, -h * 0.34 * sc, w * 0.14 * sc, -h * 0.12 * sc)
          ..cubicTo(w * 0.13 * sc, -h * 0.01 * sc, 0, h * 0.0 * sc, 0, h * 0.12 * sc);
        canvas.drawPath(qp, st(strokeC, w * 0.16 * sc));
        canvas.drawPath(qp, st(fillC, w * 0.105 * sc));
        canvas.drawCircle(Offset(0, h * 0.25 * sc), w * 0.072 * sc, fl(strokeC));
        canvas.drawCircle(Offset(0, h * 0.25 * sc), w * 0.05 * sc, fl(fillC));
        canvas.restore();
      }
      drawQ(Offset(w * 0.32, h * 0.48), 0.96, -0.22, const Color(0xFFEF4444), Colors.white);
      drawQ(Offset(w * 0.68, h * 0.56), 0.84, 0.20, const Color(0xFFF59E0B), Colors.white);
      return true;

    case AyahCueKind.emphasisCheck:
      // Bold glowing emerald check badge (78:4-5)
      canvas.drawCircle(Offset(cx, cy), w * 0.44, fl(const Color(0xFF22C55E), isDark ? 0.26 : 0.22));
      canvas.drawCircle(Offset(cx, cy), w * 0.35, fl(const Color(0xFF16A34A)));
      canvas.drawCircle(Offset(cx, cy), w * 0.35, st(Colors.white, w * 0.04));
      final chk = Path()
        ..moveTo(w * 0.32, h * 0.52)
        ..lineTo(w * 0.45, h * 0.65)
        ..lineTo(w * 0.70, h * 0.36);
      canvas.drawPath(chk, st(Colors.white, w * 0.085));
      return true;

    case AyahCueKind.nightMoon:
      // Deep indigo night crescent with golden twinkling stars (78:10)
      canvas.drawCircle(
        Offset(cx, cy),
        w * 0.46,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFF6366F1).withValues(alpha: isDark ? 0.34 : 0.22),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.46)),
      );
      final outer = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.46, h * 0.52), radius: w * 0.34));
      final cut = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.60, h * 0.42), radius: w * 0.28));
      canvas.drawPath(
        Path.combine(PathOperation.difference, outer, cut),
        fl(isDark ? const Color(0xFFFDE68A) : const Color(0xFF4338CA)),
      );
      for (final (sx, sy, sr) in [(0.74, 0.24, 0.065), (0.84, 0.44, 0.045), (0.64, 0.16, 0.036)]) {
        canvas.drawCircle(Offset(w * sx, h * sy), w * sr, fl(const Color(0xFFFBBF24)));
      }
      return true;

    case AyahCueKind.dayDawn:
      // Warm sunrise glowing behind amber horizon bands (78:11)
      final sunGlow = Rect.fromCircle(center: Offset(cx, h * 0.72), radius: w * 0.36);
      canvas.drawArc(sunGlow, math.pi, math.pi, true, fl(const Color(0xFFFDE68A), 0.75));
      final sun = Rect.fromCircle(center: Offset(cx, h * 0.72), radius: w * 0.24);
      canvas.drawArc(sun, math.pi, math.pi, true, fl(const Color(0xFFF59E0B)));
      for (final deg in [205, 238, 270, 302, 335]) {
        final rad = deg * math.pi / 180;
        canvas.drawLine(
          Offset(cx + math.cos(rad) * w * 0.30, h * 0.72 + math.sin(rad) * w * 0.30),
          Offset(cx + math.cos(rad) * w * 0.44, h * 0.72 + math.sin(rad) * w * 0.44),
          st(const Color(0xFFEA580C), w * 0.045),
        );
      }
      canvas.drawLine(Offset(w * 0.06, h * 0.72), Offset(w * 0.94, h * 0.72), st(const Color(0xFF9A3412), w * 0.05));
      canvas.drawLine(Offset(w * 0.20, h * 0.84), Offset(w * 0.80, h * 0.84), st(const Color(0xFFF59E0B), w * 0.036));
      return true;

    case AyahCueKind.seaWaves:
      // Layered vibrant ocean swells with white foam crests
      for (var i = 0; i < 3; i++) {
        final y = 0.28 + i * 0.22;
        final col = [const Color(0xFF0284C7), const Color(0xFF0EA5E9), const Color(0xFF38BDF8)][i];
        final wave = Path()
          ..moveTo(w * 0.04, h * y)
          ..cubicTo(w * 0.28, h * (y - 0.17), w * 0.56, h * (y + 0.17), w * 0.96, h * (y - 0.04));
        canvas.drawPath(wave, st(col, w * 0.085));
        final foam = Path()
          ..moveTo(w * 0.10, h * (y - 0.04))
          ..cubicTo(w * 0.30, h * (y - 0.16), w * 0.52, h * (y + 0.06), w * 0.72, h * (y - 0.03));
        canvas.drawPath(foam, st(Colors.white.withValues(alpha: 0.7), w * 0.024));
      }
      return true;

    case AyahCueKind.kaabaHouse:
      // Rich dark-stone Kaaba with gleaming gold Kiswah band & warm halo
      canvas.drawCircle(
        Offset(cx, cy),
        w * 0.45,
        fl(const Color(0xFFF59E0B), isDark ? 0.18 : 0.16),
      );
      final body = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.18, h * 0.20, w * 0.64, h * 0.64),
        Radius.circular(w * 0.06),
      );
      canvas.drawRRect(body, fl(const Color(0xFF1F1D1A)));
      canvas.drawRRect(body, st(const Color(0xFFD9A755), w * 0.03));
      // Gleaming Kiswah gold belt
      canvas.drawRect(Rect.fromLTWH(w * 0.18, h * 0.34, w * 0.64, h * 0.10), fl(const Color(0xFFEAB308)));
      // Delicate golden door
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.54, h * 0.54, w * 0.14, h * 0.24),
          Radius.circular(w * 0.02),
        ),
        fl(const Color(0xFFD9A755)),
      );
      return true;

    case AyahCueKind.warningFlame:
      // Luminous layered flame (crimson → orange → golden core)
      final outer = Path()
        ..moveTo(cx, h * 0.08)
        ..cubicTo(w * 0.88, h * 0.38, w * 0.86, h * 0.88, cx, h * 0.90)
        ..cubicTo(w * 0.14, h * 0.88, w * 0.12, h * 0.40, cx, h * 0.08);
      canvas.drawPath(outer, fl(const Color(0xFFDC2626)));
      final mid = Path()
        ..moveTo(cx, h * 0.26)
        ..cubicTo(w * 0.74, h * 0.48, w * 0.72, h * 0.86, cx, h * 0.88)
        ..cubicTo(w * 0.28, h * 0.86, w * 0.26, h * 0.50, cx, h * 0.26);
      canvas.drawPath(mid, fl(const Color(0xFFF97316)));
      final core = Path()
        ..moveTo(cx, h * 0.50)
        ..cubicTo(w * 0.62, h * 0.64, w * 0.60, h * 0.84, cx, h * 0.86)
        ..cubicTo(w * 0.40, h * 0.84, w * 0.38, h * 0.64, cx, h * 0.50);
      canvas.drawPath(core, fl(const Color(0xFFFDE047)));
      return true;

    case AyahCueKind.gateParadise:
      // Emerald garden arch opening onto warm sunlit paradise path
      final arch = Path()
        ..moveTo(w * 0.14, h * 0.88)
        ..lineTo(w * 0.14, h * 0.44)
        ..quadraticBezierTo(cx, h * 0.04, w * 0.86, h * 0.44)
        ..lineTo(w * 0.86, h * 0.88)
        ..close();
      canvas.drawPath(
        arch,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFEF08A), Color(0xFF86EFAC), Color(0xFF15803D)],
          ).createShader(Rect.fromLTWH(w * 0.14, h * 0.10, w * 0.72, h * 0.78)),
      );
      canvas.drawPath(arch, st(const Color(0xFF166534), w * 0.055));
      final path = Path()
        ..moveTo(w * 0.46, h * 0.50)
        ..lineTo(w * 0.54, h * 0.50)
        ..lineTo(w * 0.68, h * 0.88)
        ..lineTo(w * 0.32, h * 0.88)
        ..close();
      canvas.drawPath(path, fl(const Color(0xFFFFFBEB), 0.78));
      canvas.drawCircle(Offset(w * 0.22, h * 0.76), w * 0.11, fl(const Color(0xFF15803D)));
      canvas.drawCircle(Offset(w * 0.78, h * 0.76), w * 0.11, fl(const Color(0xFF15803D)));
      return true;

    case AyahCueKind.bookKitab:
      // Open cream Mushaf pages with rich cedar binding & gold lines
      final cover = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.04, h * 0.24, w * 0.92, h * 0.62),
        Radius.circular(w * 0.06),
      );
      canvas.drawRRect(cover, fl(const Color(0xFF6B3E26)));
      final left = Path()
        ..moveTo(cx, h * 0.26)
        ..quadraticBezierTo(w * 0.28, h * 0.16, w * 0.10, h * 0.26)
        ..lineTo(w * 0.10, h * 0.78)
        ..quadraticBezierTo(w * 0.28, h * 0.70, cx, h * 0.80)
        ..close();
      final right = Path()
        ..moveTo(cx, h * 0.26)
        ..quadraticBezierTo(w * 0.72, h * 0.16, w * 0.90, h * 0.26)
        ..lineTo(w * 0.90, h * 0.78)
        ..quadraticBezierTo(w * 0.72, h * 0.70, cx, h * 0.80)
        ..close();
      canvas.drawPath(left, fl(const Color(0xFFFFFBEB)));
      canvas.drawPath(right, fl(const Color(0xFFFEF3C7)));
      canvas.drawPath(left, st(const Color(0xFFB58430), w * 0.03));
      canvas.drawPath(right, st(const Color(0xFFB58430), w * 0.03));
      for (final y in [0.40, 0.52, 0.64]) {
        canvas.drawLine(Offset(w * 0.20, h * y), Offset(w * 0.42, h * y), st(const Color(0xFFB58430), w * 0.025));
        canvas.drawLine(Offset(w * 0.58, h * y), Offset(w * 0.80, h * y), st(const Color(0xFFB58430), w * 0.025));
      }
      return true;

    case AyahCueKind.scalesJustice:
      // Gleaming antique-brass balanced scales
      canvas.drawLine(Offset(cx, h * 0.16), Offset(cx, h * 0.86), st(const Color(0xFFB45309), w * 0.065));
      canvas.drawLine(Offset(w * 0.30, h * 0.86), Offset(w * 0.70, h * 0.86), st(const Color(0xFF78350F), w * 0.075));
      canvas.drawLine(Offset(w * 0.14, h * 0.28), Offset(w * 0.86, h * 0.28), st(const Color(0xFFD97706), w * 0.06));
      for (final bx in [0.22, 0.78]) {
        canvas.drawLine(Offset(w * bx, h * 0.28), Offset(w * (bx - 0.11), h * 0.58), st(const Color(0xFF92400E), w * 0.025));
        canvas.drawLine(Offset(w * bx, h * 0.28), Offset(w * (bx + 0.11), h * 0.58), st(const Color(0xFF92400E), w * 0.025));
        canvas.drawArc(
          Rect.fromLTRB(w * (bx - 0.15), h * 0.50, w * (bx + 0.15), h * 0.72),
          0,
          math.pi,
          true,
          fl(const Color(0xFFF59E0B)),
        );
      }
      canvas.drawCircle(Offset(cx, h * 0.16), w * 0.065, fl(const Color(0xFFFDE047)));
      return true;

    case AyahCueKind.trumpetHour:
      // Warm brass heraldic horn emitting glowing expanding sound waves (78:18)
      final bell = Path()
        ..moveTo(w * 0.12, h * 0.56)
        ..lineTo(w * 0.54, h * 0.22)
        ..lineTo(w * 0.54, h * 0.78)
        ..close();
      canvas.drawPath(bell, fl(const Color(0xFFEAB308)));
      canvas.drawPath(bell, st(const Color(0xFF92400E), w * 0.032));
      for (final (r, col) in [(0.16, const Color(0xFF38BDF8)), (0.28, const Color(0xFF0284C7)), (0.40, const Color(0xFFF59E0B))]) {
        canvas.drawArc(
          Rect.fromCircle(center: Offset(w * 0.52, cy), radius: w * r),
          -0.85,
          1.70,
          false,
          st(col, w * 0.05),
        );
      }
      return true;

    case AyahCueKind.cupPure:
      // Luminous crystal & gold goblet with refreshing azure nectar
      final cup = Path()
        ..moveTo(w * 0.20, h * 0.18)
        ..lineTo(w * 0.80, h * 0.18)
        ..quadraticBezierTo(w * 0.76, h * 0.62, cx, h * 0.62)
        ..quadraticBezierTo(w * 0.24, h * 0.62, w * 0.20, h * 0.18)
        ..close();
      canvas.drawPath(cup, fl(const Color(0xFF38BDF8), 0.78));
      canvas.drawPath(cup, st(const Color(0xFFD97706), w * 0.045));
      canvas.drawLine(Offset(cx, h * 0.62), Offset(cx, h * 0.86), st(const Color(0xFFD97706), w * 0.055));
      canvas.drawLine(Offset(w * 0.28, h * 0.86), Offset(w * 0.72, h * 0.86), st(const Color(0xFFB45309), w * 0.06));
      canvas.drawCircle(Offset(w * 0.40, h * 0.34), w * 0.055, fl(Colors.white, 0.85));
      return true;

    case AyahCueKind.grainSprout:
      // Vibrant curved golden-green wheat sprout (78:15)
      canvas.drawLine(Offset(cx, h * 0.90), Offset(cx, h * 0.30), st(const Color(0xFF15803D), w * 0.055));
      final leafL = Path()
        ..moveTo(cx, h * 0.72)
        ..quadraticBezierTo(w * 0.10, h * 0.60, w * 0.18, h * 0.34)
        ..quadraticBezierTo(w * 0.42, h * 0.44, cx, h * 0.72);
      final leafR = Path()
        ..moveTo(cx, h * 0.60)
        ..quadraticBezierTo(w * 0.90, h * 0.48, w * 0.82, h * 0.22)
        ..quadraticBezierTo(w * 0.58, h * 0.32, cx, h * 0.60);
      canvas.drawPath(leafL, fl(const Color(0xFF4ADE80)));
      canvas.drawPath(leafR, fl(const Color(0xFF22C55E)));
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, h * 0.22), width: w * 0.18, height: h * 0.26), fl(const Color(0xFFF59E0B)));
      return true;

    case AyahCueKind.palmDate:
      // Graceful desert date palm with golden dates & lush fronds
      final trunk = Path()
        ..moveTo(w * 0.46, h * 0.90)
        ..quadraticBezierTo(w * 0.56, h * 0.62, w * 0.48, h * 0.38);
      canvas.drawPath(trunk, st(const Color(0xFF7C4A26), w * 0.095));
      for (final (tx, ty) in [(0.12, 0.36), (0.22, 0.18), (0.48, 0.10), (0.76, 0.18), (0.86, 0.38)]) {
        final frond = Path()
          ..moveTo(w * 0.48, h * 0.38)
          ..quadraticBezierTo(w * ((0.48 + tx) / 2), h * (ty - 0.10), w * tx, h * ty);
        canvas.drawPath(frond, st(const Color(0xFF15803D), w * 0.075));
      }
      canvas.drawCircle(Offset(w * 0.42, h * 0.44), w * 0.05, fl(const Color(0xFFD97706)));
      canvas.drawCircle(Offset(w * 0.55, h * 0.44), w * 0.05, fl(const Color(0xFFD97706)));
      return true;

    case AyahCueKind.shipArk:
      // Cedar wooden ark with billowing ivory sail riding soft waves
      final sail = Path()
        ..moveTo(w * 0.46, h * 0.12)
        ..quadraticBezierTo(w * 0.84, h * 0.32, w * 0.80, h * 0.58)
        ..lineTo(w * 0.46, h * 0.58)
        ..close();
      canvas.drawPath(sail, fl(const Color(0xFFFFFBEB)));
      canvas.drawPath(sail, st(const Color(0xFFD97706), w * 0.03));
      final hull = Path()
        ..moveTo(w * 0.10, h * 0.62)
        ..lineTo(w * 0.90, h * 0.62)
        ..lineTo(w * 0.76, h * 0.82)
        ..lineTo(w * 0.24, h * 0.82)
        ..close();
      canvas.drawPath(hull, fl(const Color(0xFF78350F)));
      final wave = Path()
        ..moveTo(w * 0.06, h * 0.86)
        ..quadraticBezierTo(w * 0.28, h * 0.76, cx, h * 0.86)
        ..quadraticBezierTo(w * 0.72, h * 0.94, w * 0.94, h * 0.86);
      canvas.drawPath(wave, st(const Color(0xFF0EA5E9), w * 0.055));
      return true;

    case AyahCueKind.thunderSign:
      // Slate storm cloud with glowing golden lightning bolt
      final bolt = Path()
        ..moveTo(w * 0.56, h * 0.42)
        ..lineTo(w * 0.36, h * 0.66)
        ..lineTo(w * 0.52, h * 0.66)
        ..lineTo(w * 0.42, h * 0.92);
      canvas.drawPath(bolt, st(const Color(0xFFF59E0B), w * 0.085));
      canvas.drawPath(bolt, st(const Color(0xFFFEF08A), w * 0.04));
      final cloud = Path()
        ..moveTo(w * 0.20, h * 0.50)
        ..cubicTo(w * 0.04, h * 0.50, w * 0.08, h * 0.20, w * 0.30, h * 0.22)
        ..cubicTo(w * 0.38, h * 0.06, w * 0.66, h * 0.06, w * 0.72, h * 0.24)
        ..cubicTo(w * 0.92, h * 0.22, w * 0.94, h * 0.50, w * 0.78, h * 0.50)
        ..close();
      canvas.drawPath(cloud, fl(const Color(0xFF475569)));
      canvas.drawPath(cloud, st(const Color(0xFF94A3B8), w * 0.025));
      return true;

    case AyahCueKind.nidaCallBanner:
      // Gleaming brass heraldic call scroll with warm radiating waves
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, h * 0.30), radius: w * 0.22),
        math.pi * 1.15,
        math.pi * 0.7,
        false,
        st(const Color(0xFFF59E0B), w * 0.04),
      );
      final scroll = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.30, w * 0.72, h * 0.46),
        Radius.circular(w * 0.14),
      );
      canvas.drawRRect(scroll, fl(const Color(0xFFFDE68A)));
      canvas.drawRRect(scroll, st(const Color(0xFFB45309), w * 0.045));
      canvas.drawLine(Offset(w * 0.30, h * 0.48), Offset(w * 0.70, h * 0.48), st(outline, w * 0.04));
      canvas.drawLine(Offset(w * 0.36, h * 0.62), Offset(w * 0.64, h * 0.62), st(const Color(0xFFB45309), w * 0.035));
      return true;

    case AyahCueKind.mirageWaves:
      // Shimmering translucent heat mirage waves over golden desert horizon (78:20)
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, h * 0.74), width: w * 0.86, height: h * 0.26),
        fl(const Color(0xFFFDE68A), 0.72),
      );
      for (var i = 0; i < 3; i++) {
        final y = 0.28 + i * 0.19;
        final col = [const Color(0xFF93C5FD), const Color(0xFF38BDF8), const Color(0xFFD97706)][i];
        final p = Path()
          ..moveTo(w * 0.10, h * y)
          ..quadraticBezierTo(w * 0.30, h * (y - 0.10), cx, h * y)
          ..quadraticBezierTo(w * 0.70, h * (y + 0.10), w * 0.90, h * y);
        canvas.drawPath(p, st(col, w * 0.055));
      }
      return true;

    case AyahCueKind.lanternLight:
      // Dignified Islamic brass Mishkah lantern glowing warmly (آية النور — replaces Diya lamp)
      canvas.drawCircle(
        Offset(cx, h * 0.54),
        w * 0.42,
        Paint()
          ..shader = RadialGradient(
            colors: [const Color(0xFFFDE047).withValues(alpha: 0.48), Colors.transparent],
          ).createShader(Rect.fromCircle(center: Offset(cx, h * 0.54), radius: w * 0.42)),
      );
      canvas.drawLine(Offset(cx, h * 0.08), Offset(cx, h * 0.20), st(const Color(0xFFB45309), w * 0.045));
      final dome = Path()
        ..moveTo(w * 0.30, h * 0.34)
        ..quadraticBezierTo(cx, h * 0.14, w * 0.70, h * 0.34)
        ..close();
      canvas.drawPath(dome, fl(const Color(0xFFB45309)));
      final glass = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.30, h * 0.34, w * 0.40, h * 0.42),
        Radius.circular(w * 0.06),
      );
      canvas.drawRRect(glass, fl(const Color(0xFFFEF08A)));
      canvas.drawRRect(glass, st(const Color(0xFF92400E), w * 0.042));
      canvas.drawCircle(Offset(cx, h * 0.54), w * 0.10, fl(const Color(0xFFF59E0B)));
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.26, h * 0.76, w * 0.48, h * 0.10), Radius.circular(w * 0.04)),
        fl(const Color(0xFF78350F)),
      );
      return true;

    case AyahCueKind.heartPulse:
      // Dignified emerald/gold calm heart-beat line inside soft serene halo (no Valentine emoji)
      canvas.drawCircle(Offset(cx, cy), w * 0.42, fl(isDark ? const Color(0xFF10B981) : const Color(0xFF0D9488), 0.18));
      final pulse = Path()
        ..moveTo(w * 0.10, cy)
        ..lineTo(w * 0.28, cy)
        ..lineTo(w * 0.40, h * 0.22)
        ..lineTo(w * 0.54, h * 0.78)
        ..lineTo(w * 0.66, h * 0.38)
        ..lineTo(w * 0.76, cy)
        ..lineTo(w * 0.90, cy);
      canvas.drawPath(pulse, st(isDark ? const Color(0xFF34D399) : const Color(0xFF0F766E), w * 0.075));
      return true;

    case AyahCueKind.camelDesert:
      // Minimalist rolling golden desert dunes horizon (zero cartoon animal eyes!)
      final d1 = Path()
        ..moveTo(w * 0.04, h * 0.84)
        ..quadraticBezierTo(w * 0.34, h * 0.34, w * 0.68, h * 0.84)
        ..close();
      final d2 = Path()
        ..moveTo(w * 0.36, h * 0.84)
        ..quadraticBezierTo(w * 0.72, h * 0.42, w * 0.96, h * 0.84)
        ..close();
      canvas.drawPath(d1, fl(const Color(0xFFD97706)));
      canvas.drawPath(d2, fl(const Color(0xFFB45309)));
      canvas.drawCircle(Offset(w * 0.76, h * 0.26), w * 0.12, fl(const Color(0xFFFDE047)));
      return true;

    case AyahCueKind.lockedSeal:
      // Sealed dark-bronze lock symbolizing sealed hearts / hypocrisy
      canvas.drawArc(
        Rect.fromLTWH(w * 0.30, h * 0.12, w * 0.40, h * 0.38),
        math.pi,
        math.pi,
        false,
        st(isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569), w * 0.085),
      );
      final lockBody = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.18, h * 0.42, w * 0.64, h * 0.46),
        Radius.circular(w * 0.10),
      );
      canvas.drawRRect(lockBody, fl(const Color(0xFF7F1D1D)));
      canvas.drawRRect(lockBody, st(const Color(0xFFF59E0B), w * 0.036));
      canvas.drawCircle(Offset(cx, h * 0.62), w * 0.075, fl(const Color(0xFFFDE68A)));
      return true;

    case AyahCueKind.warningStop:
      // Dignified terracotta octagon caution emblem
      final oct = Path()
        ..moveTo(w * 0.32, h * 0.10)
        ..lineTo(w * 0.68, h * 0.10)
        ..lineTo(w * 0.90, h * 0.32)
        ..lineTo(w * 0.90, h * 0.68)
        ..lineTo(w * 0.68, h * 0.90)
        ..lineTo(w * 0.32, h * 0.90)
        ..lineTo(w * 0.10, h * 0.68)
        ..lineTo(w * 0.10, h * 0.32)
        ..close();
      canvas.drawPath(oct, fl(const Color(0xFFDC2626)));
      canvas.drawPath(oct, st(Colors.white, w * 0.04));
      canvas.drawLine(Offset(cx, h * 0.28), Offset(cx, h * 0.56), st(Colors.white, w * 0.095));
      canvas.drawCircle(Offset(cx, h * 0.70), w * 0.055, fl(Colors.white));
      return true;

    case AyahCueKind.coinWealth:
      // Stacked antique golden dinars
      for (final (y, col) in [(0.70, const Color(0xFFB45309)), (0.52, const Color(0xFFD97706)), (0.34, const Color(0xFFF59E0B))]) {
        canvas.drawOval(Rect.fromCenter(center: Offset(cx, h * y), width: w * 0.64, height: h * 0.24), fl(col));
        canvas.drawOval(Rect.fromCenter(center: Offset(cx, h * y), width: w * 0.64, height: h * 0.24), st(const Color(0xFFFEF08A), w * 0.028));
      }
      return true;

    case AyahCueKind.pearlTreasure:
      // Luminous pearl inside turquoise-lined sea shell
      canvas.drawArc(Rect.fromLTWH(w * 0.10, h * 0.44, w * 0.80, h * 0.46), 0, math.pi, true, fl(const Color(0xFF0D9488)));
      canvas.drawCircle(
        Offset(cx, h * 0.46),
        w * 0.23,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.3, -0.3),
            colors: [Colors.white, Color(0xFFE2E8F0), Color(0xFFCBD5E1)],
          ).createShader(Rect.fromCircle(center: Offset(cx, h * 0.46), radius: w * 0.23)),
      );
      return true;

    case AyahCueKind.openDoorMercy:
      // Warm sunlit open Islamic arch of repentance & mercy
      final arch = Path()
        ..moveTo(w * 0.16, h * 0.88)
        ..lineTo(w * 0.16, h * 0.44)
        ..quadraticBezierTo(cx, h * 0.06, w * 0.84, h * 0.44)
        ..lineTo(w * 0.84, h * 0.88)
        ..close();
      canvas.drawPath(
        arch,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFEF08A), Color(0xFF99F6E4), Color(0xFF0F766E)],
          ).createShader(Rect.fromLTWH(w * 0.16, h * 0.10, w * 0.68, h * 0.78)),
      );
      canvas.drawPath(arch, st(const Color(0xFFB58430), w * 0.055));
      return true;

    case AyahCueKind.oliveFig:
      // Natural Mediterranean olive & fig on warm olive twig (no pimento cocktail olive!)
      final twig = Path()
        ..moveTo(w * 0.14, h * 0.24)
        ..quadraticBezierTo(cx, h * 0.36, w * 0.86, h * 0.22);
      canvas.drawPath(twig, st(const Color(0xFF6B4423), w * 0.055));
      // Deep purple fig (التين) on left
      final fig = Path()
        ..moveTo(w * 0.34, h * 0.32)
        ..cubicTo(w * 0.16, h * 0.50, w * 0.14, h * 0.84, w * 0.34, h * 0.84)
        ..cubicTo(w * 0.54, h * 0.84, w * 0.52, h * 0.50, w * 0.34, h * 0.32);
      canvas.drawPath(fig, fl(const Color(0xFF7E22CE)));
      canvas.drawPath(fig, st(const Color(0xFF581C87), w * 0.03));
      // Natural green olive (الزيتون) on right
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.68, h * 0.60), width: w * 0.30, height: h * 0.42),
        fl(const Color(0xFF4D7C0F)),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.68, h * 0.60), width: w * 0.30, height: h * 0.42),
        st(const Color(0xFF365314), w * 0.03),
      );
      canvas.drawCircle(Offset(w * 0.62, h * 0.50), w * 0.045, fl(const Color(0xFFD9F99D), 0.7));
      return true;

    case AyahCueKind.waterSpring:
      // Natural turquoise spring gushing between warm desert rocks (العين / الكوثر)
      final rockL = Path()
        ..moveTo(w * 0.06, h * 0.86)
        ..lineTo(w * 0.24, h * 0.52)
        ..lineTo(w * 0.44, h * 0.86)
        ..close();
      final rockR = Path()
        ..moveTo(w * 0.56, h * 0.86)
        ..lineTo(w * 0.76, h * 0.54)
        ..lineTo(w * 0.94, h * 0.86)
        ..close();
      canvas.drawPath(rockL, fl(const Color(0xFF8C6240)));
      canvas.drawPath(rockR, fl(const Color(0xFF755238)));
      for (final (dx, col) in [(-0.26, const Color(0xFF0284C7)), (0.26, const Color(0xFF0EA5E9)), (0.0, const Color(0xFF38BDF8))]) {
        final jet = Path()
          ..moveTo(cx, h * 0.78)
          ..quadraticBezierTo(cx + w * dx * 0.35, h * 0.14, cx + w * dx, h * 0.58);
        canvas.drawPath(jet, st(col, w * 0.07));
      }
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, h * 0.84), width: w * 0.72, height: h * 0.16),
        fl(const Color(0xFF38BDF8), 0.85),
      );
      return true;

    case AyahCueKind.crescentMonth:
      // Luminous golden hilal crescent with twin stars (الأهلة / الشهر الحرام)
      final outer = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.44, cy), radius: w * 0.36));
      final cut = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.59, h * 0.43), radius: w * 0.30));
      canvas.drawPath(
        Path.combine(PathOperation.difference, outer, cut),
        fl(const Color(0xFFF59E0B)),
      );
      canvas.drawCircle(Offset(w * 0.74, h * 0.30), w * 0.065, fl(const Color(0xFFFEF08A)));
      canvas.drawCircle(Offset(w * 0.66, h * 0.52), w * 0.04, fl(const Color(0xFFFDE047)));
      return true;

    case AyahCueKind.dawnLight:
      // Serene rose-gold dawn rays over calm horizon (والفجر / الضحى)
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, h * 0.74), radius: w * 0.40),
        math.pi,
        math.pi,
        true,
        fl(const Color(0xFFFDE68A), 0.65),
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, h * 0.74), radius: w * 0.24),
        math.pi,
        math.pi,
        true,
        fl(const Color(0xFFF97316)),
      );
      canvas.drawLine(Offset(w * 0.06, h * 0.74), Offset(w * 0.94, h * 0.74), st(const Color(0xFF9A3412), w * 0.055));
      canvas.drawLine(Offset(w * 0.22, h * 0.86), Offset(w * 0.78, h * 0.86), st(const Color(0xFFF59E0B), w * 0.04));
      return true;

    case AyahCueKind.ranksMajesty:
      // Majestic golden-lit Islamic arched colonnade (replaces 4 flat matchsticks!)
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, h * 0.84), width: w * 0.86, height: h * 0.14),
        fl(const Color(0xFFD97706), isDark ? 0.28 : 0.22),
      );
      for (final x in [0.16, 0.39, 0.62]) {
        final arch = Path()
          ..moveTo(w * x, h * 0.82)
          ..lineTo(w * x, h * 0.42)
          ..quadraticBezierTo(w * (x + 0.11), h * 0.18, w * (x + 0.22), h * 0.42)
          ..lineTo(w * (x + 0.22), h * 0.82)
          ..close();
        canvas.drawPath(
          arch,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFEF08A), Color(0xFFF59E0B), Color(0xFFB45309)],
            ).createShader(Rect.fromLTWH(w * x, h * 0.20, w * 0.22, h * 0.62)),
        );
        canvas.drawPath(arch, st(const Color(0xFF92400E), w * 0.028));
      }
      canvas.drawLine(Offset(w * 0.10, h * 0.82), Offset(w * 0.90, h * 0.82), st(const Color(0xFF78350F), w * 0.05));
      return true;

    case AyahCueKind.shadowDark:
      // Rich layered slate-indigo storm dusk clouds (replaces 2 plain blue circles!)
      final back = Path()
        ..moveTo(w * 0.18, h * 0.66)
        ..cubicTo(w * 0.04, h * 0.66, w * 0.06, h * 0.32, w * 0.30, h * 0.34)
        ..cubicTo(w * 0.36, h * 0.14, w * 0.68, h * 0.12, w * 0.74, h * 0.34)
        ..cubicTo(w * 0.94, h * 0.34, w * 0.96, h * 0.66, w * 0.80, h * 0.66)
        ..close();
      canvas.drawPath(
        back,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF475569), Color(0xFF1E293B)],
          ).createShader(Rect.fromLTWH(0, h * 0.14, w, h * 0.55)),
      );
      final front = Path()
        ..moveTo(w * 0.12, h * 0.80)
        ..cubicTo(w * 0.02, h * 0.80, w * 0.08, h * 0.54, w * 0.28, h * 0.54)
        ..cubicTo(w * 0.38, h * 0.40, w * 0.66, h * 0.42, w * 0.72, h * 0.56)
        ..cubicTo(w * 0.92, h * 0.56, w * 0.92, h * 0.80, w * 0.76, h * 0.80)
        ..close();
      canvas.drawPath(
        front,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF334155), Color(0xFF0F172A)],
          ).createShader(Rect.fromLTWH(0, h * 0.42, w, h * 0.4)),
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset(w * 0.46, h * 0.34), radius: w * 0.16),
        math.pi * 1.15,
        math.pi * 0.6,
        false,
        st(const Color(0xFF94A3B8).withValues(alpha: 0.65), w * 0.032),
      );
      return true;

    case AyahCueKind.truthMirror:
      // Luminous indigo/gold split criterion diamond (replaces flat beige diamond!)
      canvas.drawCircle(Offset(cx, cy), w * 0.44, fl(const Color(0xFFF59E0B), isDark ? 0.18 : 0.16));
      final leftHalf = Path()
        ..moveTo(cx, h * 0.10)
        ..lineTo(w * 0.16, cy)
        ..lineTo(cx, h * 0.90)
        ..close();
      final rightHalf = Path()
        ..moveTo(cx, h * 0.10)
        ..lineTo(w * 0.84, cy)
        ..lineTo(cx, h * 0.90)
        ..close();
      canvas.drawPath(
        leftHalf,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF6366F1), Color(0xFF312E81)],
          ).createShader(Rect.fromLTWH(0, 0, cx, h)),
      );
      canvas.drawPath(
        rightHalf,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFEF08A), Color(0xFFD97706)],
          ).createShader(Rect.fromLTWH(cx, 0, cx, h)),
      );
      canvas.drawLine(Offset(cx, h * 0.10), Offset(cx, h * 0.90), st(Colors.white, w * 0.04));
      return true;

    case AyahCueKind.covenantSeal:
      // Ornate Islamic 8-point golden wax seal with ruby-emerald center gem
      final pts = <Offset>[];
      for (var i = 0; i < 16; i++) {
        final r = i.isEven ? w * 0.42 : w * 0.30;
        final ang = (i * math.pi / 8) - math.pi / 2;
        pts.add(Offset(cx + math.cos(ang) * r, cy + math.sin(ang) * r));
      }
      final star = Path()..addPolygon(pts, true);
      canvas.drawPath(
        star,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.2, -0.2),
            colors: [Color(0xFFFEF08A), Color(0xFFD97706), Color(0xFF92400E)],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.42)),
      );
      canvas.drawCircle(Offset(cx, cy), w * 0.17, fl(const Color(0xFF0F766E)));
      canvas.drawCircle(Offset(cx, cy), w * 0.17, st(const Color(0xFFFEF3C7), w * 0.032));
      return true;

    case AyahCueKind.pairs:
      // Interlocking emerald & warm gold rings symbolizing harmony & pairs
      canvas.drawCircle(Offset(w * 0.36, cy), w * 0.25, fl(const Color(0xFF0D9488), 0.28));
      canvas.drawCircle(Offset(w * 0.64, cy), w * 0.25, fl(const Color(0xFFF59E0B), 0.30));
      canvas.drawCircle(Offset(w * 0.36, cy), w * 0.25, st(const Color(0xFF0F766E), w * 0.068));
      canvas.drawCircle(Offset(w * 0.64, cy), w * 0.25, st(const Color(0xFFD97706), w * 0.068));
      return true;

    case AyahCueKind.angelStream:
      // Radiant ascending teal-gold light ribbons (dignified symbolic light, zero wings/faces)
      for (final (y0, y1, col) in [(0.78, 0.22, const Color(0xFF0EA5E9)), (0.64, 0.14, const Color(0xFFF59E0B)), (0.86, 0.38, const Color(0xFF2DD4BF))]) {
        final beam = Path()
          ..moveTo(w * 0.14, h * y0)
          ..cubicTo(w * 0.42, h * (y0 - 0.08), w * 0.56, h * (y1 + 0.10), w * 0.86, h * y1);
        canvas.drawPath(beam, st(col, w * 0.075));
      }
      canvas.drawCircle(Offset(w * 0.86, h * 0.14), w * 0.07, fl(const Color(0xFFFEF08A)));
      return true;

    case AyahCueKind.duaHands:
      // Luminous rising golden ray from an ornate cupped teal cradle
      canvas.drawCircle(
        Offset(cx, h * 0.30),
        w * 0.26,
        Paint()
          ..shader = RadialGradient(
            colors: [const Color(0xFFFEF08A).withValues(alpha: 0.9), Colors.transparent],
          ).createShader(Rect.fromCircle(center: Offset(cx, h * 0.30), radius: w * 0.26)),
      );
      canvas.drawLine(Offset(cx, h * 0.60), Offset(cx, h * 0.18), st(const Color(0xFFF59E0B), w * 0.065));
      canvas.drawCircle(Offset(cx, h * 0.18), w * 0.065, fl(const Color(0xFFFEF08A)));
      final bowl = Path()
        ..moveTo(w * 0.12, h * 0.54)
        ..quadraticBezierTo(cx, h * 0.92, w * 0.88, h * 0.54);
      canvas.drawPath(bowl, st(const Color(0xFF0F766E), w * 0.11));
      canvas.drawPath(bowl, st(const Color(0xFF5EEAD4), w * 0.045));
      return true;

    case AyahCueKind.dreamStars:
      // Deep midnight celestial crescent + twinkling constellation (12:4 يوسف)
      canvas.drawCircle(
        Offset(cx, cy),
        w * 0.44,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFF312E81), Color(0xFF0F172A)],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.44)),
      );
      final outer = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.44, h * 0.54), radius: w * 0.24));
      final cut = Path()..addOval(Rect.fromCircle(center: Offset(w * 0.53, h * 0.46), radius: w * 0.20));
      canvas.drawPath(Path.combine(PathOperation.difference, outer, cut), fl(const Color(0xFFFDE047)));
      for (final (sx, sy, sr) in [(0.70, 0.28, 0.055), (0.30, 0.26, 0.045), (0.76, 0.58, 0.04), (0.58, 0.72, 0.036), (0.24, 0.56, 0.032)]) {
        canvas.drawCircle(Offset(w * sx, h * sy), w * sr, fl(const Color(0xFFFEF9C3)));
      }
      return true;

    case AyahCueKind.riverStream:
      // Winding turquoise river between lush emerald banks (الأنهار الجارية)
      final bankL = Path()
        ..moveTo(0, h * 0.86)
        ..lineTo(0, h * 0.34)
        ..quadraticBezierTo(w * 0.42, h * 0.44, w * 0.26, h * 0.86)
        ..close();
      final bankR = Path()
        ..moveTo(w, h * 0.86)
        ..lineTo(w, h * 0.26)
        ..quadraticBezierTo(w * 0.58, h * 0.40, w * 0.76, h * 0.86)
        ..close();
      final river = Path()
        ..moveTo(w * 0.36, h * 0.14)
        ..cubicTo(w * 0.72, h * 0.36, w * 0.18, h * 0.62, w * 0.52, h * 0.88)
        ..lineTo(w * 0.78, h * 0.88)
        ..cubicTo(w * 0.44, h * 0.62, w * 0.84, h * 0.34, w * 0.52, h * 0.14)
        ..close();
      canvas.drawPath(river, fl(const Color(0xFF0EA5E9)));
      canvas.drawPath(bankL, fl(const Color(0xFF22C55E)));
      canvas.drawPath(bankR, fl(const Color(0xFF16A34A)));
      return true;

    case AyahCueKind.shirtGarment:
      // Dignified flowing emerald/gold traditional tunic silhouette (قميص يوسف / لباس التقوى)
      final robe = Path()
        ..moveTo(w * 0.36, h * 0.16)
        ..quadraticBezierTo(cx, h * 0.28, w * 0.64, h * 0.16)
        ..lineTo(w * 0.88, h * 0.36)
        ..lineTo(w * 0.74, h * 0.50)
        ..lineTo(w * 0.68, h * 0.42)
        ..lineTo(w * 0.72, h * 0.88)
        ..lineTo(w * 0.28, h * 0.88)
        ..lineTo(w * 0.32, h * 0.42)
        ..lineTo(w * 0.26, h * 0.50)
        ..lineTo(w * 0.12, h * 0.36)
        ..close();
      canvas.drawPath(
        robe,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF99F6E4), Color(0xFF0D9488)],
          ).createShader(Rect.fromLTWH(0, h * 0.16, w, h * 0.74)),
      );
      canvas.drawPath(robe, st(const Color(0xFFB45309), w * 0.036));
      return true;

    case AyahCueKind.throneCouch:
      // Ornate emerald & gold Paradise divan arch (الأرائك والسرر المتقابلة)
      final arch = Path()
        ..moveTo(w * 0.14, h * 0.74)
        ..lineTo(w * 0.14, h * 0.46)
        ..quadraticBezierTo(cx, h * 0.14, w * 0.86, h * 0.46)
        ..lineTo(w * 0.86, h * 0.74)
        ..close();
      canvas.drawPath(arch, fl(const Color(0xFF059669)));
      canvas.drawPath(arch, st(const Color(0xFFF59E0B), w * 0.048));
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.12, h * 0.58, w * 0.76, h * 0.22), Radius.circular(w * 0.08)),
        fl(const Color(0xFFFEF3C7)),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.12, h * 0.58, w * 0.76, h * 0.22), Radius.circular(w * 0.08)),
        st(const Color(0xFFB45309), w * 0.042),
      );
      canvas.drawLine(Offset(w * 0.22, h * 0.80), Offset(w * 0.22, h * 0.89), st(const Color(0xFF78350F), w * 0.06));
      canvas.drawLine(Offset(w * 0.78, h * 0.80), Offset(w * 0.78, h * 0.89), st(const Color(0xFF78350F), w * 0.06));
      return true;

    case AyahCueKind.blindVeil:
      // Translucent veil curtain draped across soft light beam (الغشاوة والحجاب — zero eyes!)
      canvas.drawCircle(
        Offset(cx, cy),
        w * 0.34,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFFFDE68A), Color(0xFFD97706)],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.34)),
      );
      for (final (y, col) in [(0.26, const Color(0xFF475569)), (0.48, const Color(0xFF334155)), (0.70, const Color(0xFF1E293B))]) {
        final bar = Path()
          ..moveTo(w * 0.10, h * y)
          ..quadraticBezierTo(cx, h * (y + 0.08), w * 0.90, h * y);
        canvas.drawPath(bar, st(col, w * 0.11));
      }
      return true;

    default:
      return false;
  }
}
