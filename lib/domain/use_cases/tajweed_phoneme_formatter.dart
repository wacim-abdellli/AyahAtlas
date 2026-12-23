import 'dart:math' as math;

import 'package:quranlab_tajweedformer/quranlab_tajweedformer.dart';

/// Formatted RTL Arabic rendering of TajweedFormer's 38-token phoneme stream.
///
/// Zero ASCII/Latin vowel markers (`a/i/u/aa/ii/uu`) and zero BiDi scrambling.
/// The split between [settled] and [tail] always snaps cleanly to a word
/// boundary so Arabic cursive shaping never shows dotted circles or broken joins.
class FormattedPhonemeText {
  const FormattedPhonemeText({
    required this.settled,
    required this.tail,
  });

  final String settled;
  final String tail;

  String get full {
    if (settled.isEmpty) return tail;
    if (tail.isEmpty) return settled;
    return '$settled $tail';
  }

  bool get isEmpty => settled.isEmpty && tail.isEmpty;
  bool get isNotEmpty => !isEmpty;
}

/// Converts Quran Lab's 38-token TajweedFormer vocabulary into pure RTL Arabic
/// script with harakat.
///
/// Verified vocabulary (`tokenizer_tj3/tokens.txt`):
/// - `0`: `<blk>`
/// - `1`: `|` (word separator — note: `log_probs` in TajweedFormer V4 often omits
///   `|`, so callers should also pass `wordBreakTokenIndices` from
///   [TajweedPlaceFollower.trackTokens]!)
/// - `2..29`: Arabic consonants (`ء ب ت ث ج ح خ د ذ ر ز س ش ص ض ط ظ ع غ ف ق ك ل م ن ه و ي`)
/// - `30`: `ں` (ikhfa nasal — rendered as `نْ`)
/// - `31`: `a` (`َ`), `32`: `i` (`ِ`), `33`: `u` (`ُ`)
/// - `34`: `aa` (`َا`), `35`: `ii` (`ِي`), `36`: `uu` (`ُو`)
/// - `37`: `<foreign>`
class TajweedPhonemeFormatter {
  TajweedPhonemeFormatter._();

  static const int blankId = 0;
  static const int wordBarId = 1;
  static const int hamzaId = 2;
  static const int ikhfaNasalId = 30;
  static const int shortAId = 31;
  static const int shortIId = 32;
  static const int shortUId = 33;
  static const int longAaId = 34;
  static const int longIiId = 35;
  static const int longUuId = 36;
  static const int foreignId = 37;

  static const List<String> _consonants = [
    'ء', 'ب', 'ت', 'ث', 'ج', 'ح', 'خ', 'د', 'ذ', 'ر', 'ز', 'س', 'ش', 'ص',
    'ض', 'ط', 'ظ', 'ع', 'غ', 'ف', 'ق', 'ك', 'ل', 'م', 'ن', 'ه', 'و', 'ي',
  ];

  static bool isConsonant(int id) => id >= 2 && id <= 29;
  static bool isVowel(int id) => id >= shortAId && id <= longUuId;

  static String _vowelAttached(int id) => switch (id) {
        shortAId => '\u064E', // fatha
        shortIId => '\u0650', // kasra
        shortUId => '\u064F', // damma
        longAaId => '\u064E\u0627', // fatha + alif
        longIiId => '\u0650\u064A', // kasra + ya
        longUuId => '\u064F\u0648', // damma + waw
        _ => '',
      };

  static String _vowelStandalone(int id) => switch (id) {
        shortAId => 'أ\u064E',
        shortIId => 'إ\u0650',
        shortUId => 'أ\u064F',
        longAaId => 'آ',
        longIiId => 'إ\u0650ي',
        longUuId => 'أ\u064Fو',
        _ => '',
      };

