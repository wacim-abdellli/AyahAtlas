import 'dart:math' as math;

import '../models/quran_models.dart';

const String kHafsEditionId = 'kfgqpc-hafs-kufi-v1';
const String kWarshEditionId = 'kfgqpc-warsh-madani2-v1';

const List<AudioEdition> kAudioRegistry = [
  AudioEdition(
    audioEditionId: 'everyayah-hafs-husary-64',
    reciterNameAr: 'محمود خليل الحصري',
    editionId: kHafsEditionId,
    baseUrl: 'https://everyayah.com/data/Husary_64kbps/',
    boundaryAuditOk: true,
  ),
  AudioEdition(
    audioEditionId: 'everyayah-warsh-abdulbasit-128',
    reciterNameAr: 'عبد الباسط عبد الصمد (ورش)',
    editionId: kWarshEditionId,
    baseUrl: 'https://everyayah.com/data/warsh/warsh_Abdul_Basit_128kbps/',
    boundaryAuditOk: false, // 50 divergent-count Surahs (incl. 79) locked pending human ear audit!
    // Exact 64 non-divergent Surahs verified live via tool/audit_audio_boundaries.py
    // (hafs_count == warsh_count AND HTTP 200 on 1 & N AND HTTP 404 on N+1, 0 errors):
    auditedSurahs: {
      1, 3, 7, 10, 12, 15, 16, 25, 28, 29, 32, 33, 34, 37, 43, 48, 49, 50, 51, 54,
      59, 60, 61, 62, 63, 64, 65, 66, 68, 69, 70, 72, 76, 77, 78, 80, 81, 82, 83,
      84, 85, 86, 87, 88, 90, 91, 92, 93, 94, 95, 97, 98, 100, 102, 103, 104, 105,
      108, 109, 110, 111, 112, 113, 114,
    },
  ),
];

/// Zero silent fallback: returns unavailable whenever a matching audited audio pack is absent.
/// Supports per-Surah verification (e.g. Surah 78 Warsh 40/40 vs Surah 79 Warsh pending ear audit).
AudioResolution resolveAudioForEdition(String editionId, {int? surahNumber}) {
  final matches = kAudioRegistry.where((a) => a.editionId == editionId).toList();
  if (matches.isEmpty) {
    return const AudioResolution(
      available: false,
      edition: null,
      reasonAr: 'لا تتوفر تلاوة مطابقة لهذه الرواية حاليًا. لن يستبدل التطبيق رواية أخرى أبدًا.',
    );
  }
  final audited = matches
      .where((a) => surahNumber != null ? a.isVerifiedForSurah(surahNumber) : a.boundaryAuditOk)
      .toList();
  if (audited.isEmpty) {
    return const AudioResolution(
      available: false,
      edition: null,
      reasonAr: 'صوت ورش لهذه السورة قيد التدقيق السمعي لمطابقة فواصل الآيات (٤٥ آية). لا استبدال تلقائي بحفص.',
    );
  }
  return AudioResolution(
    available: true,
    edition: audited.first,
    reasonAr: 'تلاوة مطابقة ومعتمدة',
  );
}

/// Normalizes Arabic query text for resilient offline Surah & Quranic verse search.
/// Strips tashkeel/Quranic annotation marks and unifies alef/taa marbuta/yaa forms.
String normalizeArabicForSearch(String input) {
  var s = input
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'), '')
      .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return s;
}

String toArabicDigits(Object value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  final s = value.toString();
  final buf = StringBuffer();
  for (final ch in s.split('')) {
    final code = ch.codeUnitAt(0);
    if (code >= 48 && code <= 57) {
      buf.write(digits[code - 48]);
    } else {
      buf.write(ch);
    }
  }
  return buf.toString();
}

String formatRangeAr(int start, int end) => '\u2066${toArabicDigits(start)}–${toArabicDigits(end)}\u2069';

/// Non-destructive character-offset split preserving EVERY whitespace & diacritic byte (incl. \u00A0).
(String, String) splitAtLeadingWords(String text, int count) {
  var pos = 0;
  var wordsSeen = 0;
  final len = text.length;
  while (pos < len && wordsSeen < count) {
    // skip leading whitespace
    while (pos < len && RegExp(r'\s').hasMatch(text[pos])) {
      pos++;
    }
    // advance through word chars (stops at ASCII space or NBSP)
    while (pos < len && !RegExp(r'\s').hasMatch(text[pos])) {
      pos++;
    }
    wordsSeen++;
  }
  // include single trailing separator space with prefix boundary check
  while (pos < len && text[pos] == ' ') {
    pos++;
  }
  return (text.substring(0, pos), text.substring(pos));
}

String sliceLeadingWords(String text, int count) => splitAtLeadingWords(text, count).$1.trimRight();

String sliceTrailingWords(String text, int count) {
  final parts = stripTrailingMarkerForDisplay(text)
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '';
  final start = (parts.length - count).clamp(0, parts.length);
  return parts.sublist(start).join(' ');
}

String dropLeadingWords(String text, int count) => splitAtLeadingWords(text, count).$2;

/// Display-only helper: removes KFGQPC's embedded trailing NBSP + Arabic-Indic verse marker
/// so a bubble with an ornate Ayah rosette doesn't display the verse number twice.
/// NEVER mutates stored canonical `textUthmani` or its SHA-256 hash!
String stripTrailingMarkerForDisplay(String text) =>
    text.replaceFirst(RegExp(r'[\u00A0\s]+[\u0660-\u0669]+$'), '').trimRight();

String buildFirstWordsHint(String text) {
  final parts = text.trim().split(RegExp(r'\s+'));
  if (parts.length <= 2) return parts.join(' ');
  return '${parts.take(2).join(' ')} ...';
}

