import 'package:flutter/material.dart';

import '../../../data/services/word_timing_service.dart';
import '../theme.dart';

/// Returns `true` for standalone Quranic ornaments / Rub'-el-Hizb marks (e.g. `۞`)
/// that contain no Arabic letters and are NOT numbered as separate words by
/// Quran.com word-timing segments or recited as spoken words.
bool isNonWordQuranSymbol(String token) {
  for (var i = 0; i < token.length; i++) {
    final cu = token.codeUnitAt(i);
    if ((cu >= 0x0621 && cu <= 0x064A) || cu == 0x0671) return false;
  }
  return true;
}

/// Counts how many spoken Quranic words appear in the first [rawSkipWords]
/// whitespace-separated tokens of [fullText], excluding standalone `۞` marks.
int spokenWordOffset(String fullText, int rawSkipWords) {
  if (rawSkipWords <= 0 || fullText.isEmpty) return 0;
  final tokens = fullText.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  final limit = rawSkipWords < tokens.length ? rawSkipWords : tokens.length;
  var count = 0;
  for (var i = 0; i < limit; i++) {
    if (!isNonWordQuranSymbol(tokens[i])) count++;
  }
  return count;
}

/// Crystal-clear, zero-blur RTL word-by-word Quran recitation highlighter.
///
/// Renders each canonical KFGQPC word at exact native pixel density (zero
/// `Transform.scale` or fuzzy text shadows). On the actively recited word:
/// - Smoothly fills a luminous antique-gold progress bar from **right → left**.
/// - During long Tajweed / Madd holds (`>= 1000ms`, e.g., `ٱلضَّآلِّينَ`), sweeps
///   a soft warm background fill right → left across the entire word so the
///   learner visually feels the stretch of the Madd in real time!
class WordSyncText extends StatelessWidget {
  const WordSyncText({
    super.key,
    required this.text,
    required this.sync,
    required this.palette,
    required this.fontFamily,
    required this.fontSize,
    required this.textColor,
    this.fontWeight = FontWeight.w600,
    this.wordOffset = 0,
    this.compact = false,
  });

  final String text;
  final WordSyncState sync;
  final AtlasPalette palette;
  final String fontFamily;
  final double fontSize;
  final Color textColor;
  final FontWeight fontWeight;
  final int wordOffset;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final activeWord = sync.wordNumber;
    final activeProg = sync.progress.clamp(0.0, 1.0);
    final isLong = sync.isLongHold;
    final baseFill = palette.brandAccent.withValues(
      alpha: palette.isDark ? (isLong ? 0.14 : 0.18) : (isLong ? 0.12 : 0.16),
    );
    final sweepFill = palette.brandAccent.withValues(
      alpha: palette.isDark ? 0.30 : 0.28,
    );
    final activeFg = palette.isDark ? palette.brandAccent : const Color(0xFF422704);
    final padH = compact ? 3.5 : 4.5;
    final barH = isLong ? 2.4 : 1.9;

    var spokenIdx = 0;
    return Wrap(
      alignment: WrapAlignment.center,
      runAlignment: WrapAlignment.center,
      textDirection: TextDirection.rtl,
      spacing: 0.0,
      runSpacing: compact ? 3.5 : 5.0,
      children: [
        for (var wi = 0; wi < words.length; wi++)
          Builder(builder: (_) {
            final isSymbol = isNonWordQuranSymbol(words[wi]);
            if (isSymbol) {
              final nextWordNum = wordOffset + spokenIdx + 1;
              final symbolLit = nextWordNum <= activeWord;
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: padH, vertical: 0.5),
                child: Text(
                  words[wi],
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: fontFamily,
                    fontSize: fontSize,
                    height: 1.82,
                    fontWeight: fontWeight,
                    color: symbolLit ? textColor : textColor.withValues(alpha: 0.50),
                  ),
                ),
              );
            }
            spokenIdx++;
            final wordNum = wordOffset + spokenIdx;
            final isCurrent = wordNum == activeWord;
            final isPast = wordNum < activeWord;

            // Keep IDENTICAL horizontal padding & line height on active and
            // inactive words so highlighting NEVER widens a line or pushes the
            // last word to the next row (0.0px layout shift!).
            if (!isCurrent) {
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: padH, vertical: 0.5),
                child: Text(
                  words[wi],
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: fontFamily,
                    fontSize: fontSize,
                    height: 1.82,
                    fontWeight: fontWeight,
                    color: isPast ? textColor : textColor.withValues(alpha: 0.50),
                  ),
                ),
              );
            }

            return ClipRRect(
              borderRadius: BorderRadius.circular(compact ? 7 : 9),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Subtle resting pill behind the active word
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: baseFill,
                        borderRadius: BorderRadius.circular(compact ? 7 : 9),
                      ),
                    ),
                  ),
                  // Continuous RTL antique-gold fill sweep (prominent during long Madd!)
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FractionallySizedBox(
                        widthFactor: isLong ? activeProg : (0.35 + 0.65 * activeProg),
                        heightFactor: 1.0,
                        child: ColoredBox(color: sweepFill),
                      ),
                    ),
                  ),
                  // Crisp RTL bottom progress hairline tracking the exact millisecond
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: barH,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FractionallySizedBox(
                        widthFactor: activeProg,
                        heightFactor: 1.0,
                        child: ColoredBox(color: palette.brandAccent),
                      ),
                    ),
                  ),
                  // Razor-sharp canonical Arabic word
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: padH, vertical: 0.5),
                    child: Text(
                      words[wi],
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: fontFamily,
                        fontSize: fontSize,
                        height: 1.82,
                        fontWeight: fontWeight,
                        color: activeFg,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}
