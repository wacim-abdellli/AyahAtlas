import '../../ui/core/widgets/ayah_visual_cue.dart';

enum ComplexityLevel { simple, standard, advanced }

enum RecallRating { again, hard, good, easy }

enum TreeHideMode { full, firstWords, cloze, hidden }

enum MapViewMode { tree, overview, linear }

enum MasteryStatus {
  notStarted,
  currentlyLearning,
  memorizedSelfAssessed,
  needsRevision,
  recentlyRevised,
  stronglyRetained,
}

enum ThematicColorKey {
  slateTeal,
  indigo,
  amberOchre,
  emeraldEarth,
  sageGarden,
  terracotta,
  deepGold,
}

class CanonicalVerse {
  const CanonicalVerse({
    required this.verseUid,
    required this.editionId,
    required this.surahNumber,
    required this.verseNumber,
    required this.textUthmani,
    required this.searchNormalized,
    required this.sha256VerseHash,
  });

  final String verseUid;
  final String editionId;
  final int surahNumber;
  final int verseNumber;
  final String textUthmani;
  final String searchNormalized;
  final String sha256VerseHash;

  factory CanonicalVerse.fromJson(Map<String, dynamic> json) => CanonicalVerse(
        verseUid: json['verse_uid'] as String,
        editionId: json['edition_id'] as String,
        surahNumber: (json['surah_number'] as num).toInt(),
        verseNumber: (json['verse_number'] as num).toInt(),
        textUthmani: json['text_uthmani'] as String,
        searchNormalized: json['search_normalized'] as String,
        sha256VerseHash: json['sha256_verse_hash'] as String,
      );
}

class AudioEdition {
  const AudioEdition({
    required this.audioEditionId,
    required this.reciterNameAr,
    required this.editionId,
    required this.baseUrl,
    required this.boundaryAuditOk,
    this.auditedSurahs = const {},
  });

  final String audioEditionId;
  final String reciterNameAr;
  final String editionId;
  final String baseUrl;
  final bool boundaryAuditOk;
  final Set<int> auditedSurahs;

  bool isVerifiedForSurah(int surahNumber) =>
      boundaryAuditOk || auditedSurahs.contains(surahNumber);
}

class AudioResolution {
  const AudioResolution({
    required this.available,
    required this.edition,
    required this.reasonAr,
  });

  final bool available;
  final AudioEdition? edition;
  final String reasonAr;
}

class TreeVerseSlot {
  const TreeVerseSlot({
    required this.verse,
    this.warshVerse,
    this.skipLeadingWords = 0,
    this.cueKind,
    this.cueLabelAr,
  });

  final int verse;
  final int? warshVerse;
  final int skipLeadingWords;
  final AyahCueKind? cueKind;
  final String? cueLabelAr;

  int resolvedNumber(bool isWarsh) => isWarsh ? (warshVerse ?? verse) : verse;
}

class StemHubSpec {
  const StemHubSpec({
    required this.fromVerse,
    this.warshFromVerse,
    required this.leadingWords,
  });

  final int fromVerse;
  final int? warshFromVerse;
  final int leadingWords;

  int resolvedNumber(bool isWarsh) =>
      isWarsh ? (warshFromVerse ?? fromVerse) : fromVerse;
}

sealed class TreeBlock {
  const TreeBlock();
}

class SingleBlock extends TreeBlock {
  const SingleBlock({required this.slot});
  final TreeVerseSlot slot;
}

class ForkRowBlock extends TreeBlock {
  const ForkRowBlock({
    required this.slots,
    this.stemHub,
  });
  final List<TreeVerseSlot> slots;
  final StemHubSpec? stemHub;
}

class ContrastColumnsBlock extends TreeBlock {
  const ContrastColumnsBlock({
    required this.labelAr,
    required this.rightHeaderAr,
    required this.rightColor,
    required this.rightVerses,
    required this.rightWarshVerses,
    required this.leftHeaderAr,
    required this.leftColor,
    required this.leftVerses,
    required this.leftWarshVerses,
  });

  final String labelAr;
  final String rightHeaderAr;
  final ThematicColorKey rightColor;
  final List<int> rightVerses;
  final List<int> rightWarshVerses;
  final String leftHeaderAr;
  final ThematicColorKey leftColor;
  final List<int> leftVerses;
  final List<int> leftWarshVerses;
}

class TreeBranch {
  const TreeBranch({
    required this.branchId,
    required this.titleAr,
    required this.hintAr,
    required this.colorKey,
    required this.headerCue,
    required this.hafsRange,
    required this.warshRange,
    required this.blocks,
    this.transitionFromPrevAr,
  });

  final String branchId;
  final String titleAr;
  final String hintAr;
  final ThematicColorKey colorKey;
  final AyahCueKind headerCue;
  final (int, int) hafsRange;
  final (int, int) warshRange;
  final List<TreeBlock> blocks;
  final String? transitionFromPrevAr;
}

class SurahTreeSpec {
  const SurahTreeSpec({
    required this.surahNumber,
    required this.nameAr,
    required this.subtitleAr,
    required this.centralThemeAr,
    required this.hafsCount,
    required this.warshCount,
    required this.branches,
  });

  final int surahNumber;
  final String nameAr;
  final String subtitleAr;
  final String centralThemeAr;
  final int hafsCount;
  final int warshCount;
  final List<TreeBranch> branches;
}

class FsrsCardState {
  const FsrsCardState({
    required this.targetId,
    required this.surahNumber,
    required this.branchId,
    required this.titleAr,
    required this.stability,
    required this.difficulty,
    required this.reps,
    required this.lapses,
    required this.state,
    required this.dueAt,
    this.lastReviewAt,
  });

  final String targetId;
  final int surahNumber;
  final String branchId;
  final String titleAr;
  final double stability;
  final double difficulty;
  final int reps;
  final int lapses;
  final String state;
  final DateTime dueAt;
  final DateTime? lastReviewAt;
}

class SectionProgress {
  const SectionProgress({
    required this.surahNumber,
    required this.branchId,
    required this.titleAr,
    required this.editionId,
    required this.status,
    required this.objectiveAccuracyAvg,
    required this.attempts,
    required this.lastPracticedAt,
  });

  final int surahNumber;
  final String branchId;
  final String titleAr;
  final String editionId;
  final MasteryStatus status;
  final double objectiveAccuracyAvg;
  final int attempts;
  final DateTime lastPracticedAt;
}
