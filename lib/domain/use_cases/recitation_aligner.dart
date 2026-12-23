import '../models/quran_models.dart';

enum RecitedWordStatus {
  /// Not yet recited correctly.
  pending,

  /// Recited accurately on the **first try**.
  correct,

  /// Learner explicitly tapped `تلميح` (hint) to reveal this word.
  skipped,

  /// Learner stumbled on this word on the first try (either waiting to fix it
  /// OR already corrected on retry).
  mismatch,
}

/// High-level semantic classification of the latest utterance in Strict Hifz.
enum ReciteEventKind {
  idle,
  accepted,
  repeatIgnored,
  selfCorrected,
  wrongWord,
  skippedWordAhead,
  jumpedAyahAhead,
  noiseIgnored,
  completed,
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
    this.hasDaggerAlif = false,
  });

  final int index; // 0-based inside the active session
  final int verseNumber;
  final int wordInVerse; // 1-based spoken word number
  final String displayText;
  final String foldedLetters;

  /// Exact consonant skeleton (alif/hamza/double-ya/silent-waw normalized).
  final String consonants;

  /// True when the canonical Uthmani token carries a superscript dagger alif (`U+0670`),
  /// e.g. `ذَٰلِكَ` -> `ذلك` vs ASR spelling `ذالك`.
  final bool hasDaggerAlif;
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
    this.lastEvent = ReciteEventKind.idle,
    this.lastHeardText = '',
    this.lastWrongHeard,
    this.lastDiagnosticReason = '',
    this.jumpedToVerse,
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
  final ReciteEventKind lastEvent;
  final String lastHeardText;
  final String? lastWrongHeard;
  final String lastDiagnosticReason;
  final int? jumpedToVerse;
  final int wrongAttemptsCount;
  final bool isPreview;

  int get evaluatedCount => correctCount + skippedCount + mismatchCount;

  bool get needsRetry =>
      !isComplete &&
      (lastEvent == ReciteEventKind.wrongWord ||
          lastEvent == ReciteEventKind.skippedWordAhead ||
          lastEvent == ReciteEventKind.jumpedAyahAhead);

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

  /// Per-verse `(correct, total)` counts across evaluated words for `المراجعة`.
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

const List<String> _kPronounSuffixes = ['كم', 'هم', 'نا', 'ك', 'ه'];
const Set<String> _kVerbPrefixes = {'ي', 'ت', 'ن', 'ا'};

/// Exact canonical spoken aliases for all 14 Quranic Muqatta'at forms
/// (used across the 29 opening Surahs such as `2:1 الٓمٓ`, `20:1 طه`, `36:1 يسٓ`).
const Map<String, List<List<String>>> _kMuqattaatAliases = {
  'الم': [['الم'], ['ال', 'م'], ['ا', 'ل', 'م'], ['الف', 'لام', 'ميم']],
  'المص': [['المص'], ['ال', 'مص'], ['ا', 'ل', 'م', 'ص'], ['الف', 'لام', 'ميم', 'صاد']],
  'الر': [['الر'], ['ال', 'ر'], ['ا', 'ل', 'ر'], ['الف', 'لام', 'را']],
  'المر': [['المر'], ['ال', 'مر'], ['ا', 'ل', 'م', 'ر'], ['الف', 'لام', 'ميم', 'را']],
  'كهيعص': [['كهيعص'], ['ك', 'ه', 'ي', 'ع', 'ص'], ['كاف', 'ها', 'يا', 'عين', 'صاد']],
  'طه': [['طه'], ['طاها'], ['ط', 'ه'], ['طا', 'ها']],
  'طسم': [['طسم'], ['طس', 'م'], ['ط', 'س', 'م'], ['طا', 'سين', 'ميم']],
  'طس': [['طس'], ['طاسين'], ['ط', 'س'], ['طا', 'سين']],
  'يس': [['يس'], ['ياسين'], ['ي', 'س'], ['يا', 'سين']],
  'ص': [['ص'], ['صاد']],
  'حم': [['حم'], ['حاميم'], ['ح', 'م'], ['حا', 'ميم']],
  'عسق': [['عسق'], ['ع', 'س', 'ق'], ['عين', 'سين', 'قاف']],
  'ق': [['ق'], ['قاف']],
  'ن': [['ن'], ['نون']],
};

