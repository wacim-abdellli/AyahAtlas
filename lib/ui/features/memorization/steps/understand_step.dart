import 'package:flutter/material.dart';

import '../../../../data/services/tafsir_service.dart';
import '../../../../data/verse_explanations.dart';
import '../../../../domain/models/quran_models.dart';
import '../../../../domain/use_cases/branch_quiz_engine.dart';
import '../../../../domain/use_cases/fsrs_and_recall.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/ayah_rosette.dart';
import '../../../core/widgets/ayah_visual_cue.dart';
import '../../app_shell/view_models/app_view_model.dart';

/// Step 1 — «افهم» (Schema Building & All-Verse Tafsir Explorer).
/// Gives learners the story arc, V7 semantic relation flow, per-ayah Tafsir
/// (never limited to Verse 1!), and compact 2-column Gharib vocabulary cards.
class UnderstandBranchStep extends StatefulWidget {
  const UnderstandBranchStep({
    super.key,
    required this.vm,
    required this.palette,
    required this.branch,
    required this.branchIndex,
    required this.branchVerses,
    required this.swatch,
  });

  final AppViewModel vm;
  final AtlasPalette palette;
  final TreeBranch branch;
  final int branchIndex;
  final List<CanonicalVerse> branchVerses;
  final ThematicSwatch swatch;

  @override
  State<UnderstandBranchStep> createState() => _UnderstandBranchStepState();
}

class _UnderstandBranchStepState extends State<UnderstandBranchStep> {
  final TafsirService _tafsirService = TafsirService();
  int _selectedVerseIdx = 0;
  TafsirSource _source = TafsirSource.mukhtasar;
  Future<TafsirResult?>? _tafsirFuture;
  int _loadedVerseNum = -1;
  TafsirSource? _loadedSource;

  AtlasPalette get p => widget.palette;
  ThematicSwatch get swatch => widget.swatch;
  TreeBranch get branch => widget.branch;

  void _ensureTafsirLoaded(CanonicalVerse verse) {
    if (_loadedVerseNum == verse.verseNumber && _loadedSource == _source && _tafsirFuture != null) {
      return;
    }
    _loadedVerseNum = verse.verseNumber;
    _loadedSource = _source;
    _tafsirFuture = _tafsirService.loadVerseTafsir(
      source: _source,
      riwaya: widget.vm.riwaya,
      surahNumber: widget.vm.activeSurah.surahNumber,
      verseNumber: verse.verseNumber,
    );
  }

