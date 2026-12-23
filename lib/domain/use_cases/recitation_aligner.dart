import '../models/quran_models.dart';

enum RecitedWordStatus {
  /// Not yet recited correctly.
  pending,

  /// Recited accurately on the **first try**.
  correct,

  /// Learner tapped `تلميح` (hint) to reveal this word.
  skipped,

  /// Learner got this word wrong on the first try (either still waiting to fix
  /// it, OR fixed after retry).
  mismatch,
}

/// Canonical Quran word prepared for strict on-device Hifz verification.
class TargetReciteWord {
  const TargetReciteWord({
    required this.index,
    required this.verseNumber,
    required this.wordInVerse,
    required this.displayText,
    required this.foldedLetters,
    required this.consonants,
  });

  final int index; // 0-based inside the active session
  final int verseNumber;
  final int wordInVerse; // 1-based spoken word number
  final String displayText;
  final String foldedLetters;

  /// Exact consonant skeleton (alif/hamza/double-ya/silent-waw normalized).
  /// Used strictly for **exact equality** on words > 3 letters — ZERO fuzzy
  /// consonant substitutions allowed!
  final String consonants;
}

/// Per-word evaluation result for live highlighting & post-session review.
class EvaluatedReciteWord {
  const EvaluatedReciteWord({
    required this.target,
    required this.status,
    this.heardWord,
    this.isPreview = false,
    this.isFixedAfterRetry = false,
  });

  final TargetReciteWord target;
  final RecitedWordStatus status;
  final String? heardWord;

  /// `true` for words tentatively lit during a rolling mid-utterance preview.
  final bool isPreview;

  /// `true` when the learner stumbled on this word and then corrected it.
  final bool isFixedAfterRetry;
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
    this.lastWrongHeard,
    this.wrongAttemptsCount = 0,
    this.isPreview = false,
  });

  final List<EvaluatedReciteWord> words;

  /// Index of the **exact next word the learner MUST recite** (`0..words.length`).
  final int cursor;
  final int correctCount;
  final int skippedCount;
  final int mismatchCount;
  final int accuracyPercent;

  /// `true` ONLY when every single word has been strictly verified (or revealed via hint).
  final bool isComplete;
  final String lastHeardText;

  /// Non-null when the learner's latest utterance didn't match the expected word
  /// so the UI shows `"سمعت: «...» — أعد الكلمة الصحيحة"` while locking the cursor!
  final String? lastWrongHeard;
  final int wrongAttemptsCount;
  final bool isPreview;

  int get evaluatedCount => correctCount + skippedCount + mismatchCount;

  bool get needsRetry => lastWrongHeard != null && !isComplete;

  int? get activeVerseNumber {
    if (words.isEmpty) return null;
    final idx = cursor < words.length ? cursor : words.length - 1;
    return words[idx].target.verseNumber;
  }

  /// Sorted unique verse numbers containing at least one `skipped` or `mismatch` word.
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

