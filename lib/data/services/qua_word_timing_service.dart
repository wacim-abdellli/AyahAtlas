import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/models/quran_models.dart';
import 'word_timing_service.dart';

/// Base URL for official QUD Technologies Qur'anic Universal Audio v5.2.0 releases.
///
/// Data is downloaded directly from QUA onto the user's device and cached locally
/// (never bundled or republished), complying with `qua-dataset-1.0`.
const String kQuaReleaseBaseUrl =
    'https://github.com/QUD-Technologies/quranic-universal-audio/releases/download/v5.2.0';

/// 36 reciters whose `cdn.mp3quran.net` chapter MP3 URLs match Mathani's catalog
/// **byte-for-byte** (29 Hafs + 4 Warsh + 3 Qalun). Works BOTH online AND offline!
const Map<int, String> kQuaSlugByReadId = {
  // ── Hafs (29 exact mp3quran.net matches) ──
  5: 'ahmed_al_ajmi_mp3quran',
  12: 'idrees_abkar_mp3quran',
  13: 'alzain_mohammed_ahmed_mp3quran',
  17: 'tawfiq_as_sayegh_mp3quran',
  20: 'khalid_al_jaleel_mp3quran',
  21: 'khalid_al_qahtani_mp3quran',
  30: 'saad_al_ghamdi_mp3quran',
  31: 'saud_al_shuraim_mp3quran',
  36: 'saeed_ramadan_mp3quran',
  43: 'salah_al_budair_mp3quran',
  46: 'salah_bukhatir_mp3quran',
  62: 'abdullah_al_juhani_mp3quran',
  72: 'abdulwali_al_arkani_mp3quran',
  74: 'ali_al_huthaifi_mp3quran',
  81: 'fares_abbad_mp3quran',
  86: 'nasser_al_qatami_mp3quran',
  89: 'hani_al_rifai_mp3quran',
  102: 'maher_al_muaiqly_mp3quran',
  107: 'mohammed_al_luhaidan_mp3quran',
  112: 'mohammed_siddiq_al_minshawi_mp3quran',
  118: 'mahmoud_khalil_al_husary_mp3quran',
  123: 'mishary_rashid_al_afasy_mp3quran',
  125: 'mustafa_ismail_mp3quran',
  139: 'majed_al_zamil_mp3quran',
  152: 'yasser_salamah_mp3quran',
  221: 'raad_al_kurdi_mp3quran',
  225: 'abdulrahman_al_oosi_mp3quran',
  245: 'mansour_al_salemi_mp3quran',
  253: 'islam_sobhi_mp3quran',

  // ── Warsh (4 exact mp3quran.net matches) ──
  14: 'yassin_al_jazaery_warsh_mp3quran',
  16: 'aloyoon_al_koshi_warsh_mp3quran',
  80: 'omar_al_qazabri_warsh_mp3quran',
  134: 'mohammed_saayed_warsh_mp3quran',

  // ── Qalun (3 exact mp3quran.net matches) ──
  91: 'walid_al_naihi_qalon_mp3quran',
  208: 'al_dokali_mohammed_alaalim_qalon_mp3quran',
  280: 'ahmed_deban_qalon_mp3quran',
};

/// 13 additional live-HTTP-206 verified QUA reciters whose recordings are hosted
/// on Tarteel/QDC/TVQuran rather than `mp3quran.net` (11 Hafs + 1 Warsh + 1 Qalun).
/// Strictly paired with QUA's own `chapter_urls[surah]` when streaming online so
/// audio and timestamps ALWAYS match 100% identically (CD-02).
const Map<int, String> kQuaStreamSlugByReadId = {
  // ── Hafs (11) ──
  4: 'abu_bakr_al_shatri_tarteel',
  24: 'khalifa_al_tunaiji_tarteel',
  51: 'abdulbasit_abdulsamad_mujawwad_tarteel',
  53: 'abdulbasit_abdulsamad_tarteel',
  54: 'abdulrahman_al_sudais_tarteel',
  60: 'abdullah_basfar_qdc',
  92: 'yasser_al_dosari_tarteel',
  111: 'mohammed_jibreel_qdc',
  115: 'mohammed_abdulkareem_qdc',
  119: 'mahmoud_khalil_al_husary_mujawwad_tarteel',
  219: 'wadie_al_yamani_tvquran',

  // ── Warsh (1) ──
  52: 'abdulbasit_abdulsamad_warsh_qdc',

  // ── Qalun (1) ──
  199: 'ahmed_khader_al_trabulsi_qalon_tvquran',
};

