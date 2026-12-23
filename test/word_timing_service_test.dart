import 'package:ayah_atlas/data/services/ayat_timing_service.dart';
import 'package:ayah_atlas/data/services/word_timing_service.dart';
import 'package:ayah_atlas/domain/models/quran_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseApiJson preserves repeated words (Shatri 8:12), repairs len=2 segments (Alafasy 8:7), and expands early startMs', () {
    final table = SurahWordTimingTable.parseApiJson(
      qdcId: 4,
      surahNumber: 8,
      expectedVerseCount: 2,
      root: {
        'audio_file': {
          'audio_url': 'https://example.com/8.mp3',
          'timestamps': [
            {
              'verse_key': '8:7',
              'timestamp_from': 10000,
              'timestamp_to': 15000,
              'duration': -5000, // corrupted negative duration metadata on QDC
              'segments': [
                [1, 10000, 11000],
                [2, 11000, 12500],
                [3, 12500], // 2-element truncated trailing segment
              ],
            },
            {
              'verse_key': '8:12',
              'timestamp_from': 20600, // later than seg[0].startMs=20000!
              'timestamp_to': 28000,
              'duration': -7400,
              'segments': [
                [1, 20000, 20600],
                [2, 20600, 21500],
                [20, 22000, 23000],
                [20, 24300, 25200], // reciter repeated word 20 after 1.3s breath!
                [21, 25200, 26000],
              ],
            },
          ],
        },
      },
    );

    expect(table, isNotNull);
    final a7 = table!.forAyah(7)!;
    expect(a7.segments.length, 3);
    expect(a7.segments.last.wordNumber, 3);
    expect(a7.segments.last.endMs, 15000);

    final a12 = table.forAyah(12)!;
    // Start expanded to include early seg[0]
    expect(a12.startMs, 20000);
    expect(table.ayahAtPositionMs(20100), 12);
    expect(a12.wordAtPositionMs(20100), 1);

    // During 1.3s breath right before repeated word 20, highlight stays on word 20!
    expect(a12.wordAtPositionMs(22500), 20);
    expect(a12.wordAtPositionMs(23800), 20);
    expect(a12.wordAtPositionMs(24700), 20);
    expect(a12.wordAtPositionMs(25500), 21);
  });

  test('buildTajweedWeightedTable allocates far longer duration to Madd Lazim words across riwayat', () {
    const ayahTiming = SurahTimingTable(
      readId: 99,
      surahNumber: 1,
      hasBasmalahZero: false,
      verses: [AyahTimingSpan(ayah: 7, startMs: 0, endMs: 10000)],
    );
    const verses = [
      CanonicalVerse(
        verseUid: '1:7',
        editionId: 'kfgqpc-hafs-kufi-v1',
        surahNumber: 1,
        verseNumber: 7,
        textUthmani: 'صِرَٰطَ ٱلَّذِينَ أَنۡعَمۡتَ عَلَيۡهِمۡ غَيۡرِ ٱلۡمَغۡضُوبِ عَلَيۡهِمۡ وَلَا ٱلضَّآلِّينَ ٧',
        searchNormalized: '',
        sha256VerseHash: '',
      ),
    ];

    final wt = SurahWordTimingTable.buildTajweedWeightedTable(
      readId: 99,
      surahNumber: 1,
      ayahTiming: ayahTiming,
      verses: verses,
    );
    final a7 = wt.forAyah(7)!;
    expect(a7.segments.length, 9);
    final shortWaLa = a7.segments[7].endMs - a7.segments[7].startMs;
    final longMadd = a7.segments[8].endMs - a7.segments[8].startMs;
    // Word 9 (ٱلضَّآلِّينَ) has Madd Lazim (~6 harakat) so must be dramatically longer than وَلَا
    expect(longMadd, greaterThan(shortWaLa * 4));
    expect(a7.segments.last.endMs, 10000);
  });

  test('buildTajweedWeightedTable skips standalone Rub-el-Hizb ۞ symbol', () {
    const ayahTiming = SurahTimingTable(
      readId: 99,
      surahNumber: 8,
      hasBasmalahZero: false,
      verses: [AyahTimingSpan(ayah: 22, startMs: 0, endMs: 5000)],
    );
    const verses = [
      CanonicalVerse(
        verseUid: '8:22',
        editionId: 'kfgqpc-hafs-kufi-v1',
        surahNumber: 8,
        verseNumber: 22,
        textUthmani: '۞ إِنَّ شَرَّ ٱلدَّوَآبِّ عِندَ ٱللَّهِ ٱلصُّمُّ ٱلۡبُكۡمُ ٱلَّذِينَ لَا يَعۡقِلُونَ ٢٢',
        searchNormalized: '',
        sha256VerseHash: '',
      ),
    ];
    final wt = SurahWordTimingTable.buildTajweedWeightedTable(
      readId: 99,
      surahNumber: 8,
      ayahTiming: ayahTiming,
      verses: verses,
    );
    expect(wt.forAyah(22)!.segments.length, 10);
    expect(wt.forAyah(22)!.segments.first.wordNumber, 1);
  });

  test('parseApiJson smooths isolated backward glitches while preserving genuine phrase repeats', () {
    final table = SurahWordTimingTable.parseApiJson(
      qdcId: 7,
      surahNumber: 8,
      expectedVerseCount: 1,
      root: {
        'audio_file': {
          'audio_url': 'https://example.com/8.mp3',
          'timestamps': [
            {
              'verse_key': '8:2',
              'timestamp_from': 31905,
              'timestamp_to': 62950,
              'segments': [
                [9, 40905, 41715],
                [10, 41715, 42615],
                [14, 46655, 48575],
                // Genuine multi-word phrase repeat (9->10): MUST stay!
                [9, 48605, 49795],
                [10, 49795, 50655],
                [14, 54745, 55925],
                // Isolated aligner glitch (14 -> 2 -> 15): MUST hold 14!
                [2, 55925, 57235],
                [15, 57235, 58025],
              ],
            },
          ],
        },
      },
    )!;
    final a2 = table.forAyah(2)!;
    expect(a2.wordAtPositionMs(49000), 9);
    expect(a2.wordAtPositionMs(50000), 10);
    expect(a2.wordAtPositionMs(56500), 14);
    expect(a2.wordAtPositionMs(57500), 15);
  });

  test('parseApiJson repairs truncated tail (Shatri 8:33) and remaps split/merge ayahs (8:6 & 15:7)', () {
    const v8_33 = CanonicalVerse(
      verseUid: '8:33',
      editionId: 'kfgqpc-hafs-kufi-v1',
      surahNumber: 8,
      verseNumber: 33,
      textUthmani: 'وَمَا كَانَ ٱللَّهُ لِيُعَذِّبَهُمۡ وَأَنتَ فِيهِمۡۚ وَمَا كَانَ ٱللَّهُ مُعَذِّبَهُمۡ وَهُمۡ يَسۡتَغۡفِرُونَ ٣٣',
      searchNormalized: '',
      sha256VerseHash: '',
    );
    final t8 = SurahWordTimingTable.parseApiJson(
      qdcId: 4,
      surahNumber: 8,
      expectedVerseCount: 2,
      verses: const [v8_33],
      root: {
        'audio_file': {
          'audio_url': 'https://example.com/8.mp3',
          'timestamps': [
            {
              'verse_key': '8:6',
              'timestamp_from': 0,
              'timestamp_to': 10000,
              'segments': [
                [1, 0, 1000],
                [2, 1000, 1500],
                [3, 1500, 2500],
                [4, 2500, 3500], // QDC joined بَعْدَ مَا
                [5, 3500, 4500], // QDC تَبَيَّنَ -> KFGQPC word 6
              ],
            },
            {
              'verse_key': '8:33',
              'timestamp_from': 563805,
              'timestamp_to': 577009,
              'segments': [
                [1, 563805, 564335],
                [2, 564405, 564885],
                [3, 564885, 565725],
                [4, 565765, 567145],
                [5, 567145, 568265],
                [6, 568285, 569585],
              ],
            },
          ],
        },
      },
    )!;

    // 8:6 split QDC word 4 -> KFGQPC words 4 & 5, shifted 5 -> 6
    final a6 = t8.forAyah(6)!;
    expect(a6.segments.length, 6);
    expect(a6.segments[3].wordNumber, 4);
    expect(a6.segments[4].wordNumber, 5);
    expect(a6.segments[5].wordNumber, 6);

    // 8:33 kept real words 1..6 and filled missing words 7..12 to 577009
    final a33 = t8.forAyah(33)!;
    expect(a33.segments.length, 12);
    expect(a33.segments[5].endMs, 569585);
    expect(a33.segments[6].wordNumber, 7);
    expect(a33.segments.last.wordNumber, 12);
    expect(a33.segments.last.endMs, 577009);

    // 15:7 merges QDC words 1 & 2 -> KFGQPC word 1, shifts 3 -> 2
    final t15 = SurahWordTimingTable.parseApiJson(
      qdcId: 7,
      surahNumber: 15,
      expectedVerseCount: 1,
      root: {
        'audio_file': {
          'audio_url': 'https://example.com/15.mp3',
          'timestamps': [
            {
              'verse_key': '15:7',
              'timestamp_from': 0,
              'timestamp_to': 5000,
              'segments': [
                [1, 0, 500],
                [2, 500, 1000],
                [3, 1000, 2000],
              ],
            },
          ],
        },
      },
    )!;
    final a7 = t15.forAyah(7)!;
    expect(a7.segments.length, 2);
    expect(a7.segments[0].wordNumber, 1);
    expect(a7.segments[0].endMs, 1000);
    // Round-trip through disk cache JSON must NOT double-remap 8:6 or 15:7!
    final t8Reload = SurahWordTimingTable.parseApiJson(
      qdcId: 4,
      surahNumber: 8,
      expectedVerseCount: 2,
      verses: const [v8_33],
      root: t8.toCompactJson(),
    )!;
    expect(t8Reload.forAyah(6)!.segments.length, 6);
    expect(t8Reload.forAyah(6)!.segments[5].wordNumber, 6);

    final t15Reload = SurahWordTimingTable.parseApiJson(
      qdcId: 7,
      surahNumber: 15,
      expectedVerseCount: 1,
      root: t15.toCompactJson(),
    )!;
    expect(t15Reload.forAyah(7)!.segments.length, 2);
    expect(t15Reload.forAyah(7)!.segments[1].wordNumber, 2);
  });
}
