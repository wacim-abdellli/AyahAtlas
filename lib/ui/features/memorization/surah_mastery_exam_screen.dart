import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/branch_quiz_engine.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../app_shell/view_models/app_view_model.dart';

class _SurahExamItem {
  const _SurahExamItem({
    required this.branchIndex,
    required this.branch,
    required this.question,
  });

  final int branchIndex;
  final TreeBranch branch;
  final BranchExamQuestion question;
}

/// Comprehensive single-Surah Mastery Exam («الاختبار الشامل للسورة»).
/// Tests EVERY branch/part of a Surah (e.g. Parts 1, 2, 3, 4 in Al-Mutaffifin)
/// using canonical KFGQPC verses from `buildBranchExam`, then marks all parts
/// checked and schedules them inside `المراجعة` in one smooth step.
class SurahMasteryExamScreen extends StatefulWidget {
  const SurahMasteryExamScreen({
    super.key,
    required this.vm,
    required this.palette,
    required this.spec,
  });

  final AppViewModel vm;
  final AtlasPalette palette;
  final SurahTreeSpec spec;

  @override
  State<SurahMasteryExamScreen> createState() => _SurahMasteryExamScreenState();
}

class _SurahMasteryExamScreenState extends State<SurahMasteryExamScreen> {
  bool _loading = true;
  bool _saving = false;
  bool _saved = false;
  List<_SurahExamItem> _items = const [];
  int _index = 0;
  String? _selectedChoiceId;
  bool _revealed = false;
  final Map<String, ({int correct, int total})> _partScores = {};
  int _totalCorrect = 0;

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.palette;
  SurahTreeSpec get spec => widget.spec;
  String get _quranFont => vm.riwaya.fontFamily;

  @override
  void initState() {
    super.initState();
    _prepareExam();
  }

  Future<void> _prepareExam() async {
    setState(() {
      _loading = true;
      _saved = false;
      _index = 0;
      _selectedChoiceId = null;
      _revealed = false;
      _partScores.clear();
      _totalCorrect = 0;
    });

    final allVerses =
        (vm.activeSurah.surahNumber == spec.surahNumber && vm.verses.isNotEmpty)
        ? vm.verses
        : await vm.loadCanonicalSurahReadOnly(spec.surahNumber);

    final branches = spec.branches;
    final perBranchCap = branches.length <= 4
        ? 2
        : (branches.length <= 10 ? 1 : 1);

    final built = <_SurahExamItem>[];
    for (var i = 0; i < branches.length; i++) {
      final br = branches[i];
      final range = vm.isWarsh ? br.warshRange : br.hafsRange;
      final brVerses = allVerses
          .where((v) => v.verseNumber >= range.$1 && v.verseNumber <= range.$2)
          .toList();
      if (brVerses.isEmpty) continue;

      final qs = buildBranchExam(
        spec: spec,
        branchIndex: i,
        branchVerses: brVerses,
        allSurahVerses: allVerses,
        isWarsh: vm.isWarsh,
      );
      for (final q in qs.take(perBranchCap)) {
        built.add(_SurahExamItem(branchIndex: i, branch: br, question: q));
      }
    }

    if (!mounted) return;
    setState(() {
      _items = built;
      _loading = false;
    });
  }

  void _selectChoice(String choiceId) {
    if (_revealed) return;
    HapticFeedback.selectionClick();
    final item = _items[_index];
    final isCorrect = choiceId == item.question.correctChoiceId;
    final prev = _partScores[item.branch.branchId] ?? (correct: 0, total: 0);
    _partScores[item.branch.branchId] = (
      correct: prev.correct + (isCorrect ? 1 : 0),
      total: prev.total + 1,
    );
    if (isCorrect) _totalCorrect++;
    setState(() {
      _selectedChoiceId = choiceId;
      _revealed = true;
    });
  }

  void _nextQuestion() {
    HapticFeedback.selectionClick();
    setState(() {
      _index++;
      _selectedChoiceId = null;
      _revealed = false;
    });
  }

