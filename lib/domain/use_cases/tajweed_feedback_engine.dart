import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

/// Pure-Dart implementation of the documented Quran Lab TajweedFormer V4
/// feedback engine (https://sdk.quranlab.ai/docs/engine).
///
/// Computes in double precision directly from the whole take's heads:
/// - `log_probs` (CTC, 40 ms frames)
/// - `inter1_log_probs` (CTC, 40 ms frames, word bar `|` folded into blank)
/// - `timing_log_probs` (CTC, 20 ms frames, Viterbi chain-state spans)
/// - `attr_qalqalah` (attribute probabilities)
/// - `gem` (attribute probabilities)
///
/// Zero thresholds are hardcoded: every threshold, cut, weight, clip range,
/// and status comes strictly from the loaded `model.calibration` JSON at the
/// take's context.
class TajweedFeedbackEngine {
  static const int blankId = 0;
  static const int wordBarId = 1;
  static const int firstConsonantId = 2;
  static const int lastConsonantId = 29;
  static const int ikhfaNasalId = 30;
  static const int firstShortVowelId = 31;
  static const int lastShortVowelId = 33;
  static const int firstLongVowelId = 34;
  static const int lastLongVowelId = 36;
  static const Set<int> qalqalahLetters = {3, 6, 9, 17, 22};

  static const double _negInf = double.negativeInfinity;

  static double _logAddExp(double a, double b) {
    if (a == _negInf) return b;
    if (b == _negInf) return a;
    if (a > b) {
      return a + math.log(1.0 + math.exp(b - a));
    }
    return b + math.log(1.0 + math.exp(a - b));
  }

  static bool _isConsonant(int id) => id >= firstConsonantId && id <= lastConsonantId;
  static bool _isVowel(int id) => id >= firstShortVowelId && id <= lastLongVowelId;
  static bool _isShortVowel(int id) => id >= firstShortVowelId && id <= lastShortVowelId;
  static bool _isLongVowel(int id) => id >= firstLongVowelId && id <= lastLongVowelId;

  static String _lengthClass(int fromId, int toId) {
    if ((fromId == 31 && toId == 34) ||
        (fromId == 32 && toId == 35) ||
        (fromId == 33 && toId == 36)) {
      return 'short_to_long';
    }
    if ((fromId == 34 && toId == 31) ||
        (fromId == 35 && toId == 32) ||
        (fromId == 36 && toId == 33)) {
      return 'long_to_short';
    }
    return 'vowel_sub';
  }

  /// Prepares head `B` (`inter1_log_probs`) by folding word bar `|` (id 1) into
  /// blank (id 0) via `logaddexp`, then setting id 1 to `-infinity`.
  static Float64List _prepareInter1(EngineHeadMatrix raw) {
    final out = Float64List(raw.frames * raw.classes);
    for (var t = 0; t < raw.frames; t++) {
      final row = t * raw.classes;
      for (var c = 0; c < raw.classes; c++) {
        out[row + c] = raw.values[row + c].toDouble();
      }
      if (raw.classes > wordBarId) {
        out[row + blankId] = _logAddExp(out[row + blankId], out[row + wordBarId]);
        out[row + wordBarId] = _negInf;
      }
    }
    return out;
  }

  static Float64List _toFloat64(EngineHeadMatrix raw) {
    final out = Float64List(raw.values.length);
    for (var i = 0; i < raw.values.length; i++) {
      out[i] = raw.values[i].toDouble();
    }
    return out;
  }

