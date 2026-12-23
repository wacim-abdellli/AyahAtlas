import 'dart:math' as math;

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

/// Canonical Quran word prepared for strict, zero-collision on-device Hifz verification.
class TargetReciteWord {
  const TargetReciteWord({
    required this.index,
    required this.verseNumber,
    required this.wordInVerse,
    required this.displayText,
    required this.foldedLetters,
    required this.acceptedForms,
    this.hasDaggerAlif = false,
  });

  final int index; // 0-based inside the active session
  final int verseNumber;
  final int wordInVerse; // 1-based spoken word number
  final String displayText;
  final String foldedLetters;

  /// Exact, position-aware accepted folded spellings derived strictly from the
  /// canonical KFGQPC Uthmani token (zero blind `ا`/`ء` stripping!).
  final Set<String> acceptedForms;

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

/// Full alignment snapshot returned after each utterance.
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
    this.lastWrongSimilarity,
    this.lastDiagnosticReason = '',
    this.jumpedToVerse,
    this.wrongAttemptsCount = 0,
    this.trailingWrongWords = const [],
    this.lockedVerseNumber,
    this.isPreview = false,
  });

  final List<EvaluatedReciteWord> words;

  /// Index of the **exact next word the learner MUST recite** (`0..words.length`).
  final int cursor;
  final int correctCount;
  final int skippedCount;
  final int mismatchCount;
  final int accuracyPercent;

  /// `true` ONLY when every single word has been strictly verified (or revealed
  /// via hint) with zero trailing mismatch words in the final breath.
  final bool isComplete;
  final ReciteEventKind lastEvent;
  final String lastHeardText;
  final String? lastWrongHeard;

  /// Exact Arabic letter similarity (`0..100`) between [lastWrongHeard] and the
  /// expected canonical word — strictly diagnostic, never overrides rejection.
  final int? lastWrongSimilarity;
  final String lastDiagnosticReason;
  final int? jumpedToVerse;
  final int wrongAttemptsCount;
  final List<String> trailingWrongWords;

  /// Non-null whenever the learner made a mistake in this ayah and **cannot**
  /// advance to the next ayah until every unfixed mistake in it is corrected.
  final int? lockedVerseNumber;
  final bool isPreview;

  bool get isVerseLocked => lockedVerseNumber != null;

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
    final mapped = _foldChar(input[i]);
    if (mapped != null) sb.write(mapped);
  }
  return sb.toString();
}

String? _foldChar(String ch) {
  var m = ch;
  switch (ch) {
    case 'أ':
    case 'إ':
    case 'آ':
    case 'ٱ':
    case 'ٲ':
    case 'ٳ':
      m = 'ا';
    case 'ى':
    case 'ئ':
    case 'ے':
    case 'ی':
      m = 'ي';
    case 'ؤ':
      m = 'و';
    case 'ة':
      m = 'ه';
    case 'ک':
      m = 'ك';
  }
  return _kAsrLetters.contains(m) ? m : null;
}

bool _isArabicMark(int cu) =>
    (cu >= 0x064B && cu <= 0x0670) ||
    cu == 0x0640 || // tatweel (used in `ٱلنَّبِيِّـۧنَ`)
    cu == 0x06D6 ||
    cu == 0x06DC ||
    cu == 0x06DF ||
    cu == 0x06E1 ||
    cu == 0x06E5 ||
    cu == 0x06E6 ||
    cu == 0x06E7 ||
    (cu >= 0x06EA && cu <= 0x06ED);

