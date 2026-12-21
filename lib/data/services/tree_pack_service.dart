import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/models/quran_models.dart';

/// Loads validated modular per-Surah mind-map tree packs (`assets/trees/index.json` +
/// `assets/trees/surah_XXX.json`). Zero canonical Quran text is stored in tree packs —
/// every verse resolves dynamically from immutable KFGQPC CanonicalVerse SQLite storage.
class TreePackService {
  static const int expectedSchemaVersion = 1;
  static const String indexAssetPath = 'assets/trees/index.json';
  static const String defaultAssetPath = 'assets/trees/surah_trees.json';

  Future<List<SurahTreeSpec>> loadSurahTrees() async {
    try {
      final rawIndex = await rootBundle.loadString(indexAssetPath);
      final idxJson = jsonDecode(rawIndex) as Map<String, dynamic>;
      final version = (idxJson['schemaVersion'] as num?)?.toInt();
      if (version != expectedSchemaVersion) {
        throw FormatException('Unsupported tree index schemaVersion: $version');
      }
      final files = (idxJson['packs'] as List<dynamic>).cast<String>();
      final out = <SurahTreeSpec>[];
      for (final filePath in files) {
        final rawSurah = await rootBundle.loadString(filePath);
        out.add(parseSingleSurahPackJson(rawSurah));
      }
      return out;
    } catch (_) {
      final raw = await rootBundle.loadString(defaultAssetPath);
      return parseTreePackJson(raw);
    }
  }

  static SurahTreeSpec parseSingleSurahPackJson(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final version = (decoded['schemaVersion'] as num?)?.toInt();
    if (version != expectedSchemaVersion) {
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
