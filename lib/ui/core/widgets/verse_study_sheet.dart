import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
/// together with 8 live-verified authentic Arabic Tafsir books (`الميسّر`, `المختصر`,
/// `السعدي`, `ابن كثير`, `الطبري`, `القرطبي`, `الجلالين`, `الغريب`), rich semantic
/// typography distinguishing Quranic ayahs (KFGQPC font + brass accent), Hadith/Athar
/// quotes (emerald callout), and lead-ins, accurate cross-riwaya alignment across
/// Hafs/Warsh/Qalun, font-size controls, copy button, and ayah-by-ayah navigation.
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
  List<CanonicalVerse>? allVerses,
}) {
  final effectiveRiwaya = riwaya ?? (isWarsh ? QuranRiwaya.warsh : QuranRiwaya.hafs);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _VerseStudySheetBody(
      spec: spec,
      initialVerse: verse,
      allVerses: allVerses,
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
    required this.initialVerse,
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
    this.allVerses,
    this.onToggleBookmark,
  });

  final SurahTreeSpec spec;
  final CanonicalVerse initialVerse;
  final List<CanonicalVerse>? allVerses;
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
  late CanonicalVerse _verse = widget.initialVerse;
  late TafsirSource _source = widget.initialTafsir;
  double _tafsirFontSize = 15.5;
  final Map<String, Future<TafsirResult?>> _tafsirFutures = {};
  final Map<int, Future<VerseStudyNote?>> _localNoteFutures = {};

  int get _verseIdx {
    final list = widget.allVerses;
    if (list == null) return -1;
    return list.indexWhere((v) => v.verseNumber == _verse.verseNumber);
  }

  bool get _hasPrev => _verseIdx > 0;
  bool get _hasNext {
    final list = widget.allVerses;
    return list != null && _verseIdx >= 0 && _verseIdx < list.length - 1;
  }

  void _stepVerse(int delta) {
    final list = widget.allVerses;
    if (list == null) return;
    final nextIdx = _verseIdx + delta;
    if (nextIdx < 0 || nextIdx >= list.length) return;
    HapticFeedback.selectionClick();
    setState(() => _verse = list[nextIdx]);
  }

  Future<TafsirResult?> _futureFor(TafsirSource s, int verseNum) {
    final key = '${s.slug}:$verseNum';
    return _tafsirFutures.putIfAbsent(
      key,
      () => _sharedTafsirService.loadVerseTafsir(
        source: s,
        riwaya: widget.riwaya,
        surahNumber: widget.spec.surahNumber,
        verseNumber: verseNum,
      ),
    );
  }

  Future<VerseStudyNote?> _noteFor(int verseNum) => _localNoteFutures.putIfAbsent(
        verseNum,
        () => _sharedExplanationService.loadNote(
          surahNumber: widget.spec.surahNumber,
          isWarsh: widget.isWarsh,
          verseNumber: verseNum,
        ),
      );

  ({String branchTitle, TreeBlockRelation? relation, String? relationLabel})? _lookupContextRelation(int vNum) {
    for (final b in widget.spec.branches) {
      final r = widget.isWarsh ? b.warshRange : b.hafsRange;
      if (vNum < r.$1 || vNum > r.$2) continue;
      for (final blk in b.blocks) {
        switch (blk) {
          case SingleBlock(:final slot, :final relation, :final relationLabelAr):
            if (slot.resolvedNumber(widget.isWarsh) == vNum) {
              return (branchTitle: b.titleAr, relation: relation, relationLabel: relationLabelAr);
            }
          case ForkRowBlock(:final slots, :final leadSlot, :final relation, :final relationLabelAr):
            final leadMatch = leadSlot != null && leadSlot.resolvedNumber(widget.isWarsh) == vNum;
            final slotMatch = slots.any((s) => s.resolvedNumber(widget.isWarsh) == vNum);
            if (leadMatch || slotMatch) {
              return (branchTitle: b.titleAr, relation: relation, relationLabel: relationLabelAr);
            }
          case ContrastColumnsBlock(:final labelAr, :final rightVerses, :final rightWarshVerses, :final leftVerses, :final leftWarshVerses):
            final rv = widget.isWarsh ? rightWarshVerses : rightVerses;
            final lv = widget.isWarsh ? leftWarshVerses : leftVerses;
            if (rv.contains(vNum) || lv.contains(vNum)) {
              return (branchTitle: b.titleAr, relation: TreeBlockRelation.contrast, relationLabel: labelAr);
            }
        }
      }
      return (branchTitle: b.titleAr, relation: null, relationLabel: null);
    }
    return null;
  }

  Widget _buildContextRelationChip(AtlasPalette palette, ThematicSwatch swatch) {
    final info = _lookupContextRelation(_verse.verseNumber);
    if (info == null) return const SizedBox.shrink();
    final rel = info.relation;
    final hasMeaningfulRel = rel != null && rel != TreeBlockRelation.parallel;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: palette.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (hasMeaningfulRel ? palette.brandAccent : swatch.stroke).withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.account_tree_outlined,
            size: 16,
            color: hasMeaningfulRel ? palette.brandAccent : swatch.stroke,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      info.branchTitle,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: palette.textPrimary),
                    ),
                    if (hasMeaningfulRel)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: palette.brandAccent.withValues(alpha: palette.isDark ? 0.16 : 0.13),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${rel.symbol} ${info.relationLabel?.trim().isNotEmpty == true ? info.relationLabel! : rel.labelAr}',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: palette.brandAccent),
                        ),
                      ),
                  ],
                ),
                if (hasMeaningfulRel) ...[
                  const SizedBox(height: 2),
                  Text(
                    rel.hintAr,
                    style: TextStyle(fontSize: 11, color: palette.textMuted, height: 1.35),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final swatch = widget.swatch;
    final displayText = stripTrailingMarkerForDisplay(_verse.textUthmani);
    final isInitialVerse = _verse.verseNumber == widget.initialVerse.verseNumber;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          minChildSize: 0.48,
          maxChildSize: 0.94,
          builder: (ctx, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.borderSubtle,
                    borderRadius: AtlasRadii.pillBorder,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Header with Rosette + Surah & Ayah + Prev/Next + Close
              Row(
                children: [
                  AyahRosette(
                    label: formatNum(_verse.verseNumber),
                    strokeColor: palette.brandAccent,
                    fillColor: palette.bgCanvas,
                    textColor: palette.brandAccent,
                    size: 34,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${widget.spec.nameAr} • آية ${formatNum(_verse.verseNumber)}',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: palette.textPrimary),
                        ),
                        Text(
                          '${widget.riwaya.fullLabelAr} • ${widget.riwaya.countingSystemAr}',
                          style: TextStyle(fontSize: 11, color: palette.textMuted, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  if (widget.allVerses != null) ...[
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'الآية السابقة',
                      onPressed: _hasPrev ? () => _stepVerse(-1) : null,
                      icon: Icon(
                        // RTL: chevron_left_rounded visually points RIGHT (>) = previous
                        Icons.chevron_left_rounded,
                        color: _hasPrev ? palette.brandPrimary : palette.textMuted.withValues(alpha: 0.35),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'الآية التالية',
                      onPressed: _hasNext ? () => _stepVerse(1) : null,
                      icon: Icon(
                        // RTL: chevron_right_rounded visually points LEFT (<) = next
                        Icons.chevron_right_rounded,
                        color: _hasNext ? palette.brandPrimary : palette.textMuted.withValues(alpha: 0.35),
                      ),
                    ),
                  ],
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.pop(ctx),
                    icon: Icon(Icons.close, color: palette.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Ornate Ayah Hero Card in exact active KFGQPC font
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: swatch.fill,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: palette.brandAccent.withValues(alpha: 0.65), width: 1.4),
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  decoration: BoxDecoration(
                    color: palette.isDark ? const Color(0xFF1A1E26) : const Color(0xFFFFFDF7),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: palette.brandAccent.withValues(alpha: 0.28), width: 0.9),
                  ),
                  child: Text(
                    displayText,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: widget.riwaya.fontFamily,
                      fontSize: 23.5,
                      height: 2.08,
                      color: palette.isDark ? const Color(0xFFF5EFE5) : const Color(0xFF1F1711),
                    ),
                  ),
                ),
              ),
              _buildContextRelationChip(palette, swatch),
              const SizedBox(height: 12),

              // Primary Actions Row
              Row(
                children: [
                  if (isInitialVerse)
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
                  if (isInitialVerse && widget.onToggleBookmark != null) ...[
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
                  if (isInitialVerse && widget.isHiddenInTree) ...[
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

              // 8-Book Authentic Arabic Tafsir Carousel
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
                        side: BorderSide(
                          color: _source == s ? palette.brandPrimary : palette.borderSubtle,
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12.5,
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
              const SizedBox(height: 10),

              // Tafsir Book Meta Bar + Typography Controls
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _source.sourceAr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: palette.brandAccent,
                      ),
                    ),
                  ),
                  _fontMiniBtn('أ−', () {
                    setState(() => _tafsirFontSize = (_tafsirFontSize - 1.5).clamp(12.5, 24.0));
                  }, palette),
                  const SizedBox(width: 4),
                  _fontMiniBtn('أ+', () {
                    setState(() => _tafsirFontSize = (_tafsirFontSize + 1.5).clamp(12.5, 24.0));
                  }, palette),
                ],
              ),
              const SizedBox(height: 8),

              // Color Legend Hint (helps reader scan Ayah / Hadith / Explanation instantly!)
              Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  _legendDot(palette.brandPrimary, 'آية قرآنية'),
                  _legendDot(palette.isDark ? const Color(0xFF4ADE80) : const Color(0xFF1E6F4E), 'حديث أو أثر'),
                  _legendDot(palette.brandAccent, 'تنبيه ومقدمة'),
                ],
              ),
              const SizedBox(height: 10),

              FutureBuilder<TafsirResult?>(
                future: _futureFor(_source, _verse.verseNumber),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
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
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: palette.swatch(ThematicColorKey.deepGold).fill,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: palette.brandAccent.withValues(alpha: 0.48)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.compare_arrows_rounded, size: 16, color: palette.brandAccent),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'مواءمة ${widget.riwaya.shortLabelAr} ← المرجع بالتفسير (العد الكوفي): آية ${tafsir.alignedHafsAyahs.map((a) => formatNum(a)).join('–')}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: palette.swatch(ThematicColorKey.deepGold).text,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.fromLTRB(15, 14, 15, 16),
                          decoration: BoxDecoration(
                            color: palette.isDark ? const Color(0xFF1D1814) : const Color(0xFFFAF6EE),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: palette.borderSubtle),
                          ),
                          child: _RichTafsirBody(
                            text: tafsir.textAr,
                            fontSize: _tafsirFontSize,
                            quranFontFamily: widget.riwaya.fontFamily,
                            palette: palette,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                tafsir.isOfflineCached
                                    ? 'محفوظ محليًا بدون إنترنت'
                                    : 'حُفظ محليًا للعمل بدون إنترنت',
                                style: TextStyle(fontSize: 11, color: palette.textMuted, fontWeight: FontWeight.w600),
                              ),
                            ),
                            TextButton.icon(
                              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                              onPressed: () async {
                                final payload =
                                    '${widget.spec.nameAr} (${formatNum(_verse.verseNumber)})\n$displayText\n\n— ${_source.labelAr} (${_source.sourceAr}):\n${tafsir.textAr}';
                                await Clipboard.setData(ClipboardData(text: payload));
                                if (!ctx.mounted) return;
                                final messenger = ScaffoldMessenger.of(ctx);
                                messenger.clearSnackBars();
                                messenger.showSnackBar(
                                  SnackBar(
                                    behavior: SnackBarBehavior.floating,
                                    duration: const Duration(milliseconds: 1800),
                                    backgroundColor: palette.isDark ? const Color(0xFFEDEDED) : const Color(0xFF2B1E17),
                                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    content: Text(
                                      'تم نسخ الآية والتفسير',
                                      textAlign: TextAlign.center,
                                      textDirection: TextDirection.rtl,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: palette.isDark ? const Color(0xFF000000) : Colors.white,
                                      ),
                                    ),
                                  ),
                                );
                              },
                              icon: Icon(Icons.copy_rounded, size: 16, color: palette.brandPrimary),
                              label: Text('نسخ', style: TextStyle(color: palette.brandPrimary, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ],
                    );
                  }

                  // Graceful offline fallback to local curated Gharib pack (never silent wrong ayah!)
                  return FutureBuilder<VerseStudyNote?>(
                    future: _noteFor(_verse.verseNumber),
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
                            'يتطلب تحميل ${_source.labelAr} لهذه السورة اتصالًا بالإنترنت مرة واحدة فقط، وبعدها يُحفظ محليًا بالكامل للعمل دون إنترنت.',
                            style: TextStyle(fontSize: 13, color: palette.textSecondary, height: 1.65),
                          ),
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            note.shortMeaningAr,
                            style: TextStyle(fontSize: _tafsirFontSize, height: 1.75, color: palette.textPrimary),
                          ),
                          if (note.gharib.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            for (final g in note.gharib)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  '• ${g.word}: ${g.meaning}',
                                  style: TextStyle(fontSize: _tafsirFontSize - 1, color: palette.textSecondary, height: 1.6),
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

  Widget _fontMiniBtn(String label, VoidCallback onTap, AtlasPalette p) => InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: p.bgElevated,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: p.borderSubtle),
          ),
          child: Text(
            label,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: p.textPrimary),
          ),
        ),
      );

  Widget _legendDot(Color color, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: widget.palette.textMuted),
          ),
        ],
      );
}