class ClozeToken {
  const ClozeToken({
    required this.word,
    required this.isBlank,
    required this.blankIndex,
  });

  final String word;
  final bool isBlank;
  final int blankIndex;
}

List<ClozeToken> buildClozeTokens(String text, {int step = 2}) {
  final parts = text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (parts.length <= 2) {
    return [for (final w in parts) ClozeToken(word: w, isBlank: false, blankIndex: -1)];
  }
  final out = <ClozeToken>[];
  var blankIdx = 0;
  for (var i = 0; i < parts.length; i++) {
    final hide = i > 0 && i % step == 0;
    out.add(ClozeToken(
      word: parts[i],
      isBlank: hide,
      blankIndex: hide ? blankIdx++ : -1,
    ));
  }
  return out;
}

/// Builds deterministic distractor + correct branch options for a calm "Rabt" (next-branch link) check.
List<TreeBranch> buildRabtOptions({
  required SurahTreeSpec spec,
  required int currentBranchIndex,
}) {
  final nextIdx = currentBranchIndex + 1;
  if (nextIdx >= spec.branches.length) return const [];
  final correct = spec.branches[nextIdx];
  final others = spec.branches
      .where((b) => b.branchId != correct.branchId && b.branchId != spec.branches[currentBranchIndex].branchId)
      .take(2)
      .toList();
  final options = [correct, ...others]
    ..sort((a, b) => a.branchId.compareTo(b.branchId));
  return options;
}

String buildClozeText(String text, {int step = 2}) {
  final parts = text.trim().split(RegExp(r'\s+'));
  if (parts.length <= 2) return text;
  final out = <String>[];
  for (var i = 0; i < parts.length; i++) {
    if (i > 0 && i % step == 0) {
      out.add('______');
    } else {
      out.add(parts[i]);
    }
  }
  return out.join(' ');
}

String masteryLabelAr(MasteryStatus status) => switch (status) {
      MasteryStatus.notStarted => 'لم يبدأ بعد',
      MasteryStatus.currentlyLearning => 'قيد الحفظ',
      MasteryStatus.memorizedSelfAssessed => 'محفوظ (تقييم ذاتي)',
      MasteryStatus.needsRevision => 'يحتاج مراجعة قريبة',
      MasteryStatus.recentlyRevised => 'رُوجِع حديثًا',
      MasteryStatus.stronglyRetained => 'راسخ بأداء متكرر',
    };

String ratingLabelAr(RecallRating rating) => switch (rating) {
      RecallRating.again => 'إعادة',
      RecallRating.hard => 'صعب',
      RecallRating.good => 'جيد',
      RecallRating.easy => 'متقن',
    };

/// Pure Dart FSRS DSR scheduler (gentle recovery avoids SM-2 "ease hell").
(FsrsCardState, int) scheduleNextFsrs(
  FsrsCardState card,
  RecallRating rating,
  DateTime now,
) {
  final r = switch (rating) {
    RecallRating.again => 1,
    RecallRating.hard => 2,
    RecallRating.good => 3,
    RecallRating.easy => 4,
  };
  final first = card.reps == 0 || card.stability == 0;
  double stability;
  double difficulty = card.difficulty;
  var lapses = card.lapses;
  String state = card.state;

  if (first) {
    stability = switch (rating) {
      RecallRating.again => 0.4,
      RecallRating.hard => 1.2,
      RecallRating.good => 3.0,
      RecallRating.easy => 6.5,
    };
    difficulty = (6.2 - (r - 2) * 0.9).clamp(1.0, 10.0);
    state = rating == RecallRating.again ? 'learning' : 'review';
    if (rating == RecallRating.again) lapses += 1;
  } else {
    final elapsedDays = card.lastReviewAt != null
        ? math.max(0.1, now.difference(card.lastReviewAt!).inMinutes / 1440.0)
        : card.stability;
    final retrievability = math.exp(-elapsedDays / math.max(0.5, card.stability));
    difficulty = (card.difficulty - 0.35 * (r - 3)).clamp(1.0, 10.0);

    if (rating == RecallRating.again) {
      stability = math.max(0.5, card.stability * 0.45);
      lapses += 1;
      state = 'relearning';
    } else {
      final hardPenalty = rating == RecallRating.hard ? 0.78 : 1.0;
      final easyBonus = rating == RecallRating.easy ? 1.32 : 1.0;
      final diffFactor = math.max(0.6, 1.55 - difficulty * 0.08);
      final growth = 1 + diffFactor * (1.25 - retrievability * 0.45) * hardPenalty * easyBonus;
      stability = math.min(365.0, math.max(card.stability + 0.5, card.stability * growth));
      state = 'review';
    }
  }

  final intervalDays = rating == RecallRating.again ? 1 : math.max(1, stability.round());
  final next = FsrsCardState(
    targetId: card.targetId,
    surahNumber: card.surahNumber,
    branchId: card.branchId,
    titleAr: card.titleAr,
    stability: double.parse(stability.toStringAsFixed(2)),
    difficulty: double.parse(difficulty.toStringAsFixed(2)),
    reps: card.reps + 1,
    lapses: lapses,
    state: state,
    lastReviewAt: now,
    dueAt: now.add(Duration(days: intervalDays)),
  );
  return (next, intervalDays);
}

MasteryStatus classifyMastery({
  required RecallRating rating,
  required double objectiveAccuracyAvg,
  required int attempts,
}) {
  if (attempts >= 3 && objectiveAccuracyAvg >= 0.85) return MasteryStatus.stronglyRetained;
  if (rating == RecallRating.again || rating == RecallRating.hard) return MasteryStatus.currentlyLearning;
  if (attempts >= 1 && objectiveAccuracyAvg >= 0.75) return MasteryStatus.recentlyRevised;
  return MasteryStatus.memorizedSelfAssessed;
}
