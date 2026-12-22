import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/branch_quiz_engine.dart'
    show pickHardVerseDistractors, pickHardWordDistractors;
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../app_shell/view_models/app_view_model.dart';

/// First-class 6-Mode Canonical Quiz Center (100% KFGQPC text, zero hallucination!).
/// Feeds results into SQLite `quiz_results` and surfaces missed ayahs for instant review.
class QuizCenterScreen extends StatelessWidget {
  const QuizCenterScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  void _startQuiz(BuildContext context, QuizMode mode) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ActiveQuizScreen(vm: vm, p: p, mode: mode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final history = vm.quizResults;
        final avg = history.isEmpty
            ? 0
            : ((history.fold<double>(0, (s, q) => s + q.accuracy) / history.length) * 100).round();

        final modes = [
          (QuizMode.cloze, Icons.edit_note_rounded, 'أكمل الكلمة المفقودة من الآية', ThematicColorKey.emeraldEarth),
          (QuizMode.nextAyah, Icons.skip_next_rounded, 'تعرّف على الآية التالية بدقة', ThematicColorKey.slateTeal),
          (QuizMode.thematicLink, Icons.account_tree_outlined, 'اربط الآية بعنوان مقطعها الصحيح', ThematicColorKey.amberOchre),
          (QuizMode.nidaCategory, Icons.campaign_outlined, 'ميّز النداءات: يا بني آدم، المؤمنين...', ThematicColorKey.deepGold),
          (QuizMode.audioRecall, Icons.headphones_rounded, 'استمع للمقطع وحدّد الآية المطابقة', ThematicColorKey.indigo),
          (QuizMode.ayahOrdering, Icons.format_list_numbered_rtl_rounded, 'رتّب آيات المقطع بالتسلسل الصحيح', ThematicColorKey.sageGarden),
        ];

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: p.bgCanvas,
            appBar: AppBar(
              backgroundColor: p.bgSurface,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.arrow_back, color: p.brandPrimary),
              ),
              title: Text('الاختبارات والتثبيت', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.bgSurface,
                    borderRadius: AtlasRadii.lgBorder,
                    border: Border.all(color: p.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      AtlasProgressRing(
                        progress: avg / 100.0,
                        activeColor: p.brandPrimary,
                        trackColor: p.bgElevated,
                        size: 56,
                        strokeWidth: 5,
                        child: Text(
                          '${formatNum(avg)}%',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.brandPrimary),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'السورة الحالية: ${vm.activeSurah.nameAr}',
                              style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 15),
                            ),
                            Text(
                              '${vm.riwaya.shortLabelAr} • ${formatNum(history.length)} اختبار محفوظ محليًا',
                              style: AtlasTypography.caption(p.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text('اختر نوع الاختبار', style: AtlasTypography.sectionHeading(p.textMuted)),
                const SizedBox(height: 10),
                for (final m in modes) ...[
                  AtlasSurfaceCard(
                    palette: p,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    borderRadius: AtlasRadii.md,
                    borderColor: p.swatch(m.$4).stroke.withValues(alpha: 0.45),
                    onTap: () => _startQuiz(context, m.$1),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: p.swatch(m.$4).fill,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(m.$2, color: p.swatch(m.$4).stroke, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.$1.labelAr, style: AtlasTypography.body(p.textPrimary, size: 14.5, weight: FontWeight.w800)),
                              Text(m.$3, style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500)),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: p.textMuted),
                      ],
                    ),
                  ),
                ],
                if (history.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text('آخر النتائج', style: AtlasTypography.sectionHeading(p.textMuted)),
                  const SizedBox(height: 8),
                  for (final r in history.take(5))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(Icons.fact_check_outlined, size: 18, color: p.brandAccent),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${r.mode.labelAr} • سورة ${formatNum(r.surahNumber)}',
                              style: AtlasTypography.body(p.textPrimary, size: 13, weight: FontWeight.w600),
                            ),
                          ),
                          AtlasPillBadge(
                            label: '${formatNum(r.correctCount)}/${formatNum(r.totalQuestions)}',
                            backgroundColor: p.bgElevated,
                            textColor: p.brandPrimary,
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuizQ {
  const _QuizQ({
    required this.verseNum,
    required this.promptTitle,
    required this.promptBody,
    required this.options,
    required this.correctIndex,
    this.isQuranPrompt = true,
  });

  final int verseNum;
  final String promptTitle;
  final String promptBody;
  final List<String> options;
  final int correctIndex;
  final bool isQuranPrompt;
}

class _ActiveQuizScreen extends StatefulWidget {
  const _ActiveQuizScreen({required this.vm, required this.p, required this.mode});
  final AppViewModel vm;
  final AtlasPalette p;
  final QuizMode mode;

  @override
  State<_ActiveQuizScreen> createState() => _ActiveQuizScreenState();
}

class _ActiveQuizScreenState extends State<_ActiveQuizScreen> {
  final math.Random _rng = math.Random();
  final Stopwatch _sw = Stopwatch()..start();
  List<_QuizQ> _questions = [];
  bool _loading = true;
  int _idx = 0;
  int? _picked;
  int _correct = 0;
  final List<int> _missed = [];

  // For ayahOrdering mode
  List<CanonicalVerse> _orderTarget = [];
  List<CanonicalVerse> _orderShuffled = [];
  final List<int> _orderPicked = [];

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  @override
  void initState() {
    super.initState();
    _buildSession();
  }

  Future<void> _buildSession() async {
    var verses = vm.verses;
    if (verses.isEmpty) {
      verses = await vm.loadCanonicalSurahReadOnly(vm.activeSurah.surahNumber);
    }
    final cleanVerses = List<CanonicalVerse>.of(verses)..sort((a, b) => a.verseNumber.compareTo(b.verseNumber));
    final out = <_QuizQ>[];

    if (widget.mode == QuizMode.ayahOrdering && cleanVerses.length >= 3) {
      final span = math.min(5, cleanVerses.length);
      final start = _rng.nextInt(math.max(1, cleanVerses.length - span + 1));
      _orderTarget = cleanVerses.skip(start).take(span).toList();
      _orderShuffled = List.of(_orderTarget)..shuffle(_rng);
      if (mounted) setState(() => _loading = false);
      return;
    }

    final pool = List<CanonicalVerse>.of(cleanVerses)..shuffle(_rng);
    final limit = math.min(7, cleanVerses.length);

    if (widget.mode == QuizMode.cloze) {
      final allWords = cleanVerses
          .expand((v) => stripTrailingMarkerForDisplay(v.textUthmani).split(RegExp(r'\s+')))
          .where((w) => w.length >= 3)
          .toSet()
          .toList();
      for (final v in pool) {
        if (out.length >= limit) break;
        final words = stripTrailingMarkerForDisplay(v.textUthmani).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
        if (words.length < 3) continue;
        // Favor meaningful anchor words (>= 4 chars) over easy particles.
        final contentIndices = [
          for (var i = 1; i < words.length; i++)
            if (words[i].length >= 4) i,
        ];
        final blankI = contentIndices.isNotEmpty
            ? contentIndices[_rng.nextInt(contentIndices.length)]
            : 1 + _rng.nextInt(words.length - 1);
        final ans = words[blankI];
        final masked = [...words]..[blankI] = ' ______ ';
        final dist = pickHardWordDistractors(
          target: ans,
          poolWords: allWords,
          count: 3,
          seed: v.surahNumber * 701 + v.verseNumber * 37 + _rng.nextInt(999),
        );
        final opts = [ans, ...dist]..shuffle(_rng);
        out.add(_QuizQ(
          verseNum: v.verseNumber,
          promptTitle: 'اختر الكلمة الصحيحة لإكمال الآية ${formatNum(v.verseNumber)}:',
          promptBody: masked.join(' '),
          options: opts,
          correctIndex: opts.indexOf(ans),
        ));
      }
    } else if (widget.mode == QuizMode.nextAyah && cleanVerses.length >= 2) {
      for (final v in pool) {
        if (out.length >= limit) break;
        if (v.verseNumber >= cleanVerses.length) continue;
        final next = cleanVerses.firstWhere((x) => x.verseNumber == v.verseNumber + 1);
        final dist = pickHardVerseDistractors(
          target: next,
          poolVerses: cleanVerses,
          excludeVerseNumbers: {v.verseNumber},
          count: 3,
          seed: v.surahNumber * 613 + v.verseNumber * 41 + _rng.nextInt(999),
        ).map((x) => stripTrailingMarkerForDisplay(x.textUthmani)).toList();
        final ansText = stripTrailingMarkerForDisplay(next.textUthmani);
        final opts = [ansText, ...dist]..shuffle(_rng);
        out.add(_QuizQ(
          verseNum: v.verseNumber,
          promptTitle: 'ما الآية التالية بعد الآية ${formatNum(v.verseNumber)}؟',
          promptBody: stripTrailingMarkerForDisplay(v.textUthmani),
          options: opts,
          correctIndex: opts.indexOf(ansText),
        ));
      }
    } else if (widget.mode == QuizMode.thematicLink) {
      final branches = vm.activeSurah.branches;
      for (final v in pool) {
        if (out.length >= limit || branches.length < 2) break;
        final owner = branches.firstWhere(
          (b) {
            final r = vm.isWarsh ? b.warshRange : b.hafsRange;
            return v.verseNumber >= r.$1 && v.verseNumber <= r.$2;
          },
          orElse: () => branches.first,
        );
        final dist = (branches.where((b) => b.branchId != owner.branchId).toList()..shuffle(_rng))
            .take(3)
            .map((b) => b.titleAr)
            .toList();
        final opts = [owner.titleAr, ...dist]..shuffle(_rng);
        out.add(_QuizQ(
          verseNum: v.verseNumber,
          promptTitle: 'إلى أي مقطع موضوعي تنتمي الآية ${formatNum(v.verseNumber)}؟',
          promptBody: stripTrailingMarkerForDisplay(v.textUthmani),
          options: opts,
          correctIndex: opts.indexOf(owner.titleAr),
        ));
      }
    } else if (widget.mode == QuizMode.nidaCategory) {
      for (final v in pool) {
        if (out.length >= limit) break;
        final norm = normalizeArabicForSearch(v.textUthmani);
        final detected = norm.contains('يا بني ادم')
            ? 'نداء بني آدم'
            : norm.contains('يا ايها الذين امنوا')
                ? 'نداء المؤمنين'
                : norm.contains('يا ايها الناس')
                    ? 'نداء الناس'
                    : norm.contains('يا قوم')
                        ? 'نداء الأنبياء لأقوامهم'
                        : (norm.contains('جهنم') || norm.contains('عذاب') || norm.contains('ويل'))
                            ? 'إنذار ووعيد'
                            : (norm.contains('جنات') || norm.contains('للمتقين') || norm.contains('رحم'))
                                ? 'جنة ونعيم ورحمة'
                                : (norm.contains('السموات') || norm.contains('الارض') || norm.contains('خلق'))
                                    ? 'آيات الله في الكون'
                                    : 'حكمة وبيان وتذكير';
        final allCats = [
          'نداء بني آدم',
          'نداء المؤمنين',
          'نداء الناس',
          'إنذار ووعيد',
          'جنة ونعيم ورحمة',
          'آيات الله في الكون',
          'حكمة وبيان وتذكير',
        ];
        final dist = (allCats.where((c) => c != detected).toList()..shuffle(_rng)).take(3).toList();
        final opts = [detected, ...dist]..shuffle(_rng);
        out.add(_QuizQ(
          verseNum: v.verseNumber,
          promptTitle: 'ما التصنيف الأقرب للآية ${formatNum(v.verseNumber)}؟',
          promptBody: stripTrailingMarkerForDisplay(v.textUthmani),
          options: opts,
          correctIndex: opts.indexOf(detected),
        ));
      }
    } else if (widget.mode == QuizMode.audioRecall) {
      for (final v in pool) {
        if (out.length >= limit) break;
        final ansText = stripTrailingMarkerForDisplay(v.textUthmani);
        final dist = (cleanVerses.where((x) => x.verseNumber != v.verseNumber).toList()..shuffle(_rng))
            .take(3)
            .map((x) => stripTrailingMarkerForDisplay(x.textUthmani))
            .toList();
        final opts = [ansText, ...dist]..shuffle(_rng);
        out.add(_QuizQ(
          verseNum: v.verseNumber,
          promptTitle: 'استمع ثم اختر الآية المطابقة:',
          promptBody: 'اضغط زر التشغيل للاستماع إلى المقطع الصوتي',
          options: opts,
          correctIndex: opts.indexOf(ansText),
          isQuranPrompt: false,
        ));
      }
    }

    if (mounted) {
      setState(() {
        _questions = out;
        _loading = false;
      });
    }
  }

  Future<void> _finishQuiz(int correct, int total) async {
    _sw.stop();
    await vm.recordQuizResult(QuizResult(
      id: '${DateTime.now().millisecondsSinceEpoch}-${widget.mode.name}',
      mode: widget.mode,
      editionId: vm.activeEditionId,
      surahNumber: vm.activeSurah.surahNumber,
      correctCount: correct,
      totalQuestions: total,
      missedVerses: List.of(_missed),
      durationSeconds: _sw.elapsed.inSeconds,
      createdAt: DateTime.now(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: p.bgCanvas,
        appBar: AppBar(
          backgroundColor: p.bgSurface,
          elevation: 0,
          leading: IconButton(
            onPressed: () {
              vm.stopAudio();
              Navigator.pop(context);
            },
            icon: Icon(Icons.close, color: p.textPrimary),
          ),
          title: Text(widget.mode.labelAr, style: AtlasTypography.cardTitle(p.textPrimary)),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : widget.mode == QuizMode.ayahOrdering
                ? _buildOrderingBody()
                : _questions.isEmpty
                    ? Center(child: Text('لا تكفي آيات هذه السورة لهذا الاختبار.', style: AtlasTypography.body(p.textMuted)))
                    : _idx >= _questions.length
                        ? _buildSummary(_correct, _questions.length)
                        : _buildQuestionBody(_questions[_idx]),
      ),
    );
  }

  Widget _buildQuestionBody(_QuizQ q) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        LinearProgressIndicator(
          value: (_idx + 1) / _questions.length,
          minHeight: 5,
          borderRadius: AtlasRadii.pillBorder,
          backgroundColor: p.bgElevated,
          valueColor: AlwaysStoppedAnimation<Color>(p.brandPrimary),
        ),
        const SizedBox(height: 16),
        Text(q.promptTitle, style: AtlasTypography.sectionHeading(p.textSecondary)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: AtlasRadii.lgBorder,
            border: Border.all(color: p.brandAccent.withValues(alpha: 0.55)),
          ),
          child: Column(
            children: [
              Text(
                q.promptBody,
                textAlign: TextAlign.center,
                style: q.isQuranPrompt
                    ? TextStyle(fontFamily: vm.riwaya.fontFamily, fontSize: 22, height: 2.0, color: p.textPrimary)
                    : AtlasTypography.body(p.textSecondary),
              ),
              if (widget.mode == QuizMode.audioRecall) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: p.brandPrimary, foregroundColor: p.brandPrimaryText),
                  onPressed: () => vm.playVerse(q.verseNum),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('استمع للآية'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < q.options.length; i++) ...[
          Builder(builder: (_) {
            final answered = _picked != null;
            final isCorrect = i == q.correctIndex;
            final isChosen = i == _picked;
            final bg = !answered
                ? p.bgSurface
                : isCorrect
                    ? p.swatch(ThematicColorKey.sageGarden).fill
                    : isChosen
                        ? p.swatch(ThematicColorKey.terracotta).fill
                        : p.bgSurface;
            final border = !answered
                ? p.borderSubtle
                : isCorrect
                    ? p.swatch(ThematicColorKey.sageGarden).stroke
                    : isChosen
                        ? p.swatch(ThematicColorKey.terracotta).stroke
                        : p.borderSubtle;
            return AtlasSurfaceCard(
              palette: p,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              borderRadius: AtlasRadii.md,
              color: bg,
              borderColor: border,
              onTap: answered
                  ? null
                  : () {
                      setState(() {
                        _picked = i;
                        if (i == q.correctIndex) {
                          _correct++;
                        } else {
                          _missed.add(q.verseNum);
                        }
                      });
                    },
              child: Text(
                q.options[i],
                textAlign: TextAlign.right,
                style: widget.mode == QuizMode.nextAyah || widget.mode == QuizMode.audioRecall || widget.mode == QuizMode.cloze
                    ? TextStyle(fontFamily: vm.riwaya.fontFamily, fontSize: 19, height: 1.85, color: p.textPrimary)
                    : AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w700),
              ),
            );
          }),
        ],
        if (_picked != null) ...[
          const SizedBox(height: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: p.brandPrimary,
              foregroundColor: p.brandPrimaryText,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () {
              final next = _idx + 1;
              if (next >= _questions.length) {
                _finishQuiz(_correct, _questions.length);
              }
              setState(() {
                _idx = next;
                _picked = null;
              });
            },
            child: Text(_idx + 1 >= _questions.length ? 'عرض النتيجة' : 'السؤال التالي'),
          ),
        ],
      ],
    );
  }

  Widget _buildOrderingBody() {
    final done = _orderPicked.length == _orderTarget.length;
    if (done) {
      var ok = 0;
      for (var i = 0; i < _orderTarget.length; i++) {
        if (_orderPicked[i] == _orderTarget[i].verseNumber) ok++;
      }
      return _buildSummary(ok, _orderTarget.length);
    }

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(
          'اضغط الآيات بالترتيب الصحيح (${formatNum(_orderPicked.length)}/${formatNum(_orderTarget.length)})',
          style: AtlasTypography.cardTitle(p.textPrimary),
        ),
        const SizedBox(height: 14),
        for (final v in _orderShuffled) ...[
          Builder(builder: (_) {
            final rank = _orderPicked.indexOf(v.verseNumber);
            final chosen = rank >= 0;
            return AtlasSurfaceCard(
              palette: p,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              borderRadius: AtlasRadii.md,
              color: chosen ? p.swatch(ThematicColorKey.deepGold).fill : p.bgSurface,
              borderColor: chosen ? p.brandAccent : p.borderSubtle,
              onTap: chosen
                  ? null
                  : () {
                      setState(() {
                        _orderPicked.add(v.verseNumber);
                        if (_orderPicked.length == _orderTarget.length) {
                          var ok = 0;
                          for (var i = 0; i < _orderTarget.length; i++) {
                            if (_orderPicked[i] == _orderTarget[i].verseNumber) {
                              ok++;
                            } else {
                              _missed.add(_orderTarget[i].verseNumber);
                            }
                          }
                          _finishQuiz(ok, _orderTarget.length);
                        }
                      });
                    },
              child: Row(
                children: [
                  if (chosen)
                    AyahRosette(
                      label: formatNum(rank + 1),
                      strokeColor: p.brandAccent,
                      fillColor: p.bgSurface,
                      textColor: p.brandAccent,
                      size: 28,
                    ),
                  if (chosen) const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      stripTrailingMarkerForDisplay(v.textUthmani),
                      style: TextStyle(fontFamily: vm.riwaya.fontFamily, fontSize: 19, height: 1.85, color: p.textPrimary),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildSummary(int correct, int total) {
    final pct = total == 0 ? 0 : ((correct / total) * 100).round();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AtlasProgressRing(
              progress: total == 0 ? 0 : correct / total,
              activeColor: p.brandPrimary,
              trackColor: p.bgElevated,
              size: 96,
              strokeWidth: 7,
              child: Text('${formatNum(pct)}%', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.brandPrimary)),
            ),
            const SizedBox(height: 16),
            Text(
              'النتيجة: ${formatNum(correct)} من ${formatNum(total)}',
              style: AtlasTypography.screenTitle(p.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              _missed.isEmpty ? 'إتقان رائع! حفظ ثابت وموفّق.' : 'يمكنك مراجعة الآيات التي تحتاج تثبيتًا من شجرة السورة.',
              textAlign: TextAlign.center,
              style: AtlasTypography.body(p.textSecondary),
            ),
            const SizedBox(height: 22),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.brandPrimary,
                foregroundColor: p.brandPrimaryText,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('العودة', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}
