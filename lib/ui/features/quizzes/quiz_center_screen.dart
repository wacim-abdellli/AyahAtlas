import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/services/mutashabihat_service.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/branch_quiz_engine.dart'
    show extractBranchRelations, pickHardVerseDistractors, pickHardWordDistractors;
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../../domain/use_cases/quiz_academy_engine.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../app_shell/view_models/app_view_model.dart';

/// V9.5 114-Surah × 6-Mode × 3-Level Quiz Academy («أكاديمية الاختبارات والتثبيت»).
/// - Any of the 114 Surahs (search, recent filter, riwaya-accurate counts)
/// - 3 levels: تمهيدي (10) · متقن (15) · حافظ • متشابهات (20)
/// - Multi-round consecutive ayah ordering (2 / 3 / 4 rounds)
/// - Real CC0 Mutashabihat prioritization on Hafs Level 3 (zero silent fallback)
/// - Verified V7 taxonomy & relation questions + instant explanations
/// - Live streak counter, lettered options (أ/ب/ج/د), locked first-tap, retry mistakes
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

  void _startQuiz(QuizMode mode, {Set<int>? retryVerses}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ActiveQuizScreen(
          vm: vm,
          p: p,
          mode: mode,
          surahNumber: _selectedSurahNumber,
          surahNameAr: _surahName(_selectedSurahNumber),
          difficulty: _difficulty,
          onlyVerses: retryVerses,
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
        final missedForSelected = stats.missedBySurah[_selectedSurahNumber] ?? const <int>{};

        final modes = [
          (QuizMode.cloze, Icons.edit_note_rounded, 'إكمال الكلمات بفواصل صعبة ومطابقة لفظية', ThematicColorKey.emeraldEarth),
          (QuizMode.nextAyah, Icons.skip_next_rounded, 'ترتيب الآية التالية وتحدي المتشابهات', ThematicColorKey.slateTeal),
          (QuizMode.thematicLink, Icons.account_tree_outlined, 'ربط الآية بمحورها وعلاقات المعاني', ThematicColorKey.amberOchre),
          (QuizMode.nidaCategory, Icons.campaign_outlined, 'تصنيف النداءات والمعاني حسب شجرة السورة', ThematicColorKey.deepGold),
          (QuizMode.audioRecall, Icons.headphones_rounded, 'استماع للتلاوة وتحديد الآية المطابقة', ThematicColorKey.indigo),
          (QuizMode.ayahOrdering, Icons.format_list_numbered_rtl_rounded, '${formatNum(_difficulty.orderingRounds)} جولات × ${formatNum(_difficulty.orderingSpan)} آيات متتالية', ThematicColorKey.sageGarden),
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

                // 2. Prominent Hero Current Surah Card
                Builder(builder: (_) {
                  var passedModes = 0;
                  for (final m in QuizMode.values) {
                    if (vm.quizStarsFor(_selectedSurahNumber, m) > 0) passedModes++;
                  }
                  return InkWell(
                    borderRadius: AtlasRadii.xlBorder,
                    onTap: _openSurahPicker,
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [
                            Color.alphaBlend(
                              p.brandAccent.withValues(alpha: p.isDark ? 0.16 : 0.14),
                              p.bgSurface,
                            ),
                            p.bgSurface,
                          ],
                        ),
                        borderRadius: AtlasRadii.xlBorder,
                        border: Border.all(color: p.brandAccent.withValues(alpha: 0.72), width: 1.4),
                        boxShadow: AtlasShadows.soft(p.isDark, tint: p.brandAccent),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            height: 3.5,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  p.brandAccent.withValues(alpha: 0.2),
                                  p.brandAccent,
                                  p.brandAccent.withValues(alpha: 0.2),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    AyahRosette(
                                      label: formatNum(_selectedSurahNumber),
                                      strokeColor: p.brandAccent,
                                      fillColor: p.bgCanvas,
                                      textColor: p.brandAccent,
                                      size: 46,
                                    ),
                                    const SizedBox(width: 13),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'السورة الحالية للاختبار',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                              color: p.brandAccent,
                                            ),
                                          ),
                                          const SizedBox(height: 1),
                                          Text(
                                            _surahName(_selectedSurahNumber),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AtlasTypography.displayTitle(p.textPrimary).copyWith(fontSize: 21),
                                          ),
                                          Text(
                                            '${vm.riwaya.shortLabelAr} • ${formatNum(_surahVerseCount(_selectedSurahNumber))} آية'
                                            '${mutCount > 0 ? ' • ${formatNum(mutCount)} متشابهة' : ''}',
                                            style: AtlasTypography.caption(p.textSecondary),
                                          ),
                                        ],
                                      ),
                                    ),
                                    FilledButton.tonal(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: p.brandPrimary,
                                        foregroundColor: p.brandPrimaryText,
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      ),
                                      onPressed: _openSurahPicker,
                                      child: const Text(
                                        'تغيير',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: AtlasRadii.pillBorder,
                                        child: LinearProgressIndicator(
                                          value: passedModes / QuizMode.values.length,
                                          minHeight: 5,
                                          backgroundColor: p.bgElevated,
                                          valueColor: AlwaysStoppedAnimation<Color>(p.brandAccent),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      '${formatNum(passedModes)} / ${formatNum(QuizMode.values.length)} أوضاع مجتازة',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),

                if (missedForSelected.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: AtlasRadii.mdBorder,
                    onTap: () => _startQuiz(QuizMode.cloze, retryVerses: missedForSelected),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                      decoration: BoxDecoration(
                        color: p.swatch(ThematicColorKey.amberOchre).fill,
                        borderRadius: AtlasRadii.mdBorder,
                        border: Border.all(color: p.swatch(ThematicColorKey.amberOchre).stroke.withValues(alpha: 0.55)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.replay_rounded, size: 17, color: p.swatch(ThematicColorKey.amberOchre).stroke),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'تدريب سريع على أخطائك في هذه السورة (${formatNum(missedForSelected.length)} آيات)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: p.swatch(ThematicColorKey.amberOchre).text,
                              ),
                            ),
                          ),
                          Icon(Icons.chevron_left_rounded, size: 18, color: p.swatch(ThematicColorKey.amberOchre).stroke),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // 3. 3-Level Difficulty Selector (10 / 15 / 20 questions!)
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
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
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
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: _difficulty == d ? p.brandPrimaryText : p.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '${formatNum(d.questionCount)} سؤالًا',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: _difficulty == d
                                          ? p.brandPrimaryText.withValues(alpha: 0.88)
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
    required this.explanationAr,
    this.isQuranPrompt = true,
    this.tagAr,
  });

  final int verseNum;
  final String promptTitle;
  final String promptBody;
  final List<String> options;
  final int correctIndex;
  final String explanationAr;
  final bool isQuranPrompt;
  final String? tagAr;

  Map<String, dynamic> toJson() => {
        'v': verseNum,
        't': promptTitle,
        'b': promptBody,
        'o': options,
        'c': correctIndex,
        'e': explanationAr,
        'q': isQuranPrompt,
        'g': tagAr,
      };

  factory _QuizQ.fromJson(Map<String, dynamic> m) => _QuizQ(
        verseNum: m['v'] as int,
        promptTitle: m['t'] as String,
        promptBody: m['b'] as String,
        options: (m['o'] as List<dynamic>).cast<String>(),
        correctIndex: m['c'] as int,
        explanationAr: m['e'] as String,
        isQuranPrompt: m['q'] as bool? ?? true,
        tagAr: m['g'] as String?,
      );
}

