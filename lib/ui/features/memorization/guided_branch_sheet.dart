import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/branch_quiz_engine.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../app_shell/view_models/app_view_model.dart';
import 'steps/exam_rate_step.dart';
import 'steps/listen_step.dart';
import 'steps/recall_step.dart';
import 'steps/understand_step.dart';

/// V8 Guided Hifz & Testing Studio for one Surah tree branch:
/// 1) Understand (story arc + V7 relation flow + all-verse Tafsir + Gharib)
/// 2) Listen (focus sanctuary + spotlight dimming + real Play/Pause/Stop + beads)
/// 3) Recall (zero-fatigue single-ayah deck: Smart Fill / Quick Hook / Free Recite)
/// 4) Exam & Rate (4-question canonical Quran exam + objective rating w/ real FSRS days)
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
  int _oralReps = 0;
  bool _step3Completed = false;
  SessionRecallMetrics _recallMetrics = const SessionRecallMetrics();
  String? _step3AdvanceLabel;
  VoidCallback? _step3AdvanceAction;
  String? _step4AdvanceLabel;
  VoidCallback? _step4AdvanceAction;
  final ScrollController _scrollCtrl = ScrollController();

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.palette;
  TreeBranch get branch => vm.activeSurah.branches[widget.branchIndex];
  ThematicSwatch get swatch => p.swatch(branch.colorKey);

  List<CanonicalVerse> get _branchVerses {
    final range = vm.isWarsh ? branch.warshRange : branch.hafsRange;
    return vm.verses
        .where((v) => v.verseNumber >= range.$1 && v.verseNumber <= range.$2)
        .toList()
      ..sort((a, b) => a.verseNumber.compareTo(b.verseNumber));
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _goToStep(int next) {
    final target = next.clamp(0, 3);
    if (target == 3 && !_step3Completed) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 2200),
          backgroundColor: p.isDark ? const Color(0xFFEDEDED) : const Color(0xFF2B1E17),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Text(
            'أكمل أسئلة الاسترجاع أولًا للانتقال إلى الاختبار والتقييم.',
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: p.isDark ? const Color(0xFF000000) : Colors.white,
            ),
          ),
        ),
      );
      return;
    }
    if (_step == target) return;
    setState(() {
      _step = target;
      if (_step != 2) {
        _step3AdvanceLabel = null;
        _step3AdvanceAction = null;
      }
      if (_step != 3) {
        _step4AdvanceLabel = null;
        _step4AdvanceAction = null;
      }
    });
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.jumpTo(0);
    }
  }

  Future<void> _submitRating(
    RecallRating rating,
    double objectiveAccuracy,
    int hintsUsed,
  ) async {
    await vm.rateBranchRecall(
      branch,
      rating,
      objectiveAccuracy: objectiveAccuracy,
      sessionHintsUsed: hintsUsed,
    );
    if (!mounted) return;
    final nextIdx = widget.branchIndex + 1;
    final hasNext = nextIdx < vm.activeSurah.branches.length;
    final days = scheduleNextFsrs(vm.fsrsCardForBranch(branch), rating, DateTime.now()).$2;

    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        backgroundColor: p.isDark ? const Color(0xFFEDEDED) : const Color(0xFF2B1E17),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Text(
          'تم حفظ تقييم «${branch.titleAr}» • المراجعة القادمة ${formatIntervalDaysAr(days)}',
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: p.isDark ? const Color(0xFF000000) : Colors.white,
          ),
        ),
        action: hasNext
            ? SnackBarAction(
                label: 'المقطع التالي',
                textColor: p.isDark ? const Color(0xFF000000) : const Color(0xFFE0C07A),
                onPressed: () {
                  nav.push(
                    MaterialPageRoute<void>(
                      builder: (_) => GuidedBranchSessionScreen(
                        vm: vm,
                        palette: p,
                        branchIndex: nextIdx,
                      ),
                    ),
                  );
                },
              )
            : null,
      ),
    );
    nav.pop();
  }

  Widget _buildInlineAudioBar() {
    final vNum = vm.playingVerse;
    if (vNum == null || _step == 1) return const SizedBox.shrink();
    final isPaused = vm.isAudioPaused;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 6, 14, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: p.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.brandAccent.withValues(alpha: 0.65), width: 1.2),
      ),
      child: Row(
        children: [
          AyahRosette(
            label: formatNum(vNum),
            strokeColor: p.brandAccent,
            fillColor: p.bgCanvas,
            textColor: p.brandAccent,
            size: 26,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              isPaused ? 'تلاوة متوقفة • آية ${formatNum(vNum)}' : 'يتلو الآن • آية ${formatNum(vNum)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.textPrimary),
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
            icon: Icon(isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded, size: 20),
          ),
          const SizedBox(width: 4),
          IconButton.outlined(
            tooltip: 'إيقاف التلاوة',
            style: IconButton.styleFrom(
              foregroundColor: p.swatch(ThematicColorKey.terracotta).stroke,
              side: BorderSide(
                color: p.swatch(ThematicColorKey.terracotta).stroke.withValues(alpha: 0.6),
              ),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: vm.stopAudio,
            icon: const Icon(Icons.stop_rounded, size: 19),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final range = vm.isWarsh ? branch.warshRange : branch.hafsRange;
    final steps = const ['افهم', 'استمع', 'استرجع', 'اختبر وقيّم'];
    final verses = _branchVerses;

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
                      branch.titleAr,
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
                              onTap: () => _goToStep(i),
                              child: Column(
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: i <= _step ? swatch.stroke : p.bgElevated,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${formatNum(i + 1)}. ${steps[i]}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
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
                    child: SingleChildScrollView(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.all(16),
                      child: switch (_step) {
                        0 => UnderstandBranchStep(
                            vm: vm,
                            palette: p,
                            branch: branch,
                            branchIndex: widget.branchIndex,
                            branchVerses: verses,
                            swatch: swatch,
                          ),
                        1 => ListenBranchStep(
                            vm: vm,
                            palette: p,
                            branch: branch,
                            branchVerses: verses,
                            swatch: swatch,
                            oralReps: _oralReps,
                            onTapOralRep: () => setState(
                              () => _oralReps = _oralReps >= 3 ? 0 : _oralReps + 1,
                            ),
                          ),
                        2 => RecallBranchStep(
                            vm: vm,
                            palette: p,
                            branch: branch,
                            branchVerses: verses,
                            swatch: swatch,
                            onMetricsChanged: (m) => _recallMetrics = m,
                            onDeckCompleted: () {
                              if (!mounted) return;
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted) return;
                                setState(() => _step3Completed = true);
                              });
                            },
                            onCompleteToExam: () {
                              if (!_step3Completed) {
                                setState(() => _step3Completed = true);
                              }
                              _goToStep(3);
                            },
                            onCardAdvanceStateChanged: (label, action) {
                              if (!mounted) return;
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted) return;
                                setState(() {
                                  _step3AdvanceLabel = label;
                                  _step3AdvanceAction = action;
                                });
                              });
                            },
                          ),
                        _ => ExamAndRateBranchStep(
                            vm: vm,
                            palette: p,
                            branch: branch,
                            branchIndex: widget.branchIndex,
                            branchVerses: verses,
                            swatch: swatch,
                            recallMetrics: _recallMetrics,
                            onSubmitRating: _submitRating,
                            onAdvanceStateChanged: (label, action) {
                              if (!mounted) return;
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted) return;
                                setState(() {
                                  _step4AdvanceLabel = label;
                                  _step4AdvanceAction = action;
                                });
                              });
                            },
                          ),
                      },
                    ),
                  ),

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
                            onPressed: () => _goToStep(_step - 1),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                              side: BorderSide(color: p.borderSubtle),
                            ),
                            child: Text(
                              'السابق',
                              style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (_step < 3) const SizedBox(width: 10),
                        ],
                        if (_step < 3)
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: (_step == 2 && _step3AdvanceAction != null)
                                    ? p.swatch(ThematicColorKey.sageGarden).stroke
                                    : swatch.stroke,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: p.bgElevated,
                                disabledForegroundColor: p.textMuted,
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: (_step == 2 && _step3AdvanceAction != null)
                                  ? _step3AdvanceAction
                                  : (_step == 2 && !_step3Completed
                                      ? null
                                      : () => _goToStep(_step + 1)),
                              child: Text(
                                (_step == 2 && _step3AdvanceLabel != null)
                                    ? _step3AdvanceLabel!
                                    : (_step == 2 && !_step3Completed
                                        ? 'أجب على سؤال الآية للمتابعة'
                                        : 'التالي: ${steps[_step + 1]}'),
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                              ),
                            ),
                          )
                        else if (_step4AdvanceAction != null && _step4AdvanceLabel != null)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: p.brandPrimary,
                                  foregroundColor: p.brandPrimaryText,
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                ),
                                onPressed: _step4AdvanceAction,
                                child: Text(
                                  _step4AdvanceLabel!,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                          )
                        else
                          Expanded(
                            child: Text(
                              'اختر إجاباتك ثم اعتمد تقييمك أعلاه',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: p.textMuted),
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
}
