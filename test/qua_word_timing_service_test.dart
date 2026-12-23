import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:ayah_atlas/data/services/qua_word_timing_service.dart';
import 'package:ayah_atlas/domain/models/quran_models.dart';
import 'package:ayah_atlas/domain/use_cases/fsrs_and_recall.dart';
import 'package:flutter_test/flutter_test.dart';

/// Builds a minimal valid ZIP archive containing [entries] with optional DEFLATE.
Uint8List _buildTestZip(Map<String, List<int>> entries, {bool deflate = true}) {
  final out = BytesBuilder();
  final cd = BytesBuilder();
  var offset = 0;

  for (final e in entries.entries) {
    final nameBytes = utf8.encode(e.key);
    final rawBytes = Uint8List.fromList(e.value);
    final compBytes = deflate
        ? Uint8List.fromList(ZLibCodec(raw: true).encode(rawBytes))
        : rawBytes;
    final method = deflate ? 8 : 0;

    // Local file header
    final lh = ByteData(30);
    lh.setUint32(0, 0x04034b50, Endian.little);
    lh.setUint16(4, 20, Endian.little);
    lh.setUint16(8, method, Endian.little);
    lh.setUint32(18, compBytes.length, Endian.little);
    lh.setUint32(22, rawBytes.length, Endian.little);
    lh.setUint16(26, nameBytes.length, Endian.little);
    out.add(lh.buffer.asUint8List());
    out.add(nameBytes);
    out.add(compBytes);

    // Central directory header
    final ch = ByteData(46);
    ch.setUint32(0, 0x02014b50, Endian.little);
    ch.setUint16(4, 20, Endian.little);
    ch.setUint16(6, 20, Endian.little);
    ch.setUint16(10, method, Endian.little);
    ch.setUint32(20, compBytes.length, Endian.little);
    ch.setUint32(24, rawBytes.length, Endian.little);
    ch.setUint16(28, nameBytes.length, Endian.little);
    ch.setUint32(42, offset, Endian.little);
    cd.add(ch.buffer.asUint8List());
    cd.add(nameBytes);

    offset += 30 + nameBytes.length + compBytes.length;
  }

  final cdBytes = cd.takeBytes();
  final eocd = ByteData(22);
  eocd.setUint32(0, 0x06054b50, Endian.little);
  eocd.setUint16(8, entries.length, Endian.little);
  eocd.setUint16(10, entries.length, Endian.little);
  eocd.setUint32(12, cdBytes.length, Endian.little);
  eocd.setUint32(16, offset, Endian.little);

  out.add(cdBytes);
  out.add(eocd.buffer.asUint8List());
  return out.takeBytes();
}