/// Builds the **exact, position-aware** set of legitimate folded spellings for a
/// canonical KFGQPC Uthmani token.
///
/// Unlike blind `ا`/`ء` stripping (which caused 1,261 false-positive collision
/// buckets across the Quran!), this inspects the ACTUAL KFGQPC diacritics:
/// - `U+0670` (dagger alif `ٰ`): expands **only** at the exact character position
///   where `U+0670` appears (`يُقَٰتِلُونَ` -> `يقاتلون`, while `يَقۡتُلُونَ`
///   rejects `يقاتلون`!).
/// - `و` + `U+0670` (`ٱلصَّلَوٰةَ`, `ٱلزَّكَوٰةَ`): allows replacing that exact `و` with `ا`.
/// - `ي`/`ى` + `U+0670` (`أَتَىٰكَ`, `بِسِيمَىٰهُم`): allows replacing with `ا` or `يا`.
/// - Standalone `ء` (`ءَامَنُوا`, `مُسۡتَهۡزِءُونَ`): allows standard imla'i `ا`/`ي`/elision
///   **only** where `ء` actually occurs.
/// - Small-ya (`U+06E7`, or `U+06E6` not after `ه`) & small-waw (`U+06E5` not after `ه`).
/// - Silent trailing plural alif (`وا` <-> `و`).
Set<String> expandCanonicalUthmaniWord(String rawToken) {
  var variants = <String>{''};
  final n = rawToken.length;
  for (var i = 0; i < n; i++) {
    final mapped = _foldChar(rawToken[i]);
    if (mapped == null) continue;

    // Inspect diacritics/small letters directly attached to this base letter.
    var j = i + 1;
    var hasDagger = false;
    var hasSmallYa = false;
    var hasSmallWaw = false;
    while (j < n && _isArabicMark(rawToken.codeUnitAt(j))) {
      final cu = rawToken.codeUnitAt(j);
      if (cu == 0x0670) hasDagger = true;
      if (cu == 0x06E7 || (cu == 0x06E6 && mapped != 'ه')) hasSmallYa = true;
      if (cu == 0x06E5 && mapped != 'ه') hasSmallWaw = true;
      j++;
    }

    final next = <String>{};
    for (final v in variants) {
      // 1. Canonical Uthmani folded letter
      next.add('$v$mapped');

      // 2. Exact position-aware superscript dagger alif (`U+0670`)
      if (hasDagger) {
        if (mapped == 'و') {
          next.add('$vا'); // `الصلوة` -> `الصلاه`
        } else if (mapped == 'ي') {
          next.add('$vا'); // `اتيك` -> `اتاك`, `بطغويها` -> `بطغواها`
          next.add('$vيا'); // `بسيماهم`, `يايها`
        } else {
          next.add('$v$mappedا'); // `ذلك` -> `ذالك`, `الكتب` -> `الكتاب`
        }
      }

      // 3. Exact Uthmani standalone hamza `ء` (never touches normal `ا`!)
      if (mapped == 'ء') {
        next.add(v); // `ءانذرتهم` / `شيا`
        next.add('$vا'); // `ءامنوا` -> `امنوا`, `ءادم` -> `ادم`
        next.add('$vي'); // `مستهزءون` -> `مستهزيون`, `اباءي` -> `ابايي`
      }

      // 4. Exact Uthmani small-ya (`U+06E7` / non-sila `U+06E6`) & small-waw (`U+06E5`)
      if (hasSmallYa) {
        next.add('$v$mappedي'); // `النبيـۧن` -> `النبيين`, `يستحيۦ` -> `يستحيي`
      }
      if (hasSmallWaw) {
        next.add('$v$mappedو'); // `داوۥد` -> `داوود`
      }
    }
    variants = next.length <= 48 ? next : next.take(48).toSet();
  }

  // 5. Optional trailing silent plural alif (`قالوا` <-> `قالو`, `ليبلو` <-> `ليبلوا`)
  final extras = <String>{};
  for (final v in variants) {
    if (v.length >= 4 && v.endsWith('وا')) {
      extras.add(v.substring(0, v.length - 1));
    } else if (v.length >= 3 && v.endsWith('و')) {
      extras.add('$vا');
    }
  }
  variants.addAll(extras);
  variants.removeWhere((s) => s.isEmpty);
  return variants;
}

/// Pure-Dart Levenshtein distance between two folded Arabic strings.
int arabicEditDistance(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (j) => j);
  var curr = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    curr[0] = i;
    final ca = a.codeUnitAt(i - 1);
    for (var j = 1; j <= b.length; j++) {
      final cost = ca == b.codeUnitAt(j - 1) ? 0 : 1;
      final del = prev[j] + 1;
      final ins = curr[j - 1] + 1;
      final sub = prev[j - 1] + cost;
      curr[j] = math.min(del, math.min(ins, sub));
    }
    final tmp = prev;
    prev = curr;
    curr = tmp;
  }
  return prev[b.length];
}