class _ActiveQuizScreen extends StatefulWidget {
  const _ActiveQuizScreen({
    required this.vm,
    required this.p,
    required this.mode,
    required this.surahNumber,
    required this.surahNameAr,
    required this.difficulty,
    this.onlyVerses,
  });

  final AppViewModel vm;
  final AtlasPalette p;
  final QuizMode mode;
  final int surahNumber;
  final String surahNameAr;
  final QuizDifficulty difficulty;
  final Set<int>? onlyVerses;

  @override
  State<_ActiveQuizScreen> createState() => _ActiveQuizScreenState();
}

class _ActiveQuizScreenState extends State<_ActiveQuizScreen> {
  static const _optionLetters = ['أ', 'ب', 'ج', 'د'];
  final _rng = math.Random();
  List<_QuizQ> _questions = const [];

  // Multi-round ordering state
  List<List<CanonicalVerse>> _orderRounds = const [];
  List<CanonicalVerse> _orderShuffled = const [];
  int _orderRoundIdx = 0;
  final List<int> _orderPicked = [];
  int _orderCorrectTotal = 0;
  int _orderItemsTotal = 0;
  bool _orderFinished = false;

  int _idx = 0;
  int _correct = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int? _picked;
  final Set<int> _missed = {};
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

  String get _sessionKey =>
      'quiz_resume_${vm.activeEditionId}_${widget.surahNumber}_${widget.mode.name}_${widget.difficulty.level}';

  bool _resumedFromSaved = false;

  Future<void> _persistSession() async {
    if (widget.onlyVerses != null || widget.mode == QuizMode.ayahOrdering) return;
    if (_questions.isEmpty || _idx >= _questions.length) {
      await vm.clearSavedQuizSession(_sessionKey);
      return;
    }
    final payload = jsonEncode({
      'idx': _idx,
      'correct': _correct,
      'streak': _streak,
      'bestStreak': _bestStreak,
      'picked': _picked,
      'missed': _missed.toList(),
      'questions': [for (final q in _questions) q.toJson()],
    });
    await vm.saveSavedQuizSession(_sessionKey, payload);
  }