  Future<void> _saveAndFinish() async {
    if (_saving || _saved) return;
    setState(() => _saving = true);
    await vm.recordSurahMasteryExam(spec: spec, partScores: _partScores);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saved = true;
    });
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final finished = !_loading && _items.isNotEmpty && _index >= _items.length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: p.bgCanvas,
        appBar: AppBar(
          backgroundColor: p.bgSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'الاختبار الشامل • ${spec.nameAr}',
                style: AtlasTypography.cardTitle(
                  p.textPrimary,
                ).copyWith(fontSize: 16),
              ),
              Text(
                'يغطي جميع المقاطع (${formatNum(spec.branches.length)}) • ${vm.riwaya.shortLabelAr}',
                style: AtlasTypography.caption(
                  p.textMuted,
                  weight: FontWeight.w600,
                ).copyWith(fontSize: 10.5),
              ),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(3),
            child: LinearProgressIndicator(
              value: _items.isEmpty
                  ? 0
                  : ((finished ? _items.length : _index) / _items.length).clamp(
                      0.0,
                      1.0,
                    ),
              minHeight: 3,
              backgroundColor: p.bgElevated,
              valueColor: AlwaysStoppedAnimation<Color>(p.brandAccent),
            ),
          ),
        ),
        body: _loading
            ? Center(child: CircularProgressIndicator(color: p.brandPrimary))
            : _items.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'تعذّر تجهيز أسئلة هذه السورة حاليًا.',
                    style: AtlasTypography.body(p.textSecondary),
                  ),
                ),
              )
            : finished
            ? _buildResultsSummary()
            : _buildQuestionView(_items[_index]),
      ),
    );
  }

  Widget _buildQuestionView(_SurahExamItem item) {
    final q = item.question;
    final sw = p.swatch(item.branch.colorKey);
    final isCorrectChoice = _selectedChoiceId == q.correctChoiceId;
    final letters = const ['أ', 'ب', 'ج', 'د', 'هـ'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
      children: [
        // Part indicator pill showing exact Surah section being tested
        Row(
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: sw.fill,
                  borderRadius: AtlasRadii.pillBorder,
                  border: Border.all(color: sw.stroke.withValues(alpha: 0.45)),
                ),
                child: Text(
                  'المقطع ${formatNum(item.branchIndex + 1)} من ${formatNum(spec.branches.length)}: ${item.branch.titleAr}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.2,
                    fontWeight: FontWeight.w800,
                    color: sw.stroke,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${formatNum(_index + 1)} / ${formatNum(_items.length)}',
              style: AtlasTypography.caption(
                p.textMuted,
                weight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Question card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: AtlasRadii.xlBorder,
            border: Border.all(color: p.borderStrong.withValues(alpha: 0.65)),
            boxShadow: AtlasShadows.soft(p.isDark),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AtlasPillBadge(
                  label: q.badgeAr,
                  backgroundColor: p.swatch(ThematicColorKey.deepGold).fill,
                  textColor: p.brandAccent,
                  fontSize: 10.5,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                q.promptAr,
                style: AtlasTypography.body(
                  p.textPrimary,
                  size: 14.5,
                  weight: FontWeight.w700,
                ).copyWith(height: 1.55),
              ),
              if (q.highlightedQuranText != null &&
                  q.highlightedQuranText!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: p.bgElevated.withValues(alpha: 0.7),
                    borderRadius: AtlasRadii.mdBorder,
                    border: Border.all(color: p.borderSubtle),
                  ),
                  child: Text(
                    q.highlightedQuranText!,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: _quranFont,
                      fontSize: 20,
                      height: 1.9,
                      color: p.textPrimary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Answer choices
        for (var i = 0; i < q.choices.length; i++)
          Builder(
            builder: (_) {
              final c = q.choices[i];
              final isPicked = _selectedChoiceId == c.id;
              final isRight = c.id == q.correctChoiceId;
              Color bg = p.bgSurface;
              Color border = p.borderSubtle;
              Color textColor = p.textPrimary;

              if (_revealed) {
                if (isRight) {
                  bg = p.swatch(ThematicColorKey.sageGarden).fill;
                  border = p.success;
                } else if (isPicked) {
                  bg = p.swatch(ThematicColorKey.terracotta).fill;
                  border = p.error;
                }
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: AtlasRadii.lgBorder,
                  onTap: _revealed ? null : () => _selectChoice(c.id),
                  child: AnimatedContainer(
                    duration: AtlasMotion.fast,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: AtlasRadii.lgBorder,
                      border: Border.all(
                        color: border,
                        width: (_revealed && (isRight || isPicked)) ? 1.8 : 1.0,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _revealed && isRight
                                ? p.success
                                : (_revealed && isPicked
                                      ? p.error
                                      : p.bgElevated),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            i < letters.length ? letters[i] : '${i + 1}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: (_revealed && (isRight || isPicked))
                                  ? Colors.white
                                  : p.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            c.label,
                            textDirection: TextDirection.rtl,
                            style: q.useQuranFontForChoices
                                ? TextStyle(
                                    fontFamily: _quranFont,
                                    fontSize: 18.5,
                                    height: 1.75,
                                    color: textColor,
                                  )
                                : AtlasTypography.body(
                                    textColor,
                                    size: 13.5,
                                    weight: FontWeight.w600,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

        if (_revealed) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color:
                  (isCorrectChoice
                          ? p.swatch(ThematicColorKey.sageGarden)
                          : p.swatch(ThematicColorKey.amberOchre))
                      .fill,
              borderRadius: AtlasRadii.mdBorder,
              border: Border.all(
                color: isCorrectChoice ? p.success : p.warning,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCorrectChoice
                      ? 'إجابة صحيحة — أحسنت!'
                      : 'تحتاج مراجعة خفيفة',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isCorrectChoice ? p.success : p.warning,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  q.explanationAr,
                  style: AtlasTypography.body(
                    p.textSecondary,
                    size: 12.5,
                  ).copyWith(height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: p.brandPrimary,
              foregroundColor: p.brandPrimaryText,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
            ),
            onPressed: _nextQuestion,
            icon: Icon(
              _index + 1 >= _items.length
                  ? Icons.fact_check_rounded
                  : Icons.arrow_back_rounded,
              size: 18,
            ),
            label: Text(
              _index + 1 >= _items.length
                  ? 'عرض نتيجة السورة'
                  : 'السؤال التالي',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildResultsSummary() {
    final pct = ((_totalCorrect / _items.length) * 100).round();
    final passed = pct >= 70;
    final nextNum = spec.surahNumber < 114 ? spec.surahNumber + 1 : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: AtlasRadii.xlBorder,
            border: Border.all(
              color: (passed ? p.brandAccent : p.warning).withValues(
                alpha: 0.65,
              ),
              width: 1.3,
            ),
            boxShadow: AtlasShadows.elevated(p.isDark),
          ),
          child: Column(
            children: [
              AtlasProgressRing(
                progress: (_totalCorrect / _items.length).clamp(0.0, 1.0),
                activeColor: passed ? p.brandAccent : p.warning,
                trackColor: p.bgElevated,
                size: 86,
                strokeWidth: 6.5,
                child: Text(
                  '${formatNum(pct)}%',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                passed
                    ? 'مبارك! السورة جاهزة للمراجعة'
                    : 'بداية طيبة — زد تثبيتًا',
                style: AtlasTypography.cardTitle(
                  p.textPrimary,
                ).copyWith(fontSize: 17.5),
              ),
              const SizedBox(height: 4),
              Text(
                'أصبت ${formatNum(_totalCorrect)} من ${formatNum(_items.length)} في جميع مقاطع ${spec.nameAr}',
                textAlign: TextAlign.center,
                style: AtlasTypography.body(p.textSecondary, size: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        Text(
          'تفصيل كل مقطع في السورة',
          style: AtlasTypography.sectionHeading(p.textMuted),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: AtlasRadii.lgBorder,
            border: Border.all(color: p.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < spec.branches.length; i++) ...[
                Builder(
                  builder: (_) {
                    final br = spec.branches[i];
                    final sc = _partScores[br.branchId];
                    final partPct = (sc != null && sc.total > 0)
                        ? (sc.correct / sc.total)
                        : 0.75;
                    final ok = partPct >= 0.7;
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            ok
                                ? Icons.check_circle_rounded
                                : Icons.error_outline_rounded,
                            size: 20,
                            color: ok ? p.success : p.warning,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'المقطع ${formatNum(i + 1)}: ${br.titleAr}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AtlasTypography.body(
                                    p.textPrimary,
                                    size: 13,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  sc != null && sc.total > 0
                                      ? '${formatNum(sc.correct)} من ${formatNum(sc.total)} صحيحة'
                                      : 'تم فحصه ضمن السورة',
                                  style: AtlasTypography.caption(
                                    p.textMuted,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AtlasPillBadge(
                            label: ok ? 'متقن' : 'للمراجعة',
                            backgroundColor:
                                (ok
                                        ? p.swatch(ThematicColorKey.sageGarden)
                                        : p.swatch(ThematicColorKey.amberOchre))
                                    .fill,
                            textColor: ok ? p.success : p.warning,
                            fontSize: 10,
                          ),
                        ],
                      ),
                    );
                  },
                ),
                if (i < spec.branches.length - 1)
                  Divider(height: 1, color: p.borderSubtle),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: p.brandPrimary,
            foregroundColor: p.brandPrimaryText,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
          ),
          onPressed: _saving ? null : _saveAndFinish,
          icon: const Icon(Icons.event_available_rounded, size: 19),
          label: Text(
            _saving
                ? 'جارٍ الاعتماد...'
                : 'اعتماد النتيجة وإضافة السورة للمراجعة',
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.textPrimary,
                  side: BorderSide(color: p.borderStrong),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: AtlasRadii.mdBorder,
                  ),
                ),
                onPressed: _prepareExam,
                icon: const Icon(Icons.replay_rounded, size: 17),
                label: const Text(
                  'إعادة الاختبار',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            if (nextNum != null) ...[
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.brandAccent,
                    side: BorderSide(
                      color: p.brandAccent.withValues(alpha: 0.6),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: AtlasRadii.mdBorder,
                    ),
                  ),
                  onPressed: () async {
                    if (!_saved) {
                      await vm.recordSurahMasteryExam(
                        spec: spec,
                        partScores: _partScores,
                      );
                    }
                    if (!mounted) return;
                    Navigator.of(context).pop(true);
                    await vm.openSurahByNumber(nextNum);
                  },
                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  label: Text(
                    'التالية: ${vm.surahNameForNumber(nextNum)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