void main() {
  test('extractZipEntryBytes extracts STORED and DEFLATE entries and rejects corrupt data', () {
    final payload = utf8.encode('{"ok":true,"rows":[["1:1",0,1000]]}');
    final gz = GZipCodec().encode(payload);

    final deflated = _buildTestZip({'word_timestamps.json.gz': gz}, deflate: true);
    final extractedDeflated =
        QuaWordTimingService.extractZipEntryBytes(deflated, 'word_timestamps.json.gz');
    expect(extractedDeflated, isNotNull);
    expect(utf8.decode(GZipCodec().decode(extractedDeflated!)),
        '{"ok":true,"rows":[["1:1",0,1000]]}');

    final stored = _buildTestZip({'catalog.json': utf8.encode('{"a":1}')}, deflate: false);
    expect(
      utf8.decode(QuaWordTimingService.extractZipEntryBytes(stored, 'catalog.json')!),
      '{"a":1}',
    );

    // Missing or malformed data returns null safely (zero crash)
    expect(QuaWordTimingService.extractZipEntryBytes(deflated, 'missing.json'), isNull);
    expect(QuaWordTimingService.extractZipEntryBytes(Uint8List(10), 'a'), isNull);
    expect(
      QuaWordTimingService.extractZipEntryBytes(Uint8List.fromList(List.filled(64, 0xFF)), 'a'),
      isNull,
    );
  });

  test('buildSurahTableFromRows merges repeated ayah occurrences (3:39) & repeated words (8:12)', () {
    final table3 = QuaWordTimingService.buildSurahTableFromRows(
      readId: 123,
      riwaya: QuranRiwaya.hafs,
      surahNumber: 3,
      audioUrl: 'https://cdn.mp3quran.net/audio/mishary-alafasy/r1/003.mp3',
      expectedVerseCount: 1,
      surahRows: [
        [
          '3:39',
          891491,
          901570,
          true,
          40,
          [
            [1, 891500, 893000],
            [2, 893000, 895000],
            [5, 899000, 901500],
          ],
        ],
        [
          '3:39',
          901610,
          940453,
          true,
          40,
          [
            [1, 901700, 903000],
            [2, 903000, 904500],
            [20, 938000, 940400],
          ],
        ],
      ],
    )!;
    final a39 = table3.forAyah(39)!;
    expect(a39.startMs, 891491);
    expect(a39.endMs, 940453);
    expect(a39.segments.length, 6);
    expect(a39.wordAtPositionMs(892000), 1);
    expect(a39.wordAtPositionMs(900000), 5);
    expect(a39.wordAtPositionMs(902000), 1);
    expect(a39.wordAtPositionMs(939000), 20);

    // Repeated word 20 (Shatri 8:12)
    final table8 = QuaWordTimingService.buildSurahTableFromRows(
      readId: 4,
      riwaya: QuranRiwaya.hafs,
      surahNumber: 8,
      audioUrl: 'https://example.com/008.mp3',
      expectedVerseCount: 1,
      surahRows: [
        [
          '8:12',
          191430,
          214688,
          true,
          40,
          [
            [20, 208154, 209244],
            [20, 210610, 211550],
            [21, 211550, 212240],
          ],
        ],
      ],
    )!;
    final a12 = table8.forAyah(12)!;
    expect(a12.wordAtPositionMs(208500), 20);
    expect(a12.wordAtPositionMs(210000), 20); // breath pause before repeat holds 20
    expect(a12.wordAtPositionMs(211000), 20);
    expect(a12.wordAtPositionMs(211900), 21);
  });

  test('buildSurahTableFromRows remaps Hafs & Warsh 15:7 merge cleanly', () {
    for (final riw in [QuranRiwaya.hafs, QuranRiwaya.warsh]) {
      final t = QuaWordTimingService.buildSurahTableFromRows(
        readId: riw == QuranRiwaya.hafs ? 123 : 14,
        riwaya: riw,
        surahNumber: 15,
        audioUrl: 'https://example.com/015.mp3',
        expectedVerseCount: 1,
        surahRows: [
          [
            '15:7',
            0,
            5000,
            true,
            0,
            [
              [1, 0, 500],
              [2, 500, 1100],
              [3, 1100, 2000],
            ],
          ],
        ],
      )!;
      final a7 = t.forAyah(7)!;
      expect(a7.segments.length, 2);
      expect(a7.segments[0].wordNumber, 1);
      expect(a7.segments[0].endMs, 1100);
      expect(a7.segments[1].wordNumber, 2);
    }
  });

  test('QUA catalog maps are disjoint, cover Hafs/Warsh/Qalun, and exist in kReciterCatalog', () {
    final overlap = kQuaSlugByReadId.keys.toSet().intersection(kQuaStreamSlugByReadId.keys.toSet());
    expect(overlap, isEmpty);

    final catalogIds = {for (final r in kReciterCatalog) r.readId};
    for (final id in [...kQuaSlugByReadId.keys, ...kQuaStreamSlugByReadId.keys]) {
      expect(catalogIds.contains(id), isTrue, reason: 'readId=$id missing from catalog');
    }
    expect(kQuaSlugByReadId.length, 36);
    expect(kQuaStreamSlugByReadId.length, 13);
  });
}