  Future<void> _buildSession() async {
    // Restore saved mid-quiz progress when reopening the same Surah/Mode/Level!
    if (widget.onlyVerses == null && widget.mode != QuizMode.ayahOrdering) {
      final raw = await vm.loadSavedQuizSession(_sessionKey);
      if (raw != null && raw.isNotEmpty) {
        try {
          final m = jsonDecode(raw) as Map<String, dynamic>;
          final qs = (m['questions'] as List<dynamic>)
              .map((e) => _QuizQ.fromJson(e as Map<String, dynamic>))
              .toList();
          final savedIdx = (m['idx'] as int? ?? 0).clamp(0, math.max(0, qs.length - 1)).toInt();
          if (qs.isNotEmpty && savedIdx < qs.length && mounted) {
            setState(() {
              _questions = qs;
              _idx = savedIdx;
              _correct = m['correct'] as int? ?? 0;
              _streak = m['streak'] as int? ?? 0;
              _bestStreak = m['bestStreak'] as int? ?? 0;
              _picked = m['picked'] as int?;
              _missed
                ..clear()
                ..addAll((m['missed'] as List<dynamic>? ?? const []).cast<int>());
              _resumedFromSaved = true;
              _loading = false;
            });
            return;
          }
        } catch (_) {
          await vm.clearSavedQuizSession(_sessionKey);
        }
      }
    }

    await vm.ensureMutashabihatLoaded();
    final verses = await vm.loadCanonicalSurahReadOnly(widget.surahNumber);
    await vm.ensureTreeLoaded(widget.surahNumber);
    final treeSpec = vm.surahTrees.where((s) => s.surahNumber == widget.surahNumber).firstOrNull;
    final cleanVerses = List<CanonicalVerse>.of(verses)
      ..sort((a, b) => a.verseNumber.compareTo(b.verseNumber));
    final out = <_QuizQ>[];

    // Multi-round consecutive ayah ordering
    if (widget.mode == QuizMode.ayahOrdering && cleanVerses.length >= 3) {
      final span = math.min(widget.difficulty.orderingSpan, cleanVerses.length);
      final maxStart = math.max(0, cleanVerses.length - span);
      final roundsCount = maxStart == 0 ? 1 : math.min(widget.difficulty.orderingRounds, maxStart + 1);
      final starts = <int>[];
      final step = roundsCount > 1 ? (maxStart / (roundsCount - 1)) : 0.0;
      for (var r = 0; r < roundsCount; r++) {
        final s = (r * step).round().clamp(0, maxStart);
        if (!starts.contains(s)) starts.add(s);
      }
      _orderRounds = [
        for (final s in starts) cleanVerses.skip(s).take(span).toList(),
      ];
      _orderItemsTotal = _orderRounds.fold<int>(0, (sum, list) => sum + list.length);
      _orderRoundIdx = 0;
      _orderShuffled = List.of(_orderRounds.first)..shuffle(_rng);
      if (mounted) setState(() => _loading = false);
      return;
    }

    final isHafs = vm.riwaya == QuranRiwaya.hafs;
    final targetPool = widget.onlyVerses != null && widget.onlyVerses!.isNotEmpty
        ? cleanVerses.where((v) => widget.onlyVerses!.contains(v.verseNumber)).toList()
        : List<CanonicalVerse>.of(cleanVerses);

    // Prioritize verified Mutashabihat verses on Level 3 for nextAyah!
    if (widget.mode == QuizMode.nextAyah && widget.difficulty == QuizDifficulty.hafiz && isHafs) {
      final mutFirst = <CanonicalVerse>[];
      final rest = <CanonicalVerse>[];
      for (final v in targetPool) {
        final hasM = MutashabihatService.instance
            .matchesFor(surahNumber: widget.surahNumber, verseNumber: v.verseNumber, isHafs: true)
            .isNotEmpty;
        if (hasM) {
          mutFirst.add(v);
        } else {
          rest.add(v);
        }
      }
      mutFirst.shuffle(_rng);
      rest.shuffle(_rng);
      targetPool
        ..clear()
        ..addAll(mutFirst)
        ..addAll(rest);
    } else {
      targetPool.shuffle(_rng);
    }

    final limit = math.min(widget.difficulty.questionCount, targetPool.length);

    if (widget.mode == QuizMode.cloze) {
      final allWords = cleanVerses
          .expand((v) => stripTrailingMarkerForDisplay(v.textUthmani).split(RegExp(r'\s+')))
          .where((w) => w.length >= 3)
          .toSet()
          .toList();
      final usedAnswers = <String>{};
      for (final v in targetPool) {
        if (out.length >= limit) break;
        final words = stripTrailingMarkerForDisplay(v.textUthmani)
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .toList();
        if (words.length < 3) continue;
        final contentIdx = [
          for (var i = 1; i < words.length; i++)
            if (words[i].length >= 4 && !usedAnswers.contains(words[i])) i,
        ];
        final blankI = contentIdx.isNotEmpty
            ? (widget.difficulty == QuizDifficulty.beginner
                ? contentIdx.last
                : contentIdx[_rng.nextInt(contentIdx.length)])
            : 1 + _rng.nextInt(words.length - 1);
        final ans = words[blankI];
        usedAnswers.add(ans);

        // Hard Level 2/3 cloze: blank 2 content words on verses with >= 7 words!
        final canDoubleBlank =
            widget.difficulty != QuizDifficulty.beginner && words.length >= 7 && contentIdx.length >= 2;
        if (canDoubleBlank) {
          final secondCandidates = contentIdx.where((i) => (i - blankI).abs() >= 2).toList();
          if (secondCandidates.isNotEmpty) {
            final idx1 = math.min(blankI, secondCandidates.first);
            final idx2 = math.max(blankI, secondCandidates.first);
            final w1 = words[idx1];
            final w2 = words[idx2];
            final d1 = pickHardWordDistractors(
              target: w1,
              poolWords: allWords,
              count: 3,
              seed: v.surahNumber * 701 + v.verseNumber * 37 + _rng.nextInt(999),
            );
            final d2 = pickHardWordDistractors(
              target: w2,
              poolWords: allWords,
              count: 3,
              seed: v.surahNumber * 733 + v.verseNumber * 43 + _rng.nextInt(999),
            );
            final ansPair = '$w1 … $w2';
            final opts = <String>{ansPair};
            for (var k = 0; k < 3 && opts.length < 4; k++) {
              final cand1 = k < d1.length ? d1[k] : w1;
              final cand2 = k < d2.length ? d2[k] : w2;
              opts.add('$cand1 … $cand2');
            }
            final optList = opts.toList()..shuffle(_rng);
            final masked2 = [...words]
              ..[idx1] = '  (1)  '
              ..[idx2] = '  (2)  ';
            final ci = optList.indexOf(ansPair);
            if (optList.length >= 2 && ci >= 0) {
              out.add(_QuizQ(
                verseNum: v.verseNumber,
                promptTitle: widget.difficulty == QuizDifficulty.hafiz
                    ? 'اختر الكلمتين المفقودتين بالترتيب:'
                    : 'اختر الكلمتين المفقودتين في الآية ${formatNum(v.verseNumber)}:',
                promptBody: masked2.join(' '),
                options: optList,
                correctIndex: ci,
                explanationAr: 'الكلمتان في آية ${formatNum(v.verseNumber)}: «$w1» ثم «$w2».',
                tagAr: 'تحدٍّ مزدوج',
              ));
              continue;
            }
          }
        }

        final masked = [...words]..[blankI] = '  ــــــــ  ';
        final dist = pickHardWordDistractors(
          target: ans,
          poolWords: allWords,
          count: 3,
          seed: v.surahNumber * 701 + v.verseNumber * 37 + _rng.nextInt(999),
        );
        final opts = [ans, ...dist]..shuffle(_rng);
        final correctI = opts.indexOf(ans);
        if (opts.length < 2 || correctI < 0) continue;
        out.add(_QuizQ(
          verseNum: v.verseNumber,
          promptTitle: widget.difficulty == QuizDifficulty.hafiz
              ? 'أكمل الكلمة الناقصة في الآية:'
              : 'أكمل الكلمة الناقصة في الآية ${formatNum(v.verseNumber)}:',
          promptBody: masked.join(' '),
          options: opts,
          correctIndex: correctI,
          explanationAr: 'الكلمة الصحيحة في آية ${formatNum(v.verseNumber)} هي: «$ans».',
          tagAr: 'إكمال لفظي',
        ));
      }
    } else if (widget.mode == QuizMode.nextAyah && cleanVerses.length >= 2) {
      for (final v in targetPool) {
        if (out.length >= limit) break;
        if (v.verseNumber >= cleanVerses.length) continue;
        final next = cleanVerses.where((x) => x.verseNumber == v.verseNumber + 1).firstOrNull;
        if (next == null) continue;
        final ansText = stripTrailingMarkerForDisplay(next.textUthmani);
        final muts = widget.difficulty == QuizDifficulty.hafiz
            ? MutashabihatService.instance.matchesFor(
                surahNumber: widget.surahNumber,
                verseNumber: v.verseNumber,
                isHafs: isHafs,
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
        final correctI = opts.indexOf(ansText);
        if (opts.length < 2 || correctI < 0) continue;
        final fullClean = stripTrailingMarkerForDisplay(v.textUthmani);
        // Hard Level 2/3 nextAyah: show ONLY the trailing 4 words (true Wasl linking!)
        final promptSnippet = widget.difficulty == QuizDifficulty.beginner
            ? fullClean
            : (countCanonicalWords(fullClean) > 4
                ? '… ${sliceTrailingWords(fullClean, 4)}'
                : fullClean);
        out.add(_QuizQ(
          verseNum: v.verseNumber,
          promptTitle: widget.difficulty == QuizDifficulty.hafiz
              ? 'بمَ تُوصل هذه الخاتمة مباشرةً؟'
              : 'ما الآية التالية مباشرةً بعد الآية ${formatNum(v.verseNumber)}؟',
          promptBody: promptSnippet,
          options: opts,
          correctIndex: correctI,
          explanationAr: 'بعد آية ${formatNum(v.verseNumber)} تأتي آية ${formatNum(next.verseNumber)} في ${widget.surahNameAr}.',
          tagAr: muts.isNotEmpty ? 'متشابهة موثّقة (${formatNum(muts.length)})' : 'وصل الآيات',
        ));
      }
    } else if (widget.mode == QuizMode.thematicLink && treeSpec != null) {
      final branches = treeSpec.branches;
      for (var ti = 0; ti < targetPool.length; ti++) {
        if (out.length >= limit || branches.length < 2) break;
        final v = targetPool[ti];
        final owner = branches.firstWhere(
          (b) {
            final r = vm.isWarsh ? b.warshRange : b.hafsRange;
            return v.verseNumber >= r.$1 && v.verseNumber <= r.$2;
          },
          orElse: () => branches.first,
        );
        // Every 3rd question tests V7 semantic relation inside that branch!
        final rels = extractBranchRelations(owner);
        if (ti % 3 == 2 && rels.isNotEmpty) {
          final targetRel = rels.first;
          final distRels = (TreeBlockRelation.values
                  .where((r) => r != TreeBlockRelation.parallel && r != targetRel)
                  .toList()
                ..shuffle(_rng))
              .take(3)
              .map((r) => '${r.symbol} ${r.labelAr}')
              .toList();
          final ans = '${targetRel.symbol} ${targetRel.labelAr}';
          final opts = [ans, ...distRels]..shuffle(_rng);
          out.add(_QuizQ(
            verseNum: v.verseNumber,
            promptTitle: 'ما العلاقة المعنوية البارزة داخل «${owner.titleAr}»؟',
            promptBody: stripTrailingMarkerForDisplay(v.textUthmani),
            options: opts,
            correctIndex: opts.indexOf(ans),
            explanationAr: '${targetRel.labelAr}: ${targetRel.hintAr}.',
            tagAr: 'رابط دلالي',
          ));
          continue;
        }
        final dist = (branches.where((b) => b.branchId != owner.branchId).toList()..shuffle(_rng))
            .take(3)
            .map((b) => b.titleAr)
            .toList();
        final opts = [owner.titleAr, ...dist]..shuffle(_rng);
        final correctI = opts.indexOf(owner.titleAr);
        if (opts.length < 2 || correctI < 0) continue;
        out.add(_QuizQ(
          verseNum: v.verseNumber,
          promptTitle: 'إلى أي محور موضوعي تنتمي الآية ${formatNum(v.verseNumber)}؟',
          promptBody: stripTrailingMarkerForDisplay(v.textUthmani),
          options: opts,
          correctIndex: correctI,
          explanationAr: 'آية ${formatNum(v.verseNumber)} تقع ضمن محور «${owner.titleAr}».',
          tagAr: 'ربط موضوعي',
        ));
      }
    } else if (widget.mode == QuizMode.nidaCategory) {
      final allLabels = allV7CategoryLabels();
      final tagged = <({CanonicalVerse v, String label})>[];
      for (final v in targetPool) {
        final label = treeSpec != null
            ? resolveV7VerseCategoryLabel(treeSpec, verseNumber: v.verseNumber, isWarsh: vm.isWarsh)
            : null;
        if (label != null && label.trim().isNotEmpty) {
          tagged.add((v: v, label: label));
        }
      }
      final source = tagged.length >= 3
          ? tagged
          : [for (final v in targetPool) (v: v, label: 'حكمة وبيان وتذكير')];
      for (final entry in source) {
        if (out.length >= limit) break;
        final dist = (allLabels.where((c) => c != entry.label).toList()..shuffle(_rng))
            .take(3)
            .toList();
        final opts = [entry.label, ...dist]..shuffle(_rng);
        final correctI = opts.indexOf(entry.label);
        if (opts.length < 2 || correctI < 0) continue;
        out.add(_QuizQ(
          verseNum: entry.v.verseNumber,
          promptTitle: 'ما التصنيف الأقرب للآية ${formatNum(entry.v.verseNumber)}؟',
          promptBody: stripTrailingMarkerForDisplay(entry.v.textUthmani),
          options: opts,
          correctIndex: correctI,
          explanationAr: 'تصنيف الآية ${formatNum(entry.v.verseNumber)} في خريطة السورة: «${entry.label}».',
          tagAr: 'نداءات وتصنيف',
        ));
      }
    } else if (widget.mode == QuizMode.audioRecall) {
      final hardNextAudio = widget.difficulty == QuizDifficulty.hafiz && cleanVerses.length >= 2;
      for (final v in targetPool) {
        if (out.length >= limit) break;
        if (hardNextAudio && v.verseNumber >= cleanVerses.length) continue;
        final targetVerse = hardNextAudio
            ? (cleanVerses.where((x) => x.verseNumber == v.verseNumber + 1).firstOrNull ?? v)
            : v;
        final ansText = stripTrailingMarkerForDisplay(targetVerse.textUthmani);
        final dist = pickHardVerseDistractors(
          target: targetVerse,
          poolVerses: cleanVerses,
          excludeVerseNumbers: hardNextAudio ? {v.verseNumber} : const {},
          count: 3,
          seed: v.surahNumber * 521 + v.verseNumber * 23 + _rng.nextInt(999),
        ).map((x) => stripTrailingMarkerForDisplay(x.textUthmani)).toList();
        final opts = [ansText, ...dist]..shuffle(_rng);
        final correctI = opts.indexOf(ansText);
        if (opts.length < 2 || correctI < 0) continue;
        out.add(_QuizQ(
          verseNum: v.verseNumber,
          promptTitle: hardNextAudio
              ? 'استمع للآية ثم اختر الآية التالية لها:'
              : 'استمع ثم اختر الآية المطابقة:',
          promptBody: hardNextAudio
              ? 'تحدّي حافظ: استمع ثم واصل بالآية التالية'
              : 'اضغط تشغيل للاستماع بوضوح إلى التلاوة',
          options: opts,
          correctIndex: correctI,
          isQuranPrompt: false,
          explanationAr: hardNextAudio
              ? 'المسموع آية ${formatNum(v.verseNumber)}، وتليها آية ${formatNum(targetVerse.verseNumber)}.'
              : 'المقطع المسموع هو الآية ${formatNum(v.verseNumber)} من ${widget.surahNameAr}.',
          tagAr: hardNextAudio ? 'سمعي • وصل الآية' : 'استرجاع سمعي',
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
    await vm.clearSavedQuizSession(_sessionKey);
    await vm.recordQuizResult(QuizResult(
      id: '${DateTime.now().millisecondsSinceEpoch}-${widget.mode.name}',
      mode: widget.mode,
      editionId: vm.activeEditionId,
      surahNumber: widget.surahNumber,
      correctCount: correct,
      totalQuestions: total,
      missedVerses: _missed.toList(),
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

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => Directionality(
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
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${widget.mode.labelAr} • ${widget.surahNameAr}',
                  style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 15),
                ),
                Text(
                  'المستوى ${formatNum(widget.difficulty.level)}: ${widget.difficulty.labelAr} • ${vm.riwaya.shortLabelAr}',
                  style: AtlasTypography.caption(p.textMuted).copyWith(fontSize: 10.5),
                ),
              ],
            ),
            actions: [
              if (_streak >= 2 && !_orderFinished && _idx < _questions.length)
                Container(
                  margin: const EdgeInsets.only(left: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.swatch(ThematicColorKey.deepGold).fill,
                    borderRadius: AtlasRadii.pillBorder,
                    border: Border.all(color: p.brandAccent.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    '🔥 ${formatNum(_streak)}',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: p.brandAccent),
                  ),
                ),
            ],
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator())
              : widget.mode == QuizMode.ayahOrdering
                  ? _buildOrderingBody()
                  : _questions.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'لا تكفي آيات هذه السورة لهذا الوضع؛ جرّب وضعًا آخر أو سورة أطول.',
                              textAlign: TextAlign.center,
                              style: AtlasTypography.body(p.textMuted),
                            ),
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
                                        if (next < _questions.length) {
                                          _persistSession();
                                        }
                                      },
                                      child: Text(
                                        _idx + 1 >= _questions.length ? 'عرض النتيجة النهائية' : 'السؤال التالي',
                                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
        ),
      ),
    );
  }

  Widget _buildQuestionBody(_QuizQ q) {
    final answered = _picked != null;
    final isRightPick = _picked == q.correctIndex;
    final isAudioPlaying = vm.playingVerse == q.verseNum;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      children: [
        // Live Progress & Score Strip
        if (_resumedFromSaved)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(Icons.history_rounded, size: 14, color: p.brandAccent),
                const SizedBox(width: 5),
                Text(
                  'تم استئناف اختبارك من حيث توقفت',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: p.brandAccent),
                ),
                const Spacer(),
                InkWell(
                  onTap: () async {
                    await vm.clearSavedQuizSession(_sessionKey);
                    setState(() {
                      _resumedFromSaved = false;
                      _loading = true;
                      _idx = 0;
                      _correct = 0;
                      _streak = 0;
                      _bestStreak = 0;
                      _picked = null;
                      _missed.clear();
                    });
                    await _buildSession();
                  },
                  child: Text(
                    'بدء من جديد',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.textMuted),
                  ),
                ),
              ],
            ),
          ),
        Row(
          children: [
            Text(
              'سؤال ${formatNum(_idx + 1)} من ${formatNum(_questions.length)}',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.textSecondary),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: p.swatch(ThematicColorKey.sageGarden).fill,
                borderRadius: AtlasRadii.pillBorder,
              ),
              child: Text(
                'صواب: ${formatNum(_correct)}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: p.swatch(ThematicColorKey.sageGarden).text,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: AtlasRadii.pillBorder,
          child: LinearProgressIndicator(
            value: (_idx + 1) / _questions.length,
            minHeight: 6,
            backgroundColor: p.bgElevated,
            valueColor: AlwaysStoppedAnimation<Color>(p.brandPrimary),
          ),
        ),
        const SizedBox(height: 14),

        // Elevated Manuscript Question Card
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: AtlasRadii.xlBorder,
            border: Border.all(color: p.brandAccent.withValues(alpha: 0.55), width: 1.2),
            boxShadow: AtlasShadows.soft(p.isDark, tint: p.brandAccent),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 3.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      p.brandAccent.withValues(alpha: 0.2),
                      p.brandAccent,
                      p.brandAccent.withValues(alpha: 0.2),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        AyahRosette(
                          label: (widget.difficulty == QuizDifficulty.hafiz && !answered)
                              ? '؟'
                              : formatNum(q.verseNum),
                          strokeColor: p.brandAccent,
                          fillColor: p.bgCanvas,
                          textColor: p.brandAccent,
                          size: 28,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            q.promptTitle,
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.textSecondary),
                          ),
                        ),
                        if (q.tagAr != null)
                          AtlasPillBadge(
                            label: q.tagAr!,
                            backgroundColor: p.swatch(ThematicColorKey.deepGold).fill,
                            textColor: p.brandAccent,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: p.bgElevated.withValues(alpha: p.isDark ? 0.55 : 0.72),
                        borderRadius: BorderRadius.circular(14),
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
                                : AtlasTypography.body(p.textSecondary, weight: FontWeight.w600),
                          ),
                          if (widget.mode == QuizMode.audioRecall) ...[
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: p.brandPrimary,
                                    foregroundColor: p.brandPrimaryText,
                                    shape: RoundedRectangleBorder(borderRadius: AtlasRadii.pillBorder),
                                  ),
                                  onPressed: () {
                                    if (isAudioPlaying) {
                                      vm.togglePlayPause();
                                    } else {
                                      vm.playVerse(q.verseNum);
                                    }
                                  },
                                  icon: Icon(
                                    isAudioPlaying && !vm.isAudioPaused
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                  ),
                                  label: Text(
                                    isAudioPlaying && !vm.isAudioPaused ? 'إيقاف مؤقت' : 'استمع للآية',
                                    style: const TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                ),
                                if (isAudioPlaying) ...[
                                  const SizedBox(width: 8),
                                  IconButton.outlined(
                                    onPressed: vm.stopAudio,
                                    icon: Icon(Icons.stop_rounded, color: p.swatch(ThematicColorKey.terracotta).stroke),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Tactile Lettered Answer Options (أ / ب / ج / د)
        for (var i = 0; i < q.options.length; i++)
          Builder(builder: (_) {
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
            final letter = i < _optionLetters.length ? _optionLetters[i] : formatNum(i + 1);
            return AtlasSurfaceCard(
              palette: p,
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                          _streak++;
                          if (_streak > _bestStreak) _bestStreak = _streak;
                        } else {
                          _streak = 0;
                          _missed.add(q.verseNum);
                        }
                      });
                      _persistSession();
                    },
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: answered && (isCorrect || isChosen)
                          ? border
                          : p.bgElevated,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      letter,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: answered && (isCorrect || isChosen) ? Colors.white : p.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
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
                          : AtlasTypography.body(p.textPrimary, size: 13.5, weight: FontWeight.w700),
                    ),
                  ),
                  if (answered && (isCorrect || isChosen))
                    Icon(
                      isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded,
                      color: border,
                      size: 20,
                    ),
                ],
              ),
            );
          }),

        // Instant Learning Explanation Card
        if (answered) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: isRightPick
                  ? p.swatch(ThematicColorKey.sageGarden).fill
                  : p.swatch(ThematicColorKey.amberOchre).fill,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: (isRightPick
                        ? p.swatch(ThematicColorKey.sageGarden).stroke
                        : p.swatch(ThematicColorKey.amberOchre).stroke)
                    .withValues(alpha: 0.55),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isRightPick ? Icons.verified_rounded : Icons.lightbulb_outline_rounded,
                  size: 18,
                  color: isRightPick
                      ? p.swatch(ThematicColorKey.sageGarden).stroke
                      : p.swatch(ThematicColorKey.amberOchre).stroke,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isRightPick ? 'أحسنت! ${q.explanationAr}' : q.explanationAr,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isRightPick
                          ? p.swatch(ThematicColorKey.sageGarden).text
                          : p.swatch(ThematicColorKey.amberOchre).text,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOrderingBody() {
    if (_orderFinished || _orderRounds.isEmpty) {
      return _buildSummary(_orderCorrectTotal, _orderItemsTotal);
    }
    final target = _orderRounds[_orderRoundIdx];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            AtlasPillBadge(
              label: 'جولة ${formatNum(_orderRoundIdx + 1)} من ${formatNum(_orderRounds.length)}',
              backgroundColor: p.swatch(ThematicColorKey.deepGold).fill,
              textColor: p.brandAccent,
            ),
            const Spacer(),
            Text(
              '${formatNum(_orderPicked.length)}/${formatNum(target.length)}',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: AtlasRadii.pillBorder,
          child: LinearProgressIndicator(
            value: (_orderRoundIdx + (_orderPicked.length / target.length)) / _orderRounds.length,
            minHeight: 6,
            backgroundColor: p.bgElevated,
            valueColor: AlwaysStoppedAnimation<Color>(p.brandPrimary),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'اضغط الآيات بالترتيب الصحيح من الأولى للأخيرة:',
          style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 14.5),
        ),
        const SizedBox(height: 10),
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
                        if (_orderPicked.length == target.length) {
                          for (var i = 0; i < target.length; i++) {
                            if (_orderPicked[i] == target[i].verseNumber) {
                              _orderCorrectTotal++;
                            } else {
                              _missed.add(target[i].verseNumber);
                            }
                          }
                          if (_orderRoundIdx + 1 < _orderRounds.length) {
                            _orderRoundIdx++;
                            _orderPicked.clear();
                            _orderShuffled = List.of(_orderRounds[_orderRoundIdx])..shuffle(_rng);
                          } else {
                            _orderFinished = true;
                            _finishQuiz(_orderCorrectTotal, _orderItemsTotal);
                          }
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
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AtlasProgressRing(
              progress: total == 0 ? 0 : correct / total,
              activeColor: p.brandPrimary,
              trackColor: p.bgElevated,
              size: 104,
              strokeWidth: 7.5,
              child: Text(
                '${formatNum(pct)}%',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: p.brandPrimary),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var s = 0; s < 3; s++)
                  Icon(
                    s < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 32,
                    color: s < stars ? p.brandAccent : p.borderStrong,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'النتيجة: ${formatNum(correct)} من ${formatNum(total)}',
              style: AtlasTypography.screenTitle(p.textPrimary),
            ),
            if (_bestStreak >= 2) ...[
              const SizedBox(height: 4),
              Text(
                'أفضل سلسلة متتالية: ${formatNum(_bestStreak)} 🔥',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.brandAccent),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              _missed.isEmpty
                  ? 'إتقان رائع! حفظ ثابت وموفّق.'
                  : 'تم حفظ الآيات التي تحتاج تثبيتًا في بنك أخطائك (${formatNum(_missed.length)}).',
              textAlign: TextAlign.center,
              style: AtlasTypography.body(p.textSecondary),
            ),
            const SizedBox(height: 20),
            if (_missed.isNotEmpty && widget.mode != QuizMode.ayahOrdering) ...[
              OutlinedButton.icon(
                onPressed: () {
                  final retry = Set<int>.of(_missed);
                  vm.stopAudio();
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => _ActiveQuizScreen(
                        vm: vm,
                        p: p,
                        mode: widget.mode,
                        surahNumber: widget.surahNumber,
                        surahNameAr: widget.surahNameAr,
                        difficulty: widget.difficulty,
                        onlyVerses: retry,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.replay_rounded, size: 18),
                label: Text('أعد الأخطاء الآن (${formatNum(_missed.length)})'),
              ),
              const SizedBox(height: 10),
            ],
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
