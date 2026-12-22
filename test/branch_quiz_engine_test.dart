import 'package:ayah_atlas/domain/models/quran_models.dart';
import 'package:ayah_atlas/domain/use_cases/branch_quiz_engine.dart';
import 'package:ayah_atlas/ui/core/widgets/quran_motif_icon.dart';
import 'package:flutter_test/flutter_test.dart';

CanonicalVerse _v(int s, int a, String text) => CanonicalVerse(
      verseUid: 'hafs:$s:$a',
      editionId: 'hafs_kufi',
      surahNumber: s,
      verseNumber: a,
      textUthmani: text,
      searchNormalized: text,
      sha256VerseHash: 'h-$s-$a',
    );

void main() {
  final verses = [
    _v(78, 1, 'عَمَّ يَتَسَاءَلُونَ'),
    _v(78, 2, 'عَنِ النَّبَإِ الْعَظِيمِ'),
    _v(78, 3, 'الَّذِي هُمْ فِيهِ مُخْتَلِفُونَ'),
    _v(78, 4, 'كَلَّا سَيَعْلَمُونَ'),
    _v(78, 5, 'ثُمَّ كَلَّا سَيَعْلَمُونَ'),
    _v(78, 6, 'أَلَمْ نَجْعَلِ الْأَرْضَ مِهَادًا'),
    _v(78, 7, 'وَالْجِبَالَ أَوْتَادًا'),
    _v(78, 8, 'وَخَلَقْنَاكُمْ أَزْوَاجًا'),
  ];

  final spec = SurahTreeSpec(
    surahNumber: 78,
    nameAr: 'سورة النبأ',
    subtitleAr: 'مكية',
    centralThemeAr: 'إثبات البعث والجزاء',
    hafsCount: 8,
    warshCount: 8,
    branches: [
      TreeBranch(
        branchId: 'b1',
        titleAr: 'التساؤل والإنذار',
        hintAr: 'استفتاح بالتساؤل عن النبأ العظيم',
        colorKey: ThematicColorKey.terracotta,
        headerCue: AyahCueKind.question,
        hafsRange: (1, 5),
        warshRange: (1, 5),
        blocks: [
          ForkRowBlock(
            relation: TreeBlockRelation.questionAnswer,
            slots: [
              TreeVerseSlot(verse: 1, cueKind: AyahCueKind.question),
              TreeVerseSlot(verse: 2, cueKind: AyahCueKind.bookKitab),
              TreeVerseSlot(verse: 3, cueKind: AyahCueKind.echoVoice),
            ],
          ),
          ForkRowBlock(
            relation: TreeBlockRelation.causeEffect,
            slots: [
              TreeVerseSlot(verse: 4),
              TreeVerseSlot(verse: 5),
            ],
          ),
        ],
      ),
      TreeBranch(
        branchId: 'b2',
        titleAr: 'آيات الكون والخلق',
        hintAr: 'براهين القدرة في الأرض والجبال',
        colorKey: ThematicColorKey.emeraldEarth,
        headerCue: AyahCueKind.mountains,
        hafsRange: (6, 8),
        warshRange: (6, 8),
        blocks: [
          ForkRowBlock(
            relation: TreeBlockRelation.proof,
            slots: [
              TreeVerseSlot(verse: 6, cueKind: AyahCueKind.earthPath),
              TreeVerseSlot(verse: 7, cueKind: AyahCueKind.mountains),
              TreeVerseSlot(verse: 8, cueKind: AyahCueKind.pairs),
            ],
          ),
        ],
      ),
    ],
  );

  test('QuickHook and SmartFill produce unique canonical choices', () {
    final b1 = verses.take(5).toList();
    final cueMap = extractBranchCueMap(spec.branches.first, isWarsh: false);
    final hooks = buildQuickHookItems(branchVerses: b1, allSurahVerses: verses, cueMap: cueMap);
    expect(hooks.length, 5);
    for (final h in hooks) {
      expect(h.choices.length, 4);
      expect(h.choices.map((c) => c.id).toSet().length, 4);
      expect(h.choices.any((c) => c.id == h.correctChoiceId), isTrue);
    }

    final fills = buildSmartFillItems(branchVerses: b1, allSurahVerses: verses, cueMap: cueMap);
    expect(fills.length, 5);
    for (final f in fills) {
      expect(f.choices.length, 4);
      expect(f.choices.any((c) => c.id == f.correctChoiceId && c.label == f.missingWord), isTrue);
      final rebuilt = [f.beforeBlank, f.missingWord, f.afterBlank].where((p) => p.isNotEmpty).join(' ');
      expect(rebuilt, f.fullCleanText);
    }
  });

  test('pickHardWordDistractors favors same Arabic fasila ending & length', () {
    final hard = pickHardWordDistractors(
      target: 'يُوقِنُونَ',
      poolWords: const ['مِنْ', 'الْأَرْضِ', 'يُؤْمِنُونَ', 'يَعْلَمُونَ', 'يَشْعُرُونَ', 'فِي', 'قَلِيلًا'],
      count: 3,
      seed: 42,
    );
    expect(hard.length, 3);
    expect(hard, containsAll(['يُؤْمِنُونَ', 'يَعْلَمُونَ', 'يَشْعُرُونَ']));
  });

  test('buildBranchExam builds multi-question canonical Quran exam incl. real Rabt', () {
    final b1 = verses.take(5).toList();
    final qs = buildBranchExam(
      spec: spec,
      branchIndex: 0,
      branchVerses: b1,
      allSurahVerses: verses,
      isWarsh: false,
    );
    expect(qs.length, greaterThanOrEqualTo(3));
    expect(qs.any((q) => q.kind == ExamQuestionKind.nextAyah), isTrue);
    expect(qs.any((q) => q.kind == ExamQuestionKind.realRabt), isTrue);
    for (final q in qs) {
      expect(q.choices.length, inInclusiveRange(3, 4));
      expect(q.choices.any((c) => c.id == q.correctChoiceId), isTrue);
    }
  });

  test('computeRatingRecommendation maps score accurately & returns real FSRS days', () {
    final card = FsrsCardState(
      targetId: '78:b1',
      surahNumber: 78,
      branchId: 'b1',
      titleAr: 'Test',
      stability: 0,
      difficulty: 5.0,
      reps: 0,
      lapses: 0,
      state: 'new',
      dueAt: DateTime(2026, 1, 1),
    );
    final low = computeRatingRecommendation(
      recall: const SessionRecallMetrics(totalAttempted: 4, firstTryCorrect: 1, hintsUsed: 2, missedVerses: {1, 2}),
      examCorrect: 1,
      examTotal: 4,
      currentCard: card,
      now: DateTime(2026, 1, 1),
    );
    expect(low.recommended, RecallRating.again);
    expect(low.intervalDaysByRating[RecallRating.again], 1);

    final top = computeRatingRecommendation(
      recall: const SessionRecallMetrics(totalAttempted: 4, firstTryCorrect: 4),
      examCorrect: 4,
      examTotal: 4,
      currentCard: card,
      now: DateTime(2026, 1, 1),
    );
    expect(top.recommended, RecallRating.easy);
    expect(top.intervalDaysByRating[RecallRating.easy]!, greaterThan(top.intervalDaysByRating[RecallRating.good]!));
    expect(formatIntervalDaysAr(1), 'غدًا');
    expect(formatIntervalDaysAr(2), 'بعد يومين');
    expect(formatIntervalDaysAr(5), 'بعد 5 أيام');
    expect(formatIntervalDaysAr(12), 'بعد 12 يومًا');
  });
}