  /// Formats raw vocabulary unit IDs into pure RTL Arabic with harakat.
  ///
  /// When [wordBreakIndices] is provided, a space is inserted immediately
  /// before each index in the set (used when `TajweedFormer V4` omits `|`).
  static String formatUnitIds(
    List<int> ids, {
    Set<int> wordBreakIndices = const {},
  }) {
    if (ids.isEmpty) return '';
    final buf = StringBuffer();
    var hasPrevConsonant = false;
    var needSpace = false;
    var atWordStart = true;

    var i = 0;
    while (i < ids.length) {
      if (i > 0 && wordBreakIndices.contains(i) && buf.isNotEmpty) {
        needSpace = true;
        hasPrevConsonant = false;
        atWordStart = true;
      }
      final id = ids[i];
      if (id == blankId) {
        i++;
        continue;
      }
      if (id == wordBarId || id == foreignId) {
        if (buf.isNotEmpty) needSpace = true;
        hasPrevConsonant = false;
        atWordStart = true;
        i++;
        continue;
      }
      if (needSpace) {
        buf.write(' ');
        needSpace = false;
      }
      if (isConsonant(id)) {
        // Render word-initial hamza + vowel as natural Arabic أَ / إِ / أُ / آ.
        if (atWordStart && id == hamzaId) {
          var next = i + 1;
          while (next < ids.length &&
              ids[next] == blankId &&
              !wordBreakIndices.contains(next)) {
            next++;
          }
          if (next < ids.length &&
              !wordBreakIndices.contains(next) &&
              isVowel(ids[next])) {
            final v = ids[next];
            buf.write(_vowelStandalone(v));
            hasPrevConsonant = false;
            atWordStart = false;
            i = next + 1;
            continue;
          }
        }
        buf.write(_consonants[id - 2]);
        // Collapse immediately adjacent identical consonants within the same
        // word into Arabic shadda (ّ).
        var next = i + 1;
        while (next < ids.length &&
            ids[next] == blankId &&
            !wordBreakIndices.contains(next)) {
          next++;
        }
        if (next < ids.length &&
            !wordBreakIndices.contains(next) &&
            ids[next] == id) {
          buf.write('\u0651');
          i = next + 1;
        } else {
          i++;
        }
        hasPrevConsonant = true;
        atWordStart = false;
      } else if (id == ikhfaNasalId) {
        buf.write('ن\u0652');
        hasPrevConsonant = false;
        atWordStart = false;
        i++;
      } else if (isVowel(id)) {
        if (hasPrevConsonant) {
          buf.write(_vowelAttached(id));
        } else {
          buf.write(_vowelStandalone(id));
        }
        hasPrevConsonant = false;
        atWordStart = false;
        i++;
      } else {
        i++;
      }
    }
    return buf.toString().trim();
  }

  /// Formats a live stream of [TajweedToken]s into cleanly split [settled] and
  /// [tail] RTL Arabic strings.
  ///
  /// The split snaps back to the last complete word boundary (`|`, `<foreign>`,
  /// or [wordBreakTokenIndices]) at or before [settledCount] so Arabic letters
  /// remain properly joined and no combining harakah starts `tail`.
  static FormattedPhonemeText formatTokens(
    List<TajweedToken> tokens, {
    int? settledCount,
    int wordBarTokenId = wordBarId,
    Set<int> wordBreakTokenIndices = const {},
  }) {
    if (tokens.isEmpty) {
      return const FormattedPhonemeText(settled: '', tail: '');
    }
    final allIds = [for (final t in tokens) t.id];
    if (settledCount == null || settledCount <= 0) {
      return FormattedPhonemeText(
        settled: '',
        tail: formatUnitIds(allIds, wordBreakIndices: wordBreakTokenIndices),
      );
    }
    if (settledCount >= tokens.length) {
      return FormattedPhonemeText(
        settled: formatUnitIds(allIds, wordBreakIndices: wordBreakTokenIndices),
        tail: '',
      );
    }

    bool isBreakAt(int idx) {
      if (idx <= 0 || idx >= tokens.length) return false;
      if (wordBreakTokenIndices.contains(idx)) return true;
      final prevId = tokens[idx - 1].id;
      return prevId == wordBarTokenId || prevId == foreignId;
    }

    // Snap split backward to the nearest word boundary.
    var split = settledCount.clamp(0, tokens.length);
    while (split > 0 && !isBreakAt(split)) {
      split--;
    }

    final settledIds = allIds.sublist(0, split);
    final settledBreaks = <int>{
      for (final b in wordBreakTokenIndices)
        if (b < split) b,
    };
    final tailIds = allIds.sublist(split);
    final tailBreaks = <int>{
      for (final b in wordBreakTokenIndices)
        if (b > split) b - split,
    };

    return FormattedPhonemeText(
      settled: formatUnitIds(settledIds, wordBreakIndices: settledBreaks),
      tail: formatUnitIds(tailIds, wordBreakIndices: tailBreaks),
    );
  }

