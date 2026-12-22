import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../domain/models/quran_models.dart';

class TafsirResult {
  const TafsirResult({
    required this.source,
    required this.textAr,
    required this.alignedHafsAyahs,
    required this.displayedAyah,
    required this.riwaya,
    this.isOfflineCached = false,
  });

  final TafsirSource source;
  final String textAr;
  final List<int> alignedHafsAyahs;
  final int displayedAyah;
  final QuranRiwaya riwaya;
  final bool isOfflineCached;

  /// True when the active Madani II (Warsh/Qalun) ayah maps to a different Hafs Kufi ayah number.
  bool get isShiftedFromActive =>
      riwaya.usesMadani2 &&
      (alignedHafsAyahs.length != 1 || alignedHafsAyahs.first != displayedAyah);
}

/// Authentic Arabic Tafsir client backed by `cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir/`,
/// cached offline inside `ayahatlas_local_v1.db` (`tafsir_cache` table — zero bulk copyrighted
/// files in git or APK per CD-03!), and accurately aligned across ALL 59 boundary-divergent
/// Madani II (Warsh & Qalun) <-> Hafs Kufi Surahs via `assets/trees/riwaya_alignment.json`.
class TafsirService {
  static const String _alignmentAsset = 'assets/trees/riwaya_alignment.json';
  static const String _baseCdn = 'https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir';
  static const String _dbName = 'ayahatlas_local_v1.db';

  Map<String, Map<String, List<int>>>? _alignment;
  Database? _db;

  Future<Database> _openCacheDb() async {
    if (_db != null) return _db!;
    final dbPath = p.join(await getDatabasesPath(), _dbName);
    _db = await openDatabase(
      dbPath,
      version: 4,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS tafsir_cache (
            source_slug TEXT NOT NULL,
            surah_number INTEGER NOT NULL,
            hafs_ayah INTEGER NOT NULL,
            text_ar TEXT NOT NULL,
            fetched_at TEXT NOT NULL,
            PRIMARY KEY (source_slug, surah_number, hafs_ayah)
          )
        ''');
      },
      onUpgrade: (db, oldV, _) async {
        if (oldV < 3) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS tafsir_cache (
              source_slug TEXT NOT NULL,
              surah_number INTEGER NOT NULL,
              hafs_ayah INTEGER NOT NULL,
              text_ar TEXT NOT NULL,
              fetched_at TEXT NOT NULL,
              PRIMARY KEY (source_slug, surah_number, hafs_ayah)
            )
          ''');
        }
      },
    );
    return _db!;
  }

  Future<Map<String, Map<String, List<int>>>> _loadAlignment() async {
    final existing = _alignment;
    if (existing != null) return existing;
    try {
      final raw = await rootBundle.loadString(_alignmentAsset);
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final rawMap = (json['madani2ToHafs'] as Map<String, dynamic>?) ?? const {};
      final parsed = <String, Map<String, List<int>>>{};
      rawMap.forEach((sKey, v) {
        if (v is! Map<String, dynamic>) return;
        final inner = <String, List<int>>{};
        v.forEach((aKey, list) {
          inner[aKey] = (list as List<dynamic>).map((e) => (e as num).toInt()).toList();
        });
        parsed[sKey] = inner;
      });
      _alignment = parsed;
      return parsed;
    } catch (_) {
      _alignment = const {};
      return const {};
    }
  }

  /// Resolves exact Hafs Kufi ayah key(s) matching the active [riwaya]'s `(surah, verse)`.
  Future<List<int>> resolveHafsAyahs({
    required QuranRiwaya riwaya,
    required int surahNumber,
    required int verseNumber,
  }) async {
    if (!riwaya.usesMadani2) return [verseNumber];
    final map = await _loadAlignment();
    final surahMap = map[surahNumber.toString()];
    if (surahMap == null) return [verseNumber];
    return surahMap[verseNumber.toString()] ?? [verseNumber];
  }

  Future<Map<int, String>> _readSurahFromCache(String slug, int surahNumber) async {
    try {
      final db = await _openCacheDb();
      final rows = await db.query(
        'tafsir_cache',
        where: 'source_slug = ? AND surah_number = ?',
        whereArgs: [slug, surahNumber],
      );
      return {for (final r in rows) r['hafs_ayah'] as int: r['text_ar'] as String};
    } catch (_) {
      return const {};
    }
  }

  Future<Map<int, String>> _fetchAndCacheSurah(TafsirSource source, int surahNumber) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      final uri = Uri.parse('$_baseCdn/${source.slug}/$surahNumber.json');
      final req = await client.getUrl(uri);
      final res = await req.close();
      if (res.statusCode != 200) return const {};
      final body = await res.transform(utf8.decoder).join();
      final list = jsonDecode(body) as List<dynamic>;
      final parsed = <int, String>{};
      final now = DateTime.now().toUtc().toIso8601String();
      final db = await _openCacheDb();
      final batch = db.batch();
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        final ayah = (item['ayah'] as num?)?.toInt();
        final text = (item['text'] as String?)?.trim();
        if (ayah == null || text == null || text.isEmpty) continue;
        parsed[ayah] = text;
        batch.insert(
          'tafsir_cache',
          {
            'source_slug': source.slug,
            'surah_number': surahNumber,
            'hafs_ayah': ayah,
            'text_ar': text,
            'fetched_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
      return parsed;
    } catch (_) {
      return const {};
    } finally {
      client.close(force: true);
    }
  }

  Future<TafsirResult?> loadVerseTafsir({
    required TafsirSource source,
    required QuranRiwaya riwaya,
    required int surahNumber,
    required int verseNumber,
  }) async {
    final hafsAyahs = await resolveHafsAyahs(
      riwaya: riwaya,
      surahNumber: surahNumber,
      verseNumber: verseNumber,
    );

    var cached = await _readSurahFromCache(source.slug, surahNumber);
    var fromCache = cached.isNotEmpty;
    if (cached.isEmpty) {
      cached = await _fetchAndCacheSurah(source, surahNumber);
      fromCache = false;
    }
    if (cached.isEmpty) return null;

    final parts = <String>[];
    for (final hAyah in hafsAyahs) {
      final t = cached[hAyah];
      if (t != null && t.isNotEmpty) {
        parts.add(hafsAyahs.length > 1 ? '[$hAyah] $t' : t);
      }
    }
    if (parts.isEmpty) return null;

    return TafsirResult(
      source: source,
      textAr: parts.join('\n\n'),
      alignedHafsAyahs: hafsAyahs,
      displayedAyah: verseNumber,
      riwaya: riwaya,
      isOfflineCached: fromCache,
    );
  }

  Future<int> cachedSurahCount(TafsirSource source) async {
    try {
      final db = await _openCacheDb();
      final res = await db.rawQuery(
        'SELECT COUNT(DISTINCT surah_number) AS c FROM tafsir_cache WHERE source_slug = ?',
        [source.slug],
      );
      return (res.first['c'] as int?) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> clearCache() async {
    try {
      final db = await _openCacheDb();
      await db.delete('tafsir_cache');
    } catch (_) {}
  }
}
