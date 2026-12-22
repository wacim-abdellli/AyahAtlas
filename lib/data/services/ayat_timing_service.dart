import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Millisecond timing span for a single ayah (or `ayah == 0` Basmalah intro)
/// inside a continuous full-Surah MP3 file from `mp3quran.net`.
class AyahTimingSpan {
  const AyahTimingSpan({
    required this.ayah,
    required this.startMs,
    required this.endMs,
  });

  final int ayah; // 0 = Basmalah intro (when present), 1..N = canonical verses
  final int startMs;
  final int endMs;

  Map<String, dynamic> toJson() => {'ayah': ayah, 'start_time': startMs, 'end_time': endMs};

  factory AyahTimingSpan.fromJson(Map<String, dynamic> json) => AyahTimingSpan(
        ayah: (json['ayah'] as num).toInt(),
        startMs: (json['start_time'] as num).toInt(),
        endMs: (json['end_time'] as num).toInt(),
      );
}

class SurahTimingTable {
  const SurahTimingTable({
    required this.readId,
    required this.surahNumber,
    required this.hasBasmalahZero,
    required this.verses,
  });

  final int readId;
  final int surahNumber;
  final bool hasBasmalahZero;
  final List<AyahTimingSpan> verses; // Sorted strictly by ayah >= 1 (Basmalah excluded from verse shift!)

  AyahTimingSpan? spanForAyah(int ayah) {
    if (ayah < 1 || verses.isEmpty) return null;
    // Fast path: contiguous 1..N indexing
    final idx = ayah - 1;
    if (idx < verses.length && verses[idx].ayah == ayah) return verses[idx];
    for (final s in verses) {
      if (s.ayah == ayah) return s;
    }
    return null;
  }

  /// O(log N) binary search mapping playback millisecond position -> exact matching ayah.
  /// Returns `null` when inside a pre-ayah Basmalah intro (`ayah == 0`) or empty table.
  int? ayahAtPositionMs(int posMs) {
    if (verses.isEmpty) return null;
    if (posMs < verses.first.startMs) return verses.first.ayah;
    if (posMs >= verses.last.endMs) return verses.last.ayah;
    var lo = 0;
    var hi = verses.length - 1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      final s = verses[mid];
      if (posMs < s.startMs) {
        hi = mid - 1;
      } else if (posMs > s.endMs) {
        lo = mid + 1;
      } else {
        return s.ayah;
      }
    }
    final clamped = lo.clamp(0, verses.length - 1);
    return verses[clamped].ayah;
  }

  /// Builds a normalized table from raw `mp3quran.net/api/v3/ayat_timing` JSON.
  /// Explicitly handles `ayah == 0` (Basmalah) so verse numbering NEVER shifts off-by-one!
  static SurahTimingTable parseRawJson({
    required int readId,
    required int surahNumber,
    required List<dynamic> rawList,
    int? expectedVerseCount,
  }) {
    var hasZero = false;
    final clean = <AyahTimingSpan>[];
    for (final item in rawList) {
      if (item is! Map<String, dynamic>) continue;
      final a = (item['ayah'] as num?)?.toInt();
      final st = (item['start_time'] as num?)?.toInt();
      final en = (item['end_time'] as num?)?.toInt();
      if (a == null || st == null || en == null) continue;
      if (a == 0) {
        hasZero = true;
        continue;
      }
      if (a >= 1) {
        clean.add(AyahTimingSpan(ayah: a, startMs: st, endMs: en));
      }
    }
    clean.sort((a, b) => a.ayah.compareTo(b.ayah));
    // Safe trailing-span repair: mp3quran.net omits the final entry `N` on some
    // reciters (e.g. Al-Hudhaifi Hafs readId=74) while keeping 1..N-1 exact and
    // contiguous. Append `N` starting strictly at `last.endMs` (zero shift!).
    if (expectedVerseCount != null &&
        clean.length == expectedVerseCount - 1 &&
        clean.isNotEmpty) {
      var contiguous = true;
      for (var i = 0; i < clean.length; i++) {
        if (clean[i].ayah != i + 1) {
          contiguous = false;
          break;
        }
      }
      if (contiguous) {
        final tailStart = clean.last.endMs;
        clean.add(
          AyahTimingSpan(
            ayah: expectedVerseCount,
            startMs: tailStart,
            endMs: tailStart + 600000,
          ),
        );
      }
    }
    return SurahTimingTable(
      readId: readId,
      surahNumber: surahNumber,
      hasBasmalahZero: hasZero,
      verses: clean,
    );
  }
}

/// Offline-cached client for `mp3quran.net/api/v3/ayat_timing`.
class AyatTimingService {
  final Map<String, SurahTimingTable> _memCache = {};

  String _cacheKey(int readId, int surahNumber) => '$readId:$surahNumber';

  Future<File> _diskFile(int readId, int surahNumber) async {
    final root = await getApplicationSupportDirectory();
    final sStr = surahNumber.toString().padLeft(3, '0');
    return File(p.join(root.path, 'ayat_timings', '$readId', '$sStr.json'));
  }

  Future<SurahTimingTable?> loadTiming({
    required int readId,
    required int surahNumber,
    int? expectedVerseCount,
  }) async {
    final key = _cacheKey(readId, surahNumber);
    final mem = _memCache[key];
    if (mem != null) return mem;

    // 1. Check disk cache first (offline-first!)
    try {
      final file = await _diskFile(readId, surahNumber);
      if (await file.exists()) {
        final raw = await file.readAsString();
        final decoded = jsonDecode(raw) as List<dynamic>;
        final table = SurahTimingTable.parseRawJson(
          readId: readId,
          surahNumber: surahNumber,
          rawList: decoded,
          expectedVerseCount: expectedVerseCount,
        );
        if (expectedVerseCount == null || table.verses.length == expectedVerseCount) {
          _memCache[key] = table;
          return table;
        }
      }
    } catch (_) {}

    // 2. Fetch live from mp3quran.net & persist locally
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final uri = Uri.parse('https://mp3quran.net/api/v3/ayat_timing?surah=$surahNumber&read=$readId');
      final req = await client.getUrl(uri);
      final res = await req.close();
      if (res.statusCode != 200) return null;
      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body) as List<dynamic>;
      final table = SurahTimingTable.parseRawJson(
        readId: readId,
        surahNumber: surahNumber,
        rawList: decoded,
      );
      if (table.verses.isEmpty) return null;
      if (expectedVerseCount != null && table.verses.length != expectedVerseCount) {
        // Guard CD-02: refuse misaligned timing tables!
        return null;
      }

      // Persist compact JSON to disk cache
      try {
        final file = await _diskFile(readId, surahNumber);
        await file.parent.create(recursive: true);
        final compact = [for (final s in table.verses) s.toJson()];
        await file.writeAsString(jsonEncode(compact), flush: true);
      } catch (_) {}

      _memCache[key] = table;
      return table;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
