import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/services/mutashabihat_service.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/branch_quiz_engine.dart'
    show pickHardVerseDistractors, pickHardWordDistractors;
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../../domain/use_cases/quiz_academy_engine.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../app_shell/view_models/app_view_model.dart';

/// V9 114-Surah × 6-Mode × 3-Level Quiz Academy («الاختبارات والتثبيت»).
/// - Choose ANY of the 114 Surahs (search, recent filter, riwaya-accurate counts)
/// - 3 difficulty levels (تمهيدي / متقن / حافظ • متشابهات)
/// - 0..3 mastery stars per Surah × Mode backed by SQLite
/// - Real CC0 Mutashabihat look-alike traps on Hafs Level 3 (zero silent fallback)
/// - Verified V7 taxonomy for Nida' & thematic classification
/// - Locked first-tap answers & single pinned bottom button
class QuizCenterScreen extends StatefulWidget {
  const QuizCenterScreen({
    super.key,
    required this.vm,
    required this.p,
    this.initialMode,
    this.initialSurahNumber,
  });

  final AppViewModel vm;
  final AtlasPalette p;
  final QuizMode? initialMode;
  final int? initialSurahNumber;

  @override
  State<QuizCenterScreen> createState() => _QuizCenterScreenState();
}

class _QuizCenterScreenState extends State<QuizCenterScreen> {
  late int _selectedSurahNumber =
      widget.initialSurahNumber ?? widget.vm.activeSurah.surahNumber;
  QuizDifficulty _difficulty = QuizDifficulty.beginner;

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  @override
  void initState() {
    super.initState();
    vm.ensureMutashabihatLoaded();
    if (widget.initialMode != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _startQuiz(widget.initialMode!);
      });
    }
  }

  String _surahName(int surahNumber) {
    final entry = vm.surahCatalog.where((e) => e.surahNumber == surahNumber).firstOrNull;
    if (entry != null) return entry.nameAr;
    final tree = vm.surahTrees.where((t) => t.surahNumber == surahNumber).firstOrNull;
    return tree?.nameAr ?? 'سورة ${formatNum(surahNumber)}';
  }

  int _surahVerseCount(int surahNumber) {
    final entry = vm.surahCatalog.where((e) => e.surahNumber == surahNumber).firstOrNull;
    if (entry != null) return vm.isWarsh ? entry.warshCount : entry.hafsCount;
    final tree = vm.surahTrees.where((t) => t.surahNumber == surahNumber).firstOrNull;
    if (tree != null) return vm.isWarsh ? tree.warshCount : tree.hafsCount;
    return 0;
  }

  void _openSurahPicker() {
    var query = '';
    var recentOnly = false;
    final recentIds = vm.recentSurahs.map((r) => r.surahNumber).toSet();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.lg)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final normQ = normalizeArabicForSearch(query);
          final items = vm.surahCatalog.where((s) {
            if (recentOnly && !recentIds.contains(s.surahNumber)) return false;
            if (normQ.isEmpty) return true;
            return normalizeArabicForSearch(s.nameAr).contains(normQ) ||
                s.surahNumber.toString() == normQ;
          }).toList();

          return Directionality(
            textDirection: TextDirection.rtl,
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.78,
              maxChildSize: 0.94,
              minChildSize: 0.45,
              builder: (ctx, scrollCtrl) => Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: p.borderSubtle,
                              borderRadius: AtlasRadii.pillBorder,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'اختر سورة للاختبار (${formatNum(114)} سورة)',
                          style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 16.5),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          onChanged: (v) => setSheetState(() => query = v),
                          decoration: InputDecoration(
                            hintText: 'ابحث باسم السورة أو رقمها...',
                            prefixIcon: const Icon(Icons.search_rounded, size: 20),
                            isDense: true,
                            filled: true,
                            fillColor: p.bgElevated,
                            border: OutlineInputBorder(
                              borderRadius: AtlasRadii.mdBorder,
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        if (recentIds.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              ChoiceChip(
                                label: const Text('كل السور'),
                                selected: !recentOnly,
                                onSelected: (_) => setSheetState(() => recentOnly = false),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: Text('الأخيرة (${formatNum(recentIds.length)})'),
                                selected: recentOnly,
                                onSelected: (_) => setSheetState(() => recentOnly = true),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollCtrl,
                      itemCount: items.length,
                      itemBuilder: (_, idx) {
                        final s = items[idx];
                        final selected = s.surahNumber == _selectedSurahNumber;
                        final mutCount = MutashabihatService.instance.countInSurah(
                          s.surahNumber,
                          isHafs: vm.riwaya == QuranRiwaya.hafs,
                        );
                        var passedModes = 0;
                        for (final m in QuizMode.values) {
                          if (vm.quizStarsFor(s.surahNumber, m) > 0) passedModes++;
                        }
                        return ListTile(
                          selected: selected,
                          selectedTileColor: p.brandPrimary.withValues(alpha: 0.08),
                          leading: AyahRosette(
                            label: formatNum(s.surahNumber),
                            strokeColor: selected ? p.brandPrimary : p.brandAccent,
                            fillColor: p.bgCanvas,
                            textColor: selected ? p.brandPrimary : p.brandAccent,
                            size: 32,
                          ),
                          title: Text(
                            s.nameAr,
                            style: AtlasTypography.body(p.textPrimary, weight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            '${formatNum(vm.isWarsh ? s.warshCount : s.hafsCount)} آية'
                            '${mutCount > 0 ? ' • ${formatNum(mutCount)} متشابهة' : ''}',
                            style: AtlasTypography.caption(p.textMuted),
                          ),
                          trailing: passedModes > 0
                              ? AtlasPillBadge(
                                  label: '${formatNum(passedModes)}/6',
                                  backgroundColor: p.swatch(ThematicColorKey.emeraldEarth).fill,
                                  textColor: p.swatch(ThematicColorKey.emeraldEarth).text,
                                )
                              : Icon(Icons.chevron_left_rounded, color: p.textMuted),
                          onTap: () {
                            setState(() => _selectedSurahNumber = s.surahNumber);
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _startQuiz(QuizMode mode) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ActiveQuizScreen(
          vm: vm,
          p: p,
          mode: mode,
          surahNumber: _selectedSurahNumber,
          surahNameAr: _surahName(_selectedSurahNumber),
          difficulty: _difficulty,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final stats = vm.quizAcademyStats;
        final history = vm.quizResults
            .where((r) => r.editionId == vm.activeEditionId)
            .toList();
        final mutCount = MutashabihatService.instance.countInSurah(
          _selectedSurahNumber,
          isHafs: vm.riwaya == QuranRiwaya.hafs,
        );

        final modes = [
          (QuizMode.cloze, Icons.edit_note_rounded, 'إكمال الكلمات بفواصل صعبة ومطابقة لفظية', ThematicColorKey.emeraldEarth),
          (QuizMode.nextAyah, Icons.skip_next_rounded, 'ترتيب الآية التالية وتحدي المتشابهات', ThematicColorKey.slateTeal),
          (QuizMode.thematicLink, Icons.account_tree_outlined, 'ربط الآية بمحورها الموضوعي في السورة', ThematicColorKey.amberOchre),
          (QuizMode.nidaCategory, Icons.campaign_outlined, 'تصنيف النداءات والمعاني حسب شجرة السورة', ThematicColorKey.deepGold),
          (QuizMode.audioRecall, Icons.headphones_rounded, 'استماع للتلاوة وتحديد الآية المطابقة', ThematicColorKey.indigo),
          (QuizMode.ayahOrdering, Icons.format_list_numbered_rtl_rounded, 'ترتيب ${formatNum(_difficulty.orderingSpan)} آيات متتالية بدقة', ThematicColorKey.sageGarden),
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
              title: Text(
                'أكاديمية الاختبارات والتثبيت',
                style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17),
              ),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                // 1. Academy Rank & Stats Header
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: p.bgSurface,
                    borderRadius: AtlasRadii.lgBorder,
                    border: Border.all(color: p.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      AtlasProgressRing(
                        progress: stats.totalQuizzes == 0 ? 0.08 : stats.levelProgress,
                        activeColor: p.brandPrimary,
                        trackColor: p.bgElevated,
                        size: 56,
                        strokeWidth: 5,
                        child: Text(
                          'م${formatNum(stats.level)}',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: p.brandPrimary),
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stats.rankTitleAr,
                              style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 15.5),
                            ),
                            Text(
                              '${formatNum(stats.xp)} نقطة • دقة ${formatNum(stats.avgAccuracyPct)}% • ${formatNum(stats.totalQuizzes)} اختبار',
                              style: AtlasTypography.caption(p.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 2. Any-of-114 Surah Selector Card
                InkWell(
                  borderRadius: AtlasRadii.lgBorder,
                  onTap: _openSurahPicker,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: p.swatch(ThematicColorKey.deepGold).fill,
                      borderRadius: AtlasRadii.lgBorder,
                      border: Border.all(color: p.brandAccent.withValues(alpha: 0.6)),
                    ),
                    child: Row(
                      children: [
                        AyahRosette(
                          label: formatNum(_selectedSurahNumber),
                          strokeColor: p.brandAccent,
                          fillColor: p.bgSurface,
                          textColor: p.brandAccent,
                          size: 34,
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'السورة المختارة: ${_surahName(_selectedSurahNumber)}',
                                style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 14.5),
                              ),
                              Text(
                                '${vm.riwaya.shortLabelAr} • ${formatNum(_surahVerseCount(_selectedSurahNumber))} آية'
                                '${mutCount > 0 ? ' • ${formatNum(mutCount)} آية ذات متشابهات' : ''}',
                                style: AtlasTypography.caption(p.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        AtlasPillBadge(
                          label: 'تغيير السورة',
                          backgroundColor: p.bgSurface,
                          textColor: p.brandPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 3. 3-Level Difficulty Selector
                Text('اختر مستوى التحدّي', style: AtlasTypography.sectionHeading(p.textMuted)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final d in QuizDifficulty.values)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => setState(() => _difficulty = d),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                              decoration: BoxDecoration(
                                color: _difficulty == d ? p.brandPrimary : p.bgSurface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: _difficulty == d ? p.brandPrimary : p.borderSubtle,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    '${formatNum(d.level)}. ${d.labelAr}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: _difficulty == d ? p.brandPrimaryText : p.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '${formatNum(d.questionCount)} أسئلة',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: _difficulty == d
                                          ? p.brandPrimaryText.withValues(alpha: 0.85)
                                          : p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // 4. All 6 Modes with Per-Surah Mastery Stars
                Text('الأوضاع الستة للسورة', style: AtlasTypography.sectionHeading(p.textMuted)),
                const SizedBox(height: 8),
                for (final m in modes) ...[
                  Builder(builder: (_) {
                    final stars = vm.quizStarsFor(_selectedSurahNumber, m.$1);
                    final sw = p.swatch(m.$4);
                    return AtlasSurfaceCard(
                      palette: p,
                      margin: const EdgeInsets.only(bottom: 9),
                      padding: const EdgeInsets.all(13),
                      borderRadius: AtlasRadii.md,
                      borderColor: sw.stroke.withValues(alpha: 0.45),
                      onTap: () => _startQuiz(m.$1),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: sw.fill,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(m.$2, color: sw.stroke, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.$1.labelAr,
                                  style: AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w800),
                                ),
                                Text(
                                  m.$3,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var s = 0; s < 3; s++)
                                Icon(
                                  s < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                                  size: 16,
                                  color: s < stars ? p.brandAccent : p.borderStrong,
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ],

                // 5. Recent History
                if (history.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text('آخر النتائج', style: AtlasTypography.sectionHeading(p.textMuted)),
                  const SizedBox(height: 6),
                  for (final r in history.take(6))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Icon(Icons.fact_check_outlined, size: 17, color: p.brandAccent),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              '${r.mode.labelAr} • ${_surahName(r.surahNumber)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AtlasTypography.body(p.textPrimary, size: 12.5, weight: FontWeight.w600),
                            ),
                          ),
                          AtlasPillBadge(
                            label: '${formatNum(r.correctCount)}/${formatNum(r.totalQuestions)}',
                            backgroundColor: p.bgElevated,
                            textColor: r.accuracy >= 0.75
                                ? p.swatch(ThematicColorKey.emeraldEarth).text
                                : p.swatch(ThematicColorKey.amberOchre).text,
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
    this.tagAr,
  });

  final int verseNum;
  final String promptTitle;
  final String promptBody;
  final List<String> options;
  final int correctIndex;
  final bool isQuranPrompt;
  final String? tagAr;
}

class _ActiveQuizScreen extends StatefulWidget {
  const _ActiveQuizScreen({
    required this.vm,
    required this.p,
    required this.mode,
    required this.surahNumber,
    required this.surahNameAr,
    required this.difficulty,
  });

  final AppViewModel vm;
  final AtlasPalette p;
  final QuizMode mode;
  final int surahNumber;
  final String surahNameAr;
  final QuizDifficulty difficulty;

  @override
  State<_ActiveQuizScreen> createState() => _ActiveQuizScreenState();
}

class _ActiveQuizScreenState extends State<_ActiveQuizScreen> {
  final _rng = math.Random();
  List<_QuizQ> _questions = const [];
  List<CanonicalVerse> _orderTarget = const [];
  List<CanonicalVerse> _orderShuffled = const [];
  final List<int> _orderPicked = [];
  int _idx = 0;
  int _correct = 0;
  int? _picked;
  final List<int> _missed = [];
  bool _loading = true;
  final Stopwatch _sw = Stopwatch();

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  @override
  void initState() {
    super.initState();
    _sw.start();
    _buildSession();
  }

  Future<void> _buildSession() async {
    await vm.ensureMutashabihatLoaded();
    final verses = await vm.loadCanonicalSurahReadOnly(widget.surahNumber);
    await vm.ensureTreeLoaded(widget.surahNumber);
    final treeSpec = vm.surahTrees.where((s) => s.surahNumber == widget.surahNumber).firstOrNull;
    final cleanVerses = List<CanonicalVerse>.of(verses)
      ..sort((a, b) => a.verseNumber.compareTo(b.verseNumber));
    final out = <_QuizQ>[];

    if (widget.mode == QuizMode.ayahOrdering && cleanVerses.length >= 3) {
      final span = math.min(widget.difficulty.orderingSpan, cleanVerses.length);
      final start = _rng.nextInt(math.max(1, cleanVerses.length - span + 1));
      _orderTarget = cleanVerses.skip(start).take(span).toList();
      _orderShuffled = List.of(_orderTarget)..shuffle(_rng);
      if (mounted) setState(() => _loading = false);
      return;
    }

    final pool = List<CanonicalVerse>.of(cleanVerses)..shuffle(_rng);
    final limit = math.min(widget.difficulty.questionCount, cleanVerses.length);
    final isHafs = vm.riwaya == QuranRiwaya.hafs;

    if (widget.mode == QuizMode.cloze) {
      final allWords = cleanVerses
          .expand((v) => stripTrailingMarkerForDisplay(v.textUthmani).split(RegExp(r'\s+')))
          .where((w) => w.length >= 3)
          .toSet()
          .toList();
      for (final v in pool) {
        if (out.length >= limit) break;
        final words = stripTrailingMarkerForDisplay(v.textUthmani)
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .toList();
        if (words.length < 3) continue;
        final contentIdx = [
          for (var i = 1; i < words.length; i++)
            if (words[i].length >= 4) i,
        ];
        final blankI = contentIdx.isNotEmpty
            ? contentIdx[_rng.nextInt(contentIdx.length)]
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
        final ansText = stripTrailingMarkerForDisplay(next.textUthmani);
        final muts = widget.difficulty == QuizDifficulty.hafiz
            ? MutashabihatService.instance.matchesFor(
                surahNumber: widget.surahNumber,
                verseNumber: v.verseNumber,
                isHafs: isHafs,
                sameSurahOnly: true,
              )
            : const <({int surah, int ayah})>[];
        final hardDist = pickHardVerseDistractors(
          target: next,
          poolVerses: cleanVerses,
          excludeVerseNumbers: {v.verseNumber},
          count: 3,
          seed: v.surahNumber * 613 + v.verseNumber * 41 + _rng.nextInt(999),
        ).map((x) => stripTrailingMarkerForDisplay(x.textUthmani)).toList();
        final opts = [ansText, ...hardDist]..shuffle(_rng);
        out.add(_QuizQ(
          verseNum: v.verseNumber,
          promptTitle: 'ما الآية التالية بعد الآية ${formatNum(v.verseNumber)}؟',
          promptBody: stripTrailingMarkerForDisplay(v.textUthmani),
          options: opts,
          correctIndex: opts.indexOf(ansText),
          tagAr: muts.isNotEmpty ? 'متشابهة موثّقة' : null,
        ));
      }
    } else if (widget.mode == QuizMode.thematicLink && treeSpec != null) {
      final branches = treeSpec.branches;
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
      final allLabels = allV7CategoryLabels();
      for (final v in pool) {
        if (out.length >= limit) break;
        final label = treeSpec != null
            ? resolveV7VerseCategoryLabel(treeSpec, verseNumber: v.verseNumber, isWarsh: vm.isWarsh)
            : null;
        final detected = label ?? 'حكمة وبيان وتذكير';
        final dist = (allLabels.where((c) => c != detected).toList()..shuffle(_rng)).take(3).toList();
        final opts = [detected, ...dist]..shuffle(_rng);
        out.add(_QuizQ(
          verseNum: v.verseNumber,
          promptTitle: 'ما التصنيف الموضوعي الأدق للآية ${formatNum(v.verseNumber)}؟',
          promptBody: stripTrailingMarkerForDisplay(v.textUthmani),
          options: opts,
          correctIndex: opts.indexOf(detected),
        ));
      }
    } else if (widget.mode == QuizMode.audioRecall) {
      for (final v in pool) {
        if (out.length >= limit) break;
        final ansText = stripTrailingMarkerForDisplay(v.textUthmani);
        final dist = pickHardVerseDistractors(
          target: v,
          poolVerses: cleanVerses,
          count: 3,
          seed: v.surahNumber * 521 + v.verseNumber * 23 + _rng.nextInt(999),
        ).map((x) => stripTrailingMarkerForDisplay(x.textUthmani)).toList();
        final opts = [ansText, ...dist]..shuffle(_rng);
        out.add(_QuizQ(
          verseNum: v.verseNumber,
          promptTitle: 'استمع ثم اختر الآية المطابقة:',
          promptBody: 'اضغط زر التشغيل للاستماع إلى الآية',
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
      surahNumber: widget.surahNumber,
      correctCount: correct,
      totalQuestions: total,
      missedVerses: List.of(_missed),
      durationSeconds: _sw.elapsed.inSeconds,
      createdAt: DateTime.now(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final showPinnedNext = !_loading &&
        widget.mode != QuizMode.ayahOrdering &&
        _idx < _questions.length &&
        _picked != null;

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
          title: Text(
            '${widget.mode.labelAr} • ${widget.surahNameAr}',
            style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 15.5),
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : widget.mode == QuizMode.ayahOrdering
                ? _buildOrderingBody()
                : _questions.isEmpty
                    ? Center(
                        child: Text(
                          'لا تكفي آيات هذه السورة لهذا الاختبار.',
                          style: AtlasTypography.body(p.textMuted),
                        ),
                      )
                    : _idx >= _questions.length
                        ? _buildSummary(_correct, _questions.length)
                        : Column(
                            children: [
                              Expanded(child: _buildQuestionBody(_questions[_idx])),
                              if (showPinnedNext)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                                  decoration: BoxDecoration(
                                    color: p.bgSurface,
                                    border: Border(top: BorderSide(color: p.borderSubtle)),
                                  ),
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: p.brandPrimary,
                                      foregroundColor: p.brandPrimaryText,
                                      padding: const EdgeInsets.symmetric(vertical: 13),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
                                    child: Text(
                                      _idx + 1 >= _questions.length ? 'عرض النتيجة' : 'السؤال التالي',
                                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ),
                            ],
                          ),
      ),
    );
  }

  Widget _buildQuestionBody(_QuizQ q) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            AtlasPillBadge(
              label: '${widget.difficulty.labelAr} • ${formatNum(_idx + 1)}/${formatNum(_questions.length)}',
              backgroundColor: p.bgElevated,
              textColor: p.textSecondary,
            ),
            if (q.tagAr != null) ...[
              const SizedBox(width: 8),
              AtlasPillBadge(
                label: q.tagAr!,
                backgroundColor: p.swatch(ThematicColorKey.deepGold).fill,
                textColor: p.brandAccent,
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: (_idx + 1) / _questions.length,
          minHeight: 5,
          borderRadius: AtlasRadii.pillBorder,
          backgroundColor: p.bgElevated,
          valueColor: AlwaysStoppedAnimation<Color>(p.brandPrimary),
        ),
        const SizedBox(height: 14),
        Text(q.promptTitle, style: AtlasTypography.sectionHeading(p.textSecondary)),
        const SizedBox(height: 9),
        Container(
          padding: const EdgeInsets.all(16),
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
                    ? TextStyle(
                        fontFamily: vm.riwaya.fontFamily,
                        fontSize: 21.5,
                        height: 1.95,
                        color: p.textPrimary,
                      )
                    : AtlasTypography.body(p.textSecondary),
              ),
              if (widget.mode == QuizMode.audioRecall) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.brandPrimary,
                    foregroundColor: p.brandPrimaryText,
                  ),
                  onPressed: () => vm.playVerse(q.verseNum),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('استمع للآية'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < q.options.length; i++)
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
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(13),
              borderRadius: AtlasRadii.md,
              color: bg,
              borderColor: border,
              onTap: answered
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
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
                style: widget.mode == QuizMode.nextAyah ||
                        widget.mode == QuizMode.audioRecall ||
                        widget.mode == QuizMode.cloze
                    ? TextStyle(
                        fontFamily: vm.riwaya.fontFamily,
                        fontSize: 19,
                        height: 1.8,
                        color: p.textPrimary,
                      )
                    : AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w700),
              ),
            );
          }),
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
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'اضغط الآيات بالترتيب الصحيح (${formatNum(_orderPicked.length)}/${formatNum(_orderTarget.length)})',
          style: AtlasTypography.cardTitle(p.textPrimary),
        ),
        const SizedBox(height: 12),
        for (final v in _orderShuffled)
          Builder(builder: (_) {
            final rank = _orderPicked.indexOf(v.verseNumber);
            final chosen = rank >= 0;
            return AtlasSurfaceCard(
              palette: p,
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(13),
              borderRadius: AtlasRadii.md,
              color: chosen ? p.swatch(ThematicColorKey.deepGold).fill : p.bgSurface,
              borderColor: chosen ? p.brandAccent : p.borderSubtle,
              onTap: chosen
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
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
                  if (chosen) ...[
                    AyahRosette(
                      label: formatNum(rank + 1),
                      strokeColor: p.brandAccent,
                      fillColor: p.bgSurface,
                      textColor: p.brandAccent,
                      size: 28,
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      stripTrailingMarkerForDisplay(v.textUthmani),
                      style: TextStyle(
                        fontFamily: vm.riwaya.fontFamily,
                        fontSize: 19,
                        height: 1.85,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildSummary(int correct, int total) {
    final pct = total == 0 ? 0 : ((correct / total) * 100).round();
    final stars = pct >= 90 ? 3 : (pct >= 72 ? 2 : (pct >= 45 ? 1 : 0));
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
              size: 98,
              strokeWidth: 7,
              child: Text(
                '${formatNum(pct)}%',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.brandPrimary),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var s = 0; s < 3; s++)
                  Icon(
                    s < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 30,
                    color: s < stars ? p.brandAccent : p.borderStrong,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'النتيجة: ${formatNum(correct)} من ${formatNum(total)}',
              style: AtlasTypography.screenTitle(p.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              _missed.isEmpty
                  ? 'إتقان رائع! حفظ ثابت وموفّق.'
                  : 'تم حفظ الآيات التي تحتاج تثبيتًا في بنك أخطائك (${formatNum(_missed.length)}).',
              textAlign: TextAlign.center,
              style: AtlasTypography.body(p.textSecondary),
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.brandPrimary,
                foregroundColor: p.brandPrimaryText,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
              ),
              onPressed: () {
                vm.stopAudio();
                Navigator.pop(context);
              },
              child: const Text('العودة للأكاديمية', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}