  List<({int verseNum, GharibGloss gloss})> _collectGlosses() {
    final out = <({int verseNum, GharibGloss gloss})>[];
    for (final v in widget.branchVerses) {
      final note = lookupVerseStudyNote(
        surahNumber: widget.vm.activeSurah.surahNumber,
        isWarsh: widget.vm.isWarsh,
        verseNumber: v.verseNumber,
      );
      if (note != null) {
        for (final g in note.gharib) {
          out.add((verseNum: v.verseNumber, gloss: g));
        }
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final verses = widget.branchVerses;
    if (_selectedVerseIdx >= verses.length) _selectedVerseIdx = 0;
    final activeVerse = verses.isNotEmpty ? verses[_selectedVerseIdx] : null;
    if (activeVerse != null) _ensureTafsirLoaded(activeVerse);

    final relations = extractBranchRelations(branch);
    final estMinutes = estimateBranchMinutes(verses);
    final glosses = _collectGlosses();
    final nextBranch = widget.branchIndex + 1 < widget.vm.activeSurah.branches.length
        ? widget.vm.activeSurah.branches[widget.branchIndex + 1]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero Story Arc Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.alphaBlend(
                  Colors.white.withValues(alpha: p.isDark ? 0.04 : 0.55),
                  swatch.fill,
                ),
                swatch.fill,
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: swatch.stroke.withValues(alpha: 0.85), width: 1.4),
          ),
          child: Column(
            children: [
              AyahVisualCue(
                kind: branch.headerCue,
                color: swatch.stroke,
                backgroundColor: p.bgSurface,
                size: 48,
              ),
              const SizedBox(height: 10),
              Text(
                branch.titleAr,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 19.5, fontWeight: FontWeight.w800, color: swatch.text),
              ),
              const SizedBox(height: 5),
              Text(
                branch.hintAr,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: p.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  _metaChip(Icons.format_list_numbered_rtl_rounded, '${formatNum(verses.length)} آيات'),
                  _metaChip(Icons.schedule_rounded, 'نحو ${formatNum(estMinutes)} د'),
                  _metaChip(Icons.menu_book_rounded, widget.vm.riwaya.shortLabelAr),
                ],
              ),
              if (branch.transitionFromPrevAr != null || nextBranch != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: p.bgSurface.withValues(alpha: p.isDark ? 0.65 : 0.85),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: swatch.stroke.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (branch.transitionFromPrevAr != null)
                        Text(
                          '• قبله: ${branch.transitionFromPrevAr}',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: swatch.text),
                        ),
                      if (nextBranch != null) ...[
                        if (branch.transitionFromPrevAr != null) const SizedBox(height: 3),
                        Text(
                          '• يمهّد لـ: ${nextBranch.titleAr}',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: p.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        // V7 Semantic Relation Flow Ribbon
        if (relations.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'مسار المعاني داخل المقطع',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.textMuted),
          ),
          const SizedBox(height: 7),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < relations.length; i++) ...[
                  Tooltip(
                    message: relations[i].hintAr,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(
                        color: p.bgSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.brandAccent.withValues(alpha: 0.55)),
                      ),
                      child: Text(
                        '${relations[i].symbol} ${relations[i].labelAr}',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.textPrimary),
                      ),
                    ),
                  ),
                  if (i < relations.length - 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Icon(Icons.chevron_left_rounded, size: 16, color: p.textMuted),
                    ),
                ],
              ],
            ),
          ),
        ],

        // Interactive Per-Ayah Tafsir Explorer (ALL verses!)
        if (activeVerse != null) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                'تفسير الآيات (اضغط رقم الآية)',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.textMuted),
              ),
              const Spacer(),
              _sourceToggle(TafsirSource.mukhtasar, 'المختصر'),
              const SizedBox(width: 6),
              _sourceToggle(TafsirSource.muyassar, 'الميسّر'),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: verses.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final v = verses[idx];
                final active = idx == _selectedVerseIdx;
                return InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => setState(() => _selectedVerseIdx = idx),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? swatch.stroke : p.bgSurface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: active ? swatch.stroke : p.borderSubtle,
                      ),
                    ),
                    child: Text(
                      formatNum(v.verseNumber),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: active ? Colors.white : p.textSecondary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  stripTrailingMarkerForDisplay(activeVerse.textUthmani),
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontFamily: widget.vm.riwaya.fontFamily,
                    fontSize: 20 * widget.vm.fontScale,
                    height: 1.85,
                    color: p.textPrimary,
                  ),
                ),
                const Divider(height: 18),
                FutureBuilder<TafsirResult?>(
                  future: _tafsirFuture,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: swatch.stroke),
                          ),
                        ),
                      );
                    }
                    final data = snap.data;
                    if (data == null || data.textAr.trim().isEmpty) {
                      return Text(
                        'تأمّل معنى الآية وعلاقتها بسابقتها؛ يمكنك متابعة الاستماع في الخطوة التالية.',
                        style: TextStyle(fontSize: 13, color: p.textMuted, height: 1.5),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _source == TafsirSource.mukhtasar
                              ? 'المختصر في تفسير القرآن الكريم:'
                              : 'التفسير الميسّر:',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: p.brandPrimary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          data.textAr,
                          style: TextStyle(fontSize: 13.5, color: p.textPrimary, height: 1.65),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],

        // Compact 2-Column Gharib Flashcards
        if (glosses.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'مفاتيح الكلمات الغريبة (${formatNum(glosses.length)})',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.textMuted),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in glosses)
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 148, maxWidth: 240),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                    decoration: BoxDecoration(
                      color: p.bgSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AyahRosette(
                              label: formatNum(item.verseNum),
                              strokeColor: p.brandAccent,
                              fillColor: p.bgCanvas,
                              textColor: p.brandAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                item.gloss.word,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: swatch.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.gloss.meaning,
                          style: TextStyle(fontSize: 12, color: p.textSecondary, height: 1.38),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _metaChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: p.bgSurface.withValues(alpha: p.isDark ? 0.72 : 0.90),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: swatch.stroke),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _sourceToggle(TafsirSource src, String label) {
    final active = _source == src;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () => setState(() => _source = src),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? p.brandPrimary.withValues(alpha: 0.14) : p.bgElevated,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? p.brandPrimary : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? p.brandPrimary : p.textMuted,
          ),
        ),
      ),
    );
  }
}
