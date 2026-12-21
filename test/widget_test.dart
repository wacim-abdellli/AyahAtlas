import 'package:flutter_test/flutter_test.dart';
import 'package:ayah_atlas/domain/models/quran_models.dart';
import 'package:ayah_atlas/domain/use_cases/fsrs_and_recall.dart';

void main() {
  test('resolveAudioForEdition never silently falls back on Warsh', () {
    final warsh = resolveAudioForEdition(kWarshEditionId);
    expect(warsh.available, isFalse);
    expect(warsh.edition, isNull);

    final hafs = resolveAudioForEdition(kHafsEditionId);
    expect(hafs.available, isTrue);
    expect(hafs.edition?.reciterNameAr, isNotEmpty);
  });

  test('FSRS schedules longer intervals for good ratings and recovers gently on again', () {
    final start = DateTime.utc(2026, 12, 20);
    final c0 = FsrsCardState(
      targetId: 'naba-1',
      titleAr: 'سورة النبأ',
      stability: 0,
      difficulty: 5.0,
      reps: 0,
      lapses: 0,
      state: 'new',
      dueAt: start,
    );
    final (c1, d1) = scheduleNextFsrs(c0, RecallRating.good, start);
    expect(d1, 3);
    final (c2, d2) = scheduleNextFsrs(c1, RecallRating.good, start.add(Duration(days: d1)));
    expect(d2, greaterThan(d1));
    final (c3, _) = scheduleNextFsrs(c2, RecallRating.again, start.add(Duration(days: d1 + d2)));
    expect(c3.lapses, 1);
    expect(c3.stability, greaterThanOrEqualTo(0.5));
  });

  test('arabic digits, first-words hint, cloze and mastery helpers work accurately', () {
    expect(toArabicDigits(46), '٤٦');
    expect(buildFirstWordsHint('أَلَمْ نَجْعَلِ الْأَرْضَ مِهَادًا'), 'أَلَمْ نَجْعَلِ ...');
    expect(buildClozeText('أَلَمْ نَجْعَلِ الْأَرْضَ مِهَادًا'), contains('______'));
    expect(
      classifyMastery(rating: RecallRating.easy, objectiveAccuracyAvg: 0.9, attempts: 3),
      MasteryStatus.stronglyRetained,
    );
    expect(
      classifyMastery(rating: RecallRating.easy, objectiveAccuracyAvg: 0.5, attempts: 0),
      MasteryStatus.memorizedSelfAssessed,
    );
  });
}