int? _matchMuqattaatSpan(List<String> active, int ti, String targetFolded) {
  final aliases = _kMuqattaatAliases[targetFolded];
  if (aliases == null) return null;
  for (final phrase in aliases) {
    if (ti + phrase.length > active.length) continue;
    var ok = true;
    for (var k = 0; k < phrase.length; k++) {
      if (active[ti + k] != phrase[k]) {
        ok = false;
        break;
      }
    }
    if (ok) return phrase.length;
  }
  return null;
}

bool _isNonWordSymbol(String token) {
  for (var i = 0; i < token.length; i++) {
    final cu = token.codeUnitAt(i);
    if ((cu >= 0x0621 && cu <= 0x064A) || cu == 0x0671) return false;
  }
  return true;
}

/// Returns a clear diagnostic reason explaining why [heardFolded] passed or
/// failed strict matching against [targetFolded].
String classifyWordMatch(
  String heardFolded,
  String targetFolded, {
  bool targetHasDaggerAlif = false,
}) {
  if (heardFolded == targetFolded) return 'MATCH_EXACT';
  if (heardFolded.isEmpty || targetFolded.isEmpty) return 'REJECT_EMPTY';

  // Silent trailing plural alif (`قالو` <-> `قالوا`)
  if (heardFolded.endsWith('وا') &&
      heardFolded.substring(0, heardFolded.length - 1) == targetFolded) {
    return 'MATCH_PLURAL_ALIF';
  }
  if (targetFolded.endsWith('وا') &&
      targetFolded.substring(0, targetFolded.length - 1) == heardFolded) {
    return 'MATCH_PLURAL_ALIF';
  }

  // Short words (<= 3 folded letters): NEVER strip alif (`قل` != `قال`, `لم` != `لن`),
  // EXCEPT when the canonical target actually carries a dagger alif (`U+0670`,
  // e.g. `ذَٰلِكَ` -> `ذلك` vs `ذالك`, `هَٰذَا` -> `هذا` vs `هاذا`).
  if (targetFolded.length <= 3 || heardFolded.length <= 3) {
    final ha = heardFolded.replaceAll('ء', '');
    final ta = targetFolded.replaceAll('ء', '');
    if (ha.isNotEmpty && ha == ta) return 'MATCH_SHORT_HAMZA';
    if (targetHasDaggerAlif) {
      final ch = asrPhoneticSkeleton(heardFolded);
      final ct = asrPhoneticSkeleton(targetFolded);
      if (ch.length >= 2 && ch == ct) return 'MATCH_DAGGER_ALIF';
    }
    return 'REJECT_SHORT_WORD';
  }

  // Tier 1: Explicit Mutashabihat trap guards for clear diagnostics.
  if (heardFolded.length == targetFolded.length &&
      heardFolded.substring(1) == targetFolded.substring(1) &&
      _kVerbPrefixes.contains(heardFolded[0]) &&
      _kVerbPrefixes.contains(targetFolded[0])) {
    return 'REJECT_PREFIX_SWAP';
  }
  if ((heardFolded.endsWith('ون') && targetFolded.endsWith('ين')) ||
      (heardFolded.endsWith('ين') && targetFolded.endsWith('ون'))) {
    if (heardFolded.substring(0, heardFolded.length - 2) ==
        targetFolded.substring(0, targetFolded.length - 2)) {
      return 'REJECT_CASE_ENDING';
    }
  }
  for (final s1 in _kPronounSuffixes) {
    if (!heardFolded.endsWith(s1)) continue;
    final hStem = heardFolded.substring(0, heardFolded.length - s1.length);
    for (final s2 in _kPronounSuffixes) {
      if (s1 == s2 || !targetFolded.endsWith(s2)) continue;
      final tStem = targetFolded.substring(0, targetFolded.length - s2.length);
      if (hStem.length >= 2 && hStem == tStem) return 'REJECT_PRONOUN_SWAP';
    }
  }

  // Tier 2: Exact consonant skeleton equality (ZERO consonant substitutions!).
  final ch = asrPhoneticSkeleton(heardFolded);
  final ct = asrPhoneticSkeleton(targetFolded);
  if (ch.length >= 2 && ch == ct) return 'MATCH_UTHMANI_SKELETON';

  return 'REJECT_CONSONANT_DIFF';
}

