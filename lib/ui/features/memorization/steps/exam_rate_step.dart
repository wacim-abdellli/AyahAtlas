import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/quran_models.dart';
import '../../../../domain/use_cases/branch_quiz_engine.dart';
import '../../../../domain/use_cases/fsrs_and_recall.dart';
import '../../../core/theme.dart';
import '../../app_shell/view_models/app_view_model.dart';

/// Step 4 — «اختبر وقيّم» (Focused Question-by-Question Quran Exam + Objective Rating).
/// Every choice registers reliably on first tap: right answers glow green (`sageGarden`),
/// wrong answers are unmistakably marked red (`terracotta`) while revealing the correct
/// answer in green, and an explicit Next button advances cleanly (pinned in the bottom
/// bar too so long ayahs never hide it). Once every question is answered, the evidence-
/// based rating & real next-review schedule unlocks.
class ExamAndRateBranchStep extends StatefulWidget {
  const ExamAndRateBranchStep({
    super.key,
    required this.vm,
    required this.palette,
    required this.branch,
    required this.branchIndex,
    required this.branchVerses,
    required this.swatch,
    required this.recallMetrics,
    required this.onSubmitRating,
    this.onAdvanceStateChanged,
  });

  final AppViewModel vm;
  final AtlasPalette palette;
  final TreeBranch branch;
  final int branchIndex;
  final List<CanonicalVerse> branchVerses;
  final ThematicSwatch swatch;
  final SessionRecallMetrics recallMetrics;
  final void Function(RecallRating rating, double objectiveAccuracy, int hintsUsed) onSubmitRating;
  final void Function(String? label, VoidCallback? onTap)? onAdvanceStateChanged;

  @override
  State<ExamAndRateBranchStep> createState() => _ExamAndRateBranchStepState();
}

class _ExamAndRateBranchStepState extends State<ExamAndRateBranchStep> {
  late final List<BranchExamQuestion> _questions = buildBranchExam(
    spec: widget.vm.activeSurah,
    branchIndex: widget.branchIndex,
    branchVerses: widget.branchVerses,
    allSurahVerses: widget.vm.verses,
    isWarsh: widget.vm.isWarsh,
  );
  final Map<String, String> _answers = {};
  int _cursor = 0;
  bool _showRating = false;

  AtlasPalette get p => widget.palette;
  ThematicSwatch get swatch => widget.swatch;

  int get _examCorrect =>
      _questions.where((q) => _answers[q.id] == q.correctChoiceId).length;

  int get _examWrong =>
      _questions.where((q) {
        final a = _answers[q.id];
        return a != null && a != q.correctChoiceId;
      }).length;

  bool get _allAnswered => _questions.isEmpty || _answers.length >= _questions.length;

  @override
  void initState() {
    super.initState();
    if (_questions.isEmpty) {
      _showRating = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncBottomAction());
  }

  void _syncBottomAction() {
    if (!mounted) return;
    if (_showRating || _questions.isEmpty) {
      widget.onAdvanceStateChanged?.call(null, null);
      return;
    }
    final current = _questions[_cursor];
    final answeredCurrent = _answers.containsKey(current.id);
    if (!answeredCurrent) {
      widget.onAdvanceStateChanged?.call(null, null);
      return;
    }
    final isLast = _cursor + 1 >= _questions.length;
    final label = (isLast && _allAnswered)
        ? 'عرض تقييم الحفظ'
        : 'السؤال التالي (${formatNum(mathClampNext(_cursor + 1, _questions.length))}/${formatNum(_questions.length)})';
    widget.onAdvanceStateChanged?.call(label, _advance);
  }

  int mathClampNext(int nextIdx, int total) => (nextIdx + 1).clamp(1, total);

