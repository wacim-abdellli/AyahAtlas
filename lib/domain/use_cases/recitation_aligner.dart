import '../models/quran_models.dart';

enum RecitedWordStatus {
  /// Not yet recited.
  pending,

  /// Recited accurately (exact or close phonetic letter match).
  correct,

  /// User jumped past this word (can auto-recover if repeated).
  skipped,

  /// User uttered a different word (e.g. Mutashabihat slip).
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
  });

  final int index; // 0-based inside the active session
  final int verseNumber;
  final int wordInVerse; // 1-based spoken word number
  final String displayText;
  final String foldedLetters;
}

/// Per-word evaluation result for live highlighting & post-session review.
class EvaluatedReciteWord {
  const EvaluatedReciteWord({
    required this.target,
    required this.status,
    this.heardWord,
  });

  final TargetReciteWord target;
  final RecitedWordStatus status;
  final String? heardWord;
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

/// Exact letter folding used by `Abdou/quran-asr-small` (`tokens.txt` + `retrieve.py`).
///
/// Drops all harakat, tatweel, waqf marks, and `۞`, and folds letter variants to
/// match the 29 bare Arabic letters output by the CTC recognizer.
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
      var best = prev[j] + 1; // deletion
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

/// Pure-Dart stateful word-by-word Quran recitation aligner constrained to the
/// exact canonical KFGQPC verses being practiced.
///
/// Tolerates:
/// - Optional Isti'adha (`أعوذ بالله...`) & Basmalah openings
/// - Minor phone-mic letter glitches (via Uthmani-folded similarity threshold)
/// - Word/phrase restarts & repeats (re-checks up to 4 words back without penalty)
/// - Skipping ahead 1–3 words (marks missed words as `skipped` so the user sees
///   exactly what was dropped, and lets them go back to recover them!)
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
          .replaceAll(RegExp(r'[\s\u0660-\u0669\u06f0-\u06f90-9۝]+$'), '')
          .trim();
      if (cleaned.isEmpty) continue;
      final rawTokens = cleaned.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
      var spokenInVerse = 0;
      for (final tok in rawTokens) {
        if (_isNonWordSymbol(tok)) continue;
        spokenInVerse++;
        final folded = foldArabicForAsr(tok);
        if (folded.isEmpty) continue;
        out.add(TargetReciteWord(
          index: out.length,
          verseNumber: v.verseNumber,
          wordInVerse: spokenInVerse,
          displayText: tok,
          foldedLetters: folded,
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

  /// Consumes a finalized spoken transcript chunk (separated by pauses) and
  /// advances the cursor strictly against `targets`.
  RecitationEvaluation commitTranscript(String rawText) {
    final tokens = _tokenizeTranscript(rawText);
    _lastHeardText = rawText.trim();
    if (tokens.isEmpty || _cursor >= targets.length) return snapshot();

    // Strip optional Isti'adha / Basmalah ONLY at the very start of the session
    // and only if the target itself doesn't start with those words!
    var startIdx = 0;
    if (_cursor == 0) {
      startIdx = _stripOptionalOpenings(tokens);
    }

    for (var ti = startIdx; ti < tokens.length; ti++) {
      if (_cursor >= targets.length) break;
      final heard = tokens[ti];
      final target = targets[_cursor];
      final sim = _matchScore(heard, target.foldedLetters);

      if (sim >= _acceptThreshold(target.foldedLetters)) {
        _statuses[_cursor] = RecitedWordStatus.correct;
        _heardWords[_cursor] = heard;
        _cursor++;
        continue;
      }

      // Check harmless repeat of one of the last 4 recited words (breath restart!)
      var isRepeat = false;
      final backLimit = (_cursor - 4) > 0 ? _cursor - 4 : 0;
      for (var bi = _cursor - 1; bi >= backLimit; bi--) {
        if (_matchScore(heard, targets[bi].foldedLetters) >=
            _acceptThreshold(targets[bi].foldedLetters)) {
          isRepeat = true;
          break;
        }
      }
      if (isRepeat) continue;

      // Check if user skipped 1..3 words ahead (match lookahead window)
      var foundAhead = -1;
      final aheadMax = (_cursor + 4) < targets.length ? _cursor + 4 : targets.length;
      for (var ai = _cursor + 1; ai < aheadMax; ai++) {
        final sAhead = _matchScore(heard, targets[ai].foldedLetters);
        if (sAhead >= _acceptThreshold(targets[ai].foldedLetters)) {
          // Avoid false skips on tiny 1-2 letter words unless next token also matches.
          if (targets[ai].foldedLetters.length <= 2 && ti + 1 < tokens.length && ai + 1 < targets.length) {
            final nextSim = _matchScore(tokens[ti + 1], targets[ai + 1].foldedLetters);
            if (nextSim < _acceptThreshold(targets[ai + 1].foldedLetters)) continue;
          }
          foundAhead = ai;
          break;
        }
      }

      if (foundAhead != -1) {
        // Recover cleanly: mark intervening words as skipped, matched word correct.
        for (var k = _cursor; k < foundAhead; k++) {
          if (_statuses[k] == RecitedWordStatus.pending) {
            _statuses[k] = RecitedWordStatus.skipped;
          }
        }
        _statuses[foundAhead] = RecitedWordStatus.correct;
        _heardWords[foundAhead] = heard;
        _cursor = foundAhead + 1;
        continue;
      }

      // Check if the user merged a short particle with the next word (common CTC output)
      if (sim >= 0.45 || _cursor + 1 < targets.length) {
        // If this heard token looks like two adjacent target words concatenated:
        if (_cursor + 1 < targets.length) {
          final merged = target.foldedLetters + targets[_cursor + 1].foldedLetters;
          if (_matchScore(heard, merged) >= 0.78) {
            _statuses[_cursor] = RecitedWordStatus.correct;
            _statuses[_cursor + 1] = RecitedWordStatus.correct;
            _heardWords[_cursor] = heard;
            _heardWords[_cursor + 1] = heard;
            _cursor += 2;
            continue;
          }
        }
      }

      // Genuine substitution / mistake on the current expected word.
      _statuses[_cursor] = RecitedWordStatus.mismatch;
      _heardWords[_cursor] = heard;
      _cursor++;
    }

    return snapshot();
  }

  /// Non-destructive live preview for rolling mid-utterance highlighting
  /// (does NOT mutate committed cursor/statuses!).
  RecitationEvaluation previewTranscript(String rawText) {
    final clone = RecitationAligner._clone(this);
    return clone.commitTranscript(rawText);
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
    final normalized = raw.replaceAll('▁', ' ').trim();
    if (normalized.isEmpty) return const [];
    final out = <String>[];
    for (final tok in normalized.split(RegExp(r'\s+'))) {
      final f = foldArabicForAsr(tok);
      if (f.isNotEmpty) out.add(f);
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
        // Skip only if the target verse does NOT itself begin with this phrase.
        var matchesTarget = targets.length >= phrase.length;
        if (matchesTarget) {
          for (var j = 0; j < phrase.length; j++) {
            if (asrWordSimilarity(targets[j].foldedLetters, phrase[j]) < 0.72) {
              matchesTarget = false;
              break;
            }
          }
        }
        if (matchesTarget) continue;

        var matched = true;
        for (var j = 0; j < phrase.length; j++) {
          if (asrWordSimilarity(tokens[idx + j], phrase[j]) < 0.68) {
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

  double _matchScore(String heard, String target) {
    // Allow minor Uthmani dagger-alif omission (e.g. الرحمن vs الرحمان, العالمين vs العلمين)
    final direct = asrWordSimilarity(heard, target);
    if (direct >= 0.85) return direct;
    final hNoA = heard.replaceAll('ا', '');
    final tNoA = target.replaceAll('ا', '');
    if (hNoA.isNotEmpty && hNoA == tNoA && (heard.length - target.length).abs() <= 2) {
      return 0.86;
    }
    return direct;
  }

  double _acceptThreshold(String targetFolded) {
    final len = targetFolded.length;
    if (len <= 2) return 0.99; // Short particles (في، من، لا، ما) must match exactly!
    if (len <= 4) return 0.74;
    return 0.68;
  }
}