  /// Splits canonical KFGQPC Uthmani text into display word chips.
  ///
  /// - Strips standalone Quranic verse-number markers (`\u0660-\u0669`,
  ///   `\u06F0-\u06F9`, `\u06DD`) and the Hizb marker (`۞`, `\u06DE`) so the
  ///   ayah number never becomes a fake word chip!
  /// - Attaches standalone waqf/ornament marks (`ۖ ۗ ۚ ۛ ۜ ۩ ۘ ۙ`) to the
  ///   preceding word without modifying any canonical DB text.
  static List<String> splitDisplayWords(String textUthmani) {
    final raw = textUthmani.trim().split(RegExp(r'[\s\u00A0]+'));
    final out = <String>[];
    final verseMarker = RegExp(r'^[\u0660-\u0669\u06F0-\u06F9\u06DD\u06DE]+$');
    final standaloneWaqf = RegExp(r'^[\u06D6-\u06DD\u06DF-\u06ED\u06E9]+$');
    for (final tok in raw) {
      if (tok.isEmpty) continue;
      if (verseMarker.hasMatch(tok)) continue;
      if (standaloneWaqf.hasMatch(tok)) {
        if (out.isNotEmpty) {
          out[out.length - 1] = '${out.last} $tok';
        }
        continue;
      }
      out.add(tok);
    }
    return out;
  }

  /// Maps a 0-based phonetic word index safely onto a display word index.
  static int mapPhoneticWordToDisplay(
    int phoneticIdx,
    int phoneticCount,
    int displayCount,
  ) {
    if (displayCount <= 0) return 0;
    if (phoneticIdx <= 0) return 0;
    if (phoneticCount <= 0) return phoneticIdx.clamp(0, displayCount - 1);
    if (phoneticCount == displayCount) return phoneticIdx.clamp(0, displayCount - 1);
    if (phoneticIdx >= phoneticCount - 1) return displayCount - 1;
    final mapped = ((phoneticIdx * displayCount) / phoneticCount).floor();
    return mapped.clamp(0, displayCount - 1);
  }
}

/// One phonetic word in a canonical ayah, carrying all legal reading forms
/// (`waqf`, `wasl`, etc.) strictly for **place tracking** — never judgement.
class TajweedPlaceWord {
  const TajweedPlaceWord({
    required this.index,
    required this.forms,
  });

  final int index;
  final List<List<int>> forms;

  /// Best primary unit list (cleaned of blanks/bars) for flat-stream DP.
  List<int> get primaryUnits => forms.isEmpty ? const [] : forms.first;
}

/// One ayah indexed for [TajweedPlaceFollower].
class TajweedPlaceAyah {
  const TajweedPlaceAyah({
    required this.verseNumber,
    required this.words,
    required this.displayWordCount,
  });

  final int verseNumber;
  final List<TajweedPlaceWord> words;
  final int displayWordCount;

  int get wordCount => words.length;
}

/// Tracking state emitted by [TajweedPlaceFollower].
///
/// Strictly describes *where* the learner appears to be reciting so the UI can
/// scroll/highlight neutrally, insert clean display word spaces, and route each
/// ayah's audio to the right calibrated engine evaluation. Never marks any word
/// right or wrong.
enum PlaceStatus {
  /// No words heard yet (silence).
  waiting,

  /// Mostly `<foreign>` tokens or incoherent non-Quranic audio.
  noise,

  /// Learner is currently reciting Ta'awwudh / Basmalah before the ayah.
  opening,

  /// Learner is reciting inside the active target ayah.
  inAyah,

  /// Learner finished the active ayah and already began the next ayah (`wasl`).
  readyForNextAyah,

  /// Learner began a later ayah `B > A` instead of the active ayah `A`.
  jumpedAhead,

  /// Learner began an earlier ayah `B < A` (e.g. restarted a previous verse).
  earlierAyah,
}

class RetrySpanMatch {
  const RetrySpanMatch({
    required this.startWordIdx,
    required this.similarity,
    required this.distance,
    required this.reachedEnd,
    required this.followedWordCount,
    required this.wordBreakTokenIndices,
  });

  final int startWordIdx;
  final double similarity;
  final int distance;
  final bool reachedEnd;
  final int followedWordCount;
  final Set<int> wordBreakTokenIndices;
}

class PlaceTrackResult {
  const PlaceTrackResult({
    required this.status,
    this.followedWordCount = 0,
    this.currentWordIdx = 0,
    this.reachedEnd = false,
    this.leadingWordsToSkip = 0,
    this.openingEndHeardWordIdx,
    this.openingEndTokenIdx,
    this.nextAyahIdx,
    this.splitHeardWordIdx,
    this.splitTokenIdx,
    this.waslBoundary = false,
    this.wordBreakTokenIndices = const {},
  });

  final PlaceStatus status;

  /// Count of canonical phonetic words covered so far (`0..wordCount`).
  final int followedWordCount;

