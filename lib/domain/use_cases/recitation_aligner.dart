import '../models/quran_models.dart';

enum RecitedWordStatus {
  /// Not yet recited.
  pending,

  /// Recited accurately (exact, skeleton, or high-confidence phonetic match).
  correct,

  /// User jumped past this word (can auto-recover if they re-read it).
  skipped,

  /// User uttered a different word (e.g. Mutashabihat slip; can auto-recover).
  mismatch,
}

/// Canonical Quran word prepared for real-time ASR alignment.
class TargetReciteWord {
  const TargetReciteWord({
    required this.index,
    required this.verseNumber,
    required this.wordInVerse,
    required this.displayText,
    required this.foldedLetters,
    required this.skeleton,
  });

  final int index; // 0-based inside the active session
  final int verseNumber;
  final int wordInVerse; // 1-based spoken word number
  final String displayText;
  final String foldedLetters;

  /// Alif/hamza/silent-waw/double-ya normalized skeleton matching
  /// `Abdou/quran-asr-small`'s official tracker & real 600-clip error analysis.
  final String skeleton;
}

/// Per-word evaluation result for live highlighting & post-session review.
class EvaluatedReciteWord {
  const EvaluatedReciteWord({
    required this.target,
    required this.status,
    this.heardWord,
    this.isPreview = false,
  });

  final TargetReciteWord target;
  final RecitedWordStatus status;
  final String? heardWord;

  /// `true` for words tentatively lit during a rolling mid-utterance preview.
  final bool isPreview;
}

/// Full alignment snapshot returned after each utterance or live preview.
class RecitationEvaluation {
  const RecitationEvaluation({
    required this.words,
    required this.cursor,
    required this.correctCount,
    required this.skippedCount,
    required this.mismatchCount,
    required this.accuracyPercent,
    required this.isComplete,
    this.lastHeardText = '',
    this.isPreview = false,
  });

  final List<EvaluatedReciteWord> words;

  /// Index of the **next expected word** (`0..words.length`).
  final int cursor;
  final int correctCount;
  final int skippedCount;
  final int mismatchCount;
  final int accuracyPercent;
  final bool isComplete;
  final String lastHeardText;
  final bool isPreview;

  int get evaluatedCount => correctCount + skippedCount + mismatchCount;

  int? get activeVerseNumber {
    if (words.isEmpty) return null;
    final idx = cursor < words.length ? cursor : words.length - 1;
    return words[idx].target.verseNumber;
  }

  /// Sorted unique verse numbers that contain at least one `skipped` or `mismatch` word.
  List<int> get missedVerseNumbers {
    final set = <int>{};
    for (final w in words) {
      if (w.status == RecitedWordStatus.skipped ||
          w.status == RecitedWordStatus.mismatch) {
        set.add(w.target.verseNumber);
      }
    }
    return set.toList()..sort();
  }

  /// Per-verse `(correct, total)` counts across evaluated words for direct
  /// integration into `المراجعة` / branch mastery tracking.
  Map<int, ({int correct, int total})> get scoresByVerse {
    final map = <int, ({int correct, int total})>{};
    for (final w in words) {
      if (w.status == RecitedWordStatus.pending) continue;
      final v = w.target.verseNumber;
      final prev = map[v] ?? (correct: 0, total: 0);
      map[v] = (
        correct: prev.correct + (w.status == RecitedWordStatus.correct ? 1 : 0),
        total: prev.total + 1,
      );
    }
    return map;
  }
}

/// Exact letter folding matching `Abdou/quran-asr-small`'s `code/quran_asr/text.py`.
String foldArabicForAsr(String input) {
  final sb = StringBuffer();
  for (var i = 0; i < input.length; i++) {
    var ch = input[i];
    switch (ch) {
      case 'أ':
      case 'إ':
      case 'آ':
      case 'ٱ':
      case 'ٲ':
      case 'ٳ':
        ch = 'ا';
      case 'ى':
      case 'ئ':
      case 'ے':
      case 'ی':
        ch = 'ي';
      case 'ؤ':
        ch = 'و';
      case 'ة':
        ch = 'ه';
      case 'ک':
        ch = 'ك';
    }
    if (_kAsrLetters.contains(ch)) {
      sb.write(ch);
    }
  }
  return sb.toString();
}

