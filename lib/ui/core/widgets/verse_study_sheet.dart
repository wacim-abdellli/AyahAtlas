import 'package:flutter/material.dart';

import '../../../data/services/explanation_pack_service.dart';
import '../../../data/services/tafsir_service.dart';
import '../../../data/verse_explanations.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../design_system/atlas_tokens.dart';
import '../theme.dart';
import 'ayah_rosette.dart';

final ExplanationPackService _sharedExplanationService = ExplanationPackService();
final TafsirService _sharedTafsirService = TafsirService();

/// Displays verified canonical verse text (from CanonicalVerse, NEVER hardcoded)
/// together with authentic Arabic Tafsir (`الميسّر` | `المختصر` | `السعدي` | `الغريب`)
/// accurately aligned across Hafs, Warsh, and Qalun, bookmark toggle, and audio play.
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
  bool isBookmarked = false,
  VoidCallback? onToggleBookmark,
  QuranRiwaya? riwaya,
  TafsirSource initialTafsir = TafsirSource.mukhtasar,
}) {
  final effectiveRiwaya = riwaya ?? (isWarsh ? QuranRiwaya.warsh : QuranRiwaya.hafs);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => _VerseStudySheetBody(
      spec: spec,
      verse: verse,
      riwaya: effectiveRiwaya,
      isWarsh: isWarsh,
      palette: palette,
      swatch: swatch,
      isPlaying: isPlaying,
      isHiddenInTree: isHiddenInTree,
      isBookmarked: isBookmarked,
      initialTafsir: initialTafsir,
      onPlayToggle: onPlayToggle,
      onRevealOrFocus: onRevealOrFocus,
      onToggleBookmark: onToggleBookmark,
    ),
  );
}

class _VerseStudySheetBody extends StatefulWidget {
  const _VerseStudySheetBody({
    required this.spec,
    required this.verse,
    required this.riwaya,
    required this.isWarsh,
    required this.palette,
    required this.swatch,
    required this.isPlaying,
    required this.isHiddenInTree,
    required this.isBookmarked,
    required this.initialTafsir,
    required this.onPlayToggle,
    required this.onRevealOrFocus,
    this.onToggleBookmark,
  });

  final SurahTreeSpec spec;
  final CanonicalVerse verse;
  final QuranRiwaya riwaya;
  final bool isWarsh;
  final AtlasPalette palette;
  final ThematicSwatch swatch;
  final bool isPlaying;
  final bool isHiddenInTree;
  final bool isBookmarked;
  final TafsirSource initialTafsir;
  final VoidCallback onPlayToggle;
  final VoidCallback onRevealOrFocus;
  final VoidCallback? onToggleBookmark;

  @override
  State<_VerseStudySheetBody> createState() => _VerseStudySheetBodyState();
}

class _VerseStudySheetBodyState extends State<_VerseStudySheetBody> {
  late TafsirSource _source = widget.initialTafsir;
  final Map<TafsirSource, Future<TafsirResult?>> _tafsirFutures = {};
  late final Future<VerseStudyNote?> _localNoteFuture = _sharedExplanationService.loadNote(
    surahNumber: widget.spec.surahNumber,
    isWarsh: widget.isWarsh,
    verseNumber: widget.verse.verseNumber,
  );

