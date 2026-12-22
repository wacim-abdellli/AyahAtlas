import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart' show CanonicalVerse;
import '../theme.dart';
import 'ayah_rosette.dart';

/// All 29 Surahs opening with Al-Huruf Al-Muqatta'ah (الحروف المقطّعة).
const Set<int> kMuqattaatSurahs = {
  2, 3, 7, 10, 11, 12, 13, 14, 15,
  19, 20, 26, 27, 28, 29, 30, 31, 32,
  36, 38, 40, 41, 42, 43, 44, 45, 46,
  50, 68,
};

/// Returns true when [surahNumber] opens with Al-Huruf Al-Muqatta'ah
/// and [verseMap] contains the canonical opening text.
bool isMuqattaatSurah(int surahNumber) => kMuqattaatSurahs.contains(surahNumber);

/// Ornate manuscript cartouche for the 29 Surahs that open with
/// Al-Huruf Al-Muqatta'ah (e.g., الم، المص، الر، المر، كهيعص، طه، يس، حم عسق، ق، ن).
///
/// Always renders the EXACT canonical KFGQPC verse text from [verseMap]
/// with zero mutation or riwaya fallback.
class MuqattaatHubBadge extends StatelessWidget {
  const MuqattaatHubBadge({
    super.key,
    required this.surahNumber,
    required this.verseMap,
    required this.fontFamily,
    required this.palette,
    required this.isWarsh,
    this.onTap,
  });

  final int surahNumber;
  final Map<int, CanonicalVerse> verseMap;
  final String fontFamily;
  final AtlasPalette palette;
  final bool isWarsh;
  final VoidCallback? onTap;

  /// Removes trailing KFGQPC verse-end numeral marker inside the ornate hub
  /// ONLY (replaced visually by our matching octagonal [AyahRosette]).
  /// Canonical DB text and linear Mushaf view remain 100% untouched.
  String _stripTrailingVerseMarker(String raw) =>
      raw.replaceAll(RegExp(r'[\u06DD\u0660-\u0669\u06F0-\u06F9\s]+$'), '').trim();

  String? _canonicalLetters() {
    if (!kMuqattaatSurahs.contains(surahNumber)) return null;
    final raw1 = verseMap[1]?.textUthmani.trim();
    if (raw1 == null || raw1.isEmpty) return null;
    final v1 = _stripTrailingVerseMarker(raw1);
    if (v1.isEmpty) return null;
    // In Surah Ash-Shura (42), Hafs splits حم (v1) and عسق (v2),
    // while Warsh/Qalun combine them in v1.
    if (surahNumber == 42 && !isWarsh) {
      final raw2 = verseMap[2]?.textUthmani.trim();
      final v2 = raw2 != null ? _stripTrailingVerseMarker(raw2) : '';
      if (v2.isNotEmpty) {
        return '$v1  ·  $v2';
      }
    }
    return v1;
  }

  @override
  Widget build(BuildContext context) {
    final letters = _canonicalLetters();
    if (letters == null) return const SizedBox.shrink();

    final gold = palette.brandAccent;
    final bg = palette.isDark
        ? const Color(0xFF1A1E26)
        : const Color(0xFFFFFCF3);
    final innerBorder = gold.withValues(alpha: palette.isDark ? 0.38 : 0.48);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Right arabesque flourish (RTL start side)
                SizedBox(
                  width: 34,
                  height: 36,
                  child: CustomPaint(
                    painter: _ArabesqueFlourishPainter(color: gold, mirror: false),
                  ),
                ),
                // Double-bordered manuscript oval cartouche with corner rosette
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      constraints: const BoxConstraints(minWidth: 104, maxWidth: 256),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            palette.isDark
                                ? const Color(0xFF212630)
                                : const Color(0xFFFFFEFA),
                            bg,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: gold, width: 1.55),
                        boxShadow: [
                          BoxShadow(
                            color: gold.withValues(alpha: palette.isDark ? 0.22 : 0.20),
                            blurRadius: 12,
                            spreadRadius: 0.5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Container(
                        margin: const EdgeInsets.all(2.8),
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: innerBorder, width: 0.85),
                        ),
                        child: Text(
                          letters,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: fontFamily,
                            fontSize: letters.length > 14 ? 21 : 25,
                            height: 1.5,
                            fontWeight: FontWeight.w500,
                            color: palette.isDark
                                ? const Color(0xFFF3E2B8)
                                : const Color(0xFF4B3719),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: -10,
                      left: 10,
                      child: AyahRosette(
                        label: surahNumber == 42 && !isWarsh ? '1-2' : '1',
                        strokeColor: gold,
                        fillColor: palette.bgSurface,
                        textColor: gold,
                        size: 24,
                      ),
                    ),
                  ],
                ),
                // Left arabesque flourish (RTL end side)
                SizedBox(
                  width: 34,
                  height: 36,
                  child: CustomPaint(
                    painter: _ArabesqueFlourishPainter(color: gold, mirror: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
          ],
        ),
      ),
    );
  }
}

class _ArabesqueFlourishPainter extends CustomPainter {
  const _ArabesqueFlourishPainter({required this.color, required this.mirror});

  final Color color;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (mirror) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }

    final w = size.width;
    final h = size.height;
    final cy = h / 2;

    final stroke = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round;

    final softStroke = Paint()
      ..color = color.withValues(alpha: 0.48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Central connecting stem into the cartouche edge
    canvas.drawLine(Offset(w * 0.24, cy), Offset(w, cy), stroke);

    // Upper graceful scroll curl
    final top = Path()
      ..moveTo(w * 0.96, cy - 3)
      ..cubicTo(w * 0.72, cy - 15, w * 0.44, cy - 15, w * 0.38, cy - 6)
      ..cubicTo(w * 0.35, cy - 2, w * 0.44, cy - 1, w * 0.48, cy - 4);
    canvas.drawPath(top, stroke);

    // Lower graceful scroll curl
    final bot = Path()
      ..moveTo(w * 0.96, cy + 3)
      ..cubicTo(w * 0.72, cy + 15, w * 0.44, cy + 15, w * 0.38, cy + 6)
      ..cubicTo(w * 0.35, cy + 2, w * 0.44, cy + 1, w * 0.48, cy + 4);
    canvas.drawPath(bot, stroke);

    // Subtle inner echo arcs
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.76, cy), width: w * 0.34, height: h * 0.36),
      math.pi * 0.6,
      math.pi * 0.8,
      false,
      softStroke,
    );

    // Tiny ornamental diamond finial at tip
    final tip = Path()
      ..moveTo(w * 0.14, cy)
      ..lineTo(w * 0.24, cy - 3.6)
      ..lineTo(w * 0.34, cy)
      ..lineTo(w * 0.24, cy + 3.6)
      ..close();
    canvas.drawPath(tip, fill);

    // Accent dots above & below
    canvas.drawCircle(Offset(w * 0.62, cy - 9.5), 1.4, fill);
    canvas.drawCircle(Offset(w * 0.62, cy + 9.5), 1.4, fill);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ArabesqueFlourishPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.mirror != mirror;
}