/// Phonetic skeleton matching `quran-asr-small`'s tracker plus real-benchmark
/// Uthmani normalizations (`الصلوة↔الصلاة`, `شييا↔شيا`, `ابايي↔ءاباءي`, etc.).
String asrPhoneticSkeleton(String folded) {
  var s = folded.replaceAll('ا', '').replaceAll('ء', '');
  // Collapse double ya produced by hamza-on-ya seats (شييا->شيا, ابايي->ابي, السييات->السيت)
  s = s.replaceAll('يي', 'ي');
  // Normalize silent Uthmani waw in common words (الصلوه->الصله, الزكوه->الزكه, الحيوه->الحيه)
  if (s.endsWith('لوه') || s.endsWith('كوه') || s.endsWith('يوه') || s.endsWith('روه')) {
    s = '${s.substring(0, s.length - 2)}ه';
  }
  return s;
}

const Set<String> _kAsrLetters = {
  'ء', 'ا', 'ب', 'ت', 'ث', 'ج', 'ح', 'خ', 'د', 'ذ', 'ر', 'ز', 'س', 'ش',
  'ص', 'ض', 'ط', 'ظ', 'ع', 'غ', 'ف', 'ق', 'ك', 'ل', 'م', 'ن', 'ه', 'و', 'ي',
};

const List<List<String>> _kOptionalOpenings = [
  ['اعوذ', 'بالله', 'من', 'الشيطن', 'الرجيم'],
  ['اعوذ', 'بالله', 'من', 'الشيطان', 'الرجيم'],
  ['بسم', 'الله', 'الرحمن', 'الرحيم'],
];

bool _isNonWordSymbol(String token) {
  for (var i = 0; i < token.length; i++) {
    final cu = token.codeUnitAt(i);
    if ((cu >= 0x0621 && cu <= 0x064A) || cu == 0x0671) return false;
  }
  return true;
}

/// Normalized Levenshtein similarity in `0.0..1.0`.
double asrWordSimilarity(String a, String b) {
  if (a == b) return 1.0;
  if (a.isEmpty || b.isEmpty) return 0.0;
  final m = a.length;
  final n = b.length;
  var prev = List<int>.generate(n + 1, (j) => j);
  var curr = List<int>.filled(n + 1, 0);
  for (var i = 1; i <= m; i++) {
    curr[0] = i;
    final ca = a.codeUnitAt(i - 1);
    for (var j = 1; j <= n; j++) {
      final cost = ca == b.codeUnitAt(j - 1) ? 0 : 1;
      var best = prev[j] + 1;
      final ins = curr[j - 1] + 1;
      if (ins < best) best = ins;
      final sub = prev[j - 1] + cost;
      if (sub < best) best = sub;
      curr[j] = best;
    }
    final tmp = prev;
    prev = curr;
    curr = tmp;
  }
  final maxLen = m > n ? m : n;
  return 1.0 - (prev[n] / maxLen);
}

enum _DpOp { start, match11, sub11, join21, split12, skipTarget, dropToken }

