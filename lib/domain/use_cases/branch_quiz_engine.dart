import 'dart:math' as math;

import '../../data/verse_explanations.dart';
import '../../ui/core/widgets/quran_motif_icon.dart' show AyahCueKind;
import '../models/quran_models.dart';
import 'fsrs_and_recall.dart';

/// Tracks genuine active-recall performance during a guided branch session.
class SessionRecallMetrics {
  const SessionRecallMetrics({
    this.totalAttempted = 0,
    this.firstTryCorrect = 0,
    this.hintsUsed = 0,
    this.missedVerses = const {},
  });

  final int totalAttempted;
  final int firstTryCorrect;
  final int hintsUsed;
  final Set<int> missedVerses;

  double get accuracy {
    if (totalAttempted == 0) return 0.0;
    final raw = firstTryCorrect / totalAttempted;
    final hintPenalty = (hintsUsed * 0.04).clamp(0.0, 0.25);
    return (raw - hintPenalty).clamp(0.0, 1.0);
  }
}

/// Step 3 mode selector (zero-fatigue progressive retrieval).
enum RecallPracticeMode { quickHook, smartFill, freeRecite }

/// Single choice option used across Step 3 & Step 4 quizzes.
class QuizChoice {
  const QuizChoice({required this.id, required this.label});
  final String id;
  final String label;
}

/// Step 3 Quick Hook item: pick the canonical opening words for a verse.
class QuickHookItem {
  const QuickHookItem({
    required this.verseNumber,
    required this.promptCueKind,
    required this.correctChoiceId,
    required this.choices,
    required this.fullCleanText,
  });

  final int verseNumber;
  final AyahCueKind? promptCueKind;
  final String correctChoiceId;
  final List<QuizChoice> choices;
  final String fullCleanText;
}

/// Step 3 Smart Fill item: verse with 1 key word blanked + 3 canonical choices.
class SmartFillItem {
  const SmartFillItem({
    required this.verseNumber,
    required this.beforeBlank,
    required this.afterBlank,
    required this.missingWord,
    required this.correctChoiceId,
    required this.choices,
    required this.promptCueKind,
    required this.fullCleanText,
  });

  final int verseNumber;
  final String beforeBlank;
  final String afterBlank;
  final String missingWord;
  final String correctChoiceId;
  final List<QuizChoice> choices;
  final AyahCueKind? promptCueKind;
  final String fullCleanText;
}

enum ExamQuestionKind { nextAyah, verseCompletion, meaningOrRelation, realRabt }

/// Step 4 multi-question exam item grounded in canonical KFGQPC verses.
class BranchExamQuestion {
  const BranchExamQuestion({
    required this.id,
    required this.kind,
    required this.badgeAr,
    required this.promptAr,
    this.highlightedQuranText,
    required this.correctChoiceId,
    required this.choices,
    required this.explanationAr,
    this.useQuranFontForChoices = true,
  });

  final String id;
  final ExamQuestionKind kind;
  final String badgeAr;
  final String promptAr;
  final String? highlightedQuranText;
  final String correctChoiceId;
  final List<QuizChoice> choices;
  final String explanationAr;
  final bool useQuranFontForChoices;
}

/// Objective rating recommendation computed from Step 3 + Step 4 performance.
class RatingRecommendation {
  const RatingRecommendation({
    required this.recommended,
    required this.reasonAr,
    required this.combinedScore,
    required this.intervalDaysByRating,
  });

  final RecallRating recommended;
  final String reasonAr;
  final double combinedScore;
  final Map<RecallRating, int> intervalDaysByRating;
}

/// Plain-Arabic interval label for real FSRS days.
String formatIntervalDaysAr(int days) {
  if (days <= 1) return 'غدًا';
  if (days == 2) return 'بعد يومين';
  if (days <= 10) return 'بعد ${formatNum(days)} أيام';
  return 'بعد ${formatNum(days)} يومًا';
}