/// Rich scholarly Arabic Tafsir renderer:
/// - `﴿...﴾` and `{...}` Quranic ayah quotes → active KFGQPC font, larger size, warm cedar/gold highlight
/// - `«...»` and `"..."` Hadith/Athar quotes → distinct emerald-teal scholarly styling
/// - Honorifics (`صلى الله عليه وسلم`, `ﷺ`, `رضي الله عنه`, `عليه السلام`) → brass accent
/// - Classic lead-in phrases (`القول في تأويل قوله تعالى:`, `قال تعالى:`, `تفسير سورة`) → bold headings
class _RichTafsirBody extends StatelessWidget {
  const _RichTafsirBody({
    required this.text,
    required this.fontSize,
    required this.quranFontFamily,
    required this.palette,
  });

  final String text;
  final double fontSize;
  final String quranFontFamily;
  final AtlasPalette palette;

  static final RegExp _tokenPattern = RegExp(
    r'(﴿[^﴾]+﴾|\{[^}]+\}|«[^»]+»|"[^"]+"|صلى الله عليه وسلم|ﷺ|عليه السلام|عليهم السلام|رضي الله عنها|رضي الله عنهم|رضي الله عنه|القول في تأويل قوله تعالى:?|قال تعالى:?|قوله تعالى:?|وقوله تعالى:?|تفسير سورة[^\n.]{0,40})',
  );

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final hadithColor = p.isDark ? const Color(0xFF6EE7B7) : const Color(0xFF155E43);
    final hadithBg = (p.isDark ? const Color(0xFF064E3B) : const Color(0xFFE6F4EE)).withValues(alpha: 0.72);
    final ayahColor = p.isDark ? const Color(0xFFF3D092) : p.brandPrimary;
    final ayahBg = p.brandAccent.withValues(alpha: p.isDark ? 0.14 : 0.10);