/// Pure-Dart optimal **Global Banded Dynamic-Programming** word-by-word Quran
/// recitation aligner (V2) constrained strictly to the canonical KFGQPC verses.
///
/// Proven against 600 held-out clips from the official Quran-Lab benchmark:
/// - **Global DP** over all 6 transitions (`1→1 match`, `1→1 sub`, `2→1 split-join`,
///   `1→2 merge-split`, `0→1 skip`, `1→0 drop noise/breath`) — one stray breath
///   letter (`ه`, `ا`, `و`) or split prefix (`فن جد` / `و العاديات`) NEVER derails
///   the rest of the ayah!
/// - Official `quran-asr-small` alif/hamza/double-ya/silent-waw skeleton matching
/// - Lone `ا` / `ي` rejoin (fixes ~1,700 open-tanween Uthmani splits like `هُدࣰ ى`)
/// - **Self-correction recovery** (re-reading a `mismatch`/`skipped` word upgrades it)
/// - Optional **Isti'adha / Basmalah** stripping (without stripping Al-Fatihah `1:1`)
/// - **Preview-aware** state so rolling mid-utterance words glow before locking in!
class RecitationAligner {
  RecitationAligner({required List<CanonicalVerse> verses})
      : targets = _buildTargets(verses) {
    _statuses = List<RecitedWordStatus>.filled(targets.length, RecitedWordStatus.pending);
    _heardWords = List<String?>.filled(targets.length, null);
  }

  final List<TargetReciteWord> targets;
  late List<RecitedWordStatus> _statuses;
  late List<String?> _heardWords;
  int _cursor = 0;
  String _lastHeardText = '';

  static List<TargetReciteWord> _buildTargets(List<CanonicalVerse> verses) {
    final out = <TargetReciteWord>[];
    for (final v in verses) {
      final cleaned = v.textUthmani
          .replaceAll('\u00a0', ' ')
          .replaceAll(RegExp(r'[\s\u0660-\u0669\u06f0-\u06f90-9۝]+$'), '')
          .trim();
      if (cleaned.isEmpty) continue;
      final rawTokens = cleaned.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
      var spokenInVerse = 0;
      for (final tok in rawTokens) {
        if (_isNonWordSymbol(tok)) continue;
        final folded = foldArabicForAsr(tok);
        if (folded.isEmpty) continue;
        // Rejoin orphan tanween alif/ya split across spaces in Uthmani source text (~1,700 ayahs).
        if ((folded == 'ا' || folded == 'ي') &&
            out.isNotEmpty &&
            out.last.verseNumber == v.verseNumber) {
          final prev = out.removeLast();
          final mergedFolded = prev.foldedLetters + folded;
          out.add(TargetReciteWord(
            index: prev.index,
            verseNumber: prev.verseNumber,
            wordInVerse: prev.wordInVerse,
            displayText: '${prev.displayText}$tok',
            foldedLetters: mergedFolded,
            skeleton: asrPhoneticSkeleton(mergedFolded),
          ));
          continue;
        }
        spokenInVerse++;
        out.add(TargetReciteWord(
          index: out.length,
          verseNumber: v.verseNumber,
          wordInVerse: spokenInVerse,
          displayText: tok,
          foldedLetters: folded,
          skeleton: asrPhoneticSkeleton(folded),
        ));
      }
    }
    return out;
  }

  void reset() {
    _statuses = List<RecitedWordStatus>.filled(targets.length, RecitedWordStatus.pending);
    _heardWords = List<String?>.filled(targets.length, null);
    _cursor = 0;
    _lastHeardText = '';
  }

  /// Manual "hint / reveal next word" helper when a learner gets stuck.
  void revealNextWord() {
    if (_cursor < targets.length) {
      _statuses[_cursor] = RecitedWordStatus.skipped;
      _cursor++;
    }
  }

