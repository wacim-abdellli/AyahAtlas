import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/models/quran_models.dart';

/// Lightweight metadata entry from `assets/trees/index.json` so app startup
/// never parses all 114 Surah JSON files sequentially.
class TreeIndexEntry {
  const TreeIndexEntry({
    required this.surahNumber,
    required this.assetPath,
    this.reviewStatus,
  });

  final int surahNumber;
  final String assetPath;
  final String? reviewStatus;
}

/// Loads validated modular per-Surah mind-map tree packs (`assets/trees/index.json` +
/// `assets/trees/surah_XXX.json`) lazily on demand and caches opened Surahs in memory.
/// Zero canonical Quran text is stored in tree packs — every verse resolves dynamically
/// from immutable KFGQPC CanonicalVerse SQLite storage.
class TreePackService {
  static const int expectedSchemaVersion = 1;
  static const String indexAssetPath = 'assets/trees/index.json';
  static const String defaultAssetPath = 'assets/trees/surah_trees.json';

  final Map<int, SurahTreeSpec> _cache = {};
  Map<int, TreeIndexEntry>? _indexMap;
  bool _allLoaded = false;

  Future<Map<int, TreeIndexEntry>> loadIndexEntries() async {
    final existing = _indexMap;
    if (existing != null) return existing;

    final rawIndex = await rootBundle.loadString(indexAssetPath);
    final idxJson = jsonDecode(rawIndex) as Map<String, dynamic>;
    final version = (idxJson['schemaVersion'] as num?)?.toInt();
    if (version != expectedSchemaVersion) {
      throw FormatException('Unsupported tree index schemaVersion: $version');
    }
    final files = (idxJson['packs'] as List<dynamic>).cast<String>();
    final map = <int, TreeIndexEntry>{};
    final numRe = RegExp(r'surah_(\d{3})\.json$');
    for (final filePath in files) {
      final m = numRe.firstMatch(filePath);
      if (m == null) continue;
      final sNo = int.parse(m.group(1)!);
      map[sNo] = TreeIndexEntry(surahNumber: sNo, assetPath: filePath);
    }
    _indexMap = map;
    return map;
  }

  SurahTreeSpec? getCached(int surahNumber) => _cache[surahNumber];

  /// Lazy O(1) single-Surah load (~1-3ms first hit, instant thereafter).
  Future<SurahTreeSpec?> loadSurahTree(int surahNumber) async {
    final cached = _cache[surahNumber];
    if (cached != null) return cached;

    try {
      final idx = await loadIndexEntries();
      final entry = idx[surahNumber];
      if (entry == null) return null;
      final rawSurah = await rootBundle.loadString(entry.assetPath);
      final spec = parseSingleSurahPackJson(rawSurah);
      _cache[surahNumber] = spec;
      return spec;
    } catch (_) {
      return null;
    }
  }

  /// Loads all packs in bounded batches (used only when explicitly needed, e.g. branch search).
  Future<List<SurahTreeSpec>> loadSurahTrees() async {
    if (_allLoaded && _indexMap != null && _cache.length >= _indexMap!.length) {
      return _cache.values.toList()..sort((a, b) => a.surahNumber.compareTo(b.surahNumber));
    }
    try {
      final idx = await loadIndexEntries();
      final missing = idx.keys.where((k) => !_cache.containsKey(k)).toList()..sort();
      // Bounded parallel batching avoids blocking startup frame loop
      const batchSize = 12;
      for (var i = 0; i < missing.length; i += batchSize) {
        final slice = missing.skip(i).take(batchSize);
        await Future.wait(slice.map((sNo) => loadSurahTree(sNo)));
      }
      _allLoaded = true;
      return _cache.values.toList()..sort((a, b) => a.surahNumber.compareTo(b.surahNumber));
    } catch (_) {
      final raw = await rootBundle.loadString(defaultAssetPath);
      final list = parseTreePackJson(raw);
      for (final s in list) {
        _cache[s.surahNumber] = s;
      }
      return list;
    }
  }

  static SurahTreeSpec parseSingleSurahPackJson(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final version = (decoded['schemaVersion'] as num?)?.toInt();
    if (version != expectedSchemaVersion && version != 2) {
      throw FormatException('Unsupported single Surah pack schemaVersion: $version');
    }
    return SurahTreeSpec.fromJson(
      decoded['surah'] as Map<String, dynamic>,
      reviewStatus: decoded['reviewStatus'] as String?,
    );
  }

  static List<SurahTreeSpec> parseTreePackJson(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final version = (decoded['schemaVersion'] as num?)?.toInt();
    if (version != expectedSchemaVersion) {
      throw FormatException('Unsupported tree pack schemaVersion: $version (expected $expectedSchemaVersion)');
    }
    final list = decoded['surahs'] as List<dynamic>;
    return list
        .map((e) => SurahTreeSpec.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