/// Extracts every verse->cueKind mapping present in [branch].
Map<int, AyahCueKind> extractBranchCueMap(TreeBranch branch, {required bool isWarsh}) {
  final out = <int, AyahCueKind>{};
  void addSlot(TreeVerseSlot s) {
    if (s.cueKind != null && s.appliesTo(isWarsh)) {
      out[s.resolvedNumber(isWarsh)] = s.cueKind!;
    }
  }

  for (final blk in branch.blocks) {
    switch (blk) {
      case SingleBlock(:final slot):
        addSlot(slot);
      case ForkRowBlock(:final slots, :final leadSlot):
        if (leadSlot != null) addSlot(leadSlot);
        for (final s in slots) {
          addSlot(s);
        }
      case ContrastColumnsBlock():
        break;
    }
  }
  return out;
}

/// Extracts unique non-parallel semantic relations in reading order inside [branch].
List<TreeBlockRelation> extractBranchRelations(TreeBranch branch) {
  final seen = <TreeBlockRelation>{};
  final out = <TreeBlockRelation>[];
  void push(TreeBlockRelation? r) {
    if (r == null || r == TreeBlockRelation.parallel) return;
    if (seen.add(r)) out.add(r);
  }

  for (final blk in branch.blocks) {
    switch (blk) {
      case SingleBlock(:final relation):
        push(relation);
      case ForkRowBlock(:final relation):
        push(relation);
      case ContrastColumnsBlock():
        push(TreeBlockRelation.contrast);
    }
  }
  return out;
}

/// Estimated calm study duration in minutes for [branchVerses].
int estimateBranchMinutes(List<CanonicalVerse> branchVerses) {
  final words = branchVerses.fold<int>(
    0,
    (sum, v) => sum + countCanonicalWords(stripTrailingMarkerForDisplay(v.textUthmani)),
  );
  return math.max(1, (words / 32).ceil());
}

List<T> _deterministicShuffle<T>(List<T> items, int seed) {
  final list = List<T>.of(items);
  final rng = math.Random(seed);
  for (var i = list.length - 1; i > 0; i--) {
    final j = rng.nextInt(i + 1);
    final tmp = list[i];
    list[i] = list[j];
    list[j] = tmp;
  }
  return list;
}

String _shortOpening(CanonicalVerse v, {int words = 4}) {
  final clean = stripTrailingMarkerForDisplay(v.textUthmani);
  final total = countCanonicalWords(clean);
  if (total <= words) return clean;
  return '${sliceLeadingWords(clean, words)} …';
}

String _shortEnding(CanonicalVerse v, {int words = 3}) {
  final clean = stripTrailingMarkerForDisplay(v.textUthmani);
  final total = countCanonicalWords(clean);
  if (total <= words) return clean;
  return '… ${sliceTrailingWords(clean, words)}';
}

final RegExp _stripMarksRe = RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]');

String _skeleton(String s) {
  return s
      .replaceAll(_stripMarksRe, '')
      .replaceAll('\u0671', 'ا')
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .trim();
}

/// Picks hard, realistic word distractors matching Arabic fasila/ending,
/// prefix/verb pattern, and word length so cloze quizzes genuinely test Hifz.
List<String> pickHardWordDistractors({
  required String target,
  required List<String> poolWords,
  int count = 3,
  int seed = 0,
}) {
  final tSk = _skeleton(target);
  final tLen = tSk.length;
  final tEnd2 = tLen >= 2 ? tSk.substring(tLen - 2) : tSk;
  final tEnd1 = tLen >= 1 ? tSk.substring(tLen - 1) : '';
  final tStart = tLen >= 1 ? tSk.substring(0, 1) : '';
  final tHasAl = tSk.startsWith('ال');

  final scored = <({String word, int score})>[];
  final seenSk = <String>{tSk};
  for (final w in poolWords) {
    final clean = w.trim();
    if (clean.length < 3) continue;
    final sk = _skeleton(clean);
    if (sk.isEmpty || !seenSk.add(sk)) continue;

    var score = 0;
    final len = sk.length;
    if (tEnd2.length == 2 && sk.endsWith(tEnd2)) {
      score += 55; // Same Arabic fasila / plural / suffix (-ون, -ين, -هم, -دا)
    } else if (tEnd1.isNotEmpty && sk.endsWith(tEnd1)) {
      score += 22;
    }
    if (tHasAl && sk.startsWith('ال')) {
      score += 30;
    } else if (!tHasAl && tStart.isNotEmpty && sk.startsWith(tStart)) {
      score += 28; // Same verb prefix (ي/ت/ن/و/ف)
    }
    final dLen = (len - tLen).abs();
    if (dLen <= 1) {
      score += 24;
    } else if (dLen <= 2) {
      score += 14;
    }
    scored.add((word: clean, score: score));
  }

  // Deterministic tie-breaking within the top matching bucket.
  final rng = math.Random(seed);
  scored.sort((a, b) {
    final diff = b.score.compareTo(a.score);
    if (diff != 0) return diff;
    return rng.nextInt(3) - 1;
  });

  final bestScore = scored.isNotEmpty ? scored.first.score : 0;
  final highTier = scored.where((e) => e.score >= bestScore - 20).toList();
  final topBand = highTier.length >= count
      ? highTier.take(math.max(count * 2, count)).toList()
      : scored.take(count).toList();
  final shuffledTop = _deterministicShuffle(topBand, seed + 7);
  return shuffledTop.take(count).map((e) => e.word).toList();
}

