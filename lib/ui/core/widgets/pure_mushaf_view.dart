import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../design_system/atlas_tokens.dart';
import '../theme.dart';

/// Pure, reverent, distraction-free Holy Mushaf page view using unaltered
/// KFGQPC fonts (`KFGQPCHafs`, `KFGQPCWarsh`, `KFGQPCQaloon`) and exact raw
/// canonical `text_uthmani` bytes (zero emojis, zero 3D stickers, zero cards).
class PureMushafView extends StatefulWidget {
  const PureMushafView({
    super.key,
    required this.spec,
    required this.verses,
    required this.riwaya,
    required this.isWarsh,
    required this.palette,
    required this.fontScale,
    this.playingVerse,
    this.highlightedVerse,
    this.onTapVerse,
    this.padding = const EdgeInsets.fromLTRB(12, 10, 12, 32),
  });

  final SurahTreeSpec spec;
  final List<CanonicalVerse> verses;
  final QuranRiwaya riwaya;
  final bool isWarsh;
  final AtlasPalette palette;
  final double fontScale;
  final int? playingVerse;
  final int? highlightedVerse;
  final void Function(CanonicalVerse verse)? onTapVerse;
  final EdgeInsetsGeometry padding;

  @override
  State<PureMushafView> createState() => _PureMushafViewState();
}

class _PureMushafViewState extends State<PureMushafView> {
  final List<TapGestureRecognizer> _recognizers = [];

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final p = widget.palette;
    final pageBg = p.isDark ? const Color(0xFF191512) : const Color(0xFFFFFDF7);
    final frameOuter = p.brandAccent.withValues(alpha: p.isDark ? 0.55 : 0.68);
    final frameInner = p.brandAccent.withValues(alpha: p.isDark ? 0.30 : 0.38);
    final ink = p.isDark ? const Color(0xFFF3ECE0) : const Color(0xFF1E1712);
    final basmalahBg = p.isDark ? const Color(0xFF231D18) : const Color(0xFFF7F1E4);

    // Respect exact riwaya counting & authentic KFGQPC glyph encoding:
    // - Surah 9 (At-Tawbah) NEVER has a Basmalah in any Qira'ah.
    // - Surah 1 (Al-Fatiha) in Hafs Kufi already counts Basmalah as ayah 1.
    // - Surah 1 in Warsh/Qalun Madani II begins ayah 1 at Al-Hamd, with an
    //   unnumbered Basmalah printed at the top just like authentic Madani II Mushafs.
    // - Exact KFGQPC glyph encoding taken verbatim from 27:30 per riwaya so
    //   warsh.10.ttf & qaloon.10.ttf never encounter unsupported Hafs codepoints!
    final showBasmalah = widget.spec.surahNumber != 9 &&
        !(widget.spec.surahNumber == 1 && !widget.isWarsh);
    final canonicalBasmalah = widget.isWarsh
        ? 'بِسْمِ اِ۬للَّهِ اِ۬لرَّحْمَٰنِ اِ۬لرَّحِيمِ'
        : 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ';

    final quranSize = (23.0 * widget.fontScale).clamp(16.0, 38.0);
    final spans = <InlineSpan>[];

    for (var i = 0; i < widget.verses.length; i++) {
      final v = widget.verses[i];
      final isActive = widget.playingVerse == v.verseNumber || widget.highlightedVerse == v.verseNumber;
      final rec = TapGestureRecognizer()..onTap = () => widget.onTapVerse?.call(v);
      _recognizers.add(rec);

      spans.add(
        TextSpan(
          text: '${v.textUthmani.trimLeft()} ',
          recognizer: rec,
          style: TextStyle(
            fontFamily: widget.riwaya.fontFamily,
            fontSize: quranSize,
            height: 2.18,
            color: ink,
            backgroundColor: isActive
                ? p.brandAccent.withValues(alpha: p.isDark ? 0.24 : 0.18)
                : Colors.transparent,
          ),
        ),
      );
    }

    return ListView(
      padding: widget.padding,
      children: [
        // Outer authentic Mushaf double brass frame
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: pageBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: frameOuter, width: 1.8),
            boxShadow: AtlasShadows.soft(p.isDark),
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
            decoration: BoxDecoration(
              color: pageBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: frameInner, width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Ornamental Surah Cartouche Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: basmalahBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: frameOuter, width: 1.2),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _diamond(frameOuter),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              widget.spec.nameAr,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'IBMPlexSansArabic',
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          _diamond(frameOuter),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.riwaya.fullLabelAr} • ${widget.riwaya.countingSystemAr} • ${formatNum(widget.verses.length)} آية',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: p.brandAccent,
                        ),
                      ),
                    ],
                  ),
                ),

                if (showBasmalah) ...[
                  const SizedBox(height: 14),
                  Text(
                    canonicalBasmalah,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: widget.riwaya.fontFamily,
                      fontSize: (22.0 * widget.fontScale).clamp(17.0, 34.0),
                      height: 1.9,
                      color: ink,
                    ),
                  ),
                ],

                const SizedBox(height: 10),

                // Pure continuous Holy Quran text with authentic KFGQPC verse markers
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text.rich(
                    TextSpan(children: spans),
                    textAlign: TextAlign.justify,
                  ),
                ),

                const SizedBox(height: 16),
                Divider(height: 1, color: frameInner),
                const SizedBox(height: 10),
                Text(
                  'مصحف رقمي صافٍ بخط مجمع الملك فهد • اضغط على أي آية للتلاوة والتفسير',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: p.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _diamond(Color color) => Transform.rotate(
        angle: 0.785398,
        child: Container(width: 6, height: 6, color: color),
      );
}
