import 'package:ayah_atlas/domain/models/quran_models.dart';
import 'package:ayah_atlas/domain/use_cases/quiz_academy_engine.dart';
import 'package:flutter_test/flutter_test.dart';

QuizResult _r(int surah, QuizMode mode, int ok, int total, {List<int> missed = const []}) =>
    QuizResult(
      id: 'q-$surah-${mode.name}-$ok',
      mode: mode,
      editionId: 'hafs_kufi',
      surahNumber: surah,
      correctCount: ok,
      totalQuestions: total,
      missedVerses: missed,
      durationSeconds: 30,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  test('computeQuizAcademyStats computes XP, level, accuracy & missed bank accurately', () {
    final stats = computeQuizAcademyStats([
      _r(78, QuizMode.cloze, 6, 6), // 72 + 20 = 92 XP (>= level 2 at 80)
      _r(78, QuizMode.nextAyah, 4, 6, missed: [3, 5]), // 48 XP
      _r(2, QuizMode.thematicLink, 5, 6, missed: [12]), // 60 XP
    ]);
    expect(stats.totalQuizzes, 3);
    expect(stats.xp, 200);
    expect(stats.level, 2);
    expect(stats.activeModesCount, 3);
    expect(stats.missedCount, 3);
    expect(stats.missedBySurah[78], {3, 5});
    expect(stats.missedBySurah[2], {12});
  });

  test('quizStarsForSurahMode awards 0..3 stars based on best accuracy', () {
    final results = [
      _r(78, QuizMode.cloze, 2, 6), // 0.33 -> 0
      _r(78, QuizMode.nextAyah, 3, 6), // 0.50 -> 1
      _r(78, QuizMode.audioRecall, 5, 6), // 0.83 -> 2
      _r(78, QuizMode.ayahOrdering, 6, 6), // 1.00 -> 3
    ];
    expect(quizStarsForSurahMode(results, surahNumber: 78, mode: QuizMode.cloze), 0);
    expect(quizStarsForSurahMode(results, surahNumber: 78, mode: QuizMode.nextAyah), 1);
    expect(quizStarsForSurahMode(results, surahNumber: 78, mode: QuizMode.audioRecall), 2);
    expect(quizStarsForSurahMode(results, surahNumber: 78, mode: QuizMode.ayahOrdering), 3);
  });

  test('allV7CategoryLabels returns rich non-empty taxonomy', () {
    final labels = allV7CategoryLabels();
    expect(labels.length, greaterThanOrEqualTo(8));
  });

  test('QuizDifficulty scales question counts & ordering rounds steeply', () {
    expect(QuizDifficulty.beginner.questionCount, 10);
    expect(QuizDifficulty.intermediate.questionCount, 15);
    expect(QuizDifficulty.hafiz.questionCount, 20);
    expect(QuizDifficulty.beginner.orderingRounds, 2);
    expect(QuizDifficulty.intermediate.orderingRounds, 3);
    expect(QuizDifficulty.hafiz.orderingRounds, 4);
  });
}