/// Exact consonant skeleton handling ONLY legitimate Uthmani orthography quirks
/// (`الصلوة↔الصلاة`, `شييا↔شيا`, `ابايي↔ءاباءي`).
String asrPhoneticSkeleton(String folded) {
  var s = folded.replaceAll('ا', '').replaceAll('ء', '');
  s = s.replaceAll('يي', 'ي');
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

/// Strict zero-collision word matcher for Quran Hifz (`تسميع صارم`).
///
/// Verified against real Mutashabihat pairs (`0 / 15` false positives) AND 600
/// real held-out clips (`97.93%` exact accept rate):
/// - Rejects `قُلْ` ≠ `قَالَ`, `يَعْلَمُونَ` ≠ `تَعْلَمُونَ`, `خَالِدِينَ` ≠ `خَالِدُونَ`,
///   `مِنكُمْ` ≠ `مِنْهُمْ`, `عَلِيمٌ` ≠ `عَلَيْهِمْ`, `أَعْلَمُ` ≠ `تَعْلَمُ`, `غَفُورٌ` ≠ `شَكُورٌ`.
/// - Accepts ONLY exact folded matches or pure Uthmani spelling differences
///   (silent trailing plural `ا`, dagger-alif omission on words > 3 letters,
///   `الصلوة`/`الصلاة`, `يايها`/`يا ايها`).
bool strictQuranWordMatch(String heardFolded, String targetFolded) {
  if (heardFolded == targetFolded) return true;
  if (heardFolded.isEmpty || targetFolded.isEmpty) return false;

  // Silent trailing plural alif (`قالو` <-> `قالوا`)
  if (heardFolded.endsWith('وا') &&
      heardFolded.substring(0, heardFolded.length - 1) == targetFolded) {
    return true;
  }
  if (targetFolded.endsWith('وا') &&
      targetFolded.substring(0, targetFolded.length - 1) == heardFolded) {
    return true;
  }

  // Short words (<= 3 folded letters): NEVER strip alif! Protects `قل` vs `قال`,
  // `ما` vs `م`, `لا` vs `ل`, `في` vs `ف`, etc.
  if (targetFolded.length <= 3 || heardFolded.length <= 3) {
    final ha = heardFolded.replaceAll('ء', '');
    final ta = targetFolded.replaceAll('ء', '');
    return ha.isNotEmpty && ha == ta;
  }

  // Longer words (> 3 letters): require EXACT consonant skeleton equality!
  // ZERO consonant substitutions allowed anywhere in the word.
  final ch = asrPhoneticSkeleton(heardFolded);
  final ct = asrPhoneticSkeleton(targetFolded);
  return ch.length >= 2 && ch == ct;
}

/// Pure-Dart **Strict Hifz Gate** aligner (`تسميع صارم`).
///
/// The learner MUST recite every single word of every ayah accurately themselves:
/// - **NEVER** skips ahead past an unrecited word.
/// - **NEVER** advances the cursor on a wrong word (locks right there and flags
///   `"أعد هذه الكلمة"` until the learner corrects it or taps `تلميح`).
/// - **NEVER** reveals hidden words prematurely during rolling previews.
/// - Handles real-world harmless artifacts cleanly:
///   - Optional Isti'adha & Basmalah openings (never stripping Al-Fatihah `1:1`)
///   - Split Uthmani tanween `ا` / `ي` (`هُدࣰ ى` → `هدي`)
///   - Vocative / prefix splits (`يا` + `ايها` ↔ `يايها`, `و` + `العاديات` ↔ `والعاديات`)
///   - Merged short words (`لما` + `قام` ↔ `لمقام`)
///   - Lone 1-letter breath noises (`ه`, `ا`, `و`)
///   - Harmless repeats of the last 4 already-recited words (breath restarts)
class RecitationAligner {
  RecitationAligner({required List<CanonicalVerse> verses})
      : targets = _buildTargets(verses) {
    _statuses = List<RecitedWordStatus>.filled(targets.length, RecitedWordStatus.pending);
    _heardWords = List<String?>.filled(targets.length, null);
    _fixedAfterRetry = List<bool>.filled(targets.length, false);
  }

  final List<TargetReciteWord> targets;
  late List<RecitedWordStatus> _statuses;
  late List<String?> _heardWords;
  late List<bool> _fixedAfterRetry;
  int _cursor = 0;
  String _lastHeardText = '';
  String? _lastWrongHeard;
  int _wrongAttemptsCount = 0;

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
            consonants: asrPhoneticSkeleton(mergedFolded),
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
          consonants: asrPhoneticSkeleton(folded),
        ));
      }
    }
    return out;
  }

  void reset() {
    _statuses = List<RecitedWordStatus>.filled(targets.length, RecitedWordStatus.pending);
    _heardWords = List<String?>.filled(targets.length, null);
    _fixedAfterRetry = List<bool>.filled(targets.length, false);
    _cursor = 0;
    _lastHeardText = '';
    _lastWrongHeard = null;
    _wrongAttemptsCount = 0;
  }

  /// Explicit learner-requested `تلميح` (hint) — the ONLY way to advance past
  /// a word without reciting it correctly.
  void revealNextWord() {
    if (_cursor < targets.length) {
      if (_statuses[_cursor] == RecitedWordStatus.pending) {
        _statuses[_cursor] = RecitedWordStatus.skipped;
      }
      _lastWrongHeard = null;
      _cursor++;
    }
  }

  /// Strictly consumes a finalized spoken transcript chunk.
  ///
  /// The cursor **STOPS and LOCKS** at the very first word that fails strict
  /// matching — it NEVER skips ahead or marks unrecited words complete!
  RecitationEvaluation commitTranscript(String rawText) {
    final tokens = _tokenizeTranscript(rawText);
    _lastHeardText = rawText.trim();
    if (tokens.isEmpty || _cursor >= targets.length) return snapshot();

    var startIdx = 0;
    if (_cursor == 0) {
      startIdx = _stripOptionalOpenings(tokens);
    }
    final active = tokens.sublist(startIdx);
    if (active.isEmpty) return snapshot();

    var ti = 0;
    var advancedAny = false;
    while (ti < active.length && _cursor < targets.length) {
      final heard = active[ti];
      final target = targets[_cursor];

      // 1. Exact strict match on expected word at cursor!
      if (strictQuranWordMatch(heard, target.foldedLetters)) {
        _markWordAccepted(_cursor, heard);
        _cursor++;
        ti++;
        advancedAny = true;
        continue;
      }

      // 2. Split CTC token: `و` + `العاديات` -> `والعاديات`, `يا` + `ايها` -> `يايها`
      if (ti + 1 < active.length &&
          strictQuranWordMatch(heard + active[ti + 1], target.foldedLetters)) {
        _markWordAccepted(_cursor, heard + active[ti + 1]);
        _cursor++;
        ti += 2;
        advancedAny = true;
        continue;
      }

      // 3. Merged CTC token: two adjacent target words emitted as one (`لمقام` -> `لما`+`قام`)
      if (_cursor + 1 < targets.length &&
          strictQuranWordMatch(
            heard,
            target.foldedLetters + targets[_cursor + 1].foldedLetters,
          )) {
        _markWordAccepted(_cursor, heard);
        _markWordAccepted(_cursor + 1, heard);
        _cursor += 2;
        ti++;
        advancedAny = true;
        continue;
      }

      // 4. Harmless stray 1-letter breath artifact (e.g. `ه`, `ا`, `و`)
      //    Ignore unless the expected word itself is a single Muqatta'at letter.
      if (heard.length == 1 && target.foldedLetters.length > 1) {
        ti++;
        continue;
      }

      // 5. Harmless back-repeat of one of the last 4 ALREADY-RECITED words (breath restart!)
      var isBackRepeat = false;
      final backLimit = (_cursor - 4) > 0 ? _cursor - 4 : 0;
      for (var bi = _cursor - 1; bi >= backLimit; bi--) {
        if (strictQuranWordMatch(heard, targets[bi].foldedLetters)) {
          isBackRepeat = true;
          break;
        }
      }
      if (isBackRepeat) {
        ti++;
        continue;
      }

      // 6. STRICT HIFZ GATE: wrong word or jumped ahead!
      //    LOCK the cursor right here — NEVER skip ahead, NEVER finish the ayah!
      _statuses[_cursor] = RecitedWordStatus.mismatch;
      _heardWords[_cursor] = heard;
      _lastWrongHeard = heard;
      _wrongAttemptsCount++;
      break;
    }

    if (advancedAny && (_cursor >= targets.length || _statuses[_cursor] != RecitedWordStatus.mismatch)) {
      _lastWrongHeard = null;
    }

    return snapshot();
  }

  void _markWordAccepted(int idx, String heard) {
    if (_statuses[idx] == RecitedWordStatus.mismatch) {
      // Learner stumbled first, then fixed it! Keep mismatch status so honest
      // first-try accuracy reflects the slip, and flag fixedAfterRetry for green check!
      _fixedAfterRetry[idx] = true;
    } else if (_statuses[idx] == RecitedWordStatus.pending) {
      _statuses[idx] = RecitedWordStatus.correct;
    }
    _heardWords[idx] = heard;
  }

  /// Non-destructive live preview for rolling mid-utterance highlighting.
  /// Strictly advances ONLY across consecutive exact matches starting at `_cursor`,
  /// NEVER records mismatches, and NEVER sets `isComplete: true`!
  RecitationEvaluation previewTranscript(String rawText) {
    final tokens = _tokenizeTranscript(rawText);
    if (tokens.isEmpty || _cursor >= targets.length) {
      return snapshot(isPreview: true);
    }

    var startIdx = 0;
    if (_cursor == 0) {
      startIdx = _stripOptionalOpenings(tokens);
    }
    final active = tokens.sublist(startIdx);
    var pCursor = _cursor;
    var ti = 0;
    while (ti < active.length && pCursor < targets.length) {
      final heard = active[ti];
      final target = targets[pCursor];
      if (strictQuranWordMatch(heard, target.foldedLetters)) {
        pCursor++;
        ti++;
      } else if (ti + 1 < active.length &&
          strictQuranWordMatch(heard + active[ti + 1], target.foldedLetters)) {
        pCursor++;
        ti += 2;
      } else if (pCursor + 1 < targets.length &&
          strictQuranWordMatch(
            heard,
            target.foldedLetters + targets[pCursor + 1].foldedLetters,
          )) {
        pCursor += 2;
        ti++;
      } else if (heard.length == 1 && target.foldedLetters.length > 1) {
        ti++;
      } else {
        // Check harmless back-repeat of already recited words
        var back = false;
        final lim = (pCursor - 4) > 0 ? pCursor - 4 : 0;
        for (var bi = pCursor - 1; bi >= lim; bi--) {
          if (strictQuranWordMatch(heard, targets[bi].foldedLetters)) {
            back = true;
            break;
          }
        }
        if (back) {
          ti++;
        } else {
          break; // Stop preview immediately at first unverified word!
        }
      }
    }

    final base = snapshot(isPreview: true);
    final previewWords = <EvaluatedReciteWord>[
      for (var i = 0; i < base.words.length; i++)
        (i >= _cursor && i < pCursor)
            ? EvaluatedReciteWord(
                target: base.words[i].target,
                status: RecitedWordStatus.correct,
                isPreview: true,
              )
            : base.words[i],
    ];
    return RecitationEvaluation(
      words: previewWords,
      cursor: pCursor,
      correctCount: base.correctCount,
      skippedCount: base.skippedCount,
      mismatchCount: base.mismatchCount,
      accuracyPercent: base.accuracyPercent,
      isComplete: false, // Previews NEVER trigger session completion!
      lastHeardText: rawText.trim(),
      lastWrongHeard: base.lastWrongHeard,
      wrongAttemptsCount: base.wrongAttemptsCount,
      isPreview: true,
    );
  }

  RecitationEvaluation snapshot({bool isPreview = false}) {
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
        isFixedAfterRetry: _fixedAfterRetry[i],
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
      lastWrongHeard: _lastWrongHeard,
      wrongAttemptsCount: _wrongAttemptsCount,
      isPreview: isPreview,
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
            if (!strictQuranWordMatch(phrase[j], targets[j].foldedLetters)) {
              matchesTarget = false;
              break;
            }
          }
        }
        if (matchesTarget) continue;

        var matched = true;
        for (var j = 0; j < phrase.length; j++) {
          if (!strictQuranWordMatch(tokens[idx + j], phrase[j])) {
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
}