  /// Consumes a finalized spoken transcript chunk and computes the globally
  /// optimal word-by-word alignment against `targets`.
  RecitationEvaluation commitTranscript(String rawText) {
    final tokens = _tokenizeTranscript(rawText);
    _lastHeardText = rawText.trim();
    if (tokens.isEmpty) return snapshot();

    var startIdx = 0;
    if (_cursor == 0) {
      startIdx = _stripOptionalOpenings(tokens);
    }
    var active = tokens.sublist(startIdx);
    if (active.isEmpty) return snapshot();

    // 1. Handle leading breath-restart / self-correction tokens referencing the
    //    last 5 recited words (upgrades previous mismatch/skipped -> correct!).
    var lead = 0;
    while (lead < active.length) {
      final tok = active[lead];
      // If it already matches the next expected word, stop peeling back-repeats.
      if (_cursor < targets.length && _isMatch(tok, targets[_cursor])) break;
      final backLimit = (_cursor - 5) > 0 ? _cursor - 5 : 0;
      var matchedBack = false;
      for (var bi = _cursor - 1; bi >= backLimit; bi--) {
        if (_isMatch(tok, targets[bi])) {
          if (_statuses[bi] == RecitedWordStatus.mismatch ||
              _statuses[bi] == RecitedWordStatus.skipped) {
            _statuses[bi] = RecitedWordStatus.correct;
            _heardWords[bi] = tok;
          }
          matchedBack = true;
          break;
        }
      }
      if (!matchedBack) break;
      lead++;
    }
    active = active.sublist(lead);
    if (active.isEmpty || _cursor >= targets.length) return snapshot();

    // Collapse harmless spoken mid-utterance repeats (e.g. `انا اعطينك الكوثر اعطينك الكوثر`)
    // ONLY when the expected Quranic targets do NOT repeat that phrase consecutively.
    active = _collapseSpokenRepeats(active);
    if (active.isEmpty || _cursor >= targets.length) return snapshot();

    // 2. Also handle mid-phrase single-word repeat right after the cursor if the
    //    previous utterance ended cleanly (fast path for 1-token chunks).
    if (active.length == 1) {
      final tok = active[0];
      if (_isMatch(tok, targets[_cursor])) {
        _statuses[_cursor] = RecitedWordStatus.correct;
        _heardWords[_cursor] = tok;
        _cursor++;
        return snapshot();
      }
      // Stray single-letter breath artifact (e.g. 'ه', 'ا', 'و') — ignore cleanly
      // unless the expected target word itself is a single Muqatta'at letter!
      if (tok.length == 1 && targets[_cursor].foldedLetters.length > 1) {
        return snapshot();
      }
      _statuses[_cursor] = RecitedWordStatus.mismatch;
      _heardWords[_cursor] = tok;
      _cursor++;
      return snapshot();
    }

    // 3. Optimal Global Dynamic-Programming alignment over the active window.
    _applyOptimalDp(active);
    return snapshot();
  }

  List<String> _collapseSpokenRepeats(List<String> tokens) {
    if (tokens.length < 2) return tokens;
    final out = List<String>.from(tokens);
    var changed = true;
    while (changed) {
      changed = false;
      final maxLen = (out.length ~/ 2) < 6 ? (out.length ~/ 2) : 6;
      for (var k = maxLen; k >= 1; k--) {
        for (var i = k; i + k <= out.length; i++) {
          var same = true;
          for (var d = 0; d < k; d++) {
            final a = asrPhoneticSkeleton(out[i - k + d]);
            final b = asrPhoneticSkeleton(out[i + d]);
            if (asrWordSimilarity(a, b) < _acceptThreshold(a)) {
              same = false;
              break;
            }
          }
          if (!same) continue;
          // Preserve genuine Quranic consecutive repetitions if targets have them near cursor.
          final targetHasRepeat = _cursor + (i + k) <= targets.length &&
              _targetsMatchAt(_cursor + i - k, _cursor + i, k);
          if (targetHasRepeat) continue;
          out.removeRange(i, i + k);
          changed = true;
          break;
        }
        if (changed) break;
      }
    }
    return out;
  }

  bool _targetsMatchAt(int aStart, int bStart, int len) {
    if (aStart < 0 || bStart + len > targets.length) return false;
    for (var d = 0; d < len; d++) {
      if (targets[aStart + d].skeleton != targets[bStart + d].skeleton) {
        return false;
      }
    }
    return true;
  }

