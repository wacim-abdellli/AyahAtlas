import 'dart:math' as math;

import '../models/quran_models.dart';
import 'fsrs_and_recall.dart';

/// 3 progressive difficulty levels across all 6 Quiz Academy modes.
enum QuizDifficulty {
  beginner(1, 'تمهيدي', 'تثبيت البداية', 10, 4),
  intermediate(2, 'متقن', 'ربط وتفريق', 15, 5),
  hafiz(3, 'حافظ', 'متشابهات وتحدٍّ', 20, 6);

  const QuizDifficulty(
    this.level,
    this.labelAr,
    this.subtitleAr,
    this.questionCount,
    this.orderingSpan,
  );

  final int level;
  final String labelAr;
  final String subtitleAr;
  final int questionCount;
  final int orderingSpan;

  /// Number of consecutive ayah-ordering rounds for this level.
  int get orderingRounds => switch (this) {
        QuizDifficulty.beginner => 2,
        QuizDifficulty.intermediate => 3,
        QuizDifficulty.hafiz => 4,
      };
}

/// Summary of one recently studied/read Surah for the Home screen shelf.
class RecentSurahEntry {
  const RecentSurahEntry({
    required this.surahNumber,
    required this.nameAr,
    required this.lastVerseNumber,
    required this.totalVerses,
    required this.updatedAt,
    required this.progressFraction,
    required this.doneBranches,
    required this.totalBranches,
  });

  final int surahNumber;
  final String nameAr;
  final int lastVerseNumber;
  final int totalVerses;
  final DateTime updatedAt;
  final double progressFraction;
  final int doneBranches;
  final int totalBranches;

  bool get isComplete => totalBranches > 0 && doneBranches >= totalBranches;
}

/// Aggregated learner stats powering the Home & Quiz Academy progress card.
class QuizAcademyStats {
  const QuizAcademyStats({
    required this.level,
    required this.rankTitleAr,
    required this.xp,
    required this.nextLevelXp,
    required this.totalQuizzes,
    required this.avgAccuracyPct,
    required this.activeModesCount,
    required this.missedCount,
    required this.missedBySurah,
  });

  final int level;
  final String rankTitleAr;
  final int xp;
  final int nextLevelXp;
  final int totalQuizzes;
  final int avgAccuracyPct;
  final int activeModesCount;
  final int missedCount;
  final Map<int, Set<int>> missedBySurah;

  double get levelProgress {
    final prevFloor = _xpThresholdForLevel(level);
    final span = math.max(1, nextLevelXp - prevFloor);
    return ((xp - prevFloor) / span).clamp(0.0, 1.0);
  }
}

int _xpThresholdForLevel(int level) => (level - 1) * (level - 1) * 80;

String _rankTitleForLevel(int level) {
  if (level <= 1) return 'مبتدئ التثبيت';
  if (level == 2) return 'مثبّت الآيات';
  if (level == 3) return 'متقن الروابط';
  if (level == 4) return 'حافظ متمكّن';
  return 'فارس المتشابهات';
}

/// Derives real learner XP, Academy level, rank, and unresolved missed verses
/// strictly from persisted SQLite [results] (zero inflated/fake stats).
QuizAcademyStats computeQuizAcademyStats(List<QuizResult> results) {
  var xp = 0;
  var accSum = 0.0;
  final modes = <QuizMode>{};
  final missedBySurah = <int, Set<int>>{};

  for (final r in results) {
    accSum += r.accuracy;
    modes.add(r.mode);
    xp += r.correctCount * 12 + (r.accuracy >= 0.9 ? 20 : 0);
    if (r.missedVerses.isNotEmpty) {
      missedBySurah.putIfAbsent(r.surahNumber, () => <int>{}).addAll(r.missedVerses);
    }
  }

  var level = 1;
  while (xp >= _xpThresholdForLevel(level + 1) && level < 10) {
    level++;
  }
  final nextXp = _xpThresholdForLevel(level + 1);
  final avgPct = results.isEmpty ? 0 : ((accSum / results.length) * 100).round();
  final missedTotal = missedBySurah.values.fold<int>(0, (s, set) => s + set.length);

  return QuizAcademyStats(
    level: level,
    rankTitleAr: _rankTitleForLevel(level),
    xp: xp,
    nextLevelXp: nextXp,
    totalQuizzes: results.length,
    avgAccuracyPct: avgPct,
    activeModesCount: modes.length,
    missedCount: missedTotal,
    missedBySurah: missedBySurah,
  );
}

/// Returns `0..3` mastery stars for a Surah × Mode from persisted [results].
int quizStarsForSurahMode(
  List<QuizResult> results, {
  required int surahNumber,
  required QuizMode mode,
  String? editionId,
}) {
  var best = 0.0;
  for (final r in results) {
    if (r.surahNumber != surahNumber || r.mode != mode) continue;
    if (editionId != null && r.editionId != editionId) continue;
    if (r.accuracy > best) best = r.accuracy;
  }
  if (best >= 0.90) return 3;
  if (best >= 0.72) return 2;
  if (best >= 0.45) return 1;
  return 0;
}

/// Uses verified V7 tree annotations (`nidaKind` + `category` + `relation`) to
/// classify any verse accurately for `QuizMode.nidaCategory` — zero naive regex!
String? resolveV7VerseCategoryLabel(
  SurahTreeSpec spec, {
  required int verseNumber,
  required bool isWarsh,
}) {
  for (final b in spec.branches) {
    final range = isWarsh ? b.warshRange : b.hafsRange;
    if (verseNumber < range.$1 || verseNumber > range.$2) continue;
    for (final blk in b.blocks) {
      TreeVerseSlot? match;
      switch (blk) {
        case SingleBlock(:final slot):
          if (slot.resolvedNumber(isWarsh) == verseNumber) match = slot;
        case ForkRowBlock(:final slots, :final leadSlot):
          if (leadSlot != null && leadSlot.resolvedNumber(isWarsh) == verseNumber) {
            match = leadSlot;
          } else {
            for (final s in slots) {
              if (s.resolvedNumber(isWarsh) == verseNumber) {
                match = s;
                break;
              }
            }
          }
        case ContrastColumnsBlock(:final rightVerses, :final rightWarshVerses, :final leftVerses, :final leftWarshVerses):
          final rv = isWarsh ? rightWarshVerses : rightVerses;
          final lv = isWarsh ? leftWarshVerses : leftVerses;
          if (rv.contains(verseNumber) || lv.contains(verseNumber)) {
            return 'مقابلة وموازنة';
          }
      }
      if (match != null) {
        if (match.nidaKind != null) return match.nidaKind!.labelAr;
        if (match.category != null) return match.category!.labelAr;
      }
    }
    if (b.category != null) return b.category!.labelAr;
  }
  return null;
}

/// Rich catalog of all valid V7 category labels used as hard distractors.
List<String> allV7CategoryLabels() {
  final out = <String>{
    for (final n in NidaKind.values) n.labelAr,
    for (final c in AyahCategory.values) c.labelAr,
  };
  return out.toList();
}

/// Short human-friendly Arabic label for a Surah quiz progress summary.
String formatQuizMasteryLabel(int activeModesCount) =>
    '${formatNum(activeModesCount)} من ${formatNum(QuizMode.values.length)} أوضاع';
