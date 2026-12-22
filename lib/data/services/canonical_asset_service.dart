import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../domain/models/quran_models.dart';

/// Fast offline indexed SQLite reader for ALL 114 Surahs:
/// Hafs Kufi (`6,236`) + Warsh Madani II (`6,214`) + Qalun Madani II (`6,214`) = `18,664` verses!
/// Copies `assets/data/quran_canonical_v2.db` once to device storage on first run or upgrade.
class CanonicalAssetService {
  static const String _dbAssetPath = 'assets/data/quran_canonical_v3.db';
  static const String _dbFileName = 'quran_canonical_v3.db';

  Database? _db;

  Future<Database> _openDb() async {
    if (_db != null) return _db!;
    final dbDir = await getDatabasesPath();
    final targetPath = p.join(dbDir, _dbFileName);
    final targetFile = File(targetPath);

    if (!await targetFile.exists() || await targetFile.length() < 100000) {
      await targetFile.parent.create(recursive: true);
      final data = await rootBundle.load(_dbAssetPath);
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      await targetFile.writeAsBytes(bytes, flush: true);
    }

    _db = await openDatabase(targetPath, readOnly: true);
    return _db!;
  }

  Future<List<SurahCatalogEntry>> loadSurahCatalog() async {
    final db = await _openDb();
    final rows = await db.query('surahs', orderBy: 'surah_number ASC');
    return [
      for (final r in rows)
        SurahCatalogEntry(
          surahNumber: r['surah_number'] as int,
          nameAr: r['name_ar'] as String,
          nameEn: r['name_en'] as String,
          revelationPlace: r['revelation_place'] as String,
          hafsCount: r['hafs_count'] as int,
          warshCount: r['warsh_count'] as int,
          qalunCount: (r['qalun_count'] as int?) ?? (r['warsh_count'] as int),
          juzStart: r['juz_start'] as int,
          pageStart: r['page_start'] as int,
        ),
    ];
  }

  Future<List<CanonicalVerse>> loadSurahVerses(String editionId, int surahNumber) async {
    final db = await _openDb();
    final rows = await db.query(
      'verses',
      where: 'edition_id = ? AND surah_number = ?',
      whereArgs: [editionId, surahNumber],
      orderBy: 'verse_number ASC',
    );
    return [for (final r in rows) _fromRow(r)];
  }

  Future<List<CanonicalVerse>> searchVerses(
    String editionId,
    String normalizedQuery, {
    int limit = 30,
  }) async {
    if (normalizedQuery.length < 2) return const [];
    final db = await _openDb();
    final rows = await db.query(
      'verses',
      where: 'edition_id = ? AND search_normalized LIKE ?',
      whereArgs: [editionId, '%$normalizedQuery%'],
      orderBy: 'surah_number ASC, verse_number ASC',
      limit: limit,
    );
    return [for (final r in rows) _fromRow(r)];
  }

  Future<List<CanonicalVerse>> loadAllEditionVerses(String editionId) async {
    final db = await _openDb();
    final rows = await db.query(
      'verses',
      where: 'edition_id = ?',
      whereArgs: [editionId],
      orderBy: 'surah_number ASC, verse_number ASC',
    );
    return [for (final r in rows) _fromRow(r)];
  }

  CanonicalVerse _fromRow(Map<String, Object?> r) => CanonicalVerse(
        verseUid: r['verse_uid'] as String,
        editionId: r['edition_id'] as String,
        surahNumber: r['surah_number'] as int,
        verseNumber: r['verse_number'] as int,
        textUthmani: r['text_uthmani'] as String,
        searchNormalized: r['search_normalized'] as String,
        sha256VerseHash: r['sha256_verse_hash'] as String,
      );
}