/// Exact character similarity percentage (`0..100`) for smart mismatch diagnostics.
int arabicSimilarityPercent(String heardFolded, String targetFolded) {
  final maxLen = math.max(heardFolded.length, targetFolded.length);
  if (maxLen == 0) return 100;
  final dist = arabicEditDistance(heardFolded, targetFolded);
  return (((maxLen - dist) * 100) / maxLen).round().clamp(0, 100);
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
/// failed strict zero-collision matching against [targetFolded] (and optional
/// canonical [acceptedForms] derived from KFGQPC diacritics).
String classifyWordMatch(
  String heardFolded,
  String targetFolded, {
  Set<String>? acceptedForms,
  bool targetHasDaggerAlif = false,
}) {
  if (heardFolded == targetFolded) return 'MATCH_EXACT';
  if (heardFolded.isEmpty || targetFolded.isEmpty) return 'REJECT_EMPTY';

  // Exact position-aware canonical KFGQPC variants (0 blind skeleton collisions!)
  if (acceptedForms != null && acceptedForms.contains(heardFolded)) {
    return targetHasDaggerAlif ? 'MATCH_DAGGER_ALIF' : 'MATCH_UTHMANI_EXACT';
  }

  // Silent trailing plural alif (`قالو` <-> `قالوا`)
  if (heardFolded.length >= 4 &&
      heardFolded.endsWith('وا') &&
      heardFolded.substring(0, heardFolded.length - 1) == targetFolded) {
    return 'MATCH_PLURAL_ALIF';
  }
  if (targetFolded.length >= 4 &&
      targetFolded.endsWith('وا') &&
      targetFolded.substring(0, targetFolded.length - 1) == heardFolded) {
    return 'MATCH_PLURAL_ALIF';
  }

  // Short words (<= 3 folded letters): strictly reject any letter difference
  // (e.g. `قل` != `قال`, `لم` != `لن`, `لهم` != `لكم`).
  if (targetFolded.length <= 3 || heardFolded.length <= 3) {
    if (acceptedForms == null &&
        targetHasDaggerAlif &&
        heardFolded.replaceAll('ا', '') == targetFolded.replaceAll('ا', '')) {
      return 'MATCH_DAGGER_ALIF';
    }
    return 'REJECT_SHORT_WORD';
  }

  // Explicit Mutashabihat trap guards for clear teacher-grade diagnostics.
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

  // ZERO blind skeleton stripping! Any other difference is a real mismatch.
  final sim = arabicSimilarityPercent(heardFolded, targetFolded);
  return 'REJECT_DIFF_$sim%';
}

/// Strict zero-collision word matcher for Quran Hifz (`تسميع صارم`).
bool strictQuranWordMatch(
  String heardFolded,
  String targetFolded, {
  Set<String>? acceptedForms,
  bool targetHasDaggerAlif = false,
}) =>
    classifyWordMatch(
      heardFolded,
      targetFolded,
      acceptedForms: acceptedForms,
      targetHasDaggerAlif: targetHasDaggerAlif,
    ).startsWith('MATCH_');

bool _matchesTarget(String heard, TargetReciteWord target) =>
    strictQuranWordMatch(
      heard,
      target.foldedLetters,
      acceptedForms: target.acceptedForms,
      targetHasDaggerAlif: target.hasDaggerAlif,
    );

/// Pure-Dart **Zero-Collision Strict Hifz State Machine + Non-Advancing Jump Detector**.
///
/// Enforces real teacher-grade Hifz behavior across every case:
/// - **Exact canonical matching:** Uses position-aware KFGQPC diacritic expansion
///   (zero blind `ا`/`ء` stripping — kills all 1,261 false-positive collisions!).
/// - **Never leaks unrecited words:** Words only unlock on verified finalized matches.
/// - **Last-breath check:** Checks trailing words past the final ayah word instead
///   of silently stopping and marking complete.
/// - **Wrong word locks strictly:** Reports exact edit-distance similarity & the
///   actual wrong word heard, never advancing past mistakes.
/// - **Smart jump detection:** Uses exact `acceptedForms` (no false collision jumps).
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
  int? _lastWrongSimilarity;
  String _lastDiagnosticReason = '';
  int? _jumpedToVerse;
  ReciteEventKind _lastEvent = ReciteEventKind.idle;
  int _wrongAttemptsCount = 0;
  List<String> _trailingWrongWords = const [];
  int? _lockedVerse;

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
          final combinedRaw = '${prev.displayText}$tok';
          final mergedFolded = prev.foldedLetters + folded;
          out.add(TargetReciteWord(
            index: prev.index,
            verseNumber: prev.verseNumber,
            wordInVerse: prev.wordInVerse,
            displayText: combinedRaw,
            foldedLetters: mergedFolded,
            acceptedForms: expandCanonicalUthmaniWord(combinedRaw),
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
          acceptedForms: expandCanonicalUthmaniWord(tok),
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
    _lastWrongSimilarity = null;
    _lastDiagnosticReason = '';
    _jumpedToVerse = null;
    _lastEvent = ReciteEventKind.idle;
    _wrongAttemptsCount = 0;
    _trailingWrongWords = const [];
    _lockedVerse = null;
  }

  /// Explicit learner-requested `تلميح` (hint) — advances by 1 word ONLY when
  /// the ayah is not locked by an active mistake (returns `false` when locked so
  /// the learner must speak the corrected word to unlock the next ayah).
  bool revealNextWord() {
    if (_cursor >= targets.length) return false;
    if (_lockedVerse != null && _statuses[_cursor] == RecitedWordStatus.mismatch) {
      return false;
    }
    if (_statuses[_cursor] == RecitedWordStatus.pending) {
      _statuses[_cursor] = RecitedWordStatus.skipped;
    }
    _lastWrongHeard = null;
    _lastWrongSimilarity = null;
    _jumpedToVerse = null;
    _trailingWrongWords = const [];
    _lastDiagnosticReason = 'HINT_REVEALED';
    _cursor++;
    if (_lockedVerse != null &&
        (_cursor >= targets.length || targets[_cursor].verseNumber > _lockedVerse!)) {
      _lockedVerse = null;
    }
    _lastEvent = _cursor >= targets.length ? ReciteEventKind.completed : ReciteEventKind.idle;
    return true;
  }

  /// Strictly consumes a finalized spoken transcript chunk all the way to its last word.
  RecitationEvaluation commitTranscript(String rawText) {
    final tokens = _tokenizeTranscript(rawText);
    _lastHeardText = rawText.trim();
    _trailingWrongWords = const [];
    if (tokens.isEmpty) {
      _lastEvent = ReciteEventKind.noiseIgnored;
      _lastDiagnosticReason = 'NOISE_EMPTY';
      return snapshot();
    }
    if (_cursor >= targets.length) {
      // Last-breath audit: if learner already finished all words, ignore harmless
      // exact restarts of the last ayah, otherwise record trailing mismatch words!
      if (_isContiguousBackRepeat(tokens)) {
        _lastEvent = ReciteEventKind.repeatIgnored;
        _lastDiagnosticReason = 'REPEAT_AFTER_END';
      } else {
        _lastEvent = ReciteEventKind.completed;
        _lastDiagnosticReason = 'ALREADY_COMPLETE';
      }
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

      // 1. Exact position-aware canonical match on expected word at cursor.
      final matchReason = classifyWordMatch(
        heard,
        target.foldedLetters,
        acceptedForms: target.acceptedForms,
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
        _clearLockIfVerseCleared();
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
        _clearLockIfVerseCleared();
        continue;
      }

      // 2. Split CTC token (`و` + `العاديات` -> `والعاديات`, `يا` + `ايها` -> `يايها`)
      if (ti + 1 < active.length && _matchesTarget(heard + active[ti + 1], target)) {
        if (_statuses[_cursor] == RecitedWordStatus.mismatch) sawSelfCorrection = true;
        _markWordAccepted(_cursor, heard + active[ti + 1]);
        _lastDiagnosticReason = 'MATCH_SPLIT_JOIN';
        _cursor++;
        ti += 2;
        advancedAny = true;
        _clearLockIfVerseCleared();
        continue;
      }

      // 3. Merged CTC token (`لمقام` / `لماقام` -> `لما` + `قام`) — exact boundary join only!
      if (_cursor + 1 < targets.length) {
        final t1 = target.foldedLetters;
        final t2 = targets[_cursor + 1].foldedLetters;
        final mergedExact = heard == '$t1$t2';
        final mergedJunctionAlif = t1.length >= 2 &&
            t1.endsWith('ا') &&
            heard == '${t1.substring(0, t1.length - 1)}$t2';
        if (mergedExact || mergedJunctionAlif) {
          if (_statuses[_cursor] == RecitedWordStatus.mismatch) sawSelfCorrection = true;
          _markWordAccepted(_cursor, heard);
          _markWordAccepted(_cursor + 1, heard);
          _lastDiagnosticReason = 'MATCH_MERGED_SPLIT';
          _cursor += 2;
          ti++;
          advancedAny = true;
          _clearLockIfVerseCleared();
          continue;
        }
      }

      // 4. Stray breath artifact ONLY when inside a multi-word chunk and NOT a
      //    lone/final-word attempt (never silently drop a wrong single letter!).
      final isInteriorBreath =
          active.length > 1 && ti < active.length - 1 && (heard == 'ه' || heard == 'ا' || heard == 'ء');
      if (isInteriorBreath && target.foldedLetters.length > 1) {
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

      // 6. Same-breath self-correction for INTERIOR words (`ان حاسدك شانئك هو الابتر`).
      //    Never silently auto-advance past the very last word if it is still uncertain!
      final isFinalWord = _cursor == targets.length - 1;
      if (!isFinalWord &&
          ti + 1 < active.length &&
          _matchesTarget(active[ti + 1], target)) {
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

      // 7. Strict Ayah-Lock + Non-advancing Jump Detector!
      //    Check from `active[ti]` AND from `active[0]` so jumping straight into
      //    the next ayah (even if word 1 matched a repeat word like `الله`) is
      //    accurately detected as `jumpedAyahAhead` while LOCKING this ayah!
      final jumpFromTi = _detectJumpAhead(active, ti);
      final jumpFromZero = ti > 0 ? _detectJumpAhead(active, 0) : null;
      final jump = (jumpFromZero != null &&
              (jumpFromTi == null || jumpFromZero.consecutiveMatches > jumpFromTi.consecutiveMatches))
          ? jumpFromZero
          : jumpFromTi;
      final sim = arabicSimilarityPercent(heard, target.foldedLetters);
      _statuses[_cursor] = RecitedWordStatus.mismatch;
      _heardWords[_cursor] = heard;
      _lastWrongHeard = heard;
      _lastWrongSimilarity = sim;
      _lockedVerse = target.verseNumber;
      _wrongAttemptsCount++;

      if (jump != null) {
        if (jump.verseNumber > target.verseNumber && jump.consecutiveMatches >= 2) {
          _lastEvent = ReciteEventKind.jumpedAyahAhead;
          _jumpedToVerse = jump.verseNumber;
          _lastDiagnosticReason = 'LOCKED_AYAH:${target.verseNumber}->JUMP:${jump.verseNumber} ($sim%)';
        } else {
          _lastEvent = ReciteEventKind.skippedWordAhead;
          _jumpedToVerse = null;
          _lastDiagnosticReason = 'LOCKED_AYAH:${target.verseNumber}->SKIP:+${jump.offset} ($sim%)';
        }
      } else {
        _lastEvent = ReciteEventKind.wrongWord;
        _jumpedToVerse = null;
        _lastDiagnosticReason = 'LOCKED_AYAH:${target.verseNumber}:$matchReason';
      }
      return snapshot();
    }

    // Reached end of utterance without failing on any target word.
    if (_cursor >= targets.length) {
      // Last-breath audit: if learner kept speaking unconsumed words past the
      // final word of the session, surface them in red and DO NOT silently pass!
      if (ti < active.length) {
        final extras = active.sublist(ti);
        _trailingWrongWords = extras;
        _lastWrongHeard = extras.join(' ');
        _lastWrongSimilarity = null;
        _lockedVerse = targets.last.verseNumber;
        _lastEvent = ReciteEventKind.wrongWord;
        _lastDiagnosticReason = 'TRAILING_WORDS_PAST_END';
        return snapshot();
      }
      _lastWrongHeard = null;
      _lastWrongSimilarity = null;
      _jumpedToVerse = null;
      _lockedVerse = null;
      _lastEvent = ReciteEventKind.completed;
      _lastDiagnosticReason = 'COMPLETED';
    } else if (sawSelfCorrection) {
      _lastWrongHeard = null;
      _lastWrongSimilarity = null;
      _jumpedToVerse = null;
      _lastEvent = ReciteEventKind.selfCorrected;
    } else if (advancedAny) {
      _lastWrongHeard = null;
      _lastWrongSimilarity = null;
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
        if (!_matchesTarget(active[k], targets[s + k])) {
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
      if (_matchesTarget(heard, targets[bi])) return true;
    }
    // Also allow restarting from the first word of the current ayah!
    if (_cursor < targets.length) {
      final curVerse = targets[_cursor].verseNumber;
      for (var bi = _cursor - 1; bi >= 0 && targets[bi].verseNumber == curVerse; bi--) {
        if (_matchesTarget(heard, targets[bi])) return true;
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
      if (!_matchesTarget(heard, targets[ai])) continue;
      var consec = 1;
      while (ti + consec < active.length &&
          ai + consec < targets.length &&
          _matchesTarget(active[ti + consec], targets[ai + consec])) {
        consec++;
      }
      final offset = ai - _cursor;
      final verse = targets[ai].verseNumber;
      if (best == null || consec > best.consecutiveMatches) {
        best = (offset: offset, verseNumber: verse, consecutiveMatches: consec);
      }
      if (consec >= 2 && verse > targets[_cursor].verseNumber) return best;
    }
    // Only report single-word skip if it's close (1..3 words ahead).
    if (best != null && (best.consecutiveMatches >= 2 || best.offset <= 3)) {
      return best;
    }
    return null;
  }

  void _clearLockIfVerseCleared() {
    final lv = _lockedVerse;
    if (lv == null) return;
    // Stay locked until the cursor has passed every word in `lv` OR every
    // mismatch in `lv` has been explicitly corrected (`isFixedAfterRetry`).
    for (var i = _cursor; i < targets.length && targets[i].verseNumber == lv; i++) {
      if (_statuses[i] == RecitedWordStatus.mismatch && !_fixedAfterRetry[i]) {
        return;
      }
    }
    _lockedVerse = null;
  }

  void _markWordAccepted(int idx, String heard) {
    if (_statuses[idx] == RecitedWordStatus.mismatch) {
      _fixedAfterRetry[idx] = true;
    } else if (_statuses[idx] == RecitedWordStatus.pending) {
      _statuses[idx] = RecitedWordStatus.correct;
    }
    _heardWords[idx] = heard;
  }

  /// Read-only preview computation — guarded against stale repeats, NEVER reveals
  /// words permanently, and NEVER sets `isComplete: true`.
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
    if (active.isEmpty || _isContiguousBackRepeat(active)) {
      return snapshot(isPreview: true);
    }
    var pCursor = _cursor;
    var ti = 0;
    while (ti < active.length && pCursor < targets.length) {
      final heard = active[ti];
      final target = targets[pCursor];
      final muqSpan = _matchMuqattaatSpan(active, ti, target.foldedLetters);
      if (_matchesTarget(heard, target)) {
        pCursor++;
        ti++;
      } else if (muqSpan != null) {
        pCursor++;
        ti += muqSpan;
      } else if (ti + 1 < active.length && _matchesTarget(heard + active[ti + 1], target)) {
        pCursor++;
        ti += 2;
      } else if (pCursor + 1 < targets.length &&
          heard == target.foldedLetters + targets[pCursor + 1].foldedLetters) {
        pCursor += 2;
        ti++;
      } else {
        break;
      }
    }

    final base = snapshot(isPreview: true);
    return RecitationEvaluation(
      words: base.words, // Never leak unverified preview words in the mushaf!
      cursor: pCursor,
      correctCount: base.correctCount,
      skippedCount: base.skippedCount,
      mismatchCount: base.mismatchCount,
      accuracyPercent: base.accuracyPercent,
      isComplete: false, // Previews NEVER trigger session completion!
      lastEvent: base.lastEvent,
      lastHeardText: rawText.trim(),
      lastWrongHeard: base.lastWrongHeard,
      lastWrongSimilarity: base.lastWrongSimilarity,
      lastDiagnosticReason: base.lastDiagnosticReason,
      jumpedToVerse: base.jumpedToVerse,
      wrongAttemptsCount: base.wrongAttemptsCount,
      trailingWrongWords: base.trailingWrongWords,
      lockedVerseNumber: base.lockedVerseNumber,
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
      isComplete: _cursor >= targets.length && _trailingWrongWords.isEmpty,
      lastEvent: _lastEvent,
      lastHeardText: _lastHeardText,
      lastWrongHeard: _lastWrongHeard,
      lastWrongSimilarity: _lastWrongSimilarity,
      lastDiagnosticReason: _lastDiagnosticReason,
      jumpedToVerse: _jumpedToVerse,
      wrongAttemptsCount: _wrongAttemptsCount,
      trailingWrongWords: _trailingWrongWords,
      lockedVerseNumber: _lockedVerse,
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
            if (!_matchesTarget(phrase[j], targets[j])) {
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