/// Picks hard, realistic verse distractors favoring same-branch proximity,
/// shared openings (*mutashabihat*), similar length, and matching fasila ending.
List<CanonicalVerse> pickHardVerseDistractors({
  required CanonicalVerse target,
  required List<CanonicalVerse> poolVerses,
  Set<int> excludeVerseNumbers = const {},
  int count = 3,
  int seed = 0,
}) {
  final tClean = stripTrailingMarkerForDisplay(target.textUthmani);
  final tSk = _skeleton(tClean);
  final tWords = tSk.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  final tFirst = tWords.isNotEmpty ? tWords.first : '';
  final tEnd2 = tSk.length >= 2 ? tSk.substring(tSk.length - 2) : tSk;

  final scored = <({CanonicalVerse v, int score})>[];
  final seenText = <String>{tSk};
  for (final cand in poolVerses) {
    if (cand.verseNumber == target.verseNumber || excludeVerseNumbers.contains(cand.verseNumber)) {
      continue;
    }
    final cClean = stripTrailingMarkerForDisplay(cand.textUthmani);
    final cSk = _skeleton(cClean);
    if (cSk.isEmpty || !seenText.add(cSk)) continue;
    final cWords = cSk.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

    var score = 0;
    final dist = (cand.verseNumber - target.verseNumber).abs();
    if (dist <= 5) {
      score += 42;
    } else if (dist <= 12) {
      score += 24;
    }
    if (tFirst.isNotEmpty && cWords.isNotEmpty) {
      if (cWords.first == tFirst) {
        score += 55; // True mutashabihat!
      } else if (cWords.first.substring(0, 1) == tFirst.substring(0, 1)) {
        score += 18;
      }
    }
    if ((cWords.length - tWords.length).abs() <= 3) score += 20;
    if (tEnd2.length == 2 && cSk.endsWith(tEnd2)) score += 28;
    scored.add((v: cand, score: score));
  }

  scored.sort((a, b) => b.score.compareTo(a.score));
  final bestScore = scored.isNotEmpty ? scored.first.score : 0;
  final highTier = scored.where((e) => e.score >= bestScore - 20).toList();
  final topBand = highTier.length >= count
      ? highTier.take(math.max(count * 2, count)).toList()
      : scored.take(count).toList();
  return _deterministicShuffle(topBand, seed + 13).take(count).map((e) => e.v).toList();
}