  /// 0-based active phonetic word index within the current ayah.
  final int currentWordIdx;

  /// `true` once the learner has reached the final word of the current ayah.
  final bool reachedEnd;

  /// Leading words belonging to Ta'awwudh / Basmalah before the active ayah.
  final int leadingWordsToSkip;

  /// Legacy word-bar index where the active ayah begins after an opening prefix.
  final int? openingEndHeardWordIdx;

  /// Flat token index in `tokens[]` where the active ayah begins after opening.
  final int? openingEndTokenIdx;

  /// Index into `TajweedPlaceFollower.ayahs` for `readyForNextAyah`,
  /// `jumpedAhead`, or `earlierAyah`.
  final int? nextAyahIdx;

  /// Legacy word-bar index where `nextAyah` begins.
  final int? splitHeardWordIdx;

  /// Flat token index in `tokens[]` where `nextAyah` begins (exact `wasl` split!).
  final int? splitTokenIdx;

  /// `true` when the learner transitioned directly from the end of `activeAyah`
  /// into `nextAyah` without pausing.
  final bool waslBoundary;

  /// Original indices into `tokens[]` where a new word starts — guarantees
  /// clean Arabic word spacing in the live box even when `|` bars are absent!
  final Set<int> wordBreakTokenIndices;
}

class _FlatToken {
  const _FlatToken(this.origIndex, this.id);
  final int origIndex;
  final int id;
}

class _RefStream {
  const _RefStream(this.units, this.wordIndexOfUnit, this.wordStarts, this.wordCount, this.openingWordCount);
  final List<int> units;
  final List<int> wordIndexOfUnit;
  final List<int> wordStarts;
  final int wordCount;
  final int openingWordCount;
}

class _PrefixAlignResult {
  const _PrefixAlignResult({
    required this.distance,
    required this.targetEnd,
    required this.wordBreakOrigIndices,
    required this.wordStartOrigIndex,
  });

  final int distance;
  final int targetEnd; // exclusive index into `ref.units`
  final Set<int> wordBreakOrigIndices;
  final Map<int, int> wordStartOrigIndex; // global wordIdx -> original token idx

  double get normalizedSim {
    if (targetEnd <= 0) return 0.0;
    return (1.0 - (distance / targetEnd)).clamp(0.0, 1.0);
  }
}

/// Pure-Dart flat-stream monotone place follower and multi-ayah boundary detector.
///
/// Works seamlessly **with or without `|` word-bar tokens** (important because
/// `TajweedFormer V4`'s live `log_probs` stream routinely omits `|`).
///
/// Explicitly allowed by `ref/engine.md`:
/// *"Following the learner's place in the text (which ayah, which word, to
/// scroll or to light the current word) is not a judgement: it may use the
/// decoded text, and it never marks anything as wrong or right."*
class TajweedPlaceFollower {
  TajweedPlaceFollower({
    required this.surahNumber,
    required this.ayahs,
    this.basmalahWords = const [],
    List<List<int>>? taawudhWords,
  }) : taawudhWords = taawudhWords ?? defaultTaawudhWords;

  final int surahNumber;
  final List<TajweedPlaceAyah> ayahs;
  final List<List<int>> basmalahWords;
  final List<List<int>> taawudhWords;

  /// Phonetic unit template for `أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيمِ`
  /// in the 38-token TajweedFormer vocabulary (`tokens.txt`).
  static const List<List<int>> defaultTaawudhWords = [
    [2, 31, 19, 36, 10, 33], // أَعُوذُ
    [3, 32, 24, 24, 34, 27, 32], // بِاللَّهِ
    [25, 32, 26, 31], // مِنَ
    [14, 14, 31, 29, 17, 34, 26, 32], // الشَّيْطَانِ
    [11, 11, 31, 6, 35, 25, 32], // الرَّجِيمِ
  ];

  /// Fallback Basmalah template when `reference.words(1, 1)` wasn't provided.
  static const List<List<int>> defaultBasmalahWords = [
    [3, 32, 13, 25, 32], // بِسْمِ
    [24, 24, 34, 27, 32], // اللَّهِ
    [11, 11, 31, 7, 25, 34, 26, 32], // الرَّحْمَٰنِ
    [11, 11, 31, 7, 35, 25, 32], // الرَّحِيمِ
  ];

  static bool _isMeaningfulToken(int id) =>
      id >= 2 && id <= TajweedPhonemeFormatter.longUuId;

  static List<int> _cleanUnits(List<int> raw) => [
        for (final id in raw)
          if (_isMeaningfulToken(id)) id,
      ];

