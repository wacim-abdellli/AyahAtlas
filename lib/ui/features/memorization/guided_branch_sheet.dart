import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/services/tafsir_service.dart';
import '../../../data/verse_explanations.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../app_shell/view_models/app_view_model.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../../core/widgets/ayah_visual_cue.dart';

/// Calm 4-step guided memorization flow for one Surah tree branch:
/// 1) Understand (theme + transition + Gharib glosses)
/// 2) Listen & Repeat A–B (edition-matched, zero silent fallback)
/// 3) Hide & Recall (interactive tap-to-reveal Cloze word pills!)
/// 4) Connect & Rate (Rabt next-branch quiz + FSRS SQLite save)
class GuidedBranchSessionScreen extends StatefulWidget {
  const GuidedBranchSessionScreen({
    super.key,
    required this.vm,
    required this.palette,
    required this.branchIndex,
  });

  final AppViewModel vm;
  final AtlasPalette palette;
  final int branchIndex;

  @override
  State<GuidedBranchSessionScreen> createState() => _GuidedBranchSessionScreenState();
}

class _GuidedBranchSessionScreenState extends State<GuidedBranchSessionScreen> {
  int _step = 0; // 0..3
  bool _fullHide = false;
  final Map<int, Set<int>> _revealedBlanks = {};
  final Set<int> _revealedFullVerses = {};
  int _sessionPeeks = 0;
  int _oralReps = 0;
  String? _selectedRabtBranchId;
  bool _rabtChecked = false;

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.palette;
  TreeBranch get branch => vm.activeSurah.branches[widget.branchIndex];
  ThematicSwatch get swatch => p.swatch(branch.colorKey);
  String get fontFamily => vm.riwaya.fontFamily;
  final TafsirService _tafsirService = TafsirService();

  List<CanonicalVerse> get _branchVerses {
    final range = vm.isWarsh ? branch.warshRange : branch.hafsRange;
    return vm.verses
        .where((v) => v.verseNumber >= range.$1 && v.verseNumber <= range.$2)
        .toList()
      ..sort((a, b) => a.verseNumber.compareTo(b.verseNumber));
  }

