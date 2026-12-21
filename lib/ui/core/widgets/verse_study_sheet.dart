import 'package:flutter/material.dart';

import '../../../data/services/explanation_pack_service.dart';
import '../../../data/verse_explanations.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../theme.dart';
import 'ayah_rosette.dart';

final ExplanationPackService _sharedExplanationService = ExplanationPackService();

/// Displays verified canonical verse text (from CanonicalVerse, NEVER hardcoded)
/// together with concise plain-language meaning, Gharib word glosses, edition-matched
/// audio action, and transparent scholarly review-status notice.
Future<void> showVerseStudySheet({
  required BuildContext context,
  required SurahTreeSpec spec,
  required CanonicalVerse verse,
  required bool isWarsh,
  required AtlasPalette palette,
  required ThematicSwatch swatch,
  required bool isPlaying,
  required bool isHiddenInTree,
  required VoidCallback onPlayToggle,
  required VoidCallback onRevealOrFocus,
}) {
  final fontFamily = isWarsh ? 'KFGQPCWarsh' : 'KFGQPCHafs';
  final displayText = stripTrailingMarkerForDisplay(verse.textUthmani);
  final noteFuture = _sharedExplanationService.loadNote(
    surahNumber: spec.surahNumber,
    isWarsh: isWarsh,
    verseNumber: verse.verseNumber,
  );

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.borderSubtle,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    AyahRosette(
                      label: toArabicDigits(verse.verseNumber),
                      strokeColor: palette.brandAccent,
                      fillColor: palette.bgCanvas,
                      textColor: palette.brandAccent,
                      size: 32,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${spec.nameAr} • آية ${toArabicDigits(verse.verseNumber)}',
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: palette.textPrimary),
                          ),
                          Text(
                            isWarsh ? 'رواية ورش • العد المدني الأخير' : 'رواية حفص • العد الكوفي',
                            style: TextStyle(fontSize: 11.5, color: palette.textMuted, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: Icon(Icons.close, color: palette.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    color: swatch.fill,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: swatch.stroke.withValues(alpha: 0.65), width: 1.4),
                  ),
                  child: Text(
                    displayText,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: fontFamily,
                      fontSize: 23,
                      height: 2.0,
                      color: swatch.text,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.brandPrimary,
                          foregroundColor: palette.brandPrimaryText,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          onPlayToggle();
                        },
                        icon: Icon(isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded, size: 20),
                        label: Text(
                          isPlaying ? 'إيقاف التلاوة' : 'استمع للآية',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    if (isHiddenInTree) ...[
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          side: BorderSide(color: swatch.stroke),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          onRevealOrFocus();
                        },
                        icon: Icon(Icons.visibility_outlined, size: 18, color: swatch.text),
                        label: Text('اكشف في الشجرة', style: TextStyle(color: swatch.text, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                FutureBuilder<VerseStudyNote?>(
                  future: noteFuture,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      );
                    }
                    final note = snap.data;
                    if (note == null) {
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: palette.bgElevated,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: palette.borderSubtle),
                        ),
                        child: Text(
                          'لم تُضف بطاقة مفردات لهذه الآية بعد في هذه النسخة التجريبية. يُضاف الشرح فقط بعد توثيقه من مصدر معتمد ومراجعته.',
                          style: TextStyle(fontSize: 12.5, color: palette.textSecondary, height: 1.55),
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'المعنى الميسّر',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.textMuted),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          note.shortMeaningAr,
                          style: TextStyle(fontSize: 14, height: 1.6, color: palette.textPrimary, fontWeight: FontWeight.w500),
                        ),
                        if (note.gharib.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(
                            'معاني المفردات (غريب القرآن)',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.textMuted),
                          ),
                          const SizedBox(height: 8),
                          for (final g in note.gharib)
                            Container(
                              margin: const EdgeInsets.only(bottom: 7),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                              decoration: BoxDecoration(
                                color: palette.bgElevated,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: palette.borderSubtle),
                              ),
                              child: RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontFamily: 'IBMPlexSansArabic',
                                    fontSize: 13,
                                    height: 1.5,
                                    color: palette.textPrimary,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: '${g.word}: ',
                                      style: TextStyle(fontWeight: FontWeight.w800, color: palette.brandPrimary),
                                    ),
                                    TextSpan(text: g.meaning),
                                  ],
                                ),
                              ),
                            ),
                        ],
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: palette.swatch(ThematicColorKey.amberOchre).fill,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: palette.swatch(ThematicColorKey.amberOchre).stroke.withValues(alpha: 0.45)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                note.sourceLabelAr,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: palette.swatch(ThematicColorKey.amberOchre).text),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                note.reviewNoticeAr,
                                style: TextStyle(fontSize: 10.5, color: palette.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