    final paragraphs = text
        .split(RegExp(r'\n{2,}|\r\n\r\n'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var pi = 0; pi < paragraphs.length; pi++) ...[
          if (pi > 0) const SizedBox(height: 12),
          SelectableText.rich(
            _buildParagraphSpan(
              paragraphs[pi],
              ayahColor: ayahColor,
              ayahBg: ayahBg,
              hadithColor: hadithColor,
              hadithBg: hadithBg,
            ),
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
          ),
        ],
      ],
    );
  }

  TextSpan _buildParagraphSpan(
    String paragraph, {
    required Color ayahColor,
    required Color ayahBg,
    required Color hadithColor,
    required Color hadithBg,
  }) {
    final p = palette;
    final baseStyle = TextStyle(
      fontFamily: 'IBMPlexSansArabic',
      fontSize: fontSize,
      height: 1.95,
      color: p.textPrimary,
    );

    final children = <TextSpan>[];
    var cursor = 0;
    for (final m in _tokenPattern.allMatches(paragraph)) {
      if (m.start > cursor) {
        children.add(TextSpan(text: paragraph.substring(cursor, m.start), style: baseStyle));
      }
      final seg = m.group(0)!;
      if (seg.startsWith('﴿') || seg.startsWith('{')) {
        children.add(
          TextSpan(
            text: seg,
            style: TextStyle(
              fontFamily: quranFontFamily,
              fontSize: fontSize + 3.0,
              height: 2.0,
              color: ayahColor,
              backgroundColor: ayahBg,
            ),
          ),
        );
      } else if (seg.startsWith('«') || seg.startsWith('"')) {
        children.add(
          TextSpan(
            text: seg,
            style: baseStyle.copyWith(
              color: hadithColor,
              fontWeight: FontWeight.w600,
              backgroundColor: hadithBg,
            ),
          ),
        );
      } else if (seg.contains('صلى الله') || seg == 'ﷺ' || seg.contains('السلام') || seg.contains('رضي الله')) {
        children.add(
          TextSpan(
            text: seg,
            style: baseStyle.copyWith(
              color: p.brandAccent,
              fontWeight: FontWeight.w700,
              fontSize: fontSize - 0.5,
            ),
          ),
        );
      } else {
        // Section lead-in (`قال تعالى:`, `قوله تعالى:`, `تفسير سورة ...`)
        children.add(
          TextSpan(
            text: seg,
            style: baseStyle.copyWith(
              color: p.brandPrimary,
              fontWeight: FontWeight.w800,
              fontSize: fontSize + 0.5,
            ),
          ),
        );
      }
      cursor = m.end;
    }
    if (cursor < paragraph.length) {
      children.add(TextSpan(text: paragraph.substring(cursor), style: baseStyle));
    }
    return TextSpan(children: children, style: baseStyle);
  }
}
