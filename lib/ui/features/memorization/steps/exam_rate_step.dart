import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/quran_models.dart';
import '../../../../domain/use_cases/branch_quiz_engine.dart';
import '../../../../domain/use_cases/fsrs_and_recall.dart';
import '../../../core/theme.dart';
import '../../app_shell/view_models/app_view_model.dart';

/// Step 4 — «اختبر وقيّم» (4-Question Canonical Quran Exam + Objective Rating).
/// Replaces the old single branch-title question and arbitrary rating buttons
/// with real verse sequencing, completion, Gharib/relation, Rabt, and exact
/// real FSRS next-review interval previews (`غدًا`, `بعد 4 أيام`, etc.).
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
  });

  final AppViewModel vm;
  final AtlasPalette palette;
  final TreeBranch branch;
  final int branchIndex;
  final List<CanonicalVerse> branchVerses;
  final ThematicSwatch swatch;
  final SessionRecallMetrics recallMetrics;
  final void Function(RecallRating rating, double objectiveAccuracy, int hintsUsed) onSubmitRating;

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

  AtlasPalette get p => widget.palette;
  ThematicSwatch get swatch => widget.swatch;

  int get _examCorrect =>
      _questions.where((q) => _answers[q.id] == q.correctChoiceId).length;

  @override
  Widget build(BuildContext context) {
    final rec = computeRatingRecommendation(
      recall: widget.recallMetrics,
      examCorrect: _examCorrect,
      examTotal: _questions.length,
      currentCard: widget.vm.fsrsCardForBranch(widget.branch),
      now: DateTime.now(),
    );
    final allAnswered = _questions.isEmpty || _answers.length >= _questions.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Score header ribbon
        if (_questions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.borderSubtle),
            ),
            child: Row(
              children: [
                Icon(Icons.quiz_outlined, size: 18, color: p.brandAccent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'اختبار السورة والآيات (${formatNum(_answers.length)}/${formatNum(_questions.length)})',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: p.textPrimary),
                  ),
                ),
                Text(
                  'صواب: ${formatNum(_examCorrect)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: p.swatch(ThematicColorKey.sageGarden).text,
                  ),
                ),
              ],
            ),
          ),

        // Multi-Question Canonical Quran Exam
        for (var qi = 0; qi < _questions.length; qi++) _buildQuestionCard(_questions[qi], qi),

        // Evidence-Based Smart Rating Card (unlocked strictly after ALL exam questions!)
        if (!allAnswered)
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.borderSubtle),
            ),
            child: Column(
              children: [
                Icon(Icons.lock_outline_rounded, size: 26, color: p.brandAccent),
                const SizedBox(height: 6),
                Text(
                  'أجب على جميع أسئلة الاختبار (${formatNum(_answers.length)}/${formatNum(_questions.length)})',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                ),
                const SizedBox(height: 3),
                Text(
                  'ليظهر لك تقييم قوة الحفظ وموعد المراجعة الذكية الدقيق.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: p.textMuted),
                ),
              ],
            ),
          )
        else
        Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: allAnswered ? p.brandAccent.withValues(alpha: 0.72) : p.borderSubtle,
              width: allAnswered ? 1.5 : 1,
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
    );
  }

  Widget _buildQuestionCard(BranchExamQuestion q, int idx) {
    final chosen = _answers[q.id];
    final answered = chosen != null;
    final isCorrect = chosen == q.correctChoiceId;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.bgSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: !answered
              ? p.borderSubtle
              : (isCorrect
                  ? p.swatch(ThematicColorKey.sageGarden).stroke
                  : p.swatch(ThematicColorKey.amberOchre).stroke),
          width: answered ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
                Icon(
                  isCorrect ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                  size: 18,
                  color: isCorrect
                      ? p.swatch(ThematicColorKey.sageGarden).stroke
                      : p.swatch(ThematicColorKey.amberOchre).stroke,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            q.promptAr,
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.textPrimary, height: 1.45),
          ),
          if (q.highlightedQuranText != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: p.bgElevated,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                q.highlightedQuranText!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: widget.vm.riwaya.fontFamily,
                  fontSize: 19.5 * widget.vm.fontScale,
                  height: 1.75,
                  color: p.textPrimary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          for (final ch in q.choices)
            Builder(builder: (_) {
              final sel = chosen == ch.id;
              final right = ch.id == q.correctChoiceId;
              Color bg = p.bgElevated;
              Color border = Colors.transparent;
              if (answered && right) {
                bg = p.swatch(ThematicColorKey.sageGarden).fill;
                border = p.swatch(ThematicColorKey.sageGarden).stroke;
              } else if (answered && sel && !right) {
                bg = p.swatch(ThematicColorKey.terracotta).fill;
                border = p.swatch(ThematicColorKey.terracotta).stroke;
              }
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      if (answered) return;
                      HapticFeedback.selectionClick();
                      setState(() => _answers[q.id] = ch.id);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: border, width: answered && (right || sel) ? 1.6 : 0),
                      ),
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
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          if (answered)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                q.explanationAr,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isCorrect
                      ? p.swatch(ThematicColorKey.sageGarden).text
                      : p.swatch(ThematicColorKey.amberOchre).text,
                ),
              ),
            ),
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