  Future<TafsirResult?> _futureFor(TafsirSource s) => _tafsirFutures.putIfAbsent(
        s,
        () => _sharedTafsirService.loadVerseTafsir(
          source: s,
          riwaya: widget.riwaya,
          surahNumber: widget.spec.surahNumber,
          verseNumber: widget.verse.verseNumber,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final swatch = widget.swatch;
    final displayText = stripTrailingMarkerForDisplay(widget.verse.textUthmani);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          builder: (ctx, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.borderSubtle,
                    borderRadius: AtlasRadii.pillBorder,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  AyahRosette(
                    label: formatNum(widget.verse.verseNumber),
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
                          '${widget.spec.nameAr} • آية ${formatNum(widget.verse.verseNumber)}',
                          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: palette.textPrimary),
                        ),
                        Text(
                          '${widget.riwaya.fullLabelAr} • ${widget.riwaya.countingSystemAr}',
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
                    fontFamily: widget.riwaya.fontFamily,
                    fontSize: 22.5,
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
                        widget.onPlayToggle();
                      },
                      icon: Icon(widget.isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded, size: 20),
                      label: Text(
                        widget.isPlaying ? 'إيقاف التلاوة' : 'استمع للآية',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  if (widget.onToggleBookmark != null) ...[
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      tooltip: widget.isBookmarked ? 'إزالة الإشارة المرجعية' : 'حفظ إشارة مرجعية',
                      style: IconButton.styleFrom(
                        side: BorderSide(color: widget.isBookmarked ? palette.brandAccent : palette.borderStrong),
                        backgroundColor: widget.isBookmarked ? palette.swatch(ThematicColorKey.deepGold).fill : null,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.all(10),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        widget.onToggleBookmark!();
                      },
                      icon: Icon(
                        widget.isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        color: widget.isBookmarked ? palette.brandAccent : palette.textSecondary,
                        size: 21,
                      ),
                    ),
                  ],
                  if (widget.isHiddenInTree) ...[
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        side: BorderSide(color: swatch.stroke),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        widget.onRevealOrFocus();
                      },
                      icon: Icon(Icons.visibility_outlined, size: 18, color: swatch.text),
                      label: Text('اكشف', style: TextStyle(color: swatch.text, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),

              // 4-Source Authentic Arabic Tafsir Switcher
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final s in TafsirSource.values) ...[
                      ChoiceChip(
                        label: Text(s.labelAr),
                        selected: _source == s,
                        selectedColor: palette.brandPrimary,
                        backgroundColor: palette.bgElevated,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _source == s ? palette.brandPrimaryText : palette.textPrimary,
                        ),
                        onSelected: (_) => setState(() => _source = s),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              FutureBuilder<TafsirResult?>(
                future: _futureFor(_source),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    );
                  }
                  final tafsir = snap.data;
                  if (tafsir != null) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (tafsir.isShiftedFromActive)
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                            decoration: BoxDecoration(
                              color: palette.swatch(ThematicColorKey.deepGold).fill,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: palette.brandAccent.withValues(alpha: 0.45)),
                            ),
                            child: Text(
                              'المرجع بالتفسير (العد الكوفي): آية ${tafsir.alignedHafsAyahs.map((a) => formatNum(a)).join('–')}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: palette.swatch(ThematicColorKey.deepGold).text,
                              ),
                            ),
                          ),
                        SelectableText(
                          tafsir.textAr,
                          style: TextStyle(
                            fontFamily: 'IBMPlexSansArabic',
                            fontSize: 14.5,
                            height: 1.75,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${_source.sourceAr}${tafsir.isOfflineCached ? ' • محفوظ محليًا بدون إنترنت' : ' • حُفظ محليًا للعمل بدون إنترنت'}',
                          style: TextStyle(fontSize: 11, color: palette.textMuted, fontWeight: FontWeight.w600),
                        ),
                      ],
                    );
                  }

                  // Graceful offline fallback to local curated Gharib pack (never silent wrong ayah!)
                  return FutureBuilder<VerseStudyNote?>(
                    future: _localNoteFuture,
                    builder: (context, noteSnap) {
                      final note = noteSnap.data;
                      if (note == null) {
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: palette.bgElevated,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: palette.borderSubtle),
                          ),
                          child: Text(
                            'يتطلب تحميل ${_source.labelAr} لهذه السورة اتصالًا بالإنترنت مرة واحدة فقط، وبعدها يُحفظ محليًا بالكامل.',
                            style: TextStyle(fontSize: 12.5, color: palette.textSecondary, height: 1.55),
                          ),
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            note.shortMeaningAr,
                            style: TextStyle(fontSize: 14, height: 1.65, color: palette.textPrimary),
                          ),
                          if (note.gharib.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            for (final g in note.gharib)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  '• ${g.word}: ${g.meaning}',
                                  style: TextStyle(fontSize: 13, color: palette.textSecondary, height: 1.5),
                                ),
                              ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            note.sourceLabelAr,
                            style: TextStyle(fontSize: 11, color: palette.textMuted),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