  /// Flattens a list of words into a single reference unit stream while keeping
  /// exact per-unit word indices and per-word start positions.
  _RefStream _buildRefStream(
    List<List<int>> words, {
    int openingWordCount = 0,
  }) {
    final units = <int>[];
    final wordOf = <int>[];
    final starts = <int>[];
    for (var w = 0; w < words.length; w++) {
      final clean = _cleanUnits(words[w]);
      if (clean.isEmpty) continue;
      starts.add(units.length);
      for (final u in clean) {
        units.add(u);
        wordOf.add(starts.length - 1);
      }
    }
    return _RefStream(units, wordOf, starts, starts.length, openingWordCount);
  }

  List<List<int>> _ayahWordLists(TajweedPlaceAyah ayah) => [
        for (final w in ayah.words) _cleanUnits(w.primaryUnits),
      ];

  /// Computes a weighted substitution cost between two phonetic units.
  /// Minor length differences (`a <-> aa`, `i <-> ii`, `u <-> uu`) and
  /// `ikhfa <-> n` cost slightly less *for place tracking only* (never judgement!).
  static int _unitSubCost(int a, int b) {
    if (a == b) return 0;
    // Vowel-length variations during Madd/Hadr still sit on the same word.
    if ((a == 31 && b == 34) ||
        (a == 34 && b == 31) ||
        (a == 32 && b == 35) ||
        (a == 35 && b == 32) ||
        (a == 33 && b == 36) ||
        (a == 36 && b == 33)) {
      return 1;
    }
    // Same vowel vs vowel or ikhfa vs nun
    if ((a == 30 && b == 26) || (a == 26 && b == 30)) return 1;
    return 2;
  }