  List<({int verseNum, GharibGloss gloss})> get _branchGlosses {
    final out = <({int verseNum, GharibGloss gloss})>[];
    for (final v in _branchVerses) {
      final note = lookupVerseStudyNote(
        surahNumber: vm.activeSurah.surahNumber,
        isWarsh: vm.isWarsh,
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

  Future<void> _submitRating(RecallRating rating) async {
    for (var i = 0; i < _sessionPeeks; i++) {
      vm.peekVerse(-1 - i); // Ensure session peeks count fairly in accuracy
    }
    await vm.rateBranchRecall(branch, rating);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final range = vm.isWarsh ? branch.warshRange : branch.hafsRange;
    final steps = ['افهم', 'استمع', 'استرجع', 'اربط وقيّم'];

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: p.bgCanvas,
            appBar: AppBar(
              backgroundColor: p.bgSurface,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                onPressed: () {
                  vm.stopAudio();
                  Navigator.pop(context);
                },
                icon: Icon(Icons.close, color: p.textPrimary),
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      'حفظ موجّه • ${branch.titleAr}',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '(${formatNum(range.$1)}–${formatNum(range.$2)})',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: swatch.stroke),
                    ),
                  ),
                ],
              ),
            ),
            body: SafeArea(
              child: Column(
                children: [
                  // 4-step calm progress stepper
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    decoration: BoxDecoration(
                      color: p.bgSurface,
                      border: Border(bottom: BorderSide(color: p.borderSubtle)),
                    ),
                    child: Row(
                      children: [
                        for (var i = 0; i < steps.length; i++) ...[
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => setState(() => _step = i),
                              child: Column(
                                children: [
                                  Container(
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: i <= _step ? swatch.stroke : p.bgElevated,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${formatNum(i + 1)}. ${steps[i]}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: i == _step ? FontWeight.w800 : FontWeight.w600,
                                      color: i == _step ? swatch.text : p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (i < steps.length - 1) const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),

                  _buildInlineAudioBar(),

                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (_step == 0) _buildStepUnderstand(),
                        if (_step == 1) _buildStepListen(),
                        if (_step == 2) _buildStepRecall(),
                        if (_step == 3) _buildStepRabtAndRate(),
                      ],
                    ),
                  ),

                  // Bottom nav bar between steps
                  if (_step < 3)
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                      decoration: BoxDecoration(
                        color: p.bgSurface,
                        border: Border(top: BorderSide(color: p.borderSubtle)),
                      ),
                      child: Row(
                        children: [
                          if (_step > 0) ...[
                            OutlinedButton(
                              onPressed: () => setState(() => _step -= 1),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                side: BorderSide(color: p.borderSubtle),
                              ),
                              child: Text('السابق', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700)),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: swatch.stroke,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: () => setState(() => _step += 1),
                              child: Text(
                                'التالي: ${steps[_step + 1]}',
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStepUnderstand() {
    final glosses = _branchGlosses;
    final range = vm.isWarsh ? branch.warshRange : branch.hafsRange;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: swatch.fill,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: swatch.stroke, width: 1.5),
          ),
          child: Column(
            children: [
              AyahVisualCue(
                kind: branch.headerCue,
                color: swatch.stroke,
                backgroundColor: p.bgSurface,
                size: 46,
              ),
              const SizedBox(height: 10),
              Text(
                branch.titleAr,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: swatch.text),
              ),
              const SizedBox(height: 6),
              Text(
                branch.hintAr,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: p.textSecondary, height: 1.5),
              ),
              if (branch.transitionFromPrevAr != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.bgSurface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: swatch.stroke.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    'الرابط بما قبله: ${branch.transitionFromPrevAr}',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: swatch.text),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('كلمات مفتاحية في هذا الفرع', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: p.textMuted)),
        const SizedBox(height: 8),
        if (glosses.isEmpty)
          FutureBuilder<TafsirResult?>(
            future: _tafsirService.loadVerseTafsir(
              source: TafsirSource.mukhtasar,
              riwaya: vm.riwaya,
              surahNumber: vm.activeSurah.surahNumber,
              verseNumber: _branchVerses.isNotEmpty ? _branchVerses.first.verseNumber : range.$1,
            ),
            builder: (context, snap) {
              final data = snap.data;
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.bgSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data != null
                          ? 'من المختصر في تفسير القرآن الكريم (آية ${formatNum(data.displayedAyah)}):'
                          : 'اقرأ الآيات في الخطوة التالية بتركيز، وتأمل ترتيب معانيها.',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.brandPrimary),
                    ),
                    if (data != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        data.textAr,
                        style: TextStyle(fontSize: 13.5, color: p.textPrimary, height: 1.6),
                      ),
                    ],
                  ],
                ),
              );
            },
          )
        else
          for (final item in glosses)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: p.bgSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.borderSubtle),
              ),
              child: Row(
                children: [
                  AyahRosette(
                    label: formatNum(item.verseNum),
                    strokeColor: p.brandAccent,
                    fillColor: p.bgCanvas,
                    textColor: p.brandAccent,
                    size: 26,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(fontFamily: 'IBMPlexSansArabic', fontSize: 13.5, color: p.textPrimary),
                        children: [
                          TextSpan(
                            text: '${item.gloss.word}: ',
                            style: TextStyle(fontWeight: FontWeight.w800, color: swatch.text),
                          ),
                          TextSpan(text: item.gloss.meaning),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }

  Widget _buildInlineAudioBar() {
    final vNum = vm.playingVerse;
    if (vNum == null) return const SizedBox.shrink();
    final isPaused = vm.isAudioPaused;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 4, 14, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: p.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.brandAccent.withValues(alpha: 0.65), width: 1.25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? 0.35 : 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          AyahRosette(
            label: formatNum(vNum),
            strokeColor: p.brandAccent,
            fillColor: p.bgCanvas,
            textColor: p.brandAccent,
            size: 28,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isPaused ? 'تلاوة متوقفة مؤقتًا' : 'يتلو الآن • آية ${formatNum(vNum)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                ),
                Text(
                  vm.activeReciter.nameAr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: p.textMuted),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: isPaused ? 'استئناف التلاوة' : 'إيقاف مؤقت',
            style: IconButton.styleFrom(
              backgroundColor: p.brandPrimary,
              foregroundColor: p.brandPrimaryText,
              visualDensity: VisualDensity.compact,
            ),
            onPressed: vm.togglePlayPause,
            icon: Icon(isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded, size: 22),
          ),
          const SizedBox(width: 6),
          IconButton.outlined(
            tooltip: 'إيقاف التلاوة',
            style: IconButton.styleFrom(
              foregroundColor: p.swatch(ThematicColorKey.terracotta).stroke,
              side: BorderSide(color: p.swatch(ThematicColorKey.terracotta).stroke.withValues(alpha: 0.6)),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: vm.stopAudio,
            icon: const Icon(Icons.stop_rounded, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildStepListen() {
    final audioRes = vm.audioResolution;
    final range = vm.isWarsh ? branch.warshRange : branch.hafsRange;
    final isBranchPlaying =
        vm.playingVerse != null && vm.playingVerse! >= range.$1 && vm.playingVerse! <= range.$2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!audioRes.available)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.swatch(ThematicColorKey.amberOchre).fill,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.swatch(ThematicColorKey.amberOchre).stroke),
            ),
            child: Text(audioRes.reasonAr, style: TextStyle(fontSize: 12.5, color: p.swatch(ThematicColorKey.amberOchre).text)),
          ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.borderSubtle),
          ),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: isBranchPlaying ? p.brandPrimary : swatch.stroke,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    if (isBranchPlaying) {
                      vm.togglePlayPause();
                    } else {
                      vm.playBranch(branch);
                    }
                  },
                  icon: Icon(
                    isBranchPlaying
                        ? (vm.isAudioPaused ? Icons.play_arrow_rounded : Icons.pause_rounded)
                        : Icons.play_arrow_rounded,
                  ),
                  label: Text(
                    isBranchPlaying
                        ? (vm.isAudioPaused ? 'استئناف' : 'إيقاف مؤقت')
                        : 'استمع للفرع',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              if (isBranchPlaying) ...[
                const SizedBox(width: 6),
                IconButton.outlined(
                  tooltip: 'إيقاف التلاوة',
                  onPressed: vm.stopAudio,
                  icon: Icon(Icons.stop_rounded, color: p.swatch(ThematicColorKey.terracotta).stroke),
                ),
              ],
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: vm.cyclePlaybackRate,
                child: Text('${vm.playbackRate}×', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 6),
              OutlinedButton(
                onPressed: vm.cycleRepeat,
                child: Text('×${formatNum(vm.repeatCount)}', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Production Effect: tactile 3x oral-repetition rhythm counter (say aloud before hiding!)
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _oralReps = _oralReps >= 3 ? 0 : _oralReps + 1);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _oralReps >= 3 ? swatch.fill : p.bgSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _oralReps >= 3 ? swatch.stroke : p.borderSubtle),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.record_voice_over_outlined, size: 17, color: swatch.stroke),
                const SizedBox(width: 8),
                Text(
                  _oralReps >= 3
                      ? 'أتممت ${formatNum(3)} تلاوات جهرية • جاهز للاسترجاع!'
                      : 'كرّر الفرع بصوتك (${formatNum(_oralReps)}/${formatNum(3)})',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: swatch.text),
                ),
                const SizedBox(width: 10),
                for (var d = 0; d < 3; d++)
                  Container(
                    width: 9,
                    height: 9,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: d < _oralReps ? swatch.stroke : p.borderSubtle,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final v in _branchVerses)
          Builder(builder: (context) {
            final playing = vm.playingVerse == v.verseNumber;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: playing ? p.swatch(ThematicColorKey.emeraldEarth).fill : p.bgSurface,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => vm.playVerse(v.verseNumber),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: playing ? p.brandPrimary : p.borderSubtle, width: playing ? 2 : 1),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        AyahRosette(
                          label: formatNum(v.verseNumber),
                          strokeColor: p.brandAccent,
                          fillColor: p.bgCanvas,
                          textColor: p.brandAccent,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            stripTrailingMarkerForDisplay(v.textUthmani),
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontFamily: fontFamily,
                              fontSize: 21 * vm.fontScale,
                              height: 1.9,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildStepRecall() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: p.bgElevated, borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _fullHide = false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: !_fullHide ? p.bgSurface : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Text('فراغات تفاعلية (اضغط للكشف)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: !_fullHide ? swatch.text : p.textMuted)),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _fullHide = true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: _fullHide ? p.bgSurface : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Text('إخفاء كامل للآية', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _fullHide ? swatch.text : p.textMuted)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'عدد الكشوفات في هذه الجلسة: ${formatNum(_sessionPeeks)}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: p.textMuted, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        for (final v in _branchVerses)
          Builder(builder: (context) {
            final clean = stripTrailingMarkerForDisplay(v.textUthmani);
            final revealedSet = _revealedBlanks[v.verseNumber] ?? <int>{};
            final tokens = buildClozeTokens(clean);
            final isFullRevealed = _revealedFullVerses.contains(v.verseNumber);

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: swatch.fill,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: swatch.stroke.withValues(alpha: 0.65), width: 1.3),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      AyahRosette(
                        label: formatNum(v.verseNumber),
                        strokeColor: p.brandAccent,
                        fillColor: p.bgSurface,
                        textColor: p.brandAccent,
                        size: 26,
                      ),
                      if (!_fullHide)
                        Text(
                          '${formatNum(revealedSet.length)}/${formatNum(tokens.where((t) => t.isBlank).length)} كلمة',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.textMuted),
                        ),
                      const Spacer(),
                      Builder(builder: (_) {
                        final allBlanks = tokens.where((t) => t.isBlank).map((t) => t.blankIndex).toSet();
                        final fullyShown = _fullHide
                            ? isFullRevealed
                            : (allBlanks.isNotEmpty && revealedSet.length >= allBlanks.length);
                        return TextButton(
                          onPressed: () => setState(() {
                            if (_fullHide) {
                              if (isFullRevealed) {
                                _revealedFullVerses.remove(v.verseNumber);
                              } else {
                                _revealedFullVerses.add(v.verseNumber);
                                _sessionPeeks += 1;
                              }
                            } else {
                              if (fullyShown) {
                                _revealedBlanks[v.verseNumber] = <int>{};
                              } else {
                                _revealedBlanks[v.verseNumber] = allBlanks;
                                _sessionPeeks += 1;
                              }
                            }
                          }),
                          child: Text(
                            fullyShown ? 'إخفاء الكل' : 'إظهار الكل',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: swatch.text),
                          ),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (_fullHide)
                    InkWell(
                      onTap: () => setState(() {
                        if (!isFullRevealed) {
                          _revealedFullVerses.add(v.verseNumber);
                          _sessionPeeks += 1;
                        }
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: isFullRevealed
                            ? Text(
                                clean,
                                textAlign: TextAlign.center,
                                style: TextStyle(fontFamily: fontFamily, fontSize: 21 * vm.fontScale, height: 1.9, color: swatch.text),
                              )
                            : Text(
                                'ردّد الآية ثم اضغط للكشف والتحقق',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.textMuted),
                              ),
                      ),
                    )
                  else
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 8,
                      textDirection: TextDirection.rtl,
                      children: [
                        for (final tok in tokens)
                          if (!tok.isBlank || revealedSet.contains(tok.blankIndex))
                            Text(
                              tok.word,
                              style: TextStyle(
                                fontFamily: fontFamily,
                                fontSize: 21 * vm.fontScale,
                                height: 1.6,
                                color: tok.isBlank ? p.brandPrimary : swatch.text,
                              ),
                            )
                          else
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => setState(() {
                                _revealedBlanks.putIfAbsent(v.verseNumber, () => <int>{}).add(tok.blankIndex);
                                _sessionPeeks += 1;
                              }),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                decoration: BoxDecoration(
                                  color: p.bgSurface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: swatch.stroke, width: 1.4),
                                ),
                                child: Text(
                                  ' ؟ ',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: swatch.stroke),
                                ),
                              ),
                            ),
                      ],
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildStepRabtAndRate() {
    final options = buildRabtOptions(spec: vm.activeSurah, currentBranchIndex: widget.branchIndex);
    final isLastBranch = options.isEmpty;
    final nextBranch = isLastBranch ? null : vm.activeSurah.branches[widget.branchIndex + 1];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!isLastBranch && nextBranch != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'تمرين الربط (Rabt)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: p.brandAccent),
                ),
                const SizedBox(height: 6),
                Text(
                  'ما هو الفرع الذي يلي «${branch.titleAr}» مباشرةً في ترتيب السورة؟',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.textPrimary, height: 1.5),
                ),
                const SizedBox(height: 12),
                for (final opt in options)
                  Builder(builder: (context) {
                    final selected = _selectedRabtBranchId == opt.branchId;
                    final isRight = opt.branchId == nextBranch.branchId;
                    Color border = p.borderSubtle;
                    Color fill = p.bgElevated;
                    if (_rabtChecked && selected && isRight) {
                      border = p.swatch(ThematicColorKey.sageGarden).stroke;
                      fill = p.swatch(ThematicColorKey.sageGarden).fill;
                    } else if (_rabtChecked && selected && !isRight) {
                      border = p.swatch(ThematicColorKey.terracotta).stroke;
                      fill = p.swatch(ThematicColorKey.terracotta).fill;
                    } else if (_rabtChecked && isRight) {
                      border = p.swatch(ThematicColorKey.sageGarden).stroke;
                    }
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: fill,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => setState(() {
                            _selectedRabtBranchId = opt.branchId;
                            _rabtChecked = true;
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: border, width: selected || (_rabtChecked && isRight) ? 2 : 1),
                            ),
                            child: Text(
                              opt.titleAr,
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textPrimary),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                if (_rabtChecked)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      _selectedRabtBranchId == nextBranch.branchId
                          ? 'أحسنت! الربط الذهني بين الفرعين متقن.'
                          : 'الفرع التالي هو: «${nextBranch.titleAr}».',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _selectedRabtBranchId == nextBranch.branchId
                            ? p.swatch(ThematicColorKey.sageGarden).text
                            : p.swatch(ThematicColorKey.amberOchre).text,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ] else
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: swatch.fill,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: swatch.stroke),
            ),
            child: Text(
              'هذا هو الفرع الختامي من ${vm.activeSurah.nameAr}. أحسنت بإتمام تسلسل السورة!',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: swatch.text),
            ),
          ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'كيف كان حفظك لهذا المقطع؟',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: p.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                'تذكير ذكي يعيد لك المراجعة في الوقت الأنسب • الكشوفات: ${formatNum(_sessionPeeks)}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: p.textMuted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final rt in RecallRating.values)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: switch (rt) {
                              RecallRating.again => p.swatch(ThematicColorKey.terracotta).stroke,
                              RecallRating.hard => p.swatch(ThematicColorKey.amberOchre).stroke,
                              RecallRating.good => p.swatch(ThematicColorKey.emeraldEarth).stroke,
                              RecallRating.easy => p.swatch(ThematicColorKey.sageGarden).stroke,
                            },
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => _submitRating(rt),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                ratingLabelAr(rt),
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                switch (rt) {
                                  RecallRating.again => 'اليوم',
                                  RecallRating.hard => 'قريبًا',
                                  RecallRating.good => 'مراجعة قادمة',
                                  RecallRating.easy => 'بعد مدة أطول',
                                },
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 9, color: Colors.white.withValues(alpha: 0.88)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