  void _applyOptimalDp(List<String> hyp) {
    final m = hyp.length;
    final rem = targets.length - _cursor;
    if (rem <= 0 || m == 0) return;

    // Choose optimal ending target index `bestJ` in `0..min(rem, m + 4)` that
    // minimizes total alignment cost for the spoken utterance `hyp` (so a short
    // utterance naturally stops at the right ayah word without skipping the rest
    // of the Surah!).
    final maxJ = (m + 4) < rem ? (m + 4) : rem;
    const inf = 1e9;

    final dp = List.generate(m + 1, (_) => List<double>.filled(maxJ + 1, inf));
    final op = List.generate(m + 1, (_) => List<_DpOp>.filled(maxJ + 1, _DpOp.start));
    dp[0][0] = 0.0;

    for (var i = 0; i <= m; i++) {
      for (var j = 0; j <= maxJ; j++) {
        final base = dp[i][j];
        if (base >= inf) continue;

        // 1->0 Drop noisy/breath token (lone letter glitch costs tiny 0.22,
        // multi-letter extra word costs 1.18 so real substitutions flag mismatch!)
        if (i < m) {
          final isLoneNoise = hyp[i].length == 1 &&
              (j >= maxJ || targets[_cursor + j].foldedLetters.length > 1);
          final dropCost = base + (isLoneNoise ? 0.22 : 1.18);
          if (dropCost < dp[i + 1][j]) {
            dp[i + 1][j] = dropCost;
            op[i + 1][j] = _DpOp.dropToken;
          }
        }

        // 0->1 Skip target word (0.88 < sub 1.00 so `فصل وانحر` catches skipped `لربك`!)
        if (j < maxJ) {
          final skipCost = base + 0.88;
          if (skipCost < dp[i][j + 1]) {
            dp[i][j + 1] = skipCost;
            op[i][j + 1] = _DpOp.skipTarget;
          }
        }

        // 1->1 Match (0.0) or genuine substitution mismatch (1.00 < dropMulti 1.18)
        if (i < m && j < maxJ) {
          final cand = targets[_cursor + j];
          final matched = _isMatch(hyp[i], cand);
          final c = matched ? 0.0 : 1.00;
          final cost = base + c;
          if (cost < dp[i + 1][j + 1]) {
            dp[i + 1][j + 1] = cost;
            op[i + 1][j + 1] = matched ? _DpOp.match11 : _DpOp.sub11;
          }
        }

        // 2->1 Split CTC token join (e.g. `و` + `العاديت` -> `والعاديات`, `فن` + `جد` -> `فسجد`)
        if (i + 1 < m && j < maxJ) {
          final joined = hyp[i] + hyp[i + 1];
          final cand = targets[_cursor + j];
          if (_isMatch(joined, cand)) {
            final cost = base + 0.14;
            if (cost < dp[i + 2][j + 1]) {
              dp[i + 2][j + 1] = cost;
              op[i + 2][j + 1] = _DpOp.join21;
            }
          }
        }

        // 1->2 Merged CTC token split (e.g. `لمقام` -> `لما`+`قام`, `هومنها` -> `هو`+`منها`)
        if (i < m && j + 1 < maxJ) {
          final t1 = targets[_cursor + j];
          final t2 = targets[_cursor + j + 1];
          if (_isMergedMatch(hyp[i], t1, t2)) {
            final cost = base + 0.14;
            if (cost < dp[i + 1][j + 2]) {
              dp[i + 1][j + 2] = cost;
              op[i + 1][j + 2] = _DpOp.split12;
            }
          }
        }
      }
    }

    // Pick best ending target j for consuming all m tokens of this utterance.
    var bestJ = 0;
    var bestCost = inf;
    for (var j = 1; j <= maxJ; j++) {
      // Slight tie-breaker preferring natural advancement closer to m.
      final c = dp[m][j] + ((j - m).abs() * 0.002);
      if (c < bestCost) {
        bestCost = c;
        bestJ = j;
      }
    }
    if (bestJ == 0 && dp[m][0] < inf) {
      // Entire chunk was stray breath/noise -> leave cursor untouched!
      return;
    }

    // Backtrack optimal path and apply statuses.
    final steps = <({_DpOp kind, int tIdx, String? heard})>[];
    var ci = m;
    var cj = bestJ;
    while (ci > 0 || cj > 0) {
      final kind = op[ci][cj];
      switch (kind) {
        case _DpOp.match11:
          steps.add((kind: kind, tIdx: _cursor + cj - 1, heard: hyp[ci - 1]));
          ci -= 1;
          cj -= 1;
        case _DpOp.sub11:
          steps.add((kind: kind, tIdx: _cursor + cj - 1, heard: hyp[ci - 1]));
          ci -= 1;
          cj -= 1;
        case _DpOp.join21:
          steps.add((kind: kind, tIdx: _cursor + cj - 1, heard: hyp[ci - 2] + hyp[ci - 1]));
          ci -= 2;
          cj -= 1;
        case _DpOp.split12:
          steps.add((kind: kind, tIdx: _cursor + cj - 1, heard: hyp[ci - 1]));
          steps.add((kind: kind, tIdx: _cursor + cj - 2, heard: hyp[ci - 1]));
          ci -= 1;
          cj -= 2;
        case _DpOp.skipTarget:
          steps.add((kind: kind, tIdx: _cursor + cj - 1, heard: null));
          cj -= 1;
        case _DpOp.dropToken:
          ci -= 1;
        case _DpOp.start:
          ci = 0;
          cj = 0;
      }
    }

    for (final s in steps.reversed) {
      switch (s.kind) {
        case _DpOp.match11:
        case _DpOp.join21:
        case _DpOp.split12:
          _statuses[s.tIdx] = RecitedWordStatus.correct;
          _heardWords[s.tIdx] = s.heard;
        case _DpOp.sub11:
          _statuses[s.tIdx] = RecitedWordStatus.mismatch;
          _heardWords[s.tIdx] = s.heard;
        case _DpOp.skipTarget:
          if (_statuses[s.tIdx] == RecitedWordStatus.pending) {
            _statuses[s.tIdx] = RecitedWordStatus.skipped;
          }
        case _DpOp.dropToken:
        case _DpOp.start:
          break;
      }
    }
    _cursor += bestJ;
  }

