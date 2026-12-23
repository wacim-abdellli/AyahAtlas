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
}
