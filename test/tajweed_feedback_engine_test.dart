import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:ayah_atlas/domain/use_cases/tajweed_feedback_engine.dart';
import 'package:flutter_test/flutter_test.dart';

String _applyCalibrationChanges(String baseJson, Map<String, dynamic> changes) {
  if (changes.isEmpty) return baseJson;
  final root = jsonDecode(baseJson) as Map<String, dynamic>;
  for (final entry in changes.entries) {
    final path = entry.key.split('.');
    Map<String, dynamic> cur = root;
    for (var i = 0; i < path.length - 1; i++) {
      final k = path[i];
      cur[k] ??= <String, dynamic>{};
      cur = cur[k] as Map<String, dynamic>;
    }
    cur[path.last] = entry.value;
  }
  return jsonEncode(root);
}

Map<String, EngineHeadMatrix> _decodeHeads(Map<String, dynamic> rawHeads) {
  final out = <String, EngineHeadMatrix>{};
  for (final entry in rawHeads.entries) {
    final m = entry.value as Map<String, dynamic>;
    final bytes = base64Decode(m['float32le_base64'] as String);
    final floats = Float32List.view(
      bytes.buffer,
      bytes.offsetInBytes,
      bytes.lengthInBytes ~/ 4,
    );
    out[entry.key] = EngineHeadMatrix(
      frames: m['frames'] as int,
      classes: m['classes'] as int,
      values: floats,
    );
  }
  return out;
}

