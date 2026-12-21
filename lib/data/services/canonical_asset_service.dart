import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/models/quran_models.dart';

/// Reads immutable canonical KFGQPC Hafs & Warsh verses directly from offline bundled assets.
/// Works 100% offline on Infinix/Android/iOS — zero laptop server needed!
class CanonicalAssetService {
  Map<String, dynamic>? _cachedBundle;

  Future<Map<String, dynamic>> _loadBundle() async {
    if (_cachedBundle != null) return _cachedBundle!;
    final raw = await rootBundle.loadString('assets/data/pilot-canonical-bundle.json');
    _cachedBundle = jsonDecode(raw) as Map<String, dynamic>;
    return _cachedBundle!;
  }

  Future<List<CanonicalVerse>> loadSurahVerses(String editionId, int surahNumber) async {
    final bundle = await _loadBundle();
    final editions = bundle['editions'] as Map<String, dynamic>;
    final ed = editions[editionId] as Map<String, dynamic>?;
    if (ed == null) return [];
    final surahs = ed['surahs'] as Map<String, dynamic>;
    final list = surahs[surahNumber.toString()] as List<dynamic>?;
    if (list == null) return [];
    return list
        .map((e) => CanonicalVerse.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<CanonicalVerse>> loadAllEditionVerses(String editionId) async {
    final bundle = await _loadBundle();
    final editions = bundle['editions'] as Map<String, dynamic>;
    final ed = editions[editionId] as Map<String, dynamic>?;
    if (ed == null) return [];
    final surahs = ed['surahs'] as Map<String, dynamic>;
    final out = <CanonicalVerse>[];
    final sortedKeys = surahs.keys.toList()..sort((a, b) => int.parse(a).compareTo(int.parse(b)));
    for (final k in sortedKeys) {
      final list = surahs[k] as List<dynamic>;
      out.addAll(list.map((e) => CanonicalVerse.fromJson(e as Map<String, dynamic>)));
    }
    return out;
  }
}