class _QuaReciterIndex {
  const _QuaReciterIndex({
    required this.slug,
    required this.chapterUrls,
    required this.bySurah,
  });

  final String slug;
  final Map<int, String> chapterUrls;
  final Map<int, List<dynamic>> bySurah;
}

/// Offline-cached pure-Dart client for QUD Technologies' **Qur'anic Universal Audio
/// (QUA) v5.2.0** letter-verified word timestamps across Hafs, Warsh, and Qalun.
///
/// Zero new pub dependencies: uses `dart:io`'s built-in `GZipCodec` and
/// `ZLibCodec(raw: true)` with a bounds-checked Central Directory ZIP reader.
class QuaWordTimingService {
  final Map<String, _QuaReciterIndex> _memIndex = {};
  final Map<String, Future<_QuaReciterIndex?>> _inFlight = {};

  bool supportsExactOfflineReadId(int readId) => kQuaSlugByReadId.containsKey(readId);

  bool supportsStreamReadId(int readId) =>
      kQuaSlugByReadId.containsKey(readId) || kQuaStreamSlugByReadId.containsKey(readId);

  /// Extracts [entryName] from a standard ZIP archive using its Central Directory.
  /// Supports STORED (0) and DEFLATE (8). Returns `null` on any malformed input.
  static Uint8List? extractZipEntryBytes(Uint8List zipBytes, String entryName) {
    try {
      if (zipBytes.length < 22) return null;
      final bd = ByteData.sublistView(zipBytes);

      // Locate End of Central Directory (0x06054b50), scanning back from EOF.
      final minOffset = zipBytes.length - 65557 > 0 ? zipBytes.length - 65557 : 0;
      var eocdPos = -1;
      for (var i = zipBytes.length - 22; i >= minOffset; i--) {
        if (bd.getUint32(i, Endian.little) == 0x06054b50) {
          eocdPos = i;
          break;
        }
      }
      if (eocdPos < 0) return null;

      final entryCount = bd.getUint16(eocdPos + 10, Endian.little);
      final cdOffset = bd.getUint32(eocdPos + 16, Endian.little);
      var cursor = cdOffset;

      for (var i = 0; i < entryCount; i++) {
        if (cursor + 46 > zipBytes.length) return null;
        if (bd.getUint32(cursor, Endian.little) != 0x02014b50) return null;
        final method = bd.getUint16(cursor + 10, Endian.little);
        final compSize = bd.getUint32(cursor + 20, Endian.little);
        final nameLen = bd.getUint16(cursor + 28, Endian.little);
        final extraLen = bd.getUint16(cursor + 30, Endian.little);
        final commentLen = bd.getUint16(cursor + 32, Endian.little);
        final localHeaderOffset = bd.getUint32(cursor + 42, Endian.little);
        if (cursor + 46 + nameLen > zipBytes.length) return null;

        final name = utf8.decode(
          zipBytes.sublist(cursor + 46, cursor + 46 + nameLen),
          allowMalformed: true,
        );
        cursor += 46 + nameLen + extraLen + commentLen;

        if (name != entryName) continue;
        if (localHeaderOffset + 30 > zipBytes.length) return null;
        if (bd.getUint32(localHeaderOffset, Endian.little) != 0x04034b50) {
          return null;
        }
        final lNameLen = bd.getUint16(localHeaderOffset + 26, Endian.little);
        final lExtraLen = bd.getUint16(localHeaderOffset + 28, Endian.little);
        final dataStart = localHeaderOffset + 30 + lNameLen + lExtraLen;
        final dataEnd = dataStart + compSize;
        if (dataStart < 0 || dataEnd > zipBytes.length) return null;

        final payload = zipBytes.sublist(dataStart, dataEnd);
        if (method == 0) return payload;
        if (method == 8) {
          return Uint8List.fromList(ZLibCodec(raw: true).decode(payload));
        }
        return null;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Known KFGQPC vs QUA word-merge differences verified across all 18,664 ayahs:
  /// - Hafs: `15:7` (1,2 -> 1), `27:20` (4,5 -> 4), `36:22` (1,2 -> 1)
  /// - Warsh: `15:7` (1,2 -> 1)
  static int? _mergeWordForRiwaya(QuranRiwaya riwaya, int surah, int ayah) {
    final key = '$surah:$ayah';
    if (riwaya == QuranRiwaya.hafs) {
      if (key == '15:7') return 1;
      if (key == '27:20') return 4;
      if (key == '36:22') return 1;
    } else if (riwaya == QuranRiwaya.warsh) {
      if (key == '15:7') return 1;
    }
    return null;
  }

  static List<WordSegment> _mergeTwoWords(List<WordSegment> segs, int mergeAt) {
    if (segs.isEmpty) return segs;
    final out = <WordSegment>[];
    for (var i = 0; i < segs.length; i++) {
      final s = segs[i];
      if (s.wordNumber < mergeAt) {
        out.add(s);
      } else if (s.wordNumber == mergeAt) {
        if (i + 1 < segs.length && segs[i + 1].wordNumber == mergeAt + 1) {
          final next = segs[i + 1];
          out.add(WordSegment(
            wordNumber: mergeAt,
            startMs: s.startMs,
            endMs: next.endMs > s.endMs ? next.endMs : s.endMs,
          ));
          i++;
        } else {
          out.add(s);
        }
      } else if (s.wordNumber == mergeAt + 1) {
        out.add(WordSegment(
          wordNumber: mergeAt,
          startMs: s.startMs,
          endMs: s.endMs,
        ));
      } else {
        out.add(WordSegment(
          wordNumber: s.wordNumber - 1,
          startMs: s.startMs,
          endMs: s.endMs,
        ));
      }
    }
    return out;
  }

  /// Parses QUA v3 `word_timestamps.json` rows for a single [surahNumber].
  ///
  /// Preserves **all repeated ayah occurrences** chronologically (e.g. Afasy `3:39`
  /// `1..5` then `1..20`, Qalun `18:84` `1..2` then `1..26`) and repeated words
  /// (e.g. Shatri `8:12` word `20` twice).
  static SurahWordTimingTable? buildSurahTableFromRows({
    required int readId,
    required QuranRiwaya riwaya,
    required int surahNumber,
    required String audioUrl,
    required List<dynamic> surahRows,
    int? expectedVerseCount,
  }) {
    if (surahRows.isEmpty) return null;

    final startByAyah = <int, int>{};
    final endByAyah = <int, int>{};
    final segsByAyah = <int, List<WordSegment>>{};

    for (final row in surahRows) {
      if (row is! List<dynamic> || row.length < 6) continue;
      final vk = row[0] as String?;
      if (vk == null || !vk.contains(':')) continue;
      final parts = vk.split(':');
      final ayah = int.tryParse(parts.last);
      final rawSt = (row[1] as num?)?.toInt();
      final rawEn = (row[2] as num?)?.toInt();
      final rawSegs = row[5];
      if (ayah == null || rawSt == null || rawEn == null || ayah < 1) continue;

      final parsed = <WordSegment>[];
      if (rawSegs is List<dynamic>) {
        for (final rs in rawSegs) {
          final seg = WordSegment.tryParse(rs);
          if (seg != null) parsed.add(seg);
        }
      }
      if (parsed.isEmpty && rawEn <= rawSt) continue;

      final mergeAt = _mergeWordForRiwaya(riwaya, surahNumber, ayah);
      final normalized = mergeAt != null ? _mergeTwoWords(parsed, mergeAt) : parsed;

      final prevSt = startByAyah[ayah];
      final effSt = (normalized.isNotEmpty && normalized.first.startMs < rawSt)
          ? normalized.first.startMs
          : rawSt;
      startByAyah[ayah] = prevSt == null || effSt < prevSt ? effSt : prevSt;

      final prevEn = endByAyah[ayah];
      final effEn = (normalized.isNotEmpty && normalized.last.endMs > rawEn)
          ? normalized.last.endMs
          : rawEn;
      endByAyah[ayah] = prevEn == null || effEn > prevEn ? effEn : prevEn;

      segsByAyah.putIfAbsent(ayah, () => <WordSegment>[]).addAll(normalized);
    }

    if (startByAyah.isEmpty) return null;
    if (expectedVerseCount != null && startByAyah.length != expectedVerseCount) {
      return null;
    }

    final list = <AyahWordTiming>[];
    final map = <int, AyahWordTiming>{};
    final sortedAyahs = startByAyah.keys.toList()..sort();
    for (final ayah in sortedAyahs) {
      final st = startByAyah[ayah]!;
      final en = endByAyah[ayah]!;
      if (en <= st) continue;
      final segs = segsByAyah[ayah] ?? <WordSegment>[];
      segs.sort((a, b) => a.startMs.compareTo(b.startMs));
      final entry = AyahWordTiming(ayah: ayah, startMs: st, endMs: en, segments: segs);
      list.add(entry);
      map[ayah] = entry;
    }
    if (list.isEmpty) return null;

    return SurahWordTimingTable(
      qdcId: 100000 + readId,
      surahNumber: surahNumber,
      audioUrl: audioUrl,
      ayahs: list,
      byAyah: map,
      isExactSegments: true,
    );
  }

  /// Indexes a decompressed QUA `word_timestamps.json` payload by Surah number (`1..114`).
  static Map<int, List<dynamic>> indexRowsBySurah(Map<String, dynamic> wtRoot) {
    final rows = wtRoot['rows'];
    final bySurah = <int, List<dynamic>>{};
    if (rows is! List<dynamic>) return bySurah;
    for (final r in rows) {
      if (r is! List<dynamic> || r.length < 6) continue;
      final vk = r[0] as String?;
      if (vk == null || !vk.contains(':')) continue;
      final sNum = int.tryParse(vk.split(':').first);
      if (sNum == null || sNum < 1 || sNum > 114) continue;
      bySurah.putIfAbsent(sNum, () => <dynamic>[]).add(r);
    }
    return bySurah;
  }

  static Map<int, String> _parseChapterUrls(Map<String, dynamic> catalogRoot) {
    final audio = catalogRoot['audio'];
    final out = <int, String>{};
    if (audio is! Map<String, dynamic>) return out;
    final ch = audio['chapter_urls'];
    if (ch is! Map<String, dynamic>) return out;
    ch.forEach((k, v) {
      final s = int.tryParse(k);
      if (s != null && v is String && v.isNotEmpty) {
        out[s] = v;
      }
    });
    return out;
  }

  Future<Directory> _slugDir(String slug) async {
    final root = await getApplicationSupportDirectory();
    return Directory(p.join(root.path, 'qua_word_timings_v5_2', slug));
  }

  Future<_QuaReciterIndex?> _loadOrDownloadIndex(String slug) {
    final cached = _memIndex[slug];
    if (cached != null) return Future.value(cached);
    return _inFlight.putIfAbsent(slug, () async {
      try {
        final dir = await _slugDir(slug);
        final wtFile = File(p.join(dir.path, 'word_timestamps.json.gz'));
        final urlsFile = File(p.join(dir.path, 'chapter_urls.json'));

        // 1. Load from local disk cache if already downloaded.
        if (await wtFile.exists()) {
          final gzBytes = await wtFile.readAsBytes();
          final jsonBytes = GZipCodec().decode(gzBytes);
          final wtRoot = jsonDecode(utf8.decode(jsonBytes)) as Map<String, dynamic>;
          var chapterUrls = <int, String>{};
          if (await urlsFile.exists()) {
            final rawUrls = jsonDecode(await urlsFile.readAsString()) as Map<String, dynamic>;
            rawUrls.forEach((k, v) {
              final s = int.tryParse(k);
              if (s != null && v is String && v.isNotEmpty) chapterUrls[s] = v;
            });
          }
          final idx = _QuaReciterIndex(
            slug: slug,
            chapterUrls: chapterUrls,
            bySurah: indexRowsBySurah(wtRoot),
          );
          if (idx.bySurah.isNotEmpty) {
            _memIndex[slug] = idx;
            return idx;
          }
        }

        // 2. Download tiny ~0.6 MB zip directly from QUA v5.2.0 GitHub release.
        final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
        try {
          final uri = Uri.parse('$kQuaReleaseBaseUrl/$slug.zip');
          final req = await client.getUrl(uri);
          req.headers.set('User-Agent', 'Mathani/1.0');
          final res = await req.close().timeout(const Duration(seconds: 20));
          if (res.statusCode != 200) return null;

          final builder = BytesBuilder(copy: false);
          await for (final chunk in res.timeout(const Duration(seconds: 20))) {
            builder.add(chunk);
          }
          final zipBytes = builder.takeBytes();

          final wtGzBytes = extractZipEntryBytes(zipBytes, 'word_timestamps.json.gz');
          if (wtGzBytes == null || wtGzBytes.isEmpty) return null;
          final catBytes = extractZipEntryBytes(zipBytes, 'catalog.json');

          final jsonBytes = GZipCodec().decode(wtGzBytes);
          final wtRoot = jsonDecode(utf8.decode(jsonBytes)) as Map<String, dynamic>;
          final bySurah = indexRowsBySurah(wtRoot);
          if (bySurah.isEmpty) return null;

          var chapterUrls = <int, String>{};
          if (catBytes != null && catBytes.isNotEmpty) {
            final catRoot = jsonDecode(utf8.decode(catBytes)) as Map<String, dynamic>;
            chapterUrls = _parseChapterUrls(catRoot);
          }

          // Persist compressed timing file + compact chapter URLs (~0.5 MB total per reciter).
          try {
            await dir.create(recursive: true);
            await wtFile.writeAsBytes(wtGzBytes, flush: true);
            if (chapterUrls.isNotEmpty) {
              await urlsFile.writeAsString(
                jsonEncode({for (final e in chapterUrls.entries) '${e.key}': e.value}),
                flush: true,
              );
            }
          } catch (_) {}

          final idx = _QuaReciterIndex(
            slug: slug,
            chapterUrls: chapterUrls,
            bySurah: bySurah,
          );
          _memIndex[slug] = idx;
          return idx;
        } finally {
          client.close(force: true);
        }
      } catch (_) {
        return null;
      } finally {
        _inFlight.remove(slug);
      }
    });
  }

  /// Loads QUA exact word timings for [readId] & [surahNumber].
  ///
  /// When [exactMp3QuranOnly] is `true` (used when playing a locally cached
  /// `mp3quran.net` MP3 offline), ONLY returns tables whose source URL matches
  /// `cdn.mp3quran.net` byte-for-byte (`kQuaSlugByReadId`).
  Future<SurahWordTimingTable?> loadWordTiming({
    required int readId,
    required QuranRiwaya riwaya,
    required int surahNumber,
    required int expectedVerseCount,
    bool exactMp3QuranOnly = false,
  }) async {
    final slug = exactMp3QuranOnly
        ? kQuaSlugByReadId[readId]
        : (kQuaSlugByReadId[readId] ?? kQuaStreamSlugByReadId[readId]);
    if (slug == null) return null;

    final idx = await _loadOrDownloadIndex(slug);
    if (idx == null) return null;
    final rows = idx.bySurah[surahNumber];
    if (rows == null || rows.isEmpty) return null;

    final audioUrl = exactMp3QuranOnly ? '' : (idx.chapterUrls[surahNumber] ?? '');
    if (!exactMp3QuranOnly && audioUrl.isEmpty) return null;

    return buildSurahTableFromRows(
      readId: readId,
      riwaya: riwaya,
      surahNumber: surahNumber,
      audioUrl: audioUrl,
      surahRows: rows,
      expectedVerseCount: expectedVerseCount,
    );
  }
}