/// Strict zero-collision word matcher for Quran Hifz (`تسميع صارم`).
bool strictQuranWordMatch(
  String heardFolded,
  String targetFolded, {
  bool targetHasDaggerAlif = false,
}) =>
    classifyWordMatch(
      heardFolded,
      targetFolded,
      targetHasDaggerAlif: targetHasDaggerAlif,
    ).startsWith('MATCH_');

/// Pure-Dart **Two-Tier Strict Hifz State Machine + Non-Advancing Jump Detector**.
///
/// Enforces real teacher-grade Hifz behavior across every case:
/// - **A. Correct recitation:** Advances strictly word by word.
/// - **B. Pause / breath / Madd:** Waits patiently — never advances or penalizes.
/// - **C. Single wrong word:** Locks cursor on that exact word, flags `wrongWord`
///   with **1** mistake per utterance (never spams trailing errors).
/// - **D. Skipped word (1–3 words ahead):** Locks on missed word, reports
///   `skippedWordAhead` without advancing.
/// - **E. Jumped ayah:** Detects ≥ 2 matching consecutive words in a later ayah,
///   locks on current ayah, reports `jumpedAyahAhead` + `jumpedToVerse`.
/// - **F. Harmless repeat / ayah restart:** Ignored cleanly (zero penalty).
/// - **G. Same-breath self-correction:** If learner says wrong word and fixes it
///   immediately in the same breath (`ان حاسدك شانئك هو الابتر`), flags the single
///   honest stumble and accepts the corrected words smoothly!
/// - **H. Last ayah safety:** `isComplete` is `true` ONLY when `_cursor == targets.length`
///   on a committed `commitTranscript` call — NEVER on preview or skip.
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
  String _lastDiagnosticReason = '';
  int? _jumpedToVerse;
  ReciteEventKind _lastEvent = ReciteEventKind.idle;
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
            hasDaggerAlif: prev.hasDaggerAlif || tok.contains('\u0670'),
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
          hasDaggerAlif: tok.contains('\u0670'),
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
    _lastDiagnosticReason = '';
    _jumpedToVerse = null;
    _lastEvent = ReciteEventKind.idle;
    _wrongAttemptsCount = 0;
  }

  /// Explicit learner-requested `تلميح` (hint) — advances by 1 word and marks skipped.
  void revealNextWord() {
    if (_cursor < targets.length) {
      if (_statuses[_cursor] == RecitedWordStatus.pending) {
        _statuses[_cursor] = RecitedWordStatus.skipped;
      }
      _lastWrongHeard = null;
      _jumpedToVerse = null;
      _lastDiagnosticReason = 'HINT_REVEALED';
      _cursor++;
      _lastEvent = _cursor >= targets.length ? ReciteEventKind.completed : ReciteEventKind.idle;
    }
  }

  /// Strictly consumes a finalized spoken transcript chunk.
  RecitationEvaluation commitTranscript(String rawText) {
    final tokens = _tokenizeTranscript(rawText);
    _lastHeardText = rawText.trim();
    if (tokens.isEmpty || _cursor >= targets.length) {
      _lastEvent = _cursor >= targets.length ? ReciteEventKind.completed : ReciteEventKind.noiseIgnored;
      _lastDiagnosticReason = tokens.isEmpty ? 'NOISE_EMPTY' : 'ALREADY_COMPLETE';
      return snapshot();
    }

    var startIdx = 0;
    if (_cursor == 0) {
      startIdx = _stripOptionalOpenings(tokens);
    }
    final active = tokens.sublist(startIdx);
    if (active.isEmpty) {
      _lastEvent = ReciteEventKind.repeatIgnored;
      _lastDiagnosticReason = 'OPENING_STRIPPED';
      return snapshot();
    }

    // Whole-phrase repeat/restart guard (prevents shared words like `الله` in
    // 112:1 -> 112:2 from accidentally advancing cursor when restarting an ayah!)
    if (_isContiguousBackRepeat(active)) {
      _lastEvent = ReciteEventKind.repeatIgnored;
      _lastDiagnosticReason = 'REPEAT_IGNORED';
      return snapshot();
    }

    var ti = 0;
    var advancedAny = false;
    var sawBackRepeat = false;
    var sawSelfCorrection = false;
    var sawNoise = false;

    while (ti < active.length && _cursor < targets.length) {
      final heard = active[ti];
      final target = targets[_cursor];

      // 1. Exact strict match on expected word at cursor (plus exact dagger-alif).
      final matchReason = classifyWordMatch(
        heard,
        target.foldedLetters,
        targetHasDaggerAlif: target.hasDaggerAlif,
      );
      if (matchReason.startsWith('MATCH_')) {
        if (_statuses[_cursor] == RecitedWordStatus.mismatch) {
          sawSelfCorrection = true;
        }
        _markWordAccepted(_cursor, heard);
        _lastDiagnosticReason = matchReason;
        _cursor++;
        ti++;
        advancedAny = true;
        continue;
      }

      // 1b. Canonical Muqatta'at openings (`2:1 الٓمٓ`, `20:1 طه`, `36:1 يسٓ`, ...)
      final muqSpan = _matchMuqattaatSpan(active, ti, target.foldedLetters);
      if (muqSpan != null) {
        if (_statuses[_cursor] == RecitedWordStatus.mismatch) {
          sawSelfCorrection = true;
        }
        _markWordAccepted(_cursor, active.sublist(ti, ti + muqSpan).join(' '));
        _lastDiagnosticReason = 'MATCH_MUQATTAAT';
        _cursor++;
        ti += muqSpan;
        advancedAny = true;
        continue;
      }

      // 2. Split CTC token (`و` + `العاديات` -> `والعاديات`, `يا` + `ايها` -> `يايها`)
      if (ti + 1 < active.length &&
          strictQuranWordMatch(
            heard + active[ti + 1],
            target.foldedLetters,
            targetHasDaggerAlif: target.hasDaggerAlif,
          )) {
        if (_statuses[_cursor] == RecitedWordStatus.mismatch) sawSelfCorrection = true;
        _markWordAccepted(_cursor, heard + active[ti + 1]);
        _lastDiagnosticReason = 'MATCH_SPLIT_JOIN';
        _cursor++;
        ti += 2;
        advancedAny = true;
        continue;
      }

      // 3. Merged CTC token (`لمقام` -> `لما` + `قام`)
      if (_cursor + 1 < targets.length &&
          strictQuranWordMatch(
            heard,
            target.foldedLetters + targets[_cursor + 1].foldedLetters,
          )) {
        if (_statuses[_cursor] == RecitedWordStatus.mismatch) sawSelfCorrection = true;
        _markWordAccepted(_cursor, heard);
        _markWordAccepted(_cursor + 1, heard);
        _lastDiagnosticReason = 'MATCH_MERGED_SPLIT';
        _cursor += 2;
        ti++;
        advancedAny = true;
        continue;
      }

      // 4. Stray 1-letter breath artifact (e.g. `ه`, `ا`, `و`)
      if (heard.length == 1 && target.foldedLetters.length > 1) {
        sawNoise = true;
        ti++;
        continue;
      }

      // 5. Harmless back-repeat of last 4 already-recited words OR restart of current ayah.
      if (_isHarmlessRepeatOrRestart(heard)) {
        sawBackRepeat = true;
        ti++;
        continue;
      }

      // 6. Same-breath self-correction: learner said wrong word and IMMEDIATELY
      //    corrected it right after in the SAME utterance (`ان حاسدك شانئك هو الابتر`)!
      if (ti + 1 < active.length &&
          strictQuranWordMatch(active[ti + 1], target.foldedLetters)) {
        _statuses[_cursor] = RecitedWordStatus.mismatch;
        _heardWords[_cursor] = heard;
        _wrongAttemptsCount++;
        _markWordAccepted(_cursor, active[ti + 1]);
        sawSelfCorrection = true;
        _lastDiagnosticReason = 'SELF_CORRECTED ($matchReason)';
        _cursor++;
        ti += 2;
        advancedAny = true;
        continue;
      }

      // 7. Non-advancing Jump Detector (diagnose skipped word vs jumped ayah — NEVER move cursor!)
      final jump = _detectJumpAhead(active, ti);
      _statuses[_cursor] = RecitedWordStatus.mismatch;
      _heardWords[_cursor] = heard;
      _lastWrongHeard = heard;
      _wrongAttemptsCount++;

      if (jump != null) {
        if (jump.verseNumber > target.verseNumber && jump.consecutiveMatches >= 2) {
          _lastEvent = ReciteEventKind.jumpedAyahAhead;
          _jumpedToVerse = jump.verseNumber;
          _lastDiagnosticReason = 'DETECTED_JUMP_AYAH:${jump.verseNumber}';
        } else {
          _lastEvent = ReciteEventKind.skippedWordAhead;
          _jumpedToVerse = null;
          _lastDiagnosticReason = 'DETECTED_SKIP_WORD:+${jump.offset}';
        }
      } else {
        _lastEvent = ReciteEventKind.wrongWord;
        _jumpedToVerse = null;
        _lastDiagnosticReason = matchReason;
      }
      return snapshot();
    }

    // Reached end of utterance without failing!
    if (_cursor >= targets.length) {
      _lastWrongHeard = null;
      _jumpedToVerse = null;
      _lastEvent = ReciteEventKind.completed;
      _lastDiagnosticReason = 'COMPLETED';
    } else if (sawSelfCorrection) {
      _lastWrongHeard = null;
      _jumpedToVerse = null;
      _lastEvent = ReciteEventKind.selfCorrected;
    } else if (advancedAny) {
      _lastWrongHeard = null;
      _jumpedToVerse = null;
      _lastEvent = ReciteEventKind.accepted;
    } else if (sawBackRepeat) {
      _lastEvent = ReciteEventKind.repeatIgnored;
      _lastDiagnosticReason = 'REPEAT_IGNORED';
    } else if (sawNoise) {
      _lastEvent = ReciteEventKind.noiseIgnored;
      _lastDiagnosticReason = 'NOISE_IGNORED';
    }
    return snapshot();
  }

  /// Returns `true` if ALL tokens in [active] match a contiguous slice ending
  /// at or before `_cursor` (e.g., restarting Al-Ikhlas 112:1 before saying 112:2).
  bool _isContiguousBackRepeat(List<String> active) {
    if (_cursor == 0 || active.isEmpty || active.length > _cursor) return false;
    final startMin = (_cursor - 20) > 0 ? _cursor - 20 : 0;
    final startMax = _cursor - active.length;
    for (var s = startMax; s >= startMin; s--) {
      var allMatch = true;
      for (var k = 0; k < active.length; k++) {
        if (!strictQuranWordMatch(active[k], targets[s + k].foldedLetters)) {
          allMatch = false;
          break;
        }
      }
      if (allMatch) return true;
    }
    return false;
  }

  bool _isHarmlessRepeatOrRestart(String heard) {
    final backLimit = (_cursor - 4) > 0 ? _cursor - 4 : 0;
    for (var bi = _cursor - 1; bi >= backLimit; bi--) {
      if (strictQuranWordMatch(heard, targets[bi].foldedLetters)) return true;
    }
    // Also allow restarting from the first word of the current ayah!
    if (_cursor < targets.length) {
      final curVerse = targets[_cursor].verseNumber;
      for (var bi = _cursor - 1; bi >= 0 && targets[bi].verseNumber == curVerse; bi--) {
        if (strictQuranWordMatch(heard, targets[bi].foldedLetters)) return true;
      }
    }
    return false;
  }

  ({int offset, int verseNumber, int consecutiveMatches})? _detectJumpAhead(
    List<String> active,
    int ti,
  ) {
    final heard = active[ti];
    final maxAhead = (_cursor + 40) < targets.length ? _cursor + 40 : targets.length;
    ({int offset, int verseNumber, int consecutiveMatches})? best;
    for (var ai = _cursor + 1; ai < maxAhead; ai++) {
      if (!strictQuranWordMatch(heard, targets[ai].foldedLetters)) continue;
      var consec = 1;
      while (ti + consec < active.length &&
          ai + consec < targets.length &&
          strictQuranWordMatch(active[ti + consec], targets[ai + consec].foldedLetters)) {
        consec++;
      }
      final offset = ai - _cursor;
      final verse = targets[ai].verseNumber;
      if (best == null || consec > best.consecutiveMatches) {
        best = (offset: offset, verseNumber: verse, consecutiveMatches: consec);
      }
      if (consec >= 2 && verse > targets[_cursor].verseNumber) return best;
    }
    // Only report single-word skip if it's close (1..3 words ahead) to avoid
    // confusing unrelated common words like `و` or `في` far away.
    if (best != null && (best.consecutiveMatches >= 2 || best.offset <= 3)) {
      return best;
    }
    return null;
  }

  void _markWordAccepted(int idx, String heard) {
    if (_statuses[idx] == RecitedWordStatus.mismatch) {
      _fixedAfterRetry[idx] = true;
    } else if (_statuses[idx] == RecitedWordStatus.pending) {
      _statuses[idx] = RecitedWordStatus.correct;
    }
    _heardWords[idx] = heard;
  }

  /// Non-destructive preview (used only if user explicitly opts into previews).
  /// NEVER sets `isComplete: true` and stops immediately at the first error.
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
      final muqSpan = _matchMuqattaatSpan(active, ti, target.foldedLetters);
      if (strictQuranWordMatch(
        heard,
        target.foldedLetters,
        targetHasDaggerAlif: target.hasDaggerAlif,
      )) {
        pCursor++;
        ti++;
      } else if (muqSpan != null) {
        pCursor++;
        ti += muqSpan;
      } else if (ti + 1 < active.length &&
          strictQuranWordMatch(
            heard + active[ti + 1],
            target.foldedLetters,
            targetHasDaggerAlif: target.hasDaggerAlif,
          )) {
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
        break;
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
      lastEvent: base.lastEvent,
      lastHeardText: rawText.trim(),
      lastWrongHeard: base.lastWrongHeard,
      lastDiagnosticReason: base.lastDiagnosticReason,
      jumpedToVerse: base.jumpedToVerse,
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
      lastEvent: _lastEvent,
      lastHeardText: _lastHeardText,
      lastWrongHeard: _lastWrongHeard,
      lastDiagnosticReason: _lastDiagnosticReason,
      jumpedToVerse: _jumpedToVerse,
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
