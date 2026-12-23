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
/// - `1`: `|` (word separator)
/// - `2..29`: Arabic consonants (`ء ب ت ث ج ح خ د ذ ر ز س ش ص ض ط ظ ع غ ف ق ك ل م ن ه و ي`)
/// - `30`: `ں` (ikhfa nasal — rendered as `نْ`)
/// - `31`: `a` (`َ`), `32`: `i` (`ِ`), `33`: `u` (`ُ`)
/// - `34`: `aa` (`َا`), `35`: `ii` (`ِي`), `36`: `uu` (`ُو`)
/// - `37`: `<foreign>`
class TajweedPhonemeFormatter {
  TajweedPhonemeFormatter._();

  static const int blankId = 0;
  static const int wordBarId = 1;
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
  static String formatUnitIds(List<int> ids) {
    if (ids.isEmpty) return '';
    final buf = StringBuffer();
    var hasPrevConsonant = false;
    var needSpace = false;

    var i = 0;
    while (i < ids.length) {
      final id = ids[i];
      if (id == blankId) {
        i++;
        continue;
      }
      if (id == wordBarId || id == foreignId) {
        if (buf.isNotEmpty) needSpace = true;
        hasPrevConsonant = false;
        i++;
        continue;
      }
      if (needSpace) {
        buf.write(' ');
        needSpace = false;
      }
      if (isConsonant(id)) {
        buf.write(_consonants[id - 2]);
        // Collapse immediately adjacent identical consonant tokens into Arabic
        // shadda (ّ), matching standard Arabic orthography.
        var next = i + 1;
        while (next < ids.length && ids[next] == blankId) {
          next++;
        }
        if (next < ids.length && ids[next] == id) {
          buf.write('\u0651');
          i = next + 1;
        } else {
          i++;
        }
        hasPrevConsonant = true;
      } else if (id == ikhfaNasalId) {
        buf.write('ن\u0652');
        hasPrevConsonant = false;
        i++;
      } else if (isVowel(id)) {
        if (hasPrevConsonant) {
          buf.write(_vowelAttached(id));
        } else {
          buf.write(_vowelStandalone(id));
        }
        hasPrevConsonant = false;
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
  /// The split snaps back to the last complete word boundary at or before
  /// [settledCount] so Arabic letters remain properly joined and no combining
  /// harakah ever sits alone at the start of `tail`.
  static FormattedPhonemeText formatTokens(
    List<TajweedToken> tokens, {
    int? settledCount,
    int wordBarTokenId = wordBarId,
  }) {
    if (tokens.isEmpty) {
      return const FormattedPhonemeText(settled: '', tail: '');
    }
    if (settledCount == null || settledCount <= 0) {
      return FormattedPhonemeText(
        settled: '',
        tail: formatUnitIds([for (final t in tokens) t.id]),
      );
    }
    if (settledCount >= tokens.length) {
      return FormattedPhonemeText(
        settled: formatUnitIds([for (final t in tokens) t.id]),
        tail: '',
      );
    }

    // Snap split backward to the nearest word boundary (`|` or `<foreign>`).
    var split = settledCount.clamp(0, tokens.length);
    if (split < tokens.length && tokens[split].id != wordBarTokenId && tokens[split].id != foreignId) {
      var back = split - 1;
      while (back >= 0 && tokens[back].id != wordBarTokenId && tokens[back].id != foreignId) {
        back--;
      }
      split = back >= 0 ? back + 1 : 0;
    }

    final settledIds = [for (var i = 0; i < split; i++) tokens[i].id];
    final tailIds = [for (var i = split; i < tokens.length; i++) tokens[i].id];
    return FormattedPhonemeText(
      settled: formatUnitIds(settledIds),
      tail: formatUnitIds(tailIds),
    );
  }

  /// Splits canonical KFGQPC Uthmani text into display word chips, attaching
  /// standalone Quranic waqf/ornament marks (`ۖ ۗ ۚ ۛ ۜ ۞ ۩ ۘ ۙ`) to the
  /// preceding word without modifying any canonical character.
  static List<String> splitDisplayWords(String textUthmani) {
    final raw = textUthmani.trim().split(RegExp(r'\s+'));
    final out = <String>[];
    final standaloneMark = RegExp(r'^[\u06D6-\u06ED\u06DE\u06E9]+$');
    for (final tok in raw) {
      if (tok.isEmpty) continue;
      if (standaloneMark.hasMatch(tok) && out.isNotEmpty) {
        out[out.length - 1] = '${out.last} $tok';
      } else {
        out.add(tok);
      }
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
/// scroll/highlight neutrally and route each ayah's audio to the right
/// calibrated engine evaluation. Never marks any word right or wrong.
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

class PlaceTrackResult {
  const PlaceTrackResult({
    required this.status,
    this.followedWordCount = 0,
    this.currentWordIdx = 0,
    this.reachedEnd = false,
    this.leadingWordsToSkip = 0,
    this.openingEndHeardWordIdx,
    this.nextAyahIdx,
    this.splitHeardWordIdx,
    this.waslBoundary = false,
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

  /// Heard word index where the active ayah begins after an opening prefix.
  final int? openingEndHeardWordIdx;

  /// Index into `TajweedPlaceFollower.ayahs` for `readyForNextAyah`,
  /// `jumpedAhead`, or `earlierAyah`.
  final int? nextAyahIdx;

  /// Heard word index where `nextAyah` begins (for exact PCM `wasl` slicing).
  final int? splitHeardWordIdx;

  /// `true` when the learner transitioned directly from the end of `activeAyah`
  /// into `nextAyah` without pausing.
  final bool waslBoundary;
}

/// Pure-Dart monotone place follower and multi-ayah boundary detector.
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
  /// Used strictly to skip opening Ta'awwudh before the first ayah — never to judge it.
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

  static List<int> _consonantSkeleton(List<int> units) => [
        for (final id in units)
          if (TajweedPhonemeFormatter.isConsonant(id) ||
              id == TajweedPhonemeFormatter.ikhfaNasalId)
            id,
      ];

  static int _levenshtein(List<int> a, List<int> b) {
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var prev = List<int>.generate(b.length + 1, (j) => j);
    var curr = List<int>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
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

  static double _seqSimilarity(List<int> a, List<int> b) {
    if (a.isEmpty && b.isEmpty) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;
    final maxLen = math.max(a.length, b.length);
    return 1.0 - (_levenshtein(a, b) / maxLen);
  }

  static double _pairScore(List<int> heardClean, List<int> targetClean) {
    if (heardClean.isEmpty || targetClean.isEmpty) return 0.0;
    final full = _seqSimilarity(heardClean, targetClean);
    final hSkel = _consonantSkeleton(heardClean);
    final tSkel = _consonantSkeleton(targetClean);
    final skel = _seqSimilarity(hSkel, tSkel);
    return 0.65 * full + 0.35 * skel;
  }

  static double _wordBestScore(List<int> heardClean, TajweedPlaceWord target) {
    var best = 0.0;
    for (final form in target.forms) {
      final s = _pairScore(heardClean, _cleanUnits(form));
      if (s > best) best = s;
    }
    return best;
  }

  static List<int> _joinForms(TajweedPlaceWord a, TajweedPlaceWord b) {
    return [
      if (a.forms.isNotEmpty) ..._cleanUnits(a.forms.first),
      if (b.forms.isNotEmpty) ..._cleanUnits(b.forms.first),
    ];
  }

  /// Strips an optional opening phrase (Ta'awwudh and/or Basmalah) at the
  /// start of [heard] and returns how many leading words were consumed.
  int _consumeOpeningPrefix(
    List<List<int>> heard, {
    required bool allowBasmalah,
  }) {
    var idx = 0;

    // 1. Optional Ta'awwudh (matches at least first 2 words strongly when present)
    idx += _matchPrefixTemplate(heard, idx, taawudhWords);

    // 2. Optional Basmalah before Ayah 1 of non-Fatihah, non-Tawbah Surahs
    if (allowBasmalah) {
      final bWords = basmalahWords.isNotEmpty ? basmalahWords : defaultBasmalahWords;
      idx += _matchPrefixTemplate(heard, idx, bWords);
    }

    return idx;
  }

  int _matchPrefixTemplate(
    List<List<int>> heard,
    int startIdx,
    List<List<int>> template,
  ) {
    if (startIdx >= heard.length || template.isEmpty) return 0;
    var matched = 0;
    var scoreSum = 0.0;
    final limit = math.min(template.length, heard.length - startIdx);
    for (var k = 0; k < limit; k++) {
      final sc = _pairScore(heard[startIdx + k], _cleanUnits(template[k]));
      if (sc >= 0.50) {
        matched++;
        scoreSum += sc;
      } else {
        break;
      }
    }
    if (matched >= 2 && (scoreSum / matched) >= 0.58) {
      return matched;
    }
    // Single word only accepted if it's still in progress and very strongly matches word 0
    if (matched == 1 && (heard.length - startIdx) == 1 && scoreSum >= 0.68) {
      return 1;
    }
    return 0;
  }

  /// Scores how strongly [heard] (starting at index [start]) matches the
  /// beginning of [ayah], returning `(matchedWords, avgScore)`.
  (int, double) _scoreAyahStart(
    List<List<int>> heard,
    int start,
    TajweedPlaceAyah ayah,
  ) {
    if (start >= heard.length || ayah.words.isEmpty) return (0, 0.0);
    var h = start;
    var t = 0;
    var matched = 0;
    var sum = 0.0;
    while (h < heard.length && t < ayah.words.length && t < 5) {
      final sc = _wordBestScore(heard[h], ayah.words[t]);
      if (sc >= 0.52) {
        matched++;
        sum += sc;
        h++;
        t++;
        continue;
      }
      // Handle merged fast-Hadr pair (2 target words in 1 heard token chunk)
      if (t + 1 < ayah.words.length) {
        final mergedSc = _pairScore(heard[h], _joinForms(ayah.words[t], ayah.words[t + 1]));
        if (mergedSc >= 0.62) {
          matched += 2;
          sum += mergedSc * 2;
          h++;
          t += 2;
          continue;
        }
      }
      // Stop on strong mismatch
      if (matched > 0) break;
      // Allow at most 1 stray onset noise word before checking next heard word
      if (h == start && start + 1 < heard.length) {
        final nextSc = _wordBestScore(heard[h + 1], ayah.words[0]);
        if (nextSc >= 0.65) {
          h++;
          continue;
        }
      }
      break;
    }
    return (matched, matched == 0 ? 0.0 : sum / matched);
  }

  /// Tracks the learner's live position across [heardWords].
  PlaceTrackResult track({
    required int activeAyahIdx,
    required List<List<int>> heardWords,
    int foreignTokenCount = 0,
    int totalTokenCount = 0,
  }) {
    if (ayahs.isEmpty) {
      return const PlaceTrackResult(status: PlaceStatus.waiting);
    }
    final safeIdx = activeAyahIdx.clamp(0, ayahs.length - 1);
    final active = ayahs[safeIdx];

    final cleaned = <List<int>>[
      for (final hw in heardWords) _cleanUnits(hw),
    ];
    final nonEmptyCount = cleaned.where((w) => w.isNotEmpty).length;
    if (nonEmptyCount == 0) {
      if (totalTokenCount > 0 && foreignTokenCount > 0) {
        return const PlaceTrackResult(status: PlaceStatus.noise);
      }
      return const PlaceTrackResult(status: PlaceStatus.waiting);
    }

    // Reject dominant `<foreign>` garbage right away.
    if (totalTokenCount >= 3 && (foreignTokenCount / totalTokenCount) >= 0.45) {
      return const PlaceTrackResult(status: PlaceStatus.noise);
    }

    final allowBasmalah =
        surahNumber != 1 && surahNumber != 9 && active.verseNumber == 1;
    final prefixWords = _consumeOpeningPrefix(
      cleaned,
      allowBasmalah: allowBasmalah,
    );

    if (prefixWords >= cleaned.length) {
      return PlaceTrackResult(
        status: PlaceStatus.opening,
        leadingWordsToSkip: prefixWords,
      );
    }

    // Monotone alignment of `cleaned[prefixWords..]` against `active`.
    var h = prefixWords;
    var cursor = 0;
    var matchedCount = 0;
    var scoreSum = 0.0;
    var lastMatchedTarget = -1;
    var splitHeardIdx = -1;

    while (h < cleaned.length && cursor < active.wordCount) {
      final hw = cleaned[h];
      if (hw.isEmpty) {
        h++;
        continue;
      }

      // Check local monotone window `[cursor .. cursor + 3]` with small skip penalty
      // so repeated identical words never jump past their first occurrence.
      var bestJ = -1;
      var bestEff = -1.0;
      var bestRaw = 0.0;
      final winEnd = math.min(active.wordCount, cursor + 4);
      for (var j = cursor; j < winEnd; j++) {
        final raw = _wordBestScore(hw, active.words[j]);
        final penalty = 0.06 * (j - cursor);
        final eff = raw - penalty;
        if (eff > bestEff) {
          bestEff = eff;
          bestRaw = raw;
          bestJ = j;
        }
      }

      // Single strong word match
      if (bestJ != -1 && bestRaw >= (bestJ == cursor ? 0.46 : 0.62)) {
        matchedCount++;
        scoreSum += bestRaw;
        lastMatchedTarget = bestJ;
        cursor = bestJ + 1;
        h++;
        if (cursor >= active.wordCount) {
          splitHeardIdx = h;
          break;
        }
        continue;
      }

      // Fast Hadr: 1 heard chunk merges 2 consecutive canonical words
      if (cursor + 1 < active.wordCount) {
        final mergedSc =
            _pairScore(hw, _joinForms(active.words[cursor], active.words[cursor + 1]));
        if (mergedSc >= 0.60) {
          matchedCount += 2;
          scoreSum += mergedSc * 2;
          lastMatchedTarget = cursor + 1;
          cursor += 2;
          h++;
          if (cursor >= active.wordCount) {
            splitHeardIdx = h;
            break;
          }
          continue;
        }
      }

      // Slow recitation: 2 heard fragments split 1 canonical word
      if (h + 1 < cleaned.length && cleaned[h + 1].isNotEmpty) {
        final combined = [...hw, ...cleaned[h + 1]];
        final splitSc = _wordBestScore(combined, active.words[cursor]);
        if (splitSc >= 0.62) {
          matchedCount++;
          scoreSum += splitSc;
          lastMatchedTarget = cursor;
          cursor++;
          h += 2;
          if (cursor >= active.wordCount) {
            splitHeardIdx = h;
            break;
          }
          continue;
        }
      }

      // Unmatched word (possible slip, repeat/self-correction, or wrong ayah):
      // Keep scanning heard words without advancing cursor blindly.
      h++;
    }

    final remainingHeard = cleaned.length - prefixWords;
    final avgActive = matchedCount == 0 ? 0.0 : scoreSum / matchedCount;
    final reachedEnd = active.wordCount > 0 && lastMatchedTarget >= active.wordCount - 1;

    // 1. Check multi-ayah `wasl` boundary (active finished AND heard continues into next ayah!)
    if (reachedEnd && splitHeardIdx != -1 && splitHeardIdx < cleaned.length && safeIdx + 1 < ayahs.length) {
      final nextAyah = ayahs[safeIdx + 1];
      final (nextMatched, nextAvg) = _scoreAyahStart(cleaned, splitHeardIdx, nextAyah);
      final trailingWords = cleaned.length - splitHeardIdx;
      final singleLongWordOk = trailingWords == 1 &&
          nextMatched == 1 &&
          nextAvg >= 0.72 &&
          nextAyah.words.isNotEmpty &&
          nextAyah.words.first.forms.isNotEmpty &&
          _cleanUnits(nextAyah.words.first.forms.first).length >= 4;
      final multiWordOk = nextMatched >= 2 && nextAvg >= 0.58;
      final shortNextOk = nextAyah.wordCount == 1 && nextMatched == 1 && nextAvg >= 0.66;
      if (singleLongWordOk || multiWordOk || shortNextOk) {
        return PlaceTrackResult(
          status: PlaceStatus.readyForNextAyah,
          followedWordCount: active.wordCount,
          currentWordIdx: active.wordCount - 1,
          reachedEnd: true,
          leadingWordsToSkip: prefixWords,
          openingEndHeardWordIdx: prefixWords > 0 ? prefixWords : null,
          nextAyahIdx: safeIdx + 1,
          splitHeardWordIdx: splitHeardIdx,
          waslBoundary: true,
        );
      }
    }

    // 2. Check wrong-ayah / jumped-ahead / earlier-ayah ONLY when active match is weak!
    final activeStrong = matchedCount >= math.min(2, active.wordCount) && avgActive >= 0.56;
    if (!activeStrong && remainingHeard >= 1) {
      var bestOtherIdx = -1;
      var bestOtherMatched = 0;
      var bestOtherAvg = 0.0;

      final scanStart = math.max(0, safeIdx - 4);
      final scanEnd = math.min(ayahs.length, safeIdx + 13);
      for (var i = scanStart; i < scanEnd; i++) {
        if (i == safeIdx) continue;
        final (m, avg) = _scoreAyahStart(cleaned, prefixWords, ayahs[i]);
        final requiredWords = ayahs[i].wordCount == 1 ? 1 : 2;
        if (m >= requiredWords && avg >= 0.64) {
          if (m > bestOtherMatched || (m == bestOtherMatched && avg > bestOtherAvg)) {
            bestOtherMatched = m;
            bestOtherAvg = avg;
            bestOtherIdx = i;
          }
        }
      }

      if (bestOtherIdx != -1) {
        return PlaceTrackResult(
          status: bestOtherIdx > safeIdx ? PlaceStatus.jumpedAhead : PlaceStatus.earlierAyah,
          nextAyahIdx: bestOtherIdx,
          leadingWordsToSkip: prefixWords,
          openingEndHeardWordIdx: prefixWords > 0 ? prefixWords : null,
        );
      }

      // After 3+ non-matching words with zero coherent match anywhere nearby -> noise
      if (remainingHeard >= 3 && matchedCount == 0) {
        return PlaceTrackResult(
          status: PlaceStatus.noise,
          leadingWordsToSkip: prefixWords,
        );
      }
    }

    // 3. Inside active ayah — report monotone cursor for neutral word-by-word highlight.
    final followed = lastMatchedTarget >= 0 ? (lastMatchedTarget + 1) : 0;
    final maxCursor = active.wordCount > 0 ? active.wordCount - 1 : 0;
    final cursorWord = reachedEnd ? maxCursor : followed.clamp(0, maxCursor);

    return PlaceTrackResult(
      status: PlaceStatus.inAyah,
      followedWordCount: followed.clamp(0, active.wordCount),
      currentWordIdx: cursorWord,
      reachedEnd: reachedEnd,
      leadingWordsToSkip: prefixWords,
      openingEndHeardWordIdx: prefixWords > 0 ? prefixWords : null,
    );
  }
}