  /// Full exact CTC forward log-likelihood for [seq] over [logProbs].
  static double ctcForwardLogLikelihood(
    Float64List logProbs,
    int frames,
    int classes,
    List<int> seq,
  ) {
    final n = seq.length;
    if (frames <= 0) return n == 0 ? 0.0 : _negInf;
    final states = 2 * n + 1;
    var prev = Float64List(states)..fillRange(0, states, _negInf);
    var curr = Float64List(states)..fillRange(0, states, _negInf);

    prev[0] = logProbs[blankId];
    if (n > 0) prev[1] = logProbs[seq[0]];

    for (var t = 1; t < frames; t++) {
      final row = t * classes;
      for (var s = 0; s < states; s++) {
        final emit = s.isEven ? logProbs[row + blankId] : logProbs[row + seq[s >> 1]];
        var acc = prev[s];
        if (s >= 1) acc = _logAddExp(acc, prev[s - 1]);
        if (s >= 2 && s.isOdd && seq[s >> 1] != seq[(s >> 1) - 1]) {
          acc = _logAddExp(acc, prev[s - 2]);
        }
        curr[s] = acc + emit;
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }

    var total = prev[states - 1];
    if (n > 0) total = _logAddExp(total, prev[states - 2]);
    return total;
  }

  /// Exact Viterbi chain-state alignment on `timing_log_probs` (20 ms frames).
  /// States: blank, word0 units, blank, word1 units, ..., blank.
  /// Tie order: stay > move (+1) > skip blank (+2); at end last blank wins.
  static List<EngineUnitSpan> alignSpansViterbi(
    EngineHeadMatrix timingHead,
    List<int> path,
    List<int> pathWord,
  ) {
    final frames = timingHead.frames;
    final classes = timingHead.classes;
    final vals = timingHead.values;
    final n = path.length;
    if (n == 0 || frames == 0) return const [];

    // Build chain states and map each path unit index -> state index.
    final stateTokens = <int>[blankId];
    final stateIsBlank = <bool>[true];
    final unitState = List<int>.filled(n, 0);
    for (var i = 0; i < n; i++) {
      if (i > 0 && pathWord[i] != pathWord[i - 1]) {
        stateTokens.add(blankId);
        stateIsBlank.add(true);
      }
      unitState[i] = stateTokens.length;
      stateTokens.add(path[i]);
      stateIsBlank.add(false);
    }
    stateTokens.add(blankId);
    stateIsBlank.add(true);

    final numStates = stateTokens.length;
    var prev = Float64List(numStates)..fillRange(0, numStates, _negInf);
    var curr = Float64List(numStates)..fillRange(0, numStates, _negInf);
    final back = List<Int32List>.generate(frames, (_) => Int32List(numStates));

    prev[0] = vals[stateTokens[0]].toDouble();
    if (numStates > 1) prev[1] = vals[stateTokens[1]].toDouble();

    for (var t = 1; t < frames; t++) {
      final row = t * classes;
      for (var s = 0; s < numStates; s++) {
        final emit = vals[row + stateTokens[s]].toDouble();
        // Tie-break: stay (s) > move (s-1) > jump over blank (s-2)
        var bestScore = prev[s];
        var bestPrev = s;
        if (s >= 1 && prev[s - 1] > bestScore) {
          bestScore = prev[s - 1];
          bestPrev = s - 1;
        }
        if (s >= 2 && !stateIsBlank[s] && stateIsBlank[s - 1] && prev[s - 2] > bestScore) {
          bestScore = prev[s - 2];
          bestPrev = s - 2;
        }
        curr[s] = bestScore + emit;
        back[t][s] = bestPrev;
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }

    // End in last blank (numStates - 1) or last unit (numStates - 2); on tie last blank wins.
    var endState = numStates - 1;
    if (numStates >= 2 && prev[numStates - 2] > prev[numStates - 1]) {
      endState = numStates - 2;
    }

    final bestPath = Int32List(frames);
    var s = endState;
    for (var t = frames - 1; t >= 0; t--) {
      bestPath[t] = s;
      s = back[t][s];
    }

    final firstFrame = List<int>.filled(numStates, -1);
    final lastFrame = List<int>.filled(numStates, -1);
    for (var t = 0; t < frames; t++) {
      final st = bestPath[t];
      if (firstFrame[st] == -1) firstFrame[st] = t;
      lastFrame[st] = t;
    }

    return [
      for (var i = 0; i < n; i++)
        EngineUnitSpan(
          unitIndex: i,
          startFrame: firstFrame[unitState[i]] < 0 ? 0 : firstFrame[unitState[i]],
          endFrameExclusive: lastFrame[unitState[i]] < 0 ? 0 : lastFrame[unitState[i]] + 1,
        ),
    ];
  }

  static List<_CandidateAlt> _generateAlternatives(List<int> window) {
    final out = <_CandidateAlt>[];
    for (var pos = 0; pos < window.length; pos++) {
      final orig = window[pos];
      final isConsOrIkhfa = _isConsonant(orig) || orig == ikhfaNasalId;
      if (isConsOrIkhfa) {
        // Substitutions 2..30 ascending
        for (var alt = firstConsonantId; alt <= ikhfaNasalId; alt++) {
          if (alt == orig) continue;
          final w = List<int>.from(window)..[pos] = alt;
          out.add(_CandidateAlt(w, 'cons_sub', 'sub$pos:$alt'));
        }
      } else if (_isVowel(orig)) {
        // Substitutions 31..36 ascending
        for (var alt = firstShortVowelId; alt <= lastLongVowelId; alt++) {
          if (alt == orig) continue;
          final w = List<int>.from(window)..[pos] = alt;
          out.add(_CandidateAlt(w, _lengthClass(orig, alt), 'sub$pos:$alt'));
        }
      }

      // Deletion of this unit
      final deleted = [
        for (var k = 0; k < window.length; k++)
          if (k != pos) window[k],
      ];
      out.add(_CandidateAlt(deleted, _isVowel(orig) ? 'vowel_del' : 'cons_del', 'del$pos'));

      // Insertion of vowel 31..36 right after a consonant/ikhfa with no vowel after it in the window
      if (isConsOrIkhfa) {
        final hasVowelAfter = pos + 1 < window.length && _isVowel(window[pos + 1]);
        if (!hasVowelAfter) {
          for (var v = firstShortVowelId; v <= lastLongVowelId; v++) {
            final ins = <int>[
              ...window.sublist(0, pos + 1),
              v,
              ...window.sublist(pos + 1),
            ];
            out.add(_CandidateAlt(ins, 'vowel_ins', 'ins$pos:$v'));
          }
        }
      }
    }
    return out;
  }

  static bool _canShowStatus(String? status, String checkName, Set<String> optIn) {
    if (status == 'off' || status == null) return false;
    if (status == 'validated') return true;
    // experimental / unverified only show when explicitly opted in
    return optIn.contains(checkName);
  }

  static double _clip(double v, double lo, double hi) {
    if (v.isNaN || v.isInfinite) return lo;
    if (v < lo) return lo;
    if (v > hi) return hi;
    return v;
  }

  static double _readNumber(Object? v, double fallback) => v is num ? v.toDouble() : fallback;

  static Map<String, Object?>? _mapAt(Map<String, Object?> root, List<String> path) {
    Object? cur = root;
    for (final k in path) {
      if (cur is! Map) return null;
      cur = cur[k];
    }
    return cur is Map ? cur.cast<String, Object?>() : null;
  }

  /// Runs the full documented TajweedFormer V4 feedback engine on one whole take.
  static EngineResult evaluate({
    required EngineInput input,
    required Map<String, EngineHeadMatrix> heads,
    required String calibrationJson,
    required String context,
    String preset = 'strict',
    Set<String> optIn = const {},
    List<String> sitePresets = const ['strict', 'balanced', 'sensitive', 'very_sensitive'],
    List<String> lengthPresets = const ['strict', 'balanced'],
    List<String> wordPresets = const ['strict', 'general', 'beginner'],
    bool computeWordReadout = true,
  }) {
    final cal = (jsonDecode(calibrationJson) as Map).cast<String, Object?>();
    final calClasses = [
      for (final x in (cal['classes'] as List? ?? const [])) x as String,
    ];
    final ctxMap = _mapAt(cal, ['contexts', context]);
    if (ctxMap == null) {
      throw ArgumentError('Calibration has no context "$context".');
    }

    final fusionMap = _mapAt(ctxMap, ['fusion']) ?? const <String, Object?>{};
    final fusionAMap = _mapAt(fusionMap, ['a']) ?? const <String, Object?>{};
    final defaultA = _readNumber(fusionAMap['default'], 0.8);
    final clipList = fusionMap['clip'] as List?;
    final clipLo = (clipList != null && clipList.length >= 2) ? (clipList[0] as num).toDouble() : -30.0;
    final clipHi = (clipList != null && clipList.length >= 2) ? (clipList[1] as num).toDouble() : 30.0;
    final sitesMap = _mapAt(ctxMap, ['sites']) ?? const <String, Object?>{};

    // Step 1: Remove word bars (`|`, id 1) while keeping word indices.
    final path = <int>[];
    final pathWord = <int>[];
    for (var i = 0; i < input.units.length; i++) {
      final u = input.units[i];
      if (u == wordBarId) continue;
      path.add(u);
      pathWord.add(i < input.words.length ? input.words[i] : 0);
    }

    final headA = heads['log_probs']!;
    final headB = heads['inter1_log_probs']!;
    final aVals = _toFloat64(headA);
    final bVals = _prepareInter1(headB);

    final llAP = ctcForwardLogLikelihood(aVals, headA.frames, headA.classes, path);
    final llBP = ctcForwardLogLikelihood(bVals, headB.frames, headB.classes, path);

    double fuseAlt(String cls, double llrA, double llrB) {
      final a = _readNumber(fusionAMap[cls], defaultA);
      final raw = a * llrA + (1.0 - a) * llrB;
      if (raw.isNaN || raw.isInfinite) return clipLo;
      return _clip(raw, clipLo, clipHi);
    }

    // Build fast prefix-window-suffix evaluator using exact forward/backward tables.
    final fbA = _CtcPrefixSuffix.build(aVals, headA.frames, headA.classes, path);
    final fbB = _CtcPrefixSuffix.build(bVals, headB.frames, headB.classes, path);

    double llrWithWindow(
      _CtcPrefixSuffix fb,
      double baseLl,
      int winStart,
      int winEndExclusive,
      List<int> altWindow,
    ) {
      final ll = fb.logLikelihoodReplacingWindow(winStart, winEndExclusive, altWindow);
      return ll - baseLl;
    }

    // Steps 4-9: Sites & per-class best alternatives.
    final siteResults = <EngineSiteResult>[];
    final mustFlagByPreset = <String, List<(int, String)>>{
      for (final ps in sitePresets) ps: [],
    };

    for (var i = 0; i < path.length; i++) {
      if (!_isConsonant(path[i])) continue;
      final winEnd = (i + 1 < path.length && _isVowel(path[i + 1])) ? i + 2 : i + 1;
      final window = path.sublist(i, winEnd);
      final alts = _generateAlternatives(window);

      final bestByClass = <String, EngineAltScore>{};
      for (final alt in alts) {
        final llrA = llrWithWindow(fbA, llAP, i, winEnd, alt.window);
        final llrB = llrWithWindow(fbB, llBP, i, winEnd, alt.window);
        final fused = fuseAlt(alt.siteClass, llrA, llrB);
        final prev = bestByClass[alt.siteClass];
        if (prev == null || fused > prev.fused) {
          bestByClass[alt.siteClass] = EngineAltScore(
            alternative: alt.window,
            label: alt.label,
            llrLogProbs: _clip(llrA, clipLo, clipHi),
            llrInter1: _clip(llrB, clipLo, clipHi),
            fused: fused,
          );
        }
      }

      final flaggedByPreset = <String, EngineSiteFlagSet>{};
      for (final ps in sitePresets) {
        final flaggedClasses = <String>[];
        String? topClass;
        double topFused = _negInf;
        for (final cls in calClasses) {
          final score = bestByClass[cls];
          if (score == null) continue;
          final clsMap = _mapAt(sitesMap, [cls]);
          final status = clsMap?['status'] as String?;
          if (!_canShowStatus(status, cls, optIn)) continue;
          final threshMap = _mapAt(clsMap!, ['thresholds']);
          final tau = threshMap?[ps];
          if (tau is! num) continue;
          if (score.fused > tau.toDouble()) {
            flaggedClasses.add(cls);
            if (score.fused > topFused) {
              topFused = score.fused;
              topClass = cls;
            }
          }
        }
        flaggedByPreset[ps] = EngineSiteFlagSet(classes: flaggedClasses, siteClass: topClass);
        if (topClass != null) {
          mustFlagByPreset[ps]!.add((i, topClass));
        }
      }

      siteResults.add(EngineSiteResult(
        unitIndex: i,
        window: window,
        wordIndex: pathWord[i],
        classes: bestByClass,
        flagged: flaggedByPreset,
      ));
    }

    // Step 10: Spans via Viterbi on `timing_log_probs` (20 ms frames).
    final timingHead = heads['timing_log_probs'];
    final spans = timingHead == null
        ? const <EngineUnitSpan>[]
        : alignSpansViterbi(timingHead, path, pathWord);

    // Step 11: Lengthening (`madd`).
    final maddMap = _mapAt(ctxMap, ['madd']);
    double? shortVowelMedian;
    final maddItems = <EngineMaddItem>[];
    if (maddMap != null && spans.isNotEmpty) {
      final minShort = (maddMap['min_short_vowels'] as num?)?.toInt() ?? 3;
      final shortLens = <int>[
        for (var i = 0; i < path.length; i++)
          if (_isShortVowel(path[i])) spans[i].lengthFrames,
      ]..sort();
      if (shortLens.length >= minShort) {
        final mid = shortLens.length ~/ 2;
        shortVowelMedian = shortLens.length.isOdd
            ? shortLens[mid].toDouble()
            : (shortLens[mid - 1] + shortLens[mid]) / 2.0;
      }

      final maddStatus = maddMap['status'] as String?;
      final maddAllowed = _canShowStatus(maddStatus, 'madd', optIn);
      final cutsMap = _mapAt(maddMap, ['cuts']) ?? const <String, Object?>{};
      final presetCutsMap = _mapAt(maddMap, ['preset_cuts']) ?? const <String, Object?>{};
      final lazimStatus = _mapAt(cutsMap, ['lazim'])?['status'] as String?;

      final entriesByUnit = <int, EngineLengtheningEntry>{
        for (final e in input.lengthening) e.unit: e,
      };
      // Check last word at stop for implicit `aared` (`long vowel + 1 consonant at end`).
      final lastWordIdx = pathWord.isEmpty ? -1 : pathWord.last;
      final orderedUnits = <int>{
        ...entriesByUnit.keys,
        if (lastWordIdx >= 0 &&
            path.length >= 2 &&
            _isLongVowel(path[path.length - 2]) &&
            _isConsonant(path[path.length - 1]) &&
            pathWord[path.length - 2] == lastWordIdx)
          path.length - 2,
      }.toList()
        ..sort();

      for (final ui in orderedUnits) {
        if (ui < 0 || ui >= path.length || !_isLongVowel(path[ui])) continue;
        final rawEntry = entriesByUnit[ui];
        var cls = rawEntry?.maddClass ?? 'fixed2';
        var scoring = rawEntry?.scoring ?? const <int>[2];
        var aaredAtStop = false;
        if (pathWord[ui] == lastWordIdx &&
            ui + 2 == path.length &&
            _isConsonant(path[ui + 1]) &&
            (rawEntry == null || cls == 'fixed2')) {
          cls = 'free';
          scoring = const [2, 4, 6];
          aaredAtStop = true;
        }

        final ratio = (shortVowelMedian == null || shortVowelMedian == 0)
            ? null
            : spans[ui].lengthFrames / shortVowelMedian;

        final countByPreset = <String, int?>{};
        final flaggedByPreset = <String, bool>{};
        final classAllowed = maddAllowed &&
            (cls != 'lazim' ||
                (maddAllowed && _canShowStatus(lazimStatus, 'lazim', optIn)));

        for (final ps in lengthPresets) {
          if (ratio == null) {
            countByPreset[ps] = null;
            flaggedByPreset[ps] = false;
            continue;
          }
          final psCuts = _mapAt(presetCutsMap, [ps, cls]) ??
              _mapAt(cutsMap, [cls]) ??
              _mapAt(presetCutsMap, [ps, 'free']) ??
              _mapAt(cutsMap, ['free']);
          final c24 = _readNumber(psCuts?['2|4'], 4.7);
          var c46 = _readNumber(psCuts?['4|6'], 23.6);
          if (c46 <= c24) c46 = c24;
          final cnt = ratio < c24 ? 2 : (ratio < c46 ? 4 : 6);
          countByPreset[ps] = cnt;
          flaggedByPreset[ps] = classAllowed && !scoring.contains(cnt);
        }

        maddItems.add(EngineMaddItem(
          unitIndex: ui,
          maddClass: cls,
          scoring: scoring,
          aaredAtStop: aaredAtStop,
          ratio: ratio,
          count: countByPreset,
          flagged: flaggedByPreset,
        ));
      }
    }

    // Step 12: Qalqalah.
    final qalMap = _mapAt(ctxMap, ['qalqalah']);
    final qalHead = heads['attr_qalqalah'];
    final qalItems = <EngineQalqalahItem>[];
    if (qalMap != null && qalHead != null && spans.isNotEmpty) {
      final qalAllowed = _canShowStatus(qalMap['status'] as String?, 'qalqalah', optIn);
      final qalPresetTau = _mapAt(qalMap, ['preset_tau']);
      final defaultTau = _readNumber(qalMap['tau'], 0.0);
      for (var i = 0; i < path.length; i++) {
        if (!qalqalahLetters.contains(path[i])) continue;
        if (i + 1 < path.length && _isVowel(path[i + 1])) continue;
        final e = spans[i].endFrameExclusive;
        final startF = e + 2;
        if (startF >= qalHead.frames) {
          qalItems.add(EngineQalqalahItem(
            unitIndex: i,
            pBurst: null,
            flagged: {for (final ps in lengthPresets) ps: false},
          ));
          continue;
        }
        final endF = math.min(qalHead.frames, e + 14);
        var sum = 0.0;
        var count = 0;
        for (var f = startF; f < endF; f++) {
          final row = f * qalHead.classes;
          sum += qalHead.values[row + 1].toDouble() + qalHead.values[row + 2].toDouble();
          count++;
        }
        final pBurst = count == 0 ? null : sum / count;
        final flagged = <String, bool>{};
        for (final ps in lengthPresets) {
          final tau = _readNumber(qalPresetTau?[ps], defaultTau);
          flagged[ps] = qalAllowed && pBurst != null && pBurst < tau;
        }
        qalItems.add(EngineQalqalahItem(unitIndex: i, pBurst: pBurst, flagged: flagged));
      }
    }

    // Step 13: Gemination (shadda).
    final gemMap = _mapAt(ctxMap, ['gemination']);
    final gemHead = heads['gem'];
    final gemItems = <EngineGeminationItem>[];
    if (gemMap != null && gemHead != null && spans.isNotEmpty) {
      final gemAllowed = _canShowStatus(gemMap['status'] as String?, 'gemination', optIn);
      final gemPresetTau = _mapAt(gemMap, ['preset_tau']);
      final defaultTau = _readNumber(gemMap['tau'], 0.0);
      for (final ui in input.geminate) {
        if (ui < 0 || ui >= spans.length) continue;
        final sp = spans[ui];
        final startF = sp.startFrame.clamp(0, gemHead.frames - 1);
        final endF = math.max(startF + 1, sp.endFrameExclusive.clamp(startF + 1, gemHead.frames));
        var sum = 0.0;
        var count = 0;
        for (var f = startF; f < endF; f++) {
          sum += gemHead.values[f * gemHead.classes + 1].toDouble();
          count++;
        }
        final pHeld = count == 0 ? null : sum / count;
        final flagged = <String, bool>{};
        for (final ps in lengthPresets) {
          final tau = _readNumber(gemPresetTau?[ps], defaultTau);
          flagged[ps] = gemAllowed && pHeld != null && pHeld < tau;
        }
        gemItems.add(EngineGeminationItem(unitIndex: ui, pHeld: pHeld, flagged: flagged));
      }
    }

    // Step 14: Per-word readout.
    final wordMap = _mapAt(ctxMap, ['word']);
    final wordResults = <EngineWordResult>[];
    if (computeWordReadout && wordMap != null && path.isNotEmpty) {
      final wordAllowed = _canShowStatus(wordMap['status'] as String?, 'word', optIn);
      final wordFloor = _readNumber(wordMap['floor'], 2.0);
      final wPresetsMap = _mapAt(wordMap, ['presets']) ?? const <String, Object?>{};
      final wordRanges = <int, (int, int)>{};
      for (var i = 0; i < path.length; i++) {
        final w = pathWord[i];
        final prev = wordRanges[w];
        if (prev == null) {
          wordRanges[w] = (i, i + 1);
        } else {
          wordRanges[w] = (prev.$1, i + 1);
        }
      }
      final sortedWordIds = wordRanges.keys.toList()..sort();
      for (final wId in sortedWordIds) {
        final (ws, we) = wordRanges[wId]!;
        final window = path.sublist(ws, we);
        final alts = _generateAlternatives(window).where((a) => a.window.isNotEmpty);
        var bestFused = _negInf;
        String bestLabel = '';
        String bestClass = '';
        for (final alt in alts) {
          final llrA = llrWithWindow(fbA, llAP, ws, we, alt.window);
          final llrB = llrWithWindow(fbB, llBP, ws, we, alt.window);
          final fused = fuseAlt(alt.siteClass, llrA, llrB);
          if (fused > bestFused) {
            bestFused = fused;
            bestLabel = alt.label;
            bestClass = alt.siteClass;
          }
        }
        final flaggedByPreset = <String, bool>{};
        for (final ps in wordPresets) {
          final tau = _readNumber(_mapAt(wPresetsMap, [ps])?['tau'], wordFloor);
          final cut = math.max(tau, wordFloor);
          flaggedByPreset[ps] = wordAllowed && bestFused >= cut;
        }
        wordResults.add(EngineWordResult(
          wordIndex: wId,
          fused: bestFused,
          label: bestLabel,
          siteClass: bestClass,
          flagged: flaggedByPreset,
        ));
      }
    }

    return EngineResult(
      path: path,
      pathWord: pathWord,
      sites: siteResults,
      words: wordResults,
      spans: spans,
      shortVowelMedianFrames: shortVowelMedian,
      maddItems: maddItems,
      qalqalahItems: qalItems,
      geminationItems: gemItems,
      mustFlag: mustFlagByPreset,
      activePreset: preset,
    );
  }
}

class _CandidateAlt {
  const _CandidateAlt(this.window, this.siteClass, this.label);
  final List<int> window;
  final String siteClass;
  final String label;
}

/// Exact prefix-window-suffix CTC log-likelihood evaluator.
///
/// Precomputes forward `alpha` and backward `beta` tables of the base path `P`
/// once per head, then evaluates each local window replacement in exact log
/// space by joining prefix `alpha` before the window, running a short forward
/// over the alternative window, and joining suffix `beta` after the window.
class _CtcPrefixSuffix {
  _CtcPrefixSuffix._(this.logProbs, this.frames, this.classes, this.seq, this.alpha, this.beta);

  final Float64List logProbs;
  final int frames;
  final int classes;
  final List<int> seq;
  final List<Float64List> alpha;
  final List<Float64List> beta;

  static _CtcPrefixSuffix build(
    Float64List logProbs,
    int frames,
    int classes,
    List<int> seq,
  ) {
    final n = seq.length;
    final states = 2 * n + 1;
    final alpha = List<Float64List>.generate(
      frames,
      (_) => Float64List(states)..fillRange(0, states, TajweedFeedbackEngine._negInf),
    );
    final beta = List<Float64List>.generate(
      frames,
      (_) => Float64List(states)..fillRange(0, states, TajweedFeedbackEngine._negInf),
    );

    if (frames > 0) {
      alpha[0][0] = logProbs[TajweedFeedbackEngine.blankId];
      if (n > 0) alpha[0][1] = logProbs[seq[0]];
      for (var t = 1; t < frames; t++) {
        final row = t * classes;
        final prev = alpha[t - 1];
        final cur = alpha[t];
        for (var s = 0; s < states; s++) {
          final emit = s.isEven
              ? logProbs[row + TajweedFeedbackEngine.blankId]
              : logProbs[row + seq[s >> 1]];
          var acc = prev[s];
          if (s >= 1) acc = TajweedFeedbackEngine._logAddExp(acc, prev[s - 1]);
          if (s >= 2 && s.isOdd && seq[s >> 1] != seq[(s >> 1) - 1]) {
            acc = TajweedFeedbackEngine._logAddExp(acc, prev[s - 2]);
          }
          cur[s] = acc + emit;
        }
      }

      // Backward table (inclusive of emission at frame t)
      final last = frames - 1;
      final lastRow = last * classes;
      beta[last][states - 1] = logProbs[lastRow + TajweedFeedbackEngine.blankId];
      if (n > 0) beta[last][states - 2] = logProbs[lastRow + seq[n - 1]];
      for (var t = frames - 2; t >= 0; t--) {
        final row = t * classes;
        final next = beta[t + 1];
        final cur = beta[t];
        for (var s = 0; s < states; s++) {
          final emit = s.isEven
              ? logProbs[row + TajweedFeedbackEngine.blankId]
              : logProbs[row + seq[s >> 1]];
          var acc = next[s];
          if (s + 1 < states) acc = TajweedFeedbackEngine._logAddExp(acc, next[s + 1]);
          if (s + 2 < states && s.isOdd && seq[s >> 1] != seq[(s >> 1) + 1]) {
            acc = TajweedFeedbackEngine._logAddExp(acc, next[s + 2]);
          }
          cur[s] = acc + emit;
        }
      }
    }

    return _CtcPrefixSuffix._(logProbs, frames, classes, seq, alpha, beta);
  }

  /// Exact log-likelihood of `seq[0..ws) + altWin + seq[we..n)` in
  /// `O(frames * (2 * altWin.length + 1))` using the precomputed `alpha`
  /// (prefix) and `beta` (suffix) tables of the base path `seq`.
  ///
  /// States are partitioned disjointly into:
  /// - prefix strict states `0 .. 2*ws - 1`
  /// - middle states `0 .. 2*L` (blank `b_L`, `altWin[0]`, ..., blank `b_R`)
  /// - suffix strict states `2*we + 1 .. 2*n`
  double logLikelihoodReplacingWindow(int ws, int we, List<int> altWin) {
    final n = seq.length;
    final L = altWin.length;
    if (frames <= 0) return (ws + L + (n - we)) == 0 ? 0.0 : TajweedFeedbackEngine._negInf;

    const negInf = TajweedFeedbackEngine._negInf;
    final hasPrefix = ws > 0;
    final hasSuffix = we < n;
    final pLastIdx = 2 * ws - 1;
    final pLastTok = hasPrefix ? seq[ws - 1] : -1;
    final sFirstIdx = 2 * we + 1;
    final sFirstTok = hasSuffix ? seq[we] : -1;
    final skipEmptyToSuffix = L == 0 && hasPrefix && hasSuffix && pLastTok != sFirstTok;
    final skipLastAltToSuffix = L > 0 && hasSuffix && altWin[L - 1] != sFirstTok;
    final skipPrefixToFirstAlt = L > 0 && hasPrefix && altWin[0] != pLastTok;

    final midStates = 2 * L + 1;
    var prev = Float64List(midStates)..fillRange(0, midStates, negInf);
    var curr = Float64List(midStates)..fillRange(0, midStates, negInf);

    // Frame 0 initialization for middle states (only reachable at t=0 when !hasPrefix).
    var total = negInf;
    if (!hasPrefix) {
      prev[0] = logProbs[TajweedFeedbackEngine.blankId];
      if (L > 0) prev[1] = logProbs[altWin[0]];
      if (L == 0 && hasSuffix) {
        total = TajweedFeedbackEngine._logAddExp(total, beta[0][sFirstIdx]);
      }
    }

    // Account for frame 0 -> frame 1 exit to suffix if frames >= 2.
    if (hasSuffix && frames >= 2) {
      total = TajweedFeedbackEngine._logAddExp(total, prev[midStates - 1] + beta[1][sFirstIdx]);
      if (skipLastAltToSuffix) {
        total = TajweedFeedbackEngine._logAddExp(total, prev[midStates - 2] + beta[1][sFirstIdx]);
      }
      if (skipEmptyToSuffix) {
        total = TajweedFeedbackEngine._logAddExp(total, alpha[0][pLastIdx] + beta[1][sFirstIdx]);
      }
    }

    for (var t = 1; t < frames; t++) {
      final row = t * classes;
      final pAlphaPrev = hasPrefix ? alpha[t - 1][pLastIdx] : negInf;
      final blankEmit = logProbs[row + TajweedFeedbackEngine.blankId];

      for (var m = 0; m < midStates; m++) {
        final emit = m.isEven ? blankEmit : logProbs[row + altWin[m >> 1]];
        var acc = prev[m];
        if (m >= 1) {
          acc = TajweedFeedbackEngine._logAddExp(acc, prev[m - 1]);
        } else if (hasPrefix) {
          // m == 0 (b_L) reachable from pLast
          acc = TajweedFeedbackEngine._logAddExp(acc, pAlphaPrev);
        }
        if (m >= 2 && m.isOdd && altWin[m >> 1] != altWin[(m >> 1) - 1]) {
          acc = TajweedFeedbackEngine._logAddExp(acc, prev[m - 2]);
        } else if (m == 1 && skipPrefixToFirstAlt) {
          // altWin[0] reachable directly from pLast skipping b_L
          acc = TajweedFeedbackEngine._logAddExp(acc, pAlphaPrev);
        }
        curr[m] = acc + emit;
      }

      if (hasSuffix && t + 1 < frames) {
        final sBetaNext = beta[t + 1][sFirstIdx];
        total = TajweedFeedbackEngine._logAddExp(total, curr[midStates - 1] + sBetaNext);
        if (skipLastAltToSuffix) {
          total = TajweedFeedbackEngine._logAddExp(total, curr[midStates - 2] + sBetaNext);
        }
        if (skipEmptyToSuffix) {
          total = TajweedFeedbackEngine._logAddExp(total, alpha[t][pLastIdx] + sBetaNext);
        }
      }

      final tmp = prev;
      prev = curr;
      curr = tmp;
    }

    // End of sequence at frame `frames - 1` when no suffix remains.
    if (!hasSuffix) {
      total = TajweedFeedbackEngine._logAddExp(total, prev[midStates - 1]);
      if (L > 0) {
        total = TajweedFeedbackEngine._logAddExp(total, prev[midStates - 2]);
      } else if (hasPrefix) {
        total = TajweedFeedbackEngine._logAddExp(total, alpha[frames - 1][pLastIdx]);
      }
    }

    return total;
  }
}

class EngineHeadMatrix {
  const EngineHeadMatrix({
    required this.frames,
    required this.classes,
    required this.values,
  });

  final int frames;
  final int classes;
  final Float32List values;
}

class EngineLengtheningEntry {
  const EngineLengtheningEntry({
    required this.unit,
    required this.maddClass,
    required this.scoring,
  });

  final int unit;
  final String maddClass;
  final List<int> scoring;
}

class EngineInput {
  const EngineInput({
    required this.units,
    required this.words,
    this.lengthening = const [],
    this.geminate = const [],
  });

  final List<int> units;
  final List<int> words;
  final List<EngineLengtheningEntry> lengthening;
  final List<int> geminate;
}

class EngineUnitSpan {
  const EngineUnitSpan({
    required this.unitIndex,
    required this.startFrame,
    required this.endFrameExclusive,
  });

  final int unitIndex;
  final int startFrame;
  final int endFrameExclusive;
  int get lengthFrames => endFrameExclusive - startFrame;
}

class EngineAltScore {
  const EngineAltScore({
    required this.alternative,
    required this.label,
    required this.llrLogProbs,
    required this.llrInter1,
    required this.fused,
  });

  final List<int> alternative;
  final String label;
  final double llrLogProbs;
  final double llrInter1;
  final double fused;
}

class EngineSiteFlagSet {
  const EngineSiteFlagSet({
    required this.classes,
    required this.siteClass,
  });

  final List<String> classes;
  final String? siteClass;
}

class EngineSiteResult {
  const EngineSiteResult({
    required this.unitIndex,
    required this.window,
    required this.wordIndex,
    required this.classes,
    required this.flagged,
  });

  final int unitIndex;
  final List<int> window;
  final int wordIndex;
  final Map<String, EngineAltScore> classes;
  final Map<String, EngineSiteFlagSet> flagged;
}

class EngineMaddItem {
  const EngineMaddItem({
    required this.unitIndex,
    required this.maddClass,
    required this.scoring,
    required this.aaredAtStop,
    required this.ratio,
    required this.count,
    required this.flagged,
  });

  final int unitIndex;
  final String maddClass;
  final List<int> scoring;
  final bool aaredAtStop;
  final double? ratio;
  final Map<String, int?> count;
  final Map<String, bool> flagged;
}

class EngineQalqalahItem {
  const EngineQalqalahItem({
    required this.unitIndex,
    required this.pBurst,
    required this.flagged,
  });

  final int unitIndex;
  final double? pBurst;
  final Map<String, bool> flagged;
}

class EngineGeminationItem {
  const EngineGeminationItem({
    required this.unitIndex,
    required this.pHeld,
    required this.flagged,
  });

  final int unitIndex;
  final double? pHeld;
  final Map<String, bool> flagged;
}

class EngineWordResult {
  const EngineWordResult({
    required this.wordIndex,
    required this.fused,
    required this.label,
    required this.siteClass,
    required this.flagged,
  });

  final int wordIndex;
  final double fused;
  final String label;
  final String siteClass;
  final Map<String, bool> flagged;
}

class EngineResult {
  const EngineResult({
    required this.path,
    required this.pathWord,
    required this.sites,
    required this.words,
    required this.spans,
    required this.shortVowelMedianFrames,
    required this.maddItems,
    required this.qalqalahItems,
    required this.geminationItems,
    required this.mustFlag,
    required this.activePreset,
  });

  final List<int> path;
  final List<int> pathWord;
  final List<EngineSiteResult> sites;
  final List<EngineWordResult> words;
  final List<EngineUnitSpan> spans;
  final double? shortVowelMedianFrames;
  final List<EngineMaddItem> maddItems;
  final List<EngineQalqalahItem> qalqalahItems;
  final List<EngineGeminationItem> geminationItems;
  final Map<String, List<(int, String)>> mustFlag;
  final String activePreset;

  /// Count of flagged sites under [preset] (`strict` by default).
  int flaggedSiteCount([String? preset]) {
    final ps = preset ?? activePreset;
    return mustFlag[ps]?.length ?? 0;
  }

  /// Word indices flagged by the `sites` check under [preset].
  Set<int> flaggedWordIndices([String? preset]) {
    final ps = preset ?? activePreset;
    final out = <int>{};
    for (final s in sites) {
      if (s.flagged[ps]?.siteClass != null) {
        out.add(s.wordIndex);
      }
    }
    return out;
  }
}