  /// Semi-global **prefix** Levenshtein DP aligning ALL of [heard] against the
  /// best matching prefix `ref.units[0 .. targetEnd)`.
  ///
  /// Uses cost `2` for indels and exact/near-match substitution costs `0/1/2`
  /// so word boundaries snap cleanly even across fast Hadr, Madd, and minor
  /// recitation slips — and with **zero dependency on `|` tokens**!
  _PrefixAlignResult _alignPrefix(
    List<_FlatToken> heard,
    _RefStream ref, {
    bool allowTrace = true,
  }) {
    final m = heard.length;
    final maxTarget = math.min(ref.units.length, m + 18);
    if (m == 0 || maxTarget == 0) {
      return const _PrefixAlignResult(
        distance: 0,
        targetEnd: 0,
        wordBreakOrigIndices: {},
        wordStartOrigIndex: {},
      );
    }

    const int indelCost = 2;
    final cols = maxTarget + 1;
    final doTrace = allowTrace && (m * maxTarget <= 60000);
    // 0 = diag, 1 = up (skip heard token), 2 = left (skip target unit)
    final trace = doTrace ? List<List<int>>.generate(m + 1, (_) => List<int>.filled(cols, 0)) : null;

    var prev = List<int>.generate(cols, (j) => j * indelCost);
    var curr = List<int>.filled(cols, 0);

    for (var i = 1; i <= m; i++) {
      curr[0] = i * indelCost;
      if (trace != null) trace[i][0] = 1;
      final hId = heard[i - 1].id;
      for (var j = 1; j <= maxTarget; j++) {
        final rId = ref.units[j - 1];
        final diag = prev[j - 1] + _unitSubCost(hId, rId);
        final up = prev[j] + indelCost;
        final left = curr[j - 1] + indelCost;
        var best = diag;
        var dir = 0;
        if (up < best) {
          best = up;
          dir = 1;
        }
        if (left < best) {
          best = left;
          dir = 2;
        }
        curr[j] = best;
        if (trace != null) trace[i][j] = dir;
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }

    // Choose the target prefix `j` with minimum cost (preferring slightly
    // farther `j` only when strictly better, avoiding phantom ahead jumps).
    var bestJ = 1;
    var bestCost = prev[1];
    for (var j = 2; j <= maxTarget; j++) {
      if (prev[j] < bestCost) {
        bestCost = prev[j];
        bestJ = j;
      }
    }

    final breaks = <int>{};
    final wordStartsOrig = <int, int>{};
    if (trace != null) {
      final unitToHeard = List<int>.filled(bestJ, -1);
      var i = m;
      var j = bestJ;
      while (i > 0 || j > 0) {
        final dir = (i == 0)
            ? 2
            : (j == 0)
                ? 1
                : trace[i][j];
        if (dir == 0) {
          unitToHeard[j - 1] = i - 1;
          i--;
          j--;
        } else if (dir == 1) {
          i--;
        } else {
          j--;
        }
      }
      for (var w = 0; w < ref.wordCount; w++) {
        final uStart = ref.wordStarts[w];
        if (uStart >= bestJ) break;
        // Find the first heard token aligned inside word `w`.
        var uEnd = (w + 1 < ref.wordCount) ? ref.wordStarts[w + 1] : ref.units.length;
        if (uEnd > bestJ) uEnd = bestJ;
        for (var u = uStart; u < uEnd; u++) {
          final hi = unitToHeard[u];
          if (hi >= 0) {
            final origIdx = heard[hi].origIndex;
            wordStartsOrig[w] = origIdx;
            if (w > 0) breaks.add(origIdx);
            break;
          }
        }
      }
    }

    // Convert weighted distance back to unit-scale estimate (divide by 2).
    return _PrefixAlignResult(
      distance: (bestCost / 2.0).round(),
      targetEnd: bestJ,
      wordBreakOrigIndices: breaks,
      wordStartOrigIndex: wordStartsOrig,
    );
  }

  /// Finds the best canonical starting word index inside [ayah] when a learner
  /// retries from the closest phrase/word before a mistake instead of repeating
  /// the entire ayah.
  ///
  /// Strictly for **position tracking** (never marks right/wrong). Returns
  /// `null` when the audio does not coherently match any suffix of the ayah.
  RetrySpanMatch? detectRetrySpanStart({
    required int activeAyahIdx,
    required List<TajweedToken> tokens,
    int? maxStartWordIdx,
  }) {
    if (ayahs.isEmpty || tokens.isEmpty) return null;
    final safeIdx = activeAyahIdx.clamp(0, ayahs.length - 1);
    final active = ayahs[safeIdx];
    final words = _ayahWordLists(active);
    if (words.isEmpty) return null;

    final flat = <_FlatToken>[];
    for (var i = 0; i < tokens.length; i++) {
      final id = tokens[i].id;
      if (_isMeaningfulToken(id)) {
        flat.add(_FlatToken(i, id));
      }
    }
    if (flat.length < 2) return null;

    final upper = maxStartWordIdx == null
        ? words.length - 1
        : maxStartWordIdx.clamp(0, words.length - 1);

    RetrySpanMatch? best;
    for (var s = 0; s <= upper; s++) {
      final subWords = words.sublist(s);
      final ref = _buildRefStream(subWords);
      if (ref.units.isEmpty) continue;
      final al = _alignPrefix(flat, ref);
      final sim = al.normalizedSim;
      if (sim < 0.50) continue;

      final reachedEnd = al.targetEnd >= ref.units.length - 1 ||
          (ref.wordCount > 0 && al.targetEnd > ref.wordStarts.last);
      // Convert local word breaks back to global token indices.
      final candidate = RetrySpanMatch(
        startWordIdx: s,
        similarity: sim,
        distance: al.distance,
        reachedEnd: reachedEnd,
        followedWordCount: s +
            ref.wordStarts.where((st) => st < al.targetEnd).length,
        wordBreakTokenIndices: al.wordBreakOrigIndices,
      );

      if (best == null ||
          candidate.similarity > best.similarity + 0.04 ||
          ((candidate.similarity - best.similarity).abs() <= 0.04 &&
              candidate.startWordIdx > best.startWordIdx &&
              s <= upper)) {
        best = candidate;
      }
    }
    return best;
  }

  /// Tracks the learner's live position directly from the flat `tokens[]`
  /// list (works cleanly even when `TajweedFormer V4` omits ALL `|` bars!).
  PlaceTrackResult trackTokens({
    required int activeAyahIdx,
    required List<TajweedToken> tokens,
  }) {
    if (ayahs.isEmpty) return const PlaceTrackResult(status: PlaceStatus.waiting);
    final safeIdx = activeAyahIdx.clamp(0, ayahs.length - 1);
    final active = ayahs[safeIdx];

    var foreignCount = 0;
    final flat = <_FlatToken>[];
    for (var i = 0; i < tokens.length; i++) {
      final id = tokens[i].id;
      if (id == TajweedPhonemeFormatter.foreignId) {
        foreignCount++;
      } else if (_isMeaningfulToken(id)) {
        flat.add(_FlatToken(i, id));
      }
    }

    if (flat.isEmpty) {
      if (tokens.isNotEmpty && foreignCount > 0) {
        return const PlaceTrackResult(status: PlaceStatus.noise);
      }
      return const PlaceTrackResult(status: PlaceStatus.waiting);
    }

    if (tokens.length >= 4 && (foreignCount / tokens.length) >= 0.45) {
      return const PlaceTrackResult(status: PlaceStatus.noise);
    }

    // Check optional opening prefix (Ta'awwudh and/or Basmalah) before Ayah 1
    // of non-Fatihah, non-Tawbah Surahs.
    final allowBasmalah =
        surahNumber != 1 && surahNumber != 9 && active.verseNumber == 1;
    final activeWords = _ayahWordLists(active);
    final activeRef = _buildRefStream(activeWords);

    final nextWords = <List<int>>[];
    if (safeIdx + 1 < ayahs.length) {
      // Include up to 2 upcoming ayahs in continuation stream so continuous
      // multi-ayah recitations always get clean word spacing & exact split!
      for (var k = safeIdx + 1; k < math.min(ayahs.length, safeIdx + 3); k++) {
        nextWords.addAll(_ayahWordLists(ayahs[k]));
      }
    }
    final activePlusNextRef = _buildRefStream([...activeWords, ...nextWords]);

    // 1. Align directly against `active` (+ optional `next`).
    var bestRef = activePlusNextRef;
    var bestAlign = _alignPrefix(flat, activePlusNextRef);
    var openingWords = 0;

    if (allowBasmalah) {
      final bWords = basmalahWords.isNotEmpty ? basmalahWords : defaultBasmalahWords;
      final candidates = <List<List<int>>>[
        taawudhWords,
        bWords,
        [...taawudhWords, ...bWords],
      ];
      for (final prefix in candidates) {
        final combinedRef = _buildRefStream(
          [...prefix, ...activeWords, ...nextWords],
          openingWordCount: prefix.length,
        );
        final al = _alignPrefix(flat, combinedRef);
        // Prefer an opening prefix only when it genuinely reduces distance by
        // at least 2 units (prevents false stripping on real Ayah 1 openings).
        if (al.distance + 2 <= bestAlign.distance) {
          bestAlign = al;
          bestRef = combinedRef;
          openingWords = prefix.length;
        }
      }
    }

    // If still inside Ta'awwudh / Basmalah only:
    final activeStartUnit = openingWords < bestRef.wordStarts.length
        ? bestRef.wordStarts[openingWords]
        : bestRef.units.length;
    if (openingWords > 0 && bestAlign.targetEnd <= activeStartUnit) {
      return PlaceTrackResult(
        status: PlaceStatus.opening,
        leadingWordsToSkip: openingWords,
        wordBreakTokenIndices: bestAlign.wordBreakOrigIndices,
      );
    }

    final openingEndTok = (openingWords > 0 && bestAlign.wordStartOrigIndex.containsKey(openingWords))
        ? bestAlign.wordStartOrigIndex[openingWords]
        : null;

    // 2. Check wrong/skipped ayah (`jumpedAhead`) or earlier ayah when the
    //    current ayah fits poorly and enough phonetic tokens were heard.
    final activeSim = bestAlign.normalizedSim;
    final enoughToCompare = flat.length >= 6;
    if (openingWords == 0 && enoughToCompare && activeSim < 0.62) {
      var bestOtherIdx = -1;
      var bestOtherSim = 0.0;
      var bestOtherAlign = bestAlign;
      final scanStart = math.max(0, safeIdx - 4);
      final scanEnd = math.min(ayahs.length, safeIdx + 12);
      for (var k = scanStart; k < scanEnd; k++) {
        if (k == safeIdx) continue;
        final otherWords = _ayahWordLists(ayahs[k]);
        final otherRef = _buildRefStream(otherWords);
        final otherAl = _alignPrefix(flat, otherRef);
        final otherSim = otherAl.normalizedSim;
        if (otherSim >= 0.72 && otherSim > activeSim + 0.18 && otherSim > bestOtherSim) {
          bestOtherSim = otherSim;
          bestOtherIdx = k;
          bestOtherAlign = otherAl;
        }
      }
      if (bestOtherIdx != -1) {
        return PlaceTrackResult(
          status: bestOtherIdx > safeIdx ? PlaceStatus.jumpedAhead : PlaceStatus.earlierAyah,
          nextAyahIdx: bestOtherIdx,
          wordBreakTokenIndices: bestOtherAlign.wordBreakOrigIndices,
        );
      }
      // Long incoherent non-Quranic speech with no match anywhere nearby:
      if (flat.length >= 12 && activeSim < 0.38) {
        return PlaceTrackResult(
          status: PlaceStatus.noise,
          wordBreakTokenIndices: bestAlign.wordBreakOrigIndices,
        );
      }
    }

    // 3. Determine active ayah word progress & whether learner crossed into next ayah (`wasl`)!
    final activeEndGlobalWord = openingWords + activeRef.wordCount;
    final activeEndUnit = activeEndGlobalWord < bestRef.wordStarts.length
        ? bestRef.wordStarts[activeEndGlobalWord]
        : bestRef.units.length;

    // Count how many active-ayah words have been entered.
    var lastEnteredWord = -1;
    for (var w = 0; w < activeRef.wordCount; w++) {
      final gw = openingWords + w;
      if (gw >= bestRef.wordStarts.length) break;
      final uStart = bestRef.wordStarts[gw];
      if (uStart < bestAlign.targetEnd) {
        lastEnteredWord = w;
      } else {
        break;
      }
    }

    final reachedEnd = activeRef.wordCount > 0 && lastEnteredWord >= activeRef.wordCount - 1;
    final overflowUnits = bestAlign.targetEnd - activeEndUnit;
    final splitTokIdx = bestAlign.wordStartOrigIndex[activeEndGlobalWord];

    // Trigger clean `wasl` split once we've moved meaningfully into the next
    // ayah (at least 3 phonetic units past the end of `active`!).
    if (safeIdx + 1 < ayahs.length &&
        reachedEnd &&
        overflowUnits >= 3 &&
        splitTokIdx != null) {
      return PlaceTrackResult(
        status: PlaceStatus.readyForNextAyah,
        followedWordCount: activeRef.wordCount,
        currentWordIdx: activeRef.wordCount - 1,
        reachedEnd: true,
        leadingWordsToSkip: openingWords,
        openingEndTokenIdx: openingEndTok,
        nextAyahIdx: safeIdx + 1,
        splitTokenIdx: splitTokIdx,
        waslBoundary: true,
        wordBreakTokenIndices: bestAlign.wordBreakOrigIndices,
      );
    }

    // Still inside `active` ayah — report neutral word-by-word cursor.
    final followed = (lastEnteredWord + 1).clamp(0, activeRef.wordCount);
    final maxCursor = activeRef.wordCount > 0 ? activeRef.wordCount - 1 : 0;
    final cursorWord = reachedEnd ? maxCursor : lastEnteredWord.clamp(0, maxCursor);

    return PlaceTrackResult(
      status: PlaceStatus.inAyah,
      followedWordCount: followed,
      currentWordIdx: cursorWord,
      reachedEnd: reachedEnd,
      leadingWordsToSkip: openingWords,
      openingEndTokenIdx: openingEndTok,
      wordBreakTokenIndices: bestAlign.wordBreakOrigIndices,
    );
  }

  /// Backward-compatible wrapper around [trackTokens] for callers/tests that
  /// already have pre-split word lists (e.g. unit tests with explicit words).
  PlaceTrackResult track({
    required int activeAyahIdx,
    required List<List<int>> heardWords,
    int foreignTokenCount = 0,
    int totalTokenCount = 0,
  }) {
    final synth = <TajweedToken>[];
    var ms = 0;
    for (var w = 0; w < heardWords.length; w++) {
      if (w > 0) {
        synth.add(TajweedToken(
          id: TajweedPhonemeFormatter.wordBarId,
          name: '|',
          firstMs: ms,
          peakMs: ms,
          lastMs: ms,
          confidence: 1.0,
        ));
        ms += 10;
      }
      for (final id in heardWords[w]) {
        synth.add(TajweedToken(
          id: id,
          name: '',
          firstMs: ms,
          peakMs: ms,
          lastMs: ms + 40,
          confidence: 1.0,
        ));
        ms += 40;
      }
    }
    for (var k = 0; k < foreignTokenCount; k++) {
      synth.add(TajweedToken(
        id: TajweedPhonemeFormatter.foreignId,
        name: '<foreign>',
        firstMs: ms,
        peakMs: ms,
        lastMs: ms + 40,
        confidence: 1.0,
      ));
      ms += 40;
    }
    // Pad with harmless blank tokens if totalTokenCount exceeded synthesized count
    while (synth.length < totalTokenCount) {
      synth.add(TajweedToken(
        id: TajweedPhonemeFormatter.blankId,
        name: '<blk>',
        firstMs: ms,
        peakMs: ms,
        lastMs: ms,
        confidence: 1.0,
      ));
    }
    return trackTokens(activeAyahIdx: activeAyahIdx, tokens: synth);
  }
}