/// Builds Step 3 Quick Hook items (4 hard mutashabihat-aware opening choices).
List<QuickHookItem> buildQuickHookItems({
  required List<CanonicalVerse> branchVerses,
  required List<CanonicalVerse> allSurahVerses,
  required Map<int, AyahCueKind> cueMap,
}) {
  final pool = allSurahVerses.length >= 4 ? allSurahVerses : branchVerses;
  final items = <QuickHookItem>[];
  for (final v in branchVerses) {
    final clean = stripTrailingMarkerForDisplay(v.textUthmani);
    final correctLabel = _shortOpening(v, words: 4);
    final correctId = 'v_${v.verseNumber}';
    final distractors = <QuizChoice>[];
    final seenLabels = <String>{correctLabel};
    final candidates = pickHardVerseDistractors(
      target: v,
      poolVerses: pool,
      count: 6,
      seed: v.surahNumber * 997 + v.verseNumber * 31,
    );
    for (final c in candidates) {
      if (distractors.length >= 3) break;
      final label = _shortOpening(c, words: 4);
      if (seenLabels.add(label)) {
        distractors.add(QuizChoice(id: 'v_${c.verseNumber}', label: label));
      }
    }
    final choices = _deterministicShuffle(
      [QuizChoice(id: correctId, label: correctLabel), ...distractors],
      v.surahNumber * 313 + v.verseNumber * 17,
    );
    items.add(
      QuickHookItem(
        verseNumber: v.verseNumber,
        promptCueKind: cueMap[v.verseNumber],
        correctChoiceId: correctId,
        choices: choices,
        fullCleanText: clean,
      ),
    );
  }
  return items;
}

/// Builds Step 3 Smart Fill items (1 key content word + 4 morphologically matched choices).
List<SmartFillItem> buildSmartFillItems({
  required List<CanonicalVerse> branchVerses,
  required List<CanonicalVerse> allSurahVerses,
  required Map<int, AyahCueKind> cueMap,
}) {
  final poolWords = <String>[];
  final seenPool = <String>{};
  for (final v in allSurahVerses) {
    final clean = stripTrailingMarkerForDisplay(v.textUthmani);
    for (final w in clean.split(RegExp(r'\s+'))) {
      final t = w.trim();
      if (t.length >= 3 && seenPool.add(t)) {
        poolWords.add(t);
      }
    }
  }

  final items = <SmartFillItem>[];
  for (final v in branchVerses) {
    final clean = stripTrailingMarkerForDisplay(v.textUthmani);
    final words = clean.split(RegExp(r'\s+')).where((w) => w.trim().isNotEmpty).toList();
    if (words.isEmpty) continue;
    // Choose a high-value anchor word near the end or middle (length >= 4 when possible).
    var targetIdx = words.length - 1;
    if (words.length >= 4) {
      final preferred = (v.verseNumber.isEven) ? words.length - 1 : (words.length * 2 ~/ 3);
      var picked = -1;
      for (var i = preferred; i >= 1; i--) {
        if (words[i].length >= 4) {
          picked = i;
          break;
        }
      }
      if (picked != -1) targetIdx = picked;
    } else if (words.length >= 2) {
      for (var i = words.length - 1; i >= 1; i--) {
        if (words[i].length >= 4) {
          targetIdx = i;
          break;
        }
      }
    }
    final missing = words[targetIdx];
    final before = words.take(targetIdx).join(' ');
    final after = words.skip(targetIdx + 1).join(' ');
    final correctId = 'ok_${v.verseNumber}';
    final hardWords = pickHardWordDistractors(
      target: missing,
      poolWords: poolWords,
      count: 3,
      seed: v.surahNumber * 499 + v.verseNumber * 29,
    );
    final distractors = <QuizChoice>[
      for (var i = 0; i < hardWords.length; i++)
        QuizChoice(id: 'd_${i}_${v.verseNumber}', label: hardWords[i]),
    ];
    final choices = _deterministicShuffle(
      [QuizChoice(id: correctId, label: missing), ...distractors],
      v.surahNumber * 193 + v.verseNumber * 11,
    );
    items.add(
      SmartFillItem(
        verseNumber: v.verseNumber,
        beforeBlank: before,
        afterBlank: after,
        missingWord: missing,
        correctChoiceId: correctId,
        choices: choices,
        promptCueKind: cueMap[v.verseNumber],
        fullCleanText: clean,
      ),
    );
  }
  return items;
}

