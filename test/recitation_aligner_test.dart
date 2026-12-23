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
  test('foldArabicForAsr matches Abdou/quran-asr-small letter folding and strips tashkeel', () {
    expect(
      foldArabicForAsr('إِنَّآ أَعۡطَيۡنَٰكَ ٱلۡكَوۡثَرَ ١'),
      'انااعطينكالكوثر',
    );
    expect(foldArabicForAsr('ٱلرَّحۡمَٰنِ'), 'الرحمن');
    expect(foldArabicForAsr('صِرَٰطَ'), 'صرط');
    expect(foldArabicForAsr('قُلۡ هُوَ ٱللَّهُ أَحَدٌ'), 'قلهواللهاحد');
    expect(foldArabicForAsr('۞'), '');
  });

  test('RecitationAligner tracks exact recitation, ignores Isti\'adha & Basmalah, and skips ۞', () {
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
    expect(ev.activeVerseNumber, 3);
  });

  test('RecitationAligner handles repeats without penalty, detects skipped words, and flags mismatches', () {
    final aligner = RecitationAligner(verses: [
      _v(108, 1, 'إِنَّآ أَعۡطَيۡنَٰكَ ٱلۡكَوۡثَرَ ١'),
      _v(108, 2, 'فَصَلِّ لِرَبِّكَ وَٱنۡحَرۡ ٢'),
      _v(108, 3, 'إِنَّ شَانِئَكَ هُوَ ٱلۡأَبۡتَرُ ٣'),
    ]);

    // Recites ayah 1, repeats last two words (harmless breath restart!)
    var ev = aligner.commitTranscript('انا اعطينك الكوثر اعطينك الكوثر');
    expect(ev.correctCount, 3);
    expect(ev.mismatchCount, 0);
    expect(ev.cursor, 3);

    // Skips 'لِرَبِّكَ' in ayah 2 -> marks skipped, recovers on 'وَانْحَرْ'
    ev = aligner.commitTranscript('فصل وانحر');
    expect(ev.words[3].status, RecitedWordStatus.correct);
    expect(ev.words[4].status, RecitedWordStatus.skipped);
    expect(ev.words[5].status, RecitedWordStatus.correct);
    expect(ev.cursor, 6);

    // Wrong word substitution in ayah 3 ('حاسدك' instead of 'شانئك')
    ev = aligner.commitTranscript('ان حاسدك هو الابتر');
    expect(ev.words[6].status, RecitedWordStatus.correct);
    expect(ev.words[7].status, RecitedWordStatus.mismatch);
    expect(ev.words[7].heardWord, 'حاسدك');
    expect(ev.words[8].status, RecitedWordStatus.correct);
    expect(ev.words[9].status, RecitedWordStatus.correct);
    expect(ev.isComplete, isTrue);
    expect(ev.missedVerseNumbers, [2, 3]);
    expect(ev.scoresByVerse[1], (correct: 3, total: 3));
    expect(ev.scoresByVerse[2], (correct: 2, total: 3));
    expect(ev.scoresByVerse[3], (correct: 3, total: 4));
  });

  test('previewTranscript does not mutate committed cursor', () {
    final aligner = RecitationAligner(verses: [
      _v(112, 1, 'قُلۡ هُوَ ٱللَّهُ أَحَدٌ ١'),
    ]);
    final prev = aligner.previewTranscript('قل هو');
    expect(prev.cursor, 2);
    expect(aligner.snapshot().cursor, 0);
    expect(aligner.snapshot().correctCount, 0);
  });

  test('RecitationAligner does NOT strip Basmalah when practicing Al-Fatihah 1:1', () {
    final aligner = RecitationAligner(verses: [
      _v(1, 1, 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ١'),
    ]);
    final ev = aligner.commitTranscript('بسم الله الرحمن الرحيم');
    expect(ev.correctCount, 4);
    expect(ev.isComplete, isTrue);
  });

  test('RecitationAligner handles Uthmani skeleton, split tokens, lone tanween ya, and self-correction', () {
    // 1. Skeleton matching: الصلوه vs الصلاه, شئ vs شيء, العالمين vs العلمين
    final a1 = RecitationAligner(verses: [
      _v(2, 3, 'وَيُقِيمُونَ ٱلصَّلَوٰةَ'),
    ]);
    final e1 = a1.commitTranscript('ويقيمون الصلاة');
    expect(e1.correctCount, 2);
    expect(e1.mismatchCount, 0);

    // 2. Orphan tanween ya split across space in Uthmani source (`هُدࣰ ى`)
    final a2 = RecitationAligner(verses: [
      _v(2, 2, 'ذَٰلِكَ ٱلۡكِتَٰبُ لَا رَيۡبَۛ فِيهِۛ هُدࣰ ى لِّلۡمُتَّقِينَ ٢'),
    ]);
    expect(a2.targets.any((t) => t.foldedLetters == 'هدي'), isTrue);
    final e2 = a2.commitTranscript('ذلك الكتب لا ريب فيه هدي للمتقين');
    expect(e2.correctCount, 7);
    expect(e2.accuracyPercent, 100);

    // 3. Split CTC token (`و` + `العاديت` -> `والعاديات`)
    final a3 = RecitationAligner(verses: [
      _v(100, 1, 'وَٱلۡعَٰدِيَٰتِ ضَبۡحٗا ١'),
    ]);
    final e3 = a3.commitTranscript('و العاديت ضبحا');
    expect(e3.correctCount, 2);
    expect(e3.mismatchCount, 0);

    // 4. Self-correction upgrades mismatch -> correct when re-read accurately!
    final a4 = RecitationAligner(verses: [
      _v(108, 3, 'إِنَّ شَانِئَكَ هُوَ ٱلۡأَبۡتَرُ ٣'),
    ]);
    var e4 = a4.commitTranscript('ان حاسدك');
    expect(e4.words[1].status, RecitedWordStatus.mismatch);
    e4 = a4.commitTranscript('شانئك هو الابتر');
    expect(e4.words[1].status, RecitedWordStatus.correct);
    expect(e4.accuracyPercent, 100);

    // 5. Preview marks tentative words with isPreview: true
    final a5 = RecitationAligner(verses: [
      _v(112, 1, 'قُلۡ هُوَ ٱللَّهُ أَحَدٌ ١'),
    ]);
    final p5 = a5.previewTranscript('قل هو');
    expect(p5.isPreview, isTrue);
    expect(p5.words[0].isPreview, isTrue);
    expect(p5.words[2].isPreview, isFalse);
  });

  test('V2 Banded DP handles real phone-mic tlog_holdout artifacts without derailing the ayah', () {
    // 1. Stray single-letter breath glitch mid-ayah (`ه` before `ءالهتكم`)
    final a1 = RecitationAligner(verses: [
      _v(71, 23, 'وَقَالُواْ لَا تَذَرُنَّ ءَالِهَتَكُمۡ وَلَا تَذَرُنَّ وَدّٗا وَلَا سُوَاعٗا'),
    ]);
    final e1 = a1.commitTranscript('وقالوا لا تذرن ه ءالهتكم ولا تذرن ودا ولا سواعا');
    expect(e1.mismatchCount, 0);
    expect(e1.skippedCount, 0);
    expect(e1.accuracyPercent, 100);

    // 2. Stray leading breath glitch (`ا` before `بالذي`)
    final a2 = RecitationAligner(verses: [
      _v(78, 3, 'ٱلَّذِي هُمۡ فِيهِ مُخۡتَلِفُونَ ٣'),
    ]);
    final e2 = a2.commitTranscript('ا الذي هم فيه مختلفون');
    expect(e2.correctCount, 4);
    expect(e2.mismatchCount, 0);

    // 3. Two short words merged (`لما قام` -> `لمقام`)
    final a3 = RecitationAligner(verses: [
      _v(72, 19, 'وَأَنَّهُۥ لَمَّا قَامَ عَبۡدُ ٱللَّهِ يَدۡعُوهُ'),
    ]);
    final e3 = a3.commitTranscript('وانه لمقام عبد الله يدعوه');
    expect(e3.correctCount, 6);
    expect(e3.accuracyPercent, 100);

    // 4. Split + noisy consonant (`فسجد` -> `فن جد`)
    final a4 = RecitationAligner(verses: [
      _v(15, 30, 'فَسَجَدَ ٱلۡمَلَٰٓئِكَةُ كُلُّهُمۡ أَجۡمَعُونَ ٣٠'),
    ]);
    final e4 = a4.commitTranscript('فن جد المليكه كلهم اجمعون');
    expect(e4.correctCount, 4);
    expect(e4.accuracyPercent, 100);

    // 5. Hamza-seat double-ya (`شييا` <-> `شيا`)
    final a5 = RecitationAligner(verses: [
      _v(2, 48, 'لَا تَجۡزِي نَفۡسٌ عَن نَّفۡسٖ شَيۡـٔٗا'),
    ]);
    final e5 = a5.commitTranscript('لا تجزي نفس عن نفس شيا');
    expect(e5.correctCount, 6);
    expect(e5.accuracyPercent, 100);
  });
}
