import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ayah_atlas/data/services/tree_pack_service.dart';
import 'package:ayah_atlas/data/surah_trees.dart';
import 'package:ayah_atlas/domain/models/quran_models.dart';
import 'package:ayah_atlas/domain/use_cases/fsrs_and_recall.dart';

void main() {
  final bundleFile = File('assets/data/pilot-canonical-bundle.json');
  late Map<String, dynamic> bundle;

  setUpAll(() {
    expect(bundleFile.existsSync(), isTrue, reason: 'Offline KFGQPC bundle missing. Run node scripts/sync-flutter-assets.mjs');
    bundle = jsonDecode(bundleFile.readAsStringSync()) as Map<String, dynamic>;
  });

  test('Unaltered KFGQPC Hafs, Warsh & Qalun font files exist and match verified sizes', () {
    final hafs = File('assets/fonts/hafs.18.ttf');
    final warsh = File('assets/fonts/warsh.10.ttf');
    final qalun = File('assets/fonts/qaloon.10.ttf');
    expect(hafs.existsSync(), isTrue);
    expect(warsh.existsSync(), isTrue);
    expect(qalun.existsSync(), isTrue);
    expect(hafs.lengthSync(), 242368);
    expect(warsh.lengthSync(), 256048);
    expect(qalun.lengthSync(), 260592);
    expect(File('assets/data/quran_canonical_v3.db').existsSync(), isTrue);
    expect(File('assets/trees/riwaya_alignment.json').existsSync(), isTrue);
  });

  test('Every canonical verse in Surah 78 & 79 (Hafs + Warsh) matches its SHA-256 hash', () {
    for (final editionId in [kHafsEditionId, kWarshEditionId]) {
      final ed = (bundle['editions'] as Map<String, dynamic>)[editionId] as Map<String, dynamic>;
      final surahs = ed['surahs'] as Map<String, dynamic>;
      for (final surahNum in ['78', '79']) {
        final list = surahs[surahNum] as List<dynamic>;
        for (final item in list) {
          final v = CanonicalVerse.fromJson(item as Map<String, dynamic>);
          final computed = sha256.convert(utf8.encode(v.textUthmani)).toString();
          expect(computed, v.sha256VerseHash, reason: 'Hash mismatch on $editionId $surahNum:${v.verseNumber}');
          expect(v.textUthmani.trim(), isNotEmpty);
        }
      }
    }
  });

  void verifyTreeCoverage(SurahTreeSpec spec, String editionId, bool isWarsh, int expectedCount) {
    final ed = (bundle['editions'] as Map<String, dynamic>)[editionId] as Map<String, dynamic>;
    final rawList = ((ed['surahs'] as Map<String, dynamic>)[spec.surahNumber.toString()] as List<dynamic>)
        .map((e) => CanonicalVerse.fromJson(e as Map<String, dynamic>))
        .toList();
    expect(rawList.length, expectedCount);
    final byNum = {for (final v in rawList) v.verseNumber: v};

    final seen = <int>[];
    for (final branch in spec.branches) {
      for (final block in branch.blocks) {
        switch (block) {
          case SingleBlock(:final slot):
            final vn = slot.resolvedNumber(isWarsh);
            expect(byNum.containsKey(vn), isTrue, reason: 'Missing verse $vn in ${spec.nameAr}');
            seen.add(vn);
          case ForkRowBlock(:final slots, :final stemHub):
            if (stemHub != null) {
              final hubVn = stemHub.resolvedNumber(isWarsh);
              final full = byNum[hubVn]!.textUthmani;
              final (rawPrefix, rawTail) = splitAtLeadingWords(full, stemHub.leadingWords);
              // Exact BYTE-FOR-BYTE non-destructive reassembly check (PD-14)!
              expect('$rawPrefix$rawTail', full, reason: 'Stem hub split broke verse $hubVn!');
            }
            for (final slot in slots) {
              final vn = slot.resolvedNumber(isWarsh);
              expect(byNum.containsKey(vn), isTrue, reason: 'Missing fork verse $vn in ${spec.nameAr}');
              seen.add(vn);
            }
          case ContrastColumnsBlock(:final rightVerses, :final rightWarshVerses, :final leftVerses, :final leftWarshVerses):
            final rList = isWarsh ? rightWarshVerses : rightVerses;
            final lList = isWarsh ? leftWarshVerses : leftVerses;
            for (final vn in [...rList, ...lList]) {
              expect(byNum.containsKey(vn), isTrue, reason: 'Missing contrast verse $vn in ${spec.nameAr}');
              seen.add(vn);
            }
        }
      }
    }

    final unique = seen.toSet();
    expect(unique.length, seen.length, reason: 'Duplicate verse found in ${spec.nameAr} ($editionId): $seen');
    expect(unique.length, expectedCount, reason: 'Incomplete coverage in ${spec.nameAr} ($editionId): got ${unique.length}/$expectedCount');
    for (var i = 1; i <= expectedCount; i++) {
      expect(unique.contains(i), isTrue, reason: 'Gap at verse $i in ${spec.nameAr} ($editionId)');
    }
  }

  test('Surah 78 (An-Naba) tree covers 40/40 Hafs & 40/40 Warsh with exact stem-hub reassembly', () {
    verifyTreeCoverage(kSurah78Tree, kHafsEditionId, false, 40);
    verifyTreeCoverage(kSurah78Tree, kWarshEditionId, true, 40);
  });

  test('Surah 79 (An-Nazi\'at) tree covers 46/46 Hafs & 45/45 Warsh with zero gaps or duplicates', () {
    verifyTreeCoverage(kSurah79Tree, kHafsEditionId, false, 46);
    verifyTreeCoverage(kSurah79Tree, kWarshEditionId, true, 45);
  });

  test('Validated JSON tree pack matches Dart specs and covers all Hafs & Warsh verses', () {
    final jsonFile = File(TreePackService.defaultAssetPath);
    expect(jsonFile.existsSync(), isTrue, reason: 'Legacy pack missing');
    final trees = TreePackService.parseTreePackJson(jsonFile.readAsStringSync());
    expect(trees.length, kAllSurahTrees.length);
    verifyTreeCoverage(trees.firstWhere((s) => s.surahNumber == 78), kHafsEditionId, false, 40);
    verifyTreeCoverage(trees.firstWhere((s) => s.surahNumber == 78), kWarshEditionId, true, 40);
    verifyTreeCoverage(trees.firstWhere((s) => s.surahNumber == 79), kHafsEditionId, false, 46);
    verifyTreeCoverage(trees.firstWhere((s) => s.surahNumber == 79), kWarshEditionId, true, 45);
  });

  test('Wave 4 modular index.json parses ALL 114 Surah tree packs cleanly', () {
    final idxFile = File(TreePackService.indexAssetPath);
    expect(idxFile.existsSync(), isTrue);
    final idx = jsonDecode(idxFile.readAsStringSync()) as Map<String, dynamic>;
    final packs = (idx['packs'] as List<dynamic>).cast<String>();
    expect(packs.length, 114);
    final parsedNums = <int>{};
    for (final p in packs) {
      final f = File(p);
      expect(f.existsSync(), isTrue, reason: 'Missing pack file $p');
      final spec = TreePackService.parseSingleSurahPackJson(f.readAsStringSync());
      parsedNums.add(spec.surahNumber);
    }
    for (var s = 1; s <= 114; s++) {
      expect(parsedNums.contains(s), isTrue, reason: 'Missing Surah $s in 114-Surah index');
    }

    final expIdxFile = File('assets/explanations/index.json');
    expect(expIdxFile.existsSync(), isTrue);
    final expIdx = jsonDecode(expIdxFile.readAsStringSync()) as Map<String, dynamic>;
    final expPacks = (expIdx['packs'] as List<dynamic>).cast<String>();
    expect(expPacks.length, 36);
    for (final p in expPacks) {
      expect(File(p).existsSync(), isTrue, reason: 'Missing explanation pack $p');
    }
  });
}
