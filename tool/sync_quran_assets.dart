import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Pure Dart CLI tool (zero Node.js needed!) to populate strictly gitignored local offline assets:
///   - assets/data/pilot-canonical-bundle.json  (verified KFGQPC Hafs & Warsh for Surahs 78 & 79)
///   - assets/fonts/hafs.18.ttf                 (unaltered KFGQPC Uthmanic Hafs font)
///   - assets/fonts/warsh.10.ttf                (unaltered KFGQPC Uthmanic Warsh font)
///
/// Usage: dart run tool/sync_quran_assets.dart
const String _hafsEditionId = 'kfgqpc-hafs-kufi-v1';
const String _warshEditionId = 'kfgqpc-warsh-madani2-v1';

const String _hafsJsonUrl =
    'https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/hafs/data/hafsData_v18.json';
const String _warshJsonUrl =
    'https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/warsh/data/warshData_v10.json';
const String _hafsFontUrl =
    'https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/hafs/font/hafs.18.ttf';
const String _warshFontUrl =
    'https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/warsh/font/warsh.10.ttf';

String _sha256Bytes(List<int> bytes) => sha256.convert(bytes).toString();

String _sha256Text(String text) => _sha256Bytes(utf8.encode(text));

String _normalizeSearch(String text) => text
    .replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
    .replaceAll(RegExp(r'[\u0622\u0623\u0625\u0671]'), '\u0627')
    .replaceAll('\u0649', '\u064A')
    .replaceAll('\u0629', '\u0647')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String _deterministicUuid(String key) {
  final h = _sha256Text(key);
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-4${h.substring(13, 16)}-a${h.substring(17, 20)}-${h.substring(20, 32)}';
}

Future<List<int>> _downloadBytes(HttpClient client, String url, String label) async {
  stdout.writeln('Downloading $label...');
  final req = await client.getUrl(Uri.parse(url));
  final res = await req.close();
  if (res.statusCode != 200) {
    throw HttpException('HTTP ${res.statusCode} fetching $url');
  }
  final chunks = <int>[];
  await for (final part in res) {
    chunks.addAll(part);
  }
  return chunks;
}

Map<String, dynamic> _extractEdition({
  required List<int> rawBytes,
  required String editionId,
  required int expectedTotal,
  required Map<int, int> expectedSurahs,
}) {
  final decoded = jsonDecode(utf8.decode(rawBytes));
  final rows = decoded is List ? decoded : (decoded as Map).values.toList();
  if (rows.length != expectedTotal) {
    throw StateError('COUNT MISMATCH for $editionId: expected $expectedTotal, got ${rows.length}');
  }

  final bySurah = <String, List<Map<String, dynamic>>>{};
  for (final entry in expectedSurahs.entries) {
    final sNum = entry.key;
    final expectedCount = entry.value;
    final verses = <Map<String, dynamic>>[];

    for (final raw in rows) {
      final row = raw as Map<String, dynamic>;
      final rowSurah = (row['sura_no'] ?? row['sora'] ?? row['surah'] as num).toInt();
      if (rowSurah != sNum) continue;
      final verseNum = (row['aya_no'] ?? row['aya'] ?? row['ayah'] as num).toInt();
      final textUthmani = (row['aya_text'] ?? row['text']).toString();
      verses.add({
        'verse_uid': _deterministicUuid('$editionId:$rowSurah:$verseNum'),
        'edition_id': editionId,
        'surah_number': rowSurah,
        'verse_number': verseNum,
        'text_uthmani': textUthmani,
        'search_normalized': _normalizeSearch(textUthmani),
        'juz_number': (row['jozz'] ?? row['juz'] as num?)?.toInt(),
        'mushaf_page': (row['page'] as num?)?.toInt(),
        'sha256_verse_hash': _sha256Text(textUthmani),
      });
    }

    verses.sort((a, b) => (a['verse_number'] as int).compareTo(b['verse_number'] as int));
    if (verses.length != expectedCount) {
      throw StateError('Surah $sNum mismatch for $editionId: expected $expectedCount, got ${verses.length}');
    }
    bySurah[sNum.toString()] = verses;
  }

  return {
    'total_verses': rows.length,
    'sha256_bundle_hash': _sha256Bytes(rawBytes),
    'surahs': bySurah,
  };
}

Future<void> main() async {
  final dataDir = Directory('assets/data')..createSync(recursive: true);
  final fontsDir = Directory('assets/fonts')..createSync(recursive: true);

  final client = HttpClient();
  try {
    final hafsBytes = await _downloadBytes(client, _hafsJsonUrl, 'hafsData_v18.json');
    final warshBytes = await _downloadBytes(client, _warshJsonUrl, 'warshData_v10.json');
    final hafsFont = await _downloadBytes(client, _hafsFontUrl, 'hafs.18.ttf');
    final warshFont = await _downloadBytes(client, _warshFontUrl, 'warsh.10.ttf');

    final hafs = _extractEdition(
      rawBytes: hafsBytes,
      editionId: _hafsEditionId,
      expectedTotal: 6236,
      expectedSurahs: const {78: 40, 79: 46},
    );
    final warsh = _extractEdition(
      rawBytes: warshBytes,
      editionId: _warshEditionId,
      expectedTotal: 6214,
      expectedSurahs: const {78: 40, 79: 45},
    );

    hafs['font_sha256'] = _sha256Bytes(hafsFont);
    hafs['font_bytes'] = hafsFont.length;
    warsh['font_sha256'] = _sha256Bytes(warshFont);
    warsh['font_bytes'] = warshFont.length;

    final out = {
      'imported_at': DateTime.now().toUtc().toIso8601String(),
      'editions': {
        _hafsEditionId: hafs,
        _warshEditionId: warsh,
      },
    };

    File('${dataDir.path}/pilot-canonical-bundle.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(out));
    File('${fontsDir.path}/hafs.18.ttf').writeAsBytesSync(hafsFont);
    File('${fontsDir.path}/warsh.10.ttf').writeAsBytesSync(warshFont);

    stdout.writeln('=== PURE DART CANONICAL ASSET SYNC PASSED ===');
    stdout.writeln('Hafs (Kufi):       6236 total | 78: 40 | 79: 46 | font=${hafsFont.length}B');
    stdout.writeln('Warsh (Madani II): 6214 total | 78: 40 | 79: 45 | font=${warshFont.length}B');
  } finally {
    client.close();
  }
}