/// Builds a rich, canonical 4-question exam grounded directly in the Surah's ayahs.
List<BranchExamQuestion> buildBranchExam({
  required SurahTreeSpec spec,
  required int branchIndex,
  required List<CanonicalVerse> branchVerses,
  required List<CanonicalVerse> allSurahVerses,
  required bool isWarsh,
}) {
  if (branchVerses.isEmpty) return const [];
  final branch = spec.branches[branchIndex];
  final questions = <BranchExamQuestion>[];
  final pool = allSurahVerses.length >= 4 ? allSurahVerses : branchVerses;
  final seedBase = spec.surahNumber * 1009 + branchIndex * 131;

  // Q1: Next Ayah sequencing (canonical verses inside the branch).
  if (branchVerses.length >= 2) {
    final anchorIdx = branchVerses.length >= 3 ? (branchIndex % (branchVerses.length - 1)) : 0;
    final anchor = branchVerses[anchorIdx];
    final next = branchVerses[anchorIdx + 1];
    final correctLabel = _shortOpening(next, words: 5);
    final seen = <String>{correctLabel};
    final dist = <QuizChoice>[];
    for (final c in pickHardVerseDistractors(
      target: next,
      poolVerses: pool,
      excludeVerseNumbers: {anchor.verseNumber},
      count: 6,
      seed: seedBase + 1,
    )) {
      if (dist.length >= 3) break;
      final label = _shortOpening(c, words: 5);
      if (seen.add(label)) {
        dist.add(QuizChoice(id: 'seq_${c.verseNumber}', label: label));
      }
    }
    if (dist.length >= 2) {
      questions.add(
        BranchExamQuestion(
          id: 'q_seq',
          kind: ExamQuestionKind.nextAyah,
          badgeAr: 'ترتيب الآيات',
          promptAr: 'أيّ آية تأتي مباشرةً بعد الآية (${formatNum(anchor.verseNumber)})؟',
          highlightedQuranText: _shortOpening(anchor, words: 6),
          correctChoiceId: 'seq_${next.verseNumber}',
          choices: _deterministicShuffle(
            [QuizChoice(id: 'seq_${next.verseNumber}', label: correctLabel), ...dist],
            seedBase + 2,
          ),
          explanationAr: 'بعد آية ${formatNum(anchor.verseNumber)} تأتي آية ${formatNum(next.verseNumber)}.',
        ),
      );
    }
  }

  // Q2: Verse completion (canonical opening -> canonical ending).
  final compCandidates = branchVerses
      .where((v) => countCanonicalWords(stripTrailingMarkerForDisplay(v.textUthmani)) >= 5)
      .toList();
  final compVerse = compCandidates.isNotEmpty
      ? compCandidates[branchIndex % compCandidates.length]
      : branchVerses.last;
  final compClean = stripTrailingMarkerForDisplay(compVerse.textUthmani);
  if (countCanonicalWords(compClean) >= 4) {
    final correctEnd = _shortEnding(compVerse, words: 3);
    final seen = <String>{correctEnd};
    final dist = <QuizChoice>[];
    for (final c in pickHardVerseDistractors(
      target: compVerse,
      poolVerses: pool,
      count: 6,
      seed: seedBase + 3,
    )) {
      if (dist.length >= 3) break;
      final label = _shortEnding(c, words: 3);
      if (seen.add(label)) {
        dist.add(QuizChoice(id: 'end_${c.verseNumber}', label: label));
      }
    }
    if (dist.length >= 2) {
      questions.add(
        BranchExamQuestion(
          id: 'q_comp',
          kind: ExamQuestionKind.verseCompletion,
          badgeAr: 'إتمام الآية',
          promptAr: 'اختر الخاتمة الصحيحة للآية (${formatNum(compVerse.verseNumber)}):',
          highlightedQuranText: _shortOpening(compVerse, words: 4),
          correctChoiceId: 'end_${compVerse.verseNumber}',
          choices: _deterministicShuffle(
            [QuizChoice(id: 'end_${compVerse.verseNumber}', label: correctEnd), ...dist],
            seedBase + 4,
          ),
          explanationAr: 'خاتمة الآية ${formatNum(compVerse.verseNumber)}: «$correctEnd».',
        ),
      );
    }
  }

  // Q3: Verified Gharib gloss OR real V7 TreeBlockRelation question.
  final glossEntries = <({int verseNum, GharibGloss gloss})>[];
  for (final v in branchVerses) {
    final note = lookupVerseStudyNote(
      surahNumber: spec.surahNumber,
      isWarsh: isWarsh,
      verseNumber: v.verseNumber,
    );
    if (note != null) {
      for (final g in note.gharib) {
        glossEntries.add((verseNum: v.verseNumber, gloss: g));
      }
    }
  }
  final allBranchGlosses = <String>{};
  for (final g in glossEntries) {
    allBranchGlosses.add(g.gloss.meaning);
  }
  if (glossEntries.isNotEmpty && allBranchGlosses.length >= 2) {
    final target = glossEntries.first;
    final seenM = <String>{target.gloss.meaning};
    final dist = <QuizChoice>[];
    for (final g in glossEntries.skip(1)) {
      if (dist.length >= 2) break;
      if (seenM.add(g.gloss.meaning)) {
        dist.add(QuizChoice(id: 'gm_${dist.length}', label: g.gloss.meaning));
      }
    }
    if (dist.length < 2) {
      const fallbacks = ['الثبات على الحق واليقين', 'تذكير بالجزاء العادل', 'إثبات القدرة الإلهية'];
      for (final fb in fallbacks) {
        if (dist.length >= 2) break;
        if (seenM.add(fb)) {
          dist.add(QuizChoice(id: 'gm_fb_${dist.length}', label: fb));
        }
      }
    }
    questions.add(
      BranchExamQuestion(
        id: 'q_gharib',
        kind: ExamQuestionKind.meaningOrRelation,
        badgeAr: 'فهم المعنى',
        promptAr: 'ما معنى قوله تعالى «${target.gloss.word}» في الآية (${formatNum(target.verseNum)})؟',
        correctChoiceId: 'gm_ok',
        choices: _deterministicShuffle(
          [QuizChoice(id: 'gm_ok', label: target.gloss.meaning), ...dist],
          seedBase + 5,
        ),
        explanationAr: '«${target.gloss.word}» معناها: ${target.gloss.meaning}.',
        useQuranFontForChoices: false,
      ),
    );
  } else {
    final rels = extractBranchRelations(branch);
    if (rels.isNotEmpty) {
      final correctRel = rels.first;
      final distRels = _deterministicShuffle(
        TreeBlockRelation.values
            .where((r) => r != TreeBlockRelation.parallel && r != correctRel)
            .toList(),
        seedBase + 6,
      ).take(2).toList();
      questions.add(
        BranchExamQuestion(
          id: 'q_rel',
          kind: ExamQuestionKind.meaningOrRelation,
          badgeAr: 'ترابط المعاني',
          promptAr: 'أيّ نوع من الروابط يظهر بوضوح داخل «${branch.titleAr}»؟',
          correctChoiceId: 'rel_${correctRel.name}',
          choices: _deterministicShuffle(
            [
              QuizChoice(id: 'rel_${correctRel.name}', label: '${correctRel.symbol} ${correctRel.labelAr}'),
              for (final dr in distRels)
                QuizChoice(id: 'rel_${dr.name}', label: '${dr.symbol} ${dr.labelAr}'),
            ],
            seedBase + 7,
          ),
          explanationAr: '${correctRel.labelAr}: ${correctRel.hintAr}.',
          useQuranFontForChoices: false,
        ),
      );
    }
  }

  // Q4: Real Quranic Rabt (opening words of the FIRST verse of the NEXT branch!).
  if (branchIndex + 1 < spec.branches.length) {
    final nextBranch = spec.branches[branchIndex + 1];
    final nextRange = isWarsh ? nextBranch.warshRange : nextBranch.hafsRange;
    final nextFirst = allSurahVerses.where((v) => v.verseNumber == nextRange.$1).firstOrNull;
    if (nextFirst != null) {
      final lastVerse = branchVerses.last;
      final correctLabel = _shortOpening(nextFirst, words: 5);
      final seen = <String>{correctLabel};
      final dist = <QuizChoice>[];
      for (final other in _deterministicShuffle(
        spec.branches.where((b) => b.branchId != branch.branchId && b.branchId != nextBranch.branchId).toList(),
        seedBase + 8,
      )) {
        if (dist.length >= 2) break;
        final oRange = isWarsh ? other.warshRange : other.hafsRange;
        final oFirst = allSurahVerses.where((v) => v.verseNumber == oRange.$1).firstOrNull;
        if (oFirst == null) continue;
        final label = _shortOpening(oFirst, words: 5);
        if (seen.add(label)) {
          dist.add(QuizChoice(id: 'rabt_${oFirst.verseNumber}', label: label));
        }
      }
      if (dist.length < 2) {
        for (final c in _deterministicShuffle(
          pool.where((v) => v.verseNumber != nextFirst.verseNumber && v.verseNumber != lastVerse.verseNumber).toList(),
          seedBase + 9,
        )) {
          if (dist.length >= 2) break;
          final label = _shortOpening(c, words: 5);
          if (seen.add(label)) {
            dist.add(QuizChoice(id: 'rabt_${c.verseNumber}', label: label));
          }
        }
      }
      if (dist.length >= 2) {
        questions.add(
          BranchExamQuestion(
            id: 'q_rabt',
            kind: ExamQuestionKind.realRabt,
            badgeAr: 'ربط بما بعده',
            promptAr: 'بعد ختام هذا المقطع عند الآية (${formatNum(lastVerse.verseNumber)})، بمَ يبدأ المقطع التالي؟',
            highlightedQuranText: _shortEnding(lastVerse, words: 4),
            correctChoiceId: 'rabt_${nextFirst.verseNumber}',
            choices: _deterministicShuffle(
              [QuizChoice(id: 'rabt_${nextFirst.verseNumber}', label: correctLabel), ...dist],
              seedBase + 10,
            ),
            explanationAr: 'يبدأ المقطع التالي («${nextBranch.titleAr}») بآية ${formatNum(nextFirst.verseNumber)}.',
          ),
        );
      }
    }
  }

  return questions;
}