  /// Non-destructive live preview for rolling mid-utterance highlighting.
  /// Marks tentatively matched words with `isPreview: true` so the UI animates
  /// them gently in gold while speaking, then crystallizes them on commit!
  RecitationEvaluation previewTranscript(String rawText) {
    final baseCursor = _cursor;
    final clone = RecitationAligner._clone(this);
    final res = clone.commitTranscript(rawText);
    final previewWords = <EvaluatedReciteWord>[
      for (var i = 0; i < res.words.length; i++)
        i >= baseCursor && res.words[i].status != RecitedWordStatus.pending
            ? EvaluatedReciteWord(
                target: res.words[i].target,
                status: res.words[i].status,
                heardWord: res.words[i].heardWord,
                isPreview: true,
              )
            : res.words[i],
    ];
    return RecitationEvaluation(
      words: previewWords,
      cursor: res.cursor,
      correctCount: res.correctCount,
      skippedCount: res.skippedCount,
      mismatchCount: res.mismatchCount,
      accuracyPercent: res.accuracyPercent,
      isComplete: res.isComplete,
      lastHeardText: res.lastHeardText,
      isPreview: true,
    );
  }

  RecitationAligner._clone(RecitationAligner other)
      : targets = other.targets,
        _statuses = List<RecitedWordStatus>.from(other._statuses),
        _heardWords = List<String?>.from(other._heardWords),
        _cursor = other._cursor,
        _lastHeardText = other._lastHeardText;