void main() {
  test('TajweedFeedbackEngine passes ALL documented v4.0 engine vectors within tolerance', () {
    final file = File('test/fixtures/engine_vectors_v4.json');
    expect(file.existsSync(), isTrue, reason: 'Missing engine_vectors_v4.json fixture');
    final root = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final tol = root['tolerance'] as Map<String, dynamic>;
    final tolLlr = (tol['llr'] as num).toDouble();
    final tolProb = (tol['probability'] as num).toDouble();
    final tolRatio = (tol['ratio'] as num).toDouble();
    final baseCal = root['calibration'] as String;
    final cases = (root['cases'] as List).cast<Map<String, dynamic>>();

    final headsByCaseId = <String, Map<String, EngineHeadMatrix>>{};
    for (final c in cases) {
      if (c['heads'] is Map<String, dynamic>) {
        headsByCaseId[c['id'] as String] = _decodeHeads(c['heads'] as Map<String, dynamic>);
      }
    }

    var tested = 0;
    for (final c in cases) {
      final id = c['id'] as String;
      final heads = headsByCaseId[id] ??
          (c['heads_from'] is String ? headsByCaseId[c['heads_from'] as String] : null);
      if (heads == null) continue;
      tested++;

      final inp = c['input'] as Map<String, dynamic>;
      final calJson = _applyCalibrationChanges(
        baseCal,
        (c['calibration_changes'] as Map<String, dynamic>?) ?? const {},
      );
      final optIn = ((c['opt_in'] as List?) ?? const []).cast<String>().toSet();

      final result = TajweedFeedbackEngine.evaluate(
        input: EngineInput(
          units: (inp['units'] as List).cast<int>(),
          words: (inp['words'] as List).cast<int>(),
          lengthening: [
            for (final m in (inp['lengthening'] as List? ?? const []))
              EngineLengtheningEntry(
                unit: (m as Map)['unit'] as int,
                maddClass: m['class'] as String,
                scoring: (m['scoring'] as List).cast<int>(),
              ),
          ],
          geminate: ((inp['geminate'] as List?) ?? const []).cast<int>(),
        ),
        heads: heads,
        calibrationJson: calJson,
        context: c['context'] as String,
        optIn: optIn,
      );

      // 1. Path & path_word exact match
      expect(result.path, (c['path'] as List).cast<int>(), reason: '$id path');
      expect(result.pathWord, (c['path_word'] as List).cast<int>(), reason: '$id path_word');

      // 2. Spans exact match
      final expSpans = (c['spans'] as List).cast<List>();
      expect(result.spans.length, expSpans.length, reason: '$id spans length');
      for (var i = 0; i < expSpans.length; i++) {
        expect(result.spans[i].unitIndex, expSpans[i][0], reason: '$id span[$i] idx');
        expect(result.spans[i].startFrame, expSpans[i][1], reason: '$id span[$i] start');
        expect(result.spans[i].endFrameExclusive, expSpans[i][2], reason: '$id span[$i] end');
      }

      // 3. Sites LLRs, fused, alternatives & flags
      final expSites = (c['sites'] as List).cast<Map<String, dynamic>>();
      expect(result.sites.length, expSites.length, reason: '$id sites length');
      for (var i = 0; i < expSites.length; i++) {
        final es = expSites[i];
        final rs = result.sites[i];
        expect(rs.unitIndex, es['i'], reason: '$id site[$i] unit');
        expect(rs.wordIndex, es['word'], reason: '$id site[$i] word');
        final expClasses = es['classes'] as Map<String, dynamic>;
        expect(rs.classes.keys.toSet(), expClasses.keys.toSet(), reason: '$id site[$i] classes');
        for (final entry in expClasses.entries) {
          final ec = entry.value as Map<String, dynamic>;
          final rc = rs.classes[entry.key]!;
          expect(rc.alternative, (ec['alternative'] as List).cast<int>(),
              reason: '$id site[$i] ${entry.key} alt');
          expect((rc.llrLogProbs - (ec['llr_log_probs'] as num).toDouble()).abs() <= tolLlr, isTrue,
              reason: '$id site[$i] ${entry.key} llr_A ${rc.llrLogProbs} vs ${ec['llr_log_probs']}');
          expect((rc.llrInter1 - (ec['llr_inter1'] as num).toDouble()).abs() <= tolLlr, isTrue,
              reason: '$id site[$i] ${entry.key} llr_B ${rc.llrInter1} vs ${ec['llr_inter1']}');
          expect((rc.fused - (ec['fused'] as num).toDouble()).abs() <= tolLlr, isTrue,
              reason: '$id site[$i] ${entry.key} fused ${rc.fused} vs ${ec['fused']}');
        }
        final expFlags = es['flagged'] as Map<String, dynamic>;
        for (final fEntry in expFlags.entries) {
          final ef = fEntry.value as Map<String, dynamic>;
          final rf = rs.flagged[fEntry.key]!;
          expect(rf.classes, (ef['classes'] as List).cast<String>(),
              reason: '$id site[$i] flag ${fEntry.key} classes');
          expect(rf.siteClass, ef['site_class'],
              reason: '$id site[$i] flag ${fEntry.key} site_class');
        }
      }

      // 4. Words readout
      final expWords = (c['words'] as List).cast<Map<String, dynamic>>();
      expect(result.words.length, expWords.length, reason: '$id words length');
      for (var i = 0; i < expWords.length; i++) {
        final ew = expWords[i];
        final rw = result.words[i];
        expect(rw.wordIndex, ew['word'], reason: '$id word[$i] idx');
        expect((rw.fused - (ew['fused'] as num).toDouble()).abs() <= tolLlr, isTrue,
            reason: '$id word[$i] fused ${rw.fused} vs ${ew['fused']}');
        expect(rw.siteClass, ew['class'], reason: '$id word[$i] class');
        final expWf = ew['flagged'] as Map<String, dynamic>;
        for (final e in expWf.entries) {
          expect(rw.flagged[e.key], e.value, reason: '$id word[$i] flag ${e.key}');
        }
      }

      // 5. Lengthening (madd)
      final expMadd = c['madd'] as Map<String, dynamic>;
      final expMedian = expMadd['short_vowel_median_frames'];
      if (expMedian == null) {
        expect(result.shortVowelMedianFrames, isNull, reason: '$id madd median');
      } else {
        expect(
          (result.shortVowelMedianFrames! - (expMedian as num).toDouble()).abs() <= tolRatio,
          isTrue,
          reason: '$id madd median',
        );
      }
      final expItems = (expMadd['items'] as List).cast<Map<String, dynamic>>();
      expect(result.maddItems.length, expItems.length, reason: '$id madd items length');
      for (var i = 0; i < expItems.length; i++) {
        final em = expItems[i];
        final rm = result.maddItems[i];
        expect(rm.unitIndex, em['i'], reason: '$id madd[$i] unit');
        expect(rm.maddClass, em['class'], reason: '$id madd[$i] class');
        expect(rm.aaredAtStop, em['aared_at_stop'], reason: '$id madd[$i] aared');
        if (em['ratio'] == null) {
          expect(rm.ratio, isNull, reason: '$id madd[$i] ratio');
        } else {
          expect((rm.ratio! - (em['ratio'] as num).toDouble()).abs() <= tolRatio, isTrue,
              reason: '$id madd[$i] ratio ${rm.ratio} vs ${em['ratio']}');
        }
        expect(rm.count, (em['count'] as Map).cast<String, int?>(), reason: '$id madd[$i] count');
        expect(rm.flagged, (em['flagged'] as Map).cast<String, bool>(), reason: '$id madd[$i] flagged');
      }

      // 6. Qalqalah
      final expQal = (c['qalqalah'] as List).cast<Map<String, dynamic>>();
      expect(result.qalqalahItems.length, expQal.length, reason: '$id qalqalah length');
      for (var i = 0; i < expQal.length; i++) {
        final eq = expQal[i];
        final rq = result.qalqalahItems[i];
        expect(rq.unitIndex, eq['i'], reason: '$id qalqalah[$i] unit');
        if (eq['p_burst'] == null) {
          expect(rq.pBurst, isNull, reason: '$id qalqalah[$i] p_burst');
        } else {
          expect((rq.pBurst! - (eq['p_burst'] as num).toDouble()).abs() <= tolProb, isTrue,
              reason: '$id qalqalah[$i] p_burst');
        }
        expect(rq.flagged, (eq['flagged'] as Map).cast<String, bool>(), reason: '$id qalqalah[$i] flagged');
      }

      // 7. Gemination
      final expGem = (c['gemination'] as List).cast<Map<String, dynamic>>();
      expect(result.geminationItems.length, expGem.length, reason: '$id gemination length');
      for (var i = 0; i < expGem.length; i++) {
        final eg = expGem[i];
        final rg = result.geminationItems[i];
        expect(rg.unitIndex, eg['i'], reason: '$id gem[$i] unit');
        if (eg['p_held'] == null) {
          expect(rg.pHeld, isNull, reason: '$id gem[$i] p_held');
        } else {
          expect((rg.pHeld! - (eg['p_held'] as num).toDouble()).abs() <= tolProb, isTrue,
              reason: '$id gem[$i] p_held');
        }
        expect(rg.flagged, (eg['flagged'] as Map).cast<String, bool>(), reason: '$id gem[$i] flagged');
      }
    }

    expect(tested, 29, reason: 'Expected all 29 cases with heads to be verified');
  });
}
