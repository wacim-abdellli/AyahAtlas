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

  /// Alif/hamza-free skeleton matching `Abdou/quran-asr-small`'s official tracker.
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

/// Alif- and hamza-stripped skeleton used by `quran-asr-small`'s own tracker
/// (handles dagger-alif, `الصلوة`/`الصلاة`, `اولئك`, `شيء`, etc. effortlessly).
String asrPhoneticSkeleton(String folded) {
  var s = folded.replaceAll('ا', '').replaceAll('ء', '');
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

/// Pure-Dart stateful word-by-word Quran recitation aligner constrained strictly
/// to the canonical KFGQPC verses being practiced.
///
/// Key accuracy features:
/// - Official `quran-asr-small` **alif/hamza-stripped skeleton** matching
/// - Lone `ا` / `ي` rejoin (fixes ~1,700 open-tanween Uthmani splits like `هُدࣰ ى`)
/// - **Split-token join** (`و` + `العاديات` -> `والعاديات`, `ف` + `سوها` -> `فسوها`)
/// - **Merged-token split** (two short words emitted as one CTC token)
/// - **Self-correction recovery** (re-reading a `mismatch`/`skipped` word upgrades it to `correct`)
/// - **Guarded skip lookahead** (prevents false skips on repeated words like `ٱلَّذِينَ`)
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

  /// Consumes a finalized spoken transcript chunk (separated by pauses) and
  /// advances the cursor strictly against `targets`.
  RecitationEvaluation commitTranscript(String rawText) {
    final tokens = _tokenizeTranscript(rawText);
    _lastHeardText = rawText.trim();
    if (tokens.isEmpty) return snapshot();

    var startIdx = 0;
    if (_cursor == 0) {
      startIdx = _stripOptionalOpenings(tokens);
    }
    final activeTokens = tokens.sublist(startIdx);
    if (activeTokens.isEmpty) return snapshot();

    // First handle pure self-correction / back-repeat of recent words even if at end!
    var ti = 0;
    while (ti < activeTokens.length) {
      final heard = activeTokens[ti];

      // 1. Direct match at cursor (or self-correction if already at end of passage).
      if (_cursor < targets.length && _isMatch(heard, targets[_cursor])) {
        _statuses[_cursor] = RecitedWordStatus.correct;
        _heardWords[_cursor] = heard;
        _cursor++;
        ti++;
        continue;
      }

      // 2. Check split CTC token: e.g. `و` + `العاديات` -> `والعاديات`
      if (_cursor < targets.length && ti + 1 < activeTokens.length) {
        final joined = heard + activeTokens[ti + 1];
        if (_isMatch(joined, targets[_cursor])) {
          _statuses[_cursor] = RecitedWordStatus.correct;
          _heardWords[_cursor] = joined;
          _cursor++;
          ti += 2;
          continue;
        }
      }

      // 3. Check merged CTC token: two adjacent target words emitted as one token
      if (_cursor + 1 < targets.length) {
        final mergedTarget = targets[_cursor].foldedLetters + targets[_cursor + 1].foldedLetters;
        final mergedSkel = targets[_cursor].skeleton + targets[_cursor + 1].skeleton;
        final hSkel = asrPhoneticSkeleton(heard);
        if (asrWordSimilarity(heard, mergedTarget) >= 0.80 ||
            (mergedSkel.length >= 4 && asrWordSimilarity(hSkel, mergedSkel) >= 0.84)) {
          _statuses[_cursor] = RecitedWordStatus.correct;
          _statuses[_cursor + 1] = RecitedWordStatus.correct;
          _heardWords[_cursor] = heard;
          _heardWords[_cursor + 1] = heard;
          _cursor += 2;
          ti++;
          continue;
        }
      }

      // 4. Self-correction & harmless breath-restart check (look back up to 5 words).
      var handledBack = false;
      final backLimit = (_cursor - 5) > 0 ? _cursor - 5 : 0;
      for (var bi = _cursor - 1; bi >= backLimit; bi--) {
        if (_isMatch(heard, targets[bi])) {
          // If the learner had missed or skipped this word and just said it accurately,
          // upgrade it to `correct`! (Real Tartil self-correction!)
          if (_statuses[bi] == RecitedWordStatus.mismatch ||
              _statuses[bi] == RecitedWordStatus.skipped) {
            _statuses[bi] = RecitedWordStatus.correct;
            _heardWords[bi] = heard;
          }
          handledBack = true;
          break;
        }
      }
      if (handledBack) {
        ti++;
        continue;
      }

      if (_cursor >= targets.length) break;

      // 5. Guarded lookahead skip recovery (1..3 words ahead).
      var foundAhead = -1;
      final aheadMax = (_cursor + 4) < targets.length ? _cursor + 4 : targets.length;
      for (var ai = _cursor + 1; ai < aheadMax; ai++) {
        final cand = targets[ai];
        final score = _matchScore(heard, cand);
        final thresh = _acceptThreshold(cand.skeleton);
        if (score < thresh) continue;

        final skipDist = ai - _cursor;
        final hasNextToken = ti + 1 < activeTokens.length && ai + 1 < targets.length;
        final nextMatches = hasNextToken && _isMatch(activeTokens[ti + 1], targets[ai + 1]);

        if (skipDist == 1) {
          // Tiny 1-2 letter words require next-word confirmation so a noisy
          // syllable doesn't falsely skip a real word.
          if (cand.skeleton.length <= 2 && hasNextToken && !nextMatches) continue;
          foundAhead = ai;
          break;
        } else {
          // Jumping 2+ words requires EITHER next-word confirmation OR a long
          // distinctive word (>= 5 skeleton letters) with strong match (>= 0.82).
          if (nextMatches || (cand.skeleton.length >= 5 && score >= 0.82)) {
            foundAhead = ai;
            break;
          }
        }
      }

      if (foundAhead != -1) {
        for (var k = _cursor; k < foundAhead; k++) {
          if (_statuses[k] == RecitedWordStatus.pending) {
            _statuses[k] = RecitedWordStatus.skipped;
          }
        }
        _statuses[foundAhead] = RecitedWordStatus.correct;
        _heardWords[foundAhead] = heard;
        _cursor = foundAhead + 1;
        ti++;
        continue;
      }

      // 6. Genuine substitution / mistake on the expected word.
      _statuses[_cursor] = RecitedWordStatus.mismatch;
      _heardWords[_cursor] = heard;
      _cursor++;
      ti++;
    }

    return snapshot();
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

  bool _isMatch(String heardFolded, TargetReciteWord target) =>
      _matchScore(heardFolded, target) >= _acceptThreshold(target.skeleton);

  double _matchScore(String heardFolded, TargetReciteWord target) {
    final direct = asrWordSimilarity(heardFolded, target.foldedLetters);
    if (direct >= 0.90) return direct;

    // Compare official alif/hamza-stripped skeleton (handles dagger alif,
    // `الصلوة`/`الصلاة`, `اولئك`, `ءامنوا`, `شيء`, etc.)
    final hSkel = asrPhoneticSkeleton(heardFolded);
    final tSkel = target.skeleton;
    if (hSkel.isEmpty && tSkel.isEmpty) return direct;
    final skelSim = asrWordSimilarity(hSkel, tSkel);

    // Slight boost if only silent trailing alif or single waw/alif differed
    var best = direct > skelSim ? direct : skelSim;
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