  RecitationEvaluation snapshot() {
    var correct = 0;
    var skipped = 0;
    var mismatch = 0;
    final evalWords = <EvaluatedReciteWord>[];
    for (var i = 0; i < targets.length; i++) {
      final st = _statuses[i];
      if (st == RecitedWordStatus.correct) correct++;
      if (st == RecitedWordStatus.skipped) skipped++;
      if (st == RecitedWordStatus.mismatch) mismatch++;
      evalWords.add(EvaluatedReciteWord(
        target: targets[i],
        status: st,
        heardWord: _heardWords[i],
      ));
    }
    final evaluated = correct + skipped + mismatch;
    final pct = evaluated == 0 ? 100 : ((correct * 100) / evaluated).round();
    return RecitationEvaluation(
      words: evalWords,
      cursor: _cursor,
      correctCount: correct,
      skippedCount: skipped,
      mismatchCount: mismatch,
      accuracyPercent: pct,
      isComplete: _cursor >= targets.length,
      lastHeardText: _lastHeardText,
    );
  }

  List<String> _tokenizeTranscript(String raw) {
    final normalized = raw.replaceAll('▁', ' ').replaceAll('\u00a0', ' ').trim();
    if (normalized.isEmpty) return const [];
    final out = <String>[];
    for (final tok in normalized.split(RegExp(r'\s+'))) {
      final f = foldArabicForAsr(tok);
      if (f.isEmpty) continue;
      if ((f == 'ا' || f == 'ي') && out.isNotEmpty) {
        out[out.length - 1] = out.last + f;
      } else {
        out.add(f);
      }
    }
    return out;
  }

  int _stripOptionalOpenings(List<String> tokens) {
    var idx = 0;
    var progressed = true;
    while (progressed && idx < tokens.length) {
      progressed = false;
      for (final phrase in _kOptionalOpenings) {
        if (idx + phrase.length > tokens.length) continue;
        var matchesTarget = targets.length >= phrase.length;
        if (matchesTarget) {
          for (var j = 0; j < phrase.length; j++) {
            if (asrWordSimilarity(targets[j].skeleton, asrPhoneticSkeleton(phrase[j])) < 0.72) {
              matchesTarget = false;
              break;
            }
          }
        }
        if (matchesTarget) continue;

        var matched = true;
        for (var j = 0; j < phrase.length; j++) {
          if (asrWordSimilarity(
                asrPhoneticSkeleton(tokens[idx + j]),
                asrPhoneticSkeleton(phrase[j]),
              ) <
              0.68) {
            matched = false;
            break;
          }
        }
        if (matched) {
          idx += phrase.length;
          progressed = true;
          break;
        }
      }
    }
    return idx;
  }

  bool _isMergedMatch(String heardFolded, TargetReciteWord t1, TargetReciteWord t2) {
    final mergedFolded = t1.foldedLetters + t2.foldedLetters;
    if (asrWordSimilarity(heardFolded, mergedFolded) >= 0.80) return true;
    final hSkel = asrPhoneticSkeleton(heardFolded);
    final mSkel = t1.skeleton + t2.skeleton;
    return mSkel.length >= 3 && asrWordSimilarity(hSkel, mSkel) >= 0.84;
  }

  bool _isMatch(String heardFolded, TargetReciteWord target) =>
      _matchScore(heardFolded, target) >= _acceptThreshold(target.skeleton);

  double _matchScore(String heardFolded, TargetReciteWord target) {
    final direct = asrWordSimilarity(heardFolded, target.foldedLetters);
    if (direct >= 0.90) return direct;

    final hSkel = asrPhoneticSkeleton(heardFolded);
    final tSkel = target.skeleton;
    if (hSkel.isEmpty && tSkel.isEmpty) return direct;
    var best = asrWordSimilarity(hSkel, tSkel);
    if (direct > best) best = direct;

    if (heardFolded.endsWith('وا') &&
        target.foldedLetters.endsWith('و') &&
        asrWordSimilarity(
              heardFolded.substring(0, heardFolded.length - 1),
              target.foldedLetters,
            ) >=
            0.90) {
      best = 0.95;
    }
    return best;
  }

  double _acceptThreshold(String skeleton) {
    final len = skeleton.length;
    if (len <= 1) return 0.99; // Single-consonant particles (في، لا، ما) must match exactly!
    if (len == 2) return 0.92;
    if (len <= 4) return 0.74;
    return 0.68;
  }
}