  void _selectChoice(BranchExamQuestion q, QuizChoice ch) {
    if (_answers.containsKey(q.id)) return;
    final isRight = ch.id == q.correctChoiceId;
    if (isRight) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.mediumImpact();
    }
    setState(() {
      _answers[q.id] = ch.id;
    });
    _syncBottomAction();
  }

  void _advance() {
    if (!mounted) return;
    if (_cursor + 1 < _questions.length) {
      setState(() => _cursor += 1);
      _syncBottomAction();
    } else if (_allAnswered) {
      setState(() => _showRating = true);
      _syncBottomAction();
    }
  }

  void _jumpToQuestion(int idx) {
    if (idx < 0 || idx >= _questions.length) return;
    final canVisit = idx <= _cursor || _answers.containsKey(_questions[idx].id) || _allAnswered;
    if (!canVisit) return;
    setState(() {
      _showRating = false;
      _cursor = idx;
    });
    _syncBottomAction();
  }

  @override
  Widget build(BuildContext context) {
    final rec = computeRatingRecommendation(
      recall: widget.recallMetrics,
      examCorrect: _examCorrect,
      examTotal: _questions.length,
      currentCard: widget.vm.fsrsCardForBranch(widget.branch),
      now: DateTime.now(),
    );
    final greenSw = p.swatch(ThematicColorKey.sageGarden);
    final redSw = p.swatch(ThematicColorKey.terracotta);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Score & progress stepper header
        if (_questions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.borderSubtle),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.quiz_outlined, size: 18, color: p.brandAccent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _showRating
                            ? 'ملخّص الاختبار (${formatNum(_examCorrect)}/${formatNum(_questions.length)})'
                            : 'السؤال ${formatNum(_cursor + 1)} من ${formatNum(_questions.length)}',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: p.textPrimary),
                      ),
                    ),
                    Text(
                      'صواب ${formatNum(_examCorrect)}',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: greenSw.stroke),
                    ),
                    if (_examWrong > 0) ...[
                      const SizedBox(width: 8),
                      Text(
                        'خطأ ${formatNum(_examWrong)}',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: redSw.stroke),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (var i = 0; i < _questions.length; i++) ...[
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _jumpToQuestion(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            height: (!_showRating && i == _cursor) ? 8 : 6,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: _dotColor(i, greenSw.stroke, redSw.stroke),
                            ),
                          ),
                        ),
                      ),
                      if (i < _questions.length - 1) const SizedBox(width: 6),
                    ],
                  ],
                ),
              ],
            ),
          ),

        // Focused Question View OR Unlocked Rating View
        if (!_showRating && _questions.isNotEmpty) ...[
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: KeyedSubtree(
              key: ValueKey('exam_q_${_questions[_cursor].id}'),
              child: _buildQuestionCard(_questions[_cursor], _cursor),
            ),
          ),
        ] else ...[
          // Review strip if there were any missed questions
          if (_questions.isNotEmpty && _examWrong > 0)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: redSw.fill.withValues(alpha: p.isDark ? 0.25 : 0.7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: redSw.stroke.withValues(alpha: 0.6)),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline_rounded, color: redSw.stroke, size: 19),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'أخطأت في ${formatNum(_examWrong)} من ${formatNum(_questions.length)} — يمكنك مراجعة إجاباتك من الشريط أعلاه.',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.textPrimary),
                    ),
                  ),
                ],
              ),
            ),

          // Evidence-Based Smart Rating Card (unlocked strictly after ALL exam questions)
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: p.brandAccent.withValues(alpha: 0.72),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.auto_awesome_rounded, size: 17, color: p.brandAccent),
                    const SizedBox(width: 6),
                    Text(
                      'توصية ذكية مبنية على أدائك',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: p.textPrimary),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  rec.reasonAr,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: p.textSecondary, height: 1.4),
                ),
                const SizedBox(height: 12),

                // 1-Tap Recommended Primary Button
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.brandPrimary,
                    foregroundColor: p.brandPrimaryText,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => widget.onSubmitRating(
                    rec.recommended,
                    rec.combinedScore,
                    widget.recallMetrics.hintsUsed,
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 19),
                  label: Text(
                    'اعتماد «${ratingLabelAr(rec.recommended)}» (${formatIntervalDaysAr(rec.intervalDaysByRating[rec.recommended]!)})',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'أو اختر تقييمك يدويًا مع موعد المراجعة الفعلي:',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: p.textMuted),
                ),
                const SizedBox(height: 8),

                // 4 Transparent Rating Options with REAL FSRS Intervals & Clear Rubrics
                for (final rt in RecallRating.values)
                  _ratingOptionTile(
                    rating: rt,
                    intervalDays: rec.intervalDaysByRating[rt]!,
                    isRecommended: rt == rec.recommended,
                    onTap: () => widget.onSubmitRating(
                      rt,
                      rec.combinedScore,
                      widget.recallMetrics.hintsUsed,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Color _dotColor(int index, Color green, Color red) {
    final q = _questions[index];
    final ans = _answers[q.id];
    if (ans != null) {
      return ans == q.correctChoiceId ? green : red;
    }
    if (!_showRating && index == _cursor) return p.brandAccent;
    return p.bgElevated;
  }

  Widget _buildQuestionCard(BranchExamQuestion q, int idx) {
    final chosen = _answers[q.id];
    final answered = chosen != null;
    final isCorrect = chosen == q.correctChoiceId;
    final greenSw = p.swatch(ThematicColorKey.sageGarden);
    final redSw = p.swatch(ThematicColorKey.terracotta);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: p.bgSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: !answered
              ? p.borderSubtle
              : (isCorrect ? greenSw.stroke : redSw.stroke),
          width: answered ? 1.6 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: swatch.fill,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${formatNum(idx + 1)}. ${q.badgeAr}',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: swatch.text),
                ),
              ),
              const Spacer(),
              if (answered)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: (isCorrect ? greenSw.stroke : redSw.stroke).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                        size: 15,
                        color: isCorrect ? greenSw.stroke : redSw.stroke,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isCorrect ? 'إجابة صحيحة' : 'إجابة خاطئة',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: isCorrect ? greenSw.stroke : redSw.stroke,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            q.promptAr,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textPrimary, height: 1.45),
          ),
          if (q.highlightedQuranText != null) ...[
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: p.bgElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.borderSubtle),
              ),
              child: Text(
                q.highlightedQuranText!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: widget.vm.riwaya.fontFamily,
                  fontSize: 20 * widget.vm.fontScale,
                  height: 1.75,
                  color: p.textPrimary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          for (final ch in q.choices)
            Builder(builder: (_) {
              final sel = chosen == ch.id;
              final right = ch.id == q.correctChoiceId;
              Color bg = p.bgElevated;
              Color border = p.borderSubtle;
              IconData? trailingIcon;
              Color? trailingColor;
              if (answered && right) {
                bg = greenSw.fill;
                border = greenSw.stroke;
                trailingIcon = Icons.check_circle_rounded;
                trailingColor = greenSw.stroke;
              } else if (answered && sel && !right) {
                bg = redSw.fill;
                border = redSw.stroke;
                trailingIcon = Icons.cancel_rounded;
                trailingColor = redSw.stroke;
              }
              return Container(
                margin: const EdgeInsets.only(bottom: 7),
                child: Material(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: answered ? null : () => _selectChoice(q, ch),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: border,
                          width: answered && (right || sel) ? 1.8 : 0.8,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              ch.label,
                              textAlign: q.useQuranFontForChoices ? TextAlign.center : TextAlign.right,
                              style: q.useQuranFontForChoices
                                  ? TextStyle(
                                      fontFamily: widget.vm.riwaya.fontFamily,
                                      fontSize: 18.5,
                                      height: 1.65,
                                      color: p.textPrimary,
                                    )
                                  : TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: p.textPrimary,
                                    ),
                            ),
                          ),
                          if (trailingIcon != null) ...[
                            const SizedBox(width: 8),
                            Icon(trailingIcon, size: 20, color: trailingColor),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          if (answered) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: (isCorrect ? greenSw.fill : redSw.fill).withValues(alpha: p.isDark ? 0.25 : 0.65),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: (isCorrect ? greenSw.stroke : redSw.stroke).withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                q.explanationAr,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  height: 1.45,
                  color: isCorrect ? greenSw.text : redSw.text,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _ratingOptionTile({
    required RecallRating rating,
    required int intervalDays,
    required bool isRecommended,
    required VoidCallback onTap,
  }) {
    final accent = switch (rating) {
      RecallRating.again => p.swatch(ThematicColorKey.terracotta).stroke,
      RecallRating.hard => p.swatch(ThematicColorKey.amberOchre).stroke,
      RecallRating.good => p.swatch(ThematicColorKey.emeraldEarth).stroke,
      RecallRating.easy => p.swatch(ThematicColorKey.sageGarden).stroke,
    };
    final rubric = switch (rating) {
      RecallRating.again => 'تردّد متكرر أو أخطاء في أكثر من آية',
      RecallRating.hard => 'احتجت تلميحًا أو إعادة آية أو آيتين',
      RecallRating.good => 'تلاوة سلسة مع خطأ بسيط أو دونه',
      RecallRating.easy => 'إتقان راسخ بلا تلميحات وترابط كامل',
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: isRecommended ? accent.withValues(alpha: p.isDark ? 0.16 : 0.10) : p.bgElevated,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isRecommended ? accent : p.borderSubtle,
                width: isRecommended ? 1.5 : 0.8,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            ratingLabelAr(rating),
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                          ),
                          if (isRecommended) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'مقترح',
                                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.white),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        rubric,
                        style: TextStyle(fontSize: 10.5, color: p.textMuted),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatIntervalDaysAr(intervalDays),
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: accent),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
