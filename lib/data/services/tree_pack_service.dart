import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/models/quran_models.dart';

/// Loads validated declarative Surah mind-map tree packs from offline JSON assets.
/// ZERO canonical Quran verses are stored in tree packs — verse text resolves strictly
/// from immutable KFGQPC CanonicalVerse assets at runtime.
class TreePackService {
  static const int expectedSchemaVersion = 1;
  static const String defaultAssetPath = 'assets/trees/surah_trees.json';

  Future<List<SurahTreeSpec>> loadSurahTrees({String assetPath = defaultAssetPath}) async {
    final raw = await rootBundle.loadString(assetPath);
    return parseTreePackJson(raw);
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
