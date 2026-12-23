import 'package:ayah_atlas/domain/models/quran_models.dart';
import 'package:ayah_atlas/domain/use_cases/recitation_aligner.dart';
import 'package:flutter_test/flutter_test.dart';

CanonicalVerse _v(int s, int v, String text) => CanonicalVerse(
      verseUid: '$s:$v',
      editionId: 'kfgqpc-hafs-kufi-v1',
      surahNumber: s,
      verseNumber: v,
      textUthmani: text,
      searchNormalized: '',
      sha256VerseHash: '',
    );

void main() {
  test('strictQuranWordMatch rejects ALL common Hifz Mutashabihat false positives', () {
    const traps = [
      ('قُلۡ', 'قَالَ'),
      ('غَفُورٌ', 'شَكُورٌ'),
      ('عَلِيمٌ', 'حَكِيمٌ'),
      ('عَلِيمٌ', 'عَلَيۡهِمۡ'),
      ('مُؤۡمِنِينَ', 'مُسۡلِمِينَ'),
      ('رَبِّكَ', 'رَبُّهُ'),
      ('رَبِّكَ', 'رَبِّنَا'),
      ('أَعۡلَمُ', 'تَعۡلَمُ'),
      ('يَعۡلَمُونَ', 'تَعۡلَمُونَ'),
      ('خَٰلِدِينَ', 'خَٰلِدُونَ'),
      ('ٱلسَّمِيعُ', 'ٱلۡعَلِيمُ'),
      ('ٱلۡعَزِيزُ', 'ٱلۡحَكِيمُ'),
      ('إِنِّي', 'إِنَّا'),
      ('لَكُمۡ', 'لَهُمۡ'),
      ('مِنكُمۡ', 'مِنۡهُمۡ'),
    ];
    for (final (expected, wrong) in traps) {
      expect(
        strictQuranWordMatch(foldArabicForAsr(wrong), foldArabicForAsr(expected)),
        isFalse,
        reason: '$wrong must NOT pass as $expected',
      );
    }
  });

  test('Strict Hifz Gate tracks exact recitation, ignores Isti\'adha & Basmalah, and skips ۞', () {
    final aligner = RecitationAligner(verses: [
      _v(112, 1, 'قُلۡ هُوَ ٱللَّهُ أَحَدٌ ١'),
      _v(112, 2, 'ٱللَّهُ ٱلصَّمَدُ ٢'),
      _v(112, 3, 'لَمۡ يَلِدۡ وَلَمۡ يُولَدۡ ٣'),
      _v(112, 4, 'وَلَمۡ يَكُن لَّهُۥ كُفُوًا أَحَدُۢ ٤'),
    ]);
    final ev = aligner.commitTranscript(
      'اعوذ بالله من الشيطن الرجيم بسم الله الرحمن الرحيم قل هو الله احد الله الصمد',
    );
    expect(ev.correctCount, 6);
    expect(ev.skippedCount, 0);
    expect(ev.mismatchCount, 0);
    expect(ev.accuracyPercent, 100);
    expect(ev.cursor, 6);
    expect(ev.isComplete, isFalse);
    expect(ev.activeVerseNumber, 3);
  });

  test('Strict Hifz Gate LOCKS cursor on wrong word or skipped word until learner fixes it', () {
    final aligner = RecitationAligner(verses: [
      _v(108, 1, 'إِنَّآ أَعۡطَيۡنَٰكَ ٱلۡكَوۡثَرَ ١'),
      _v(108, 2, 'فَصَلِّ لِرَبِّكَ وَٱنۡحَرۡ ٢'),
      _v(108, 3, 'إِنَّ شَانِئَكَ هُوَ ٱلۡأَبۡتَرُ ٣'),
    ]);

    // Recites ayah 1 + harmless repeat of last two words
    var ev = aligner.commitTranscript('انا اعطينك الكوثر اعطينك الكوثر');
    expect(ev.cursor, 3);
    expect(ev.mismatchCount, 0);

    // Skips 'لِرَبِّكَ' and says 'وَانْحَرْ' -> MUST LOCK on word 4 ('لِرَبِّكَ')!
    ev = aligner.commitTranscript('فصل وانحر');
    expect(ev.cursor, 4); // Still waiting for لِرَبِّكَ!
    expect(ev.needsRetry, isTrue);
    expect(ev.words[3].status, RecitedWordStatus.correct);
    expect(ev.words[4].status, RecitedWordStatus.mismatch);
    expect(ev.words[5].status, RecitedWordStatus.pending); // Did NOT continue for user!
    expect(ev.isComplete, isFalse);

    // Learner fixes 'لِرَبِّكَ وَانْحَرْ' -> advances cleanly, remembers stumble!
    ev = aligner.commitTranscript('لربك وانحر');
    expect(ev.cursor, 6);
    expect(ev.needsRetry, isFalse);
    expect(ev.words[4].isFixedAfterRetry, isTrue);
    expect(ev.words[4].status, RecitedWordStatus.mismatch);
    expect(ev.words[5].status, RecitedWordStatus.correct);

    // Says wrong word in final ayah -> MUST NOT complete session!
    ev = aligner.commitTranscript('ان حاسدك هو الابتر');
    expect(ev.cursor, 7); // Locked on شَانِئَكَ!
    expect(ev.isComplete, isFalse);
    expect(ev.needsRetry, isTrue);

    // Learner corrects the rest -> NOW session completes!
    ev = aligner.commitTranscript('شانئك هو الابتر');
    expect(ev.isComplete, isTrue);
    expect(ev.missedVerseNumbers, [2, 3]);
    expect(ev.accuracyPercent, 80); // 8/10 first-try!
  });

  test('previewTranscript NEVER completes session, NEVER mutates cursor, and stops at first error', () {
    final aligner = RecitationAligner(verses: [
      _v(112, 1, 'قُلۡ هُوَ ٱللَّهُ أَحَدٌ ١'),
    ]);
    // Even if preview hears the whole last ayah, isComplete MUST be false!
    final pFull = aligner.previewTranscript('قل هو الله احد');
    expect(pFull.isPreview, isTrue);
    expect(pFull.isComplete, isFalse);
    expect(pFull.cursor, 4);
    expect(aligner.snapshot().cursor, 0);

    // Stops immediately at wrong word (never reveals 'أَحَدٌ'!)
    final pWrong = aligner.previewTranscript('قل هو السميع احد');
    expect(pWrong.cursor, 2);
    expect(pWrong.words[2].isPreview, isFalse);
    expect(pWrong.words[3].isPreview, isFalse);
  });

  test('Strict Hifz Gate handles legitimate Uthmani orthography & breath noise without advancing', () {
    // 1. `الصلوة` <-> `الصلاة`
    final a1 = RecitationAligner(verses: [_v(2, 3, 'وَيُقِيمُونَ ٱلصَّلَوٰةَ')]);
    expect(a1.commitTranscript('ويقيمون الصلاة').isComplete, isTrue);

    // 2. Orphan tanween ya (`هُدࣰ ى`)
    final a2 = RecitationAligner(verses: [
      _v(2, 2, 'ذَٰلِكَ ٱلۡكِتَٰبُ لَا رَيۡبَۛ فِيهِۛ هُدࣰ ى لِّلۡمُتَّقِينَ ٢'),
    ]);
    expect(a2.commitTranscript('ذلك الكتب لا ريب فيه هدي للمتقين').isComplete, isTrue);

    // 3. Split vocative (`يا` + `ايها` <-> `يايها`)
    final a3 = RecitationAligner(verses: [_v(2, 21, 'يَٰٓأَيُّهَا ٱلنَّاسُ')]);
    expect(a3.commitTranscript('يا ايها الناس').isComplete, isTrue);

    // 4. Merged short words (`لما قام` <-> `لمقام`)
    final a4 = RecitationAligner(verses: [
      _v(72, 19, 'وَأَنَّهُۥ لَمَّا قَامَ عَبۡدُ ٱللَّهِ'),
    ]);
    expect(a4.commitTranscript('وانه لمقام عبد الله').isComplete, isTrue);

    // 5. Stray single-letter breath noise (`ا`, `ه`) is ignored cleanly
    final a5 = RecitationAligner(verses: [_v(78, 3, 'ٱلَّذِي هُمۡ فِيهِ مُخۡتَلِفُونَ ٣')]);
    final e5 = a5.commitTranscript('ا الذي ه هم فيه مختلفون');
    expect(e5.isComplete, isTrue);
    expect(e5.accuracyPercent, 100);

    // 6. Al-Fatihah 1:1 Basmalah is NOT stripped
    final a6 = RecitationAligner(verses: [_v(1, 1, 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ١')]);
    expect(a6.commitTranscript('بسم الله الرحمن الرحيم').isComplete, isTrue);

    // 7. Manual `تلميح` (hint) advances one word and marks it skipped
    final a7 = RecitationAligner(verses: [_v(112, 2, 'ٱللَّهُ ٱلصَّمَدُ ٢')]);
    a7.revealNextWord();
    expect(a7.snapshot().cursor, 1);
    expect(a7.snapshot().words[0].status, RecitedWordStatus.skipped);
    expect(a7.commitTranscript('الصمد').isComplete, isTrue);
  });
}
