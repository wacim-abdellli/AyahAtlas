import 'dart:convert';

import 'package:flutter/services.dart';

import '../verse_explanations.dart';

/// Lazy-loaded offline reader for per-Surah Gharib & concise meaning JSON packs
/// (`assets/explanations/surah_XXX.json`). Cached in memory only for opened Surahs.
class ExplanationPackService {
  final Map<int, Map<int, VerseStudyNote>> _cache = {};

  Future<VerseStudyNote?> loadNote({
    required int surahNumber,
    required bool isWarsh,
    required int verseNumber,
  }) async {
    // Edition-aware canonical note key mapping for divergent Surahs
    final mappedKey = _mapWarshToNoteKey(surahNumber, isWarsh, verseNumber);

    // Check built-in curated notes for pilot Surahs 78 & 79 first
    final builtIn = lookupVerseStudyNote(
      surahNumber: surahNumber,
      isWarsh: isWarsh,
      verseNumber: verseNumber,
    );
    if (builtIn != null) return builtIn;

    final map = await _loadSurahPack(surahNumber);
    return map[mappedKey];
  }

  Future<Map<int, VerseStudyNote>> _loadSurahPack(int surahNumber) async {
    final existing = _cache[surahNumber];
    if (existing != null) return existing;

    final fileName = 'assets/explanations/surah_${surahNumber.toString().padLeft(3, '0')}.json';
    try {
      final raw = await rootBundle.loadString(fileName);
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final source = (json['sourceLabelAr'] as String?) ??
          'مستند إلى: المختصر في تفسير القرآن الكريم وكتب غريب القرآن';
      final review = (json['reviewNoticeAr'] as String?) ??
          'مسودة مساعدة — قيد المراجعة العلمية المعتمدة قبل الإطلاق العام';
      final notesRaw = (json['notes'] as Map<String, dynamic>?) ?? const {};
      final parsed = <int, VerseStudyNote>{};
      notesRaw.forEach((k, v) {
        final vNum = int.tryParse(k);
        if (vNum == null || v is! Map<String, dynamic>) return;
        final gList = ((v['gharib'] as List<dynamic>?) ?? const [])
            .map((e) => GharibGloss(
                  (e as Map<String, dynamic>)['word'] as String,
                  e['meaning'] as String,
                ))
            .toList();
        parsed[vNum] = VerseStudyNote(
          shortMeaningAr: v['shortMeaningAr'] as String,
          gharib: gList,
          sourceLabelAr: source,
          reviewNoticeAr: review,
        );
      });
      _cache[surahNumber] = parsed;
      return parsed;
    } catch (_) {
      _cache[surahNumber] = const {};
      return const {};
    }
  }

  int _mapWarshToNoteKey(int surahNumber, bool isWarsh, int verseNumber) {
    if (!isWarsh) return verseNumber;
    return switch (surahNumber) {
      1 => verseNumber == 7 ? 7 : verseNumber + 1,
      89 => verseNumber <= 14
          ? verseNumber
          : (verseNumber <= 16
              ? 15
              : (verseNumber <= 18
                  ? 16
                  : (verseNumber <= 24
                      ? verseNumber - 2
                      : (verseNumber <= 26 ? 23 : verseNumber - 3)))),
      96 => verseNumber <= 15 ? verseNumber : verseNumber - 1,
      99 => verseNumber <= 6 ? verseNumber : verseNumber - 1,
      101 => verseNumber == 1 ? 1 : verseNumber + 1,
      106 => verseNumber >= 5 ? 4 : verseNumber,
      _ => verseNumber,
    };
  }
}
