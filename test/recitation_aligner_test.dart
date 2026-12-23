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
  test('classifyWordMatch rejects ALL Mutashabihat traps with exact diagnostic reasons', () {
    expect(classifyWordMatch(foldArabicForAsr('قَالَ'), foldArabicForAsr('قُلۡ')), 'REJECT_SHORT_WORD');
    expect(classifyWordMatch(foldArabicForAsr('تَعۡلَمُونَ'), foldArabicForAsr('يَعۡلَمُونَ')), 'REJECT_PREFIX_SWAP');
    expect(classifyWordMatch(foldArabicForAsr('خَٰلِدُونَ'), foldArabicForAsr('خَٰلِدِينَ')), 'REJECT_CASE_ENDING');
    expect(classifyWordMatch(foldArabicForAsr('مِنۡهُمۡ'), foldArabicForAsr('مِنكُمۡ')), 'REJECT_PRONOUN_SWAP');
    expect(classifyWordMatch(foldArabicForAsr('لَهُمۡ'), foldArabicForAsr('لَكُمۡ')), 'REJECT_SHORT_WORD');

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

  test('Cases A/B/F/I: normal flow, pause, repeat/restart, noise & Al-Fatihah Basmalah', () {
    final aligner = RecitationAligner(verses: [
      _v(112, 1, 'قُلۡ هُوَ ٱللَّهُ أَحَدٌ ١'),
      _v(112, 2, 'ٱللَّهُ ٱلصَّمَدُ ٢'),
      _v(112, 3, 'لَمۡ يَلِدۡ وَلَمۡ يُولَدۡ ٣'),
      _v(112, 4, 'وَلَمۡ يَكُن لَّهُۥ كُفُوًا أَحَدُۢ ٤'),
    ]);

    // Case I: empty / interior breath noise does not advance or penalize
    var ev = aligner.commitTranscript('');
    expect(ev.cursor, 0);
    expect(ev.wrongAttemptsCount, 0);

    // Case A + opening stripping
    ev = aligner.commitTranscript('اعوذ بالله من الشيطن الرجيم بسم الله الرحمن الرحيم ه قل هو الله احد');
    expect(ev.cursor, 4);
    expect(ev.lastEvent, ReciteEventKind.accepted);
    expect(ev.accuracyPercent, 100);

    // Case F: restarting ayah 1 harmlessly is ignored
    ev = aligner.commitTranscript('قل هو الله احد');
    expect(ev.cursor, 4);
    expect(ev.lastEvent, ReciteEventKind.repeatIgnored);
    expect(ev.wrongAttemptsCount, 0);

    // Case B: silence/empty chunk changes nothing
    ev = aligner.commitTranscript('');
    expect(ev.cursor, 4);
    expect(ev.isComplete, isFalse);

    // Case H: stops halfway through last ayah -> MUST NOT complete!
    ev = aligner.commitTranscript('الله الصمد لم يلد ولم يولد ولم يكن');
    expect(ev.cursor, 12);
    expect(ev.isComplete, isFalse);

    // Only completes when the very last word is actually recited!
    ev = aligner.commitTranscript('له كفوا احد');
    expect(ev.isComplete, isTrue);
    expect(ev.lastEvent, ReciteEventKind.completed);
    expect(ev.accuracyPercent, 100);
  });

  test('Cases C/D/G: wrong word locks once, skipped word detected without advancing, same-breath self-correction', () {
    final aligner = RecitationAligner(verses: [
      _v(108, 1, 'إِنَّآ أَعۡطَيۡنَٰكَ ٱلۡكَوۡثَرَ ١'),
      _v(108, 2, 'فَصَلِّ لِرَبِّكَ وَٱنۡحَرۡ ٢'),
      _v(108, 3, 'إِنَّ شَانِئَكَ هُوَ ٱلۡأَبۡتَرُ ٣'),
    ]);

    var ev = aligner.commitTranscript('انا اعطينك الكوثر');
    expect(ev.cursor, 3);

    // Case D: skips 'لِرَبِّكَ' and says 'وَانْحَرْ' -> MUST LOCK & diagnose skippedWordAhead!
    ev = aligner.commitTranscript('فصل وانحر');
    expect(ev.cursor, 4);
    expect(ev.lastEvent, ReciteEventKind.skippedWordAhead);
    expect(ev.wrongAttemptsCount, 1); // Single mistake dedup!
    expect(ev.words[5].status, RecitedWordStatus.pending);

    // Fixes 'لِرَبِّكَ وَانْحَرْ'
    ev = aligner.commitTranscript('لربك وانحر');
    expect(ev.cursor, 6);
    expect(ev.words[4].isFixedAfterRetry, isTrue);
    expect(ev.words[4].status, RecitedWordStatus.mismatch);

    // Case G: same-breath self-correction (`ان حاسدك شانئك هو الابتر`)!
    ev = aligner.commitTranscript('ان حاسدك شانئك هو الابتر');
    expect(ev.cursor, 10);
    expect(ev.isComplete, isTrue);
    expect(ev.words[7].status, RecitedWordStatus.mismatch); // Honest first-try slip
    expect(ev.words[7].isFixedAfterRetry, isTrue);
    expect(ev.accuracyPercent, 80); // 8/10 first-try!
  });

  test('Case E: jumping to a later ayah locks on current ayah and reports jumpedToVerse', () {
    final aligner = RecitationAligner(verses: [
      _v(112, 1, 'قُلۡ هُوَ ٱللَّهُ أَحَدٌ ١'),
      _v(112, 2, 'ٱللَّهُ ٱلصَّمَدُ ٢'),
      _v(112, 3, 'لَمۡ يَلِدۡ وَلَمۡ يُولَدۡ ٣'),
      _v(112, 4, 'وَلَمۡ يَكُن لَّهُۥ كُفُوًا أَحَدُۢ ٤'),
    ]);
    var ev = aligner.commitTranscript('قل هو الله احد');
    expect(ev.cursor, 4);

    // Jumps straight from ayah 2 to ayah 3!
    ev = aligner.commitTranscript('لم يلد ولم يولد');
    expect(ev.cursor, 4); // STILL locked on ayah 2!
    expect(ev.lastEvent, ReciteEventKind.jumpedAyahAhead);
    expect(ev.jumpedToVerse, 3);
    expect(ev.isComplete, isFalse);
  });

  test('Case H/J: preview NEVER completes, manual hint advances 1 word, and Uthmani quirks pass', () {
    final aligner = RecitationAligner(verses: [
      _v(1, 1, 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ١'),
    ]);
    final pFull = aligner.previewTranscript('بسم الله الرحمن الرحيم');
    expect(pFull.isPreview, isTrue);
    expect(pFull.isComplete, isFalse);
    expect(aligner.snapshot().cursor, 0);

    aligner.revealNextWord();
    expect(aligner.snapshot().cursor, 1);
    expect(aligner.snapshot().words[0].status, RecitedWordStatus.skipped);
    expect(aligner.commitTranscript('الله الرحمن الرحيم').isComplete, isTrue);

    // Uthmani orthography quirks
    expect(
      RecitationAligner(verses: [_v(2, 3, 'وَيُقِيمُونَ ٱلصَّلَوٰةَ')])
          .commitTranscript('ويقيمون الصلاة')
          .isComplete,
      isTrue,
    );
    expect(
      RecitationAligner(verses: [_v(2, 2, 'هُدࣰ ى لِّلۡمُتَّقِينَ ٢')])
          .commitTranscript('هدي للمتقين')
          .isComplete,
      isTrue,
    );
    expect(
      RecitationAligner(verses: [_v(2, 21, 'يَٰٓأَيُّهَا ٱلنَّاسُ')])
          .commitTranscript('يا ايها الناس')
          .isComplete,
      isTrue,
    );
    expect(
      RecitationAligner(verses: [_v(72, 19, 'وَأَنَّهُۥ لَمَّا قَامَ عَبۡدُ ٱللَّهِ')])
          .commitTranscript('وانه لمقام عبد الله')
          .isComplete,
      isTrue,
    );
  });

  test('Surah 2:1-2 Muqatta\'at (Alif-Lam-Meem) and dagger-alif (ذالك/الكتاب) match accurately', () {
    final s2 = [
      _v(2, 1, 'الٓمٓ\u00a0١'),
      _v(2, 2, 'ذَٰلِكَ ٱلۡكِتَٰبُ لَا رَيۡبَۛ فِيهِۛ هُدٗى لِّلۡمُتَّقِينَ\u00a0٢'),
    ];

    // Direct ASR form ('الم')
    var aligner = RecitationAligner(verses: s2);
    var ev = aligner.commitTranscript('الم');
    expect(ev.cursor, 1);
    expect(ev.activeVerseNumber, 2);

    // Spelled-out form ('الف لام ميم') + dagger alif spelling ('ذالك الكتاب')
    aligner = RecitationAligner(verses: s2);
    ev = aligner.previewTranscript('الف لام ميم ذالك الكتاب لا ريب فيه');
    expect(ev.cursor, 6);
    expect(ev.isPreview, isTrue);
    expect(ev.isComplete, isFalse);

    ev = aligner.commitTranscript('الف لام ميم ذالك الكتاب لا ريب فيه هدى للمتقين');
    expect(ev.isComplete, isTrue);
    expect(ev.accuracyPercent, 100);

    // Split Muqatta'at ('ا ل م')
    expect(RecitationAligner(verses: [_v(2, 1, 'الٓمٓ\u00a0١')]).commitTranscript('ا ل م').isComplete, isTrue);

    // Dagger-alif NEVER loosens non-dagger short words like `قُلْ` != `قَالَ`
    expect(classifyWordMatch(foldArabicForAsr('قال'), foldArabicForAsr('قل'), targetHasDaggerAlif: false), 'REJECT_SHORT_WORD');
    expect(classifyWordMatch(foldArabicForAsr('ذالك'), foldArabicForAsr('ذلك'), targetHasDaggerAlif: true), 'MATCH_DAGGER_ALIF');
  });

  test('Zero blind-skeleton collisions: all 1,261-style traps rejected, exact U+0670 homographs pass', () {
    // Same bare letters, DIFFERENT meaning without U+0670 -> MUST REJECT!
    final rejectPairs = [
      ('يَقۡتُلُونَ', 'يقاتلون'),
      ('يَخۡدَعُونَ', 'يخادعون'),
      ('كَافِرٌ', 'كفار'),
      ('كُفَّارٌ', 'كافر'),
      ('عَابِدٌ', 'عباد'),
      ('عَبۡدًا', 'عابد'),
      ('نَاصِرٌ', 'انصار'),
      ('نَصۡرًا', 'ناصر'),
      ('طَعَامٌ', 'اطعم'),
      ('شَاكِرًا', 'شكرا'),
      ('نَهَرٌ', 'نهار'),
      ('ٱلسَّاعَةُ', 'السعه'),
      ('قُرۡءَانٌ', 'قرناء'),
    ];
    for (final (rawTarget, wrongHeard) in rejectPairs) {
      final a = RecitationAligner(verses: [_v(2, 1, rawTarget)]);
      final ev = a.commitTranscript(wrongHeard);
      expect(ev.isComplete, isFalse, reason: '$wrongHeard must NOT match $rawTarget');
      expect(ev.lastEvent, ReciteEventKind.wrongWord);
      expect(ev.lastWrongSimilarity, isNotNull);
    }

    // WITH exact canonical U+0670 dagger alif -> MUST PASS!
    expect(RecitationAligner(verses: [_v(2, 244, 'يُقَٰتِلُونَ')]).commitTranscript('يقاتلون').isComplete, isTrue);
    expect(RecitationAligner(verses: [_v(2, 9, 'يُخَٰدِعُونَ')]).commitTranscript('يخادعون').isComplete, isTrue);
    expect(RecitationAligner(verses: [_v(1, 2, 'ٱلۡعَٰلَمِينَ')]).commitTranscript('العالمين').isComplete, isTrue);
    expect(RecitationAligner(verses: [_v(2, 3, 'ٱلصَّلَوٰةَ')]).commitTranscript('الصلاه').isComplete, isTrue);
    expect(RecitationAligner(verses: [_v(2, 3, 'يُؤۡمِنُونَ')]).commitTranscript('يومنون').isComplete, isTrue);
    expect(RecitationAligner(verses: [_v(2, 9, 'ءَامَنُواْ')]).commitTranscript('امنوا').isComplete, isTrue);
    expect(RecitationAligner(verses: [_v(2, 14, 'مُسۡتَهۡزِءُونَ')]).commitTranscript('مستهزيون').isComplete, isTrue);
    expect(RecitationAligner(verses: [_v(2, 61, 'بِٱلنَّبِيِّـۧنَ')]).commitTranscript('بالنبيين').isComplete, isTrue);
  });

  test('Last-breath strictness: wrong last word, trailing extra word & zero preview leak', () {
    final al = RecitationAligner(verses: [_v(112, 1, 'قُلۡ هُوَ ٱللَّهُ أَحَدٌ ١')]);

    // Preview NEVER reveals words inside `words`!
    final pv = al.previewTranscript('قل هو الله');
    expect(pv.isPreview, isTrue);
    expect(pv.isComplete, isFalse);
    expect(pv.words.every((w) => w.status == RecitedWordStatus.pending), isTrue);

    // Wrong last word MUST lock and NOT complete!
    final wrongLast = al.commitTranscript('قل هو الله صمد');
    expect(wrongLast.isComplete, isFalse);
    expect(wrongLast.cursor, 3);
    expect(wrongLast.lastWrongHeard, 'صمد');
    expect(wrongLast.lastEvent, ReciteEventKind.wrongWord);

    // Trailing wrong word right after completing the last word MUST NOT complete silently!
    final al2 = RecitationAligner(verses: [_v(112, 1, 'قُلۡ هُوَ ٱللَّهُ أَحَدٌ ١')]);
    final extra = al2.commitTranscript('قل هو الله احد خطا');
    expect(extra.isComplete, isFalse);
    expect(extra.trailingWrongWords, ['خطا']);
    expect(extra.lastEvent, ReciteEventKind.wrongWord);

    // Lone 1-letter wrong utterance MUST NOT be silently ignored!
    final al3 = RecitationAligner(verses: [_v(112, 1, 'قُلۡ هُوَ ٱللَّهُ أَحَدٌ ١')]);
    final lone = al3.commitTranscript('ه');
    expect(lone.cursor, 0);
    expect(lone.lastEvent, ReciteEventKind.wrongWord);
  });

  test('Strict Ayah-Lock: cannot continue to next ayah until wrong ayah is fixed', () {
    final al = RecitationAligner(verses: [
      _v(112, 1, 'قُلۡ هُوَ ٱللَّهُ أَحَدٌ ١'),
      _v(112, 2, 'ٱللَّهُ ٱلصَّمَدُ ٢'),
      _v(112, 3, 'لَمۡ يَلِدۡ وَلَمۡ يُولَدۡ ٣'),
    ]);

    // Wrong last word in ayah 1 locks ayah 1!
    var ev = al.commitTranscript('قل هو الله صمد');
    expect(ev.isVerseLocked, isTrue);
    expect(ev.lockedVerseNumber, 1);
    expect(ev.activeVerseNumber, 1);

    // Trying to skip past via hint MUST NOT advance a locked mistake!
    expect(al.revealNextWord(), isFalse);
    expect(al.snapshot().cursor, 3);
    expect(al.snapshot().lockedVerseNumber, 1);

    // Trying to recite ayah 2 (`الله الصمد`) while ayah 1 is wrong -> BLOCKED!
    ev = al.commitTranscript('الله الصمد');
    expect(ev.cursor, 3);
    expect(ev.isVerseLocked, isTrue);
    expect(ev.lockedVerseNumber, 1);
    expect(ev.lastEvent, ReciteEventKind.jumpedAyahAhead);
    expect(ev.jumpedToVerse, 2);

    // Trying to jump all the way to ayah 3 -> STILL BLOCKED!
    ev = al.commitTranscript('لم يلد ولم يولد');
    expect(ev.cursor, 3);
    expect(ev.lockedVerseNumber, 1);
    expect(ev.lastEvent, ReciteEventKind.jumpedAyahAhead);
    expect(ev.jumpedToVerse, 3);

    // Re-reciting ayah 1 correctly unlocks ayah 2!
    ev = al.commitTranscript('قل هو الله احد');
    expect(ev.cursor, 4);
    expect(ev.isVerseLocked, isFalse);
    expect(ev.lockedVerseNumber, isNull);
    expect(ev.activeVerseNumber, 2);

    // Now ayah 2 proceeds cleanly!
    ev = al.commitTranscript('الله الصمد');
    expect(ev.cursor, 6);
    expect(ev.activeVerseNumber, 3);
  });
}
