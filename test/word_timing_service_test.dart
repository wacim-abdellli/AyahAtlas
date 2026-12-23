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
}