/// Computes an objective, transparent recommendation + exact real FSRS interval previews.
RatingRecommendation computeRatingRecommendation({
  required SessionRecallMetrics recall,
  required int examCorrect,
  required int examTotal,
  required FsrsCardState currentCard,
  required DateTime now,
}) {
  final hasRecall = recall.totalAttempted > 0;
  final hasExam = examTotal > 0;
  final recallScore = hasRecall ? recall.accuracy : 0.78;
  final examScore = hasExam ? (examCorrect / examTotal) : recallScore;
  final combined = hasRecall && hasExam
      ? (0.55 * recallScore + 0.45 * examScore)
      : (hasExam ? examScore : recallScore);

  final intervals = <RecallRating, int>{
    for (final r in RecallRating.values) r: scheduleNextFsrs(currentCard, r, now).$2,
  };

  final pct = (combined * 100).round();
  if (combined < 0.52) {
    return RatingRecommendation(
      recommended: RecallRating.again,
      reasonAr: 'نتيجتك ${formatNum(pct)}% — إعادة سريعة غدًا ستثبّت الآيات بقوة.',
      combinedScore: combined,
      intervalDaysByRating: intervals,
    );
  }
  if (combined < 0.74) {
    return RatingRecommendation(
      recommended: RecallRating.hard,
      reasonAr: 'نتيجتك ${formatNum(pct)}% — حفظك في الطريق الصحيح ويحتاج مراجعة قريبة.',
      combinedScore: combined,
      intervalDaysByRating: intervals,
    );
  }
  if (combined >= 0.94 && recall.hintsUsed == 0 && recall.missedVerses.isEmpty) {
    return RatingRecommendation(
      recommended: RecallRating.easy,
      reasonAr: 'إتقان متميّز (${formatNum(pct)}%) بلا تلميحات — نُباعد المراجعة لتثبيته.',
      combinedScore: combined,
      intervalDaysByRating: intervals,
    );
  }
  return RatingRecommendation(
    recommended: RecallRating.good,
    reasonAr: 'أداء جيّد ومتوازن (${formatNum(pct)}%) — جاهز للجدولة المريحة.',
    combinedScore: combined,
    intervalDaysByRating: intervals,
  );
}
