import 'dart:convert';

import 'package:flutter/services.dart';

/// Compact offline CC0 1.0 Mutashabihat lookup service
/// (source: `Waqar144/Quran_Mutashabihat_Data`, Qari Idrees Al Asim).
///
/// Strictly Hafs Kufi base (`riwayaBase: hafs_kufi`). For non-Hafs riwayat,
/// returns empty rather than silently substituting shifted ayah numbers (CD-02).
class MutashabihatService {
  MutashabihatService._();
  static final MutashabihatService instance = MutashabihatService._();

  Map<String, List<({int surah, int ayah})>>? _pairs;

  Future<void> ensureLoaded() async {
    if (_pairs != null) return;
    try {
      final raw = await rootBundle.loadString('assets/quizzes/mutashabihat_v1.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final rawPairs = decoded['pairs'] as Map<String, dynamic>? ?? const {};
      final parsed = <String, List<({int surah, int ayah})>>{};
      rawPairs.forEach((key, val) {
        final list = <({int surah, int ayah})>[];
        for (final item in (val as List<dynamic>)) {
          final parts = (item as String).split(':');
          if (parts.length == 2) {
            final s = int.tryParse(parts[0]);
            final a = int.tryParse(parts[1]);
            if (s != null && a != null) {
              list.add((surah: s, ayah: a));
            }
          }
        }
        if (list.isNotEmpty) parsed[key] = list;
      });
      _pairs = parsed;
    } catch (_) {
      _pairs = const {};
    }
  }

  /// Returns matching Hafs Mutashabihat verses for `(surah, ayah)` within
  /// [sameSurahOnly] or across the entire Quran. Always empty on Warsh/Qalun
  /// until a verified per-pair mapping exists (zero silent fallback).
  List<({int surah, int ayah})> matchesFor({
    required int surahNumber,
    required int verseNumber,
    required bool isHafs,
    bool sameSurahOnly = false,
  }) {
    if (!isHafs) return const [];
    final list = _pairs?['$surahNumber:$verseNumber'];
    if (list == null || list.isEmpty) return const [];
    if (!sameSurahOnly) return list;
    return list.where((p) => p.surah == surahNumber).toList();
  }

  /// Counts how many verses in [surahNumber] have verified Mutashabihat links.
  int countInSurah(int surahNumber, {required bool isHafs}) {
    if (!isHafs || _pairs == null) return 0;
    final prefix = '$surahNumber:';
    return _pairs!.keys.where((k) => k.startsWith(prefix)).length;
  }
}
