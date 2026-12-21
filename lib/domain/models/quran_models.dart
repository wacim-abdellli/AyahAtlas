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

class SurahCatalogEntry {
  const SurahCatalogEntry({
    required this.surahNumber,
    required this.nameAr,
    required this.nameEn,
    required this.revelationPlace,
    required this.hafsCount,
    required this.warshCount,
    required this.juzStart,
    required this.pageStart,
  });

  final int surahNumber;
  final String nameAr;
  final String nameEn;
  final String revelationPlace; // 'makki' or 'madani'
  final int hafsCount;
  final int warshCount;
  final int juzStart;
  final int pageStart;

  int verseCount(bool isWarsh) => isWarsh ? warshCount : hafsCount;
  bool get isMadani => revelationPlace == 'madani';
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
    this.editionOnly,
  });

  final int verse;
  final int? warshVerse;
  final int skipLeadingWords;
  final AyahCueKind? cueKind;
  final String? cueLabelAr;
  /// When set (`'hafs'` or `'warsh'`), renders this slot only in that edition
  /// to handle exact 1:N / N:1 verse-count divergences without gaps or duplicates.
  final String? editionOnly;

  bool appliesTo(bool isWarsh) =>
      editionOnly == null ||
      (editionOnly == 'warsh' && isWarsh) ||
      (editionOnly == 'hafs' && !isWarsh);

  int resolvedNumber(bool isWarsh) => isWarsh ? (warshVerse ?? verse) : verse;

  Map<String, dynamic> toJson() => {
        'verse': verse,
        if (warshVerse != null) 'warshVerse': warshVerse,
        if (skipLeadingWords != 0) 'skipLeadingWords': skipLeadingWords,
        if (cueKind != null) 'cueKind': cueKind!.name,
        if (cueLabelAr != null) 'cueLabelAr': cueLabelAr,
        if (editionOnly != null) 'editionOnly': editionOnly,
      };

  factory TreeVerseSlot.fromJson(Map<String, dynamic> json) => TreeVerseSlot(
        verse: (json['verse'] as num).toInt(),
        warshVerse: (json['warshVerse'] as num?)?.toInt(),
        skipLeadingWords: (json['skipLeadingWords'] as num?)?.toInt() ?? 0,
        cueKind: json['cueKind'] != null
            ? AyahCueKind.values.firstWhere((c) => c.name == json['cueKind'])
            : null,
        cueLabelAr: json['cueLabelAr'] as String?,
        editionOnly: json['editionOnly'] as String?,
      );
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

  Map<String, dynamic> toJson() => {
        'fromVerse': fromVerse,
        if (warshFromVerse != null) 'warshFromVerse': warshFromVerse,
        'leadingWords': leadingWords,
      };

  factory StemHubSpec.fromJson(Map<String, dynamic> json) => StemHubSpec(
        fromVerse: (json['fromVerse'] as num).toInt(),
        warshFromVerse: (json['warshFromVerse'] as num?)?.toInt(),
        leadingWords: (json['leadingWords'] as num).toInt(),
      );
}

sealed class TreeBlock {
  const TreeBlock();
  Map<String, dynamic> toJson();

  factory TreeBlock.fromJson(Map<String, dynamic> json) => switch (json['type']) {
        'single' => SingleBlock.fromJson(json),
        'fork' => ForkRowBlock.fromJson(json),
        'contrast' => ContrastColumnsBlock.fromJson(json),
        _ => throw FormatException('Unknown TreeBlock type: ${json['type']}'),
      };
}

class SingleBlock extends TreeBlock {
  const SingleBlock({required this.slot});
  final TreeVerseSlot slot;

  @override
  Map<String, dynamic> toJson() => {'type': 'single', 'slot': slot.toJson()};

  factory SingleBlock.fromJson(Map<String, dynamic> json) => SingleBlock(
        slot: TreeVerseSlot.fromJson(json['slot'] as Map<String, dynamic>),
      );
}

class ForkRowBlock extends TreeBlock {
  const ForkRowBlock({
    required this.slots,
    this.stemHub,
  });
  final List<TreeVerseSlot> slots;
  final StemHubSpec? stemHub;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'fork',
        'slots': [for (final s in slots) s.toJson()],
        if (stemHub != null) 'stemHub': stemHub!.toJson(),
      };

  factory ForkRowBlock.fromJson(Map<String, dynamic> json) => ForkRowBlock(
        slots: (json['slots'] as List<dynamic>)
            .map((e) => TreeVerseSlot.fromJson(e as Map<String, dynamic>))
            .toList(),
        stemHub: json['stemHub'] != null
            ? StemHubSpec.fromJson(json['stemHub'] as Map<String, dynamic>)
            : null,
      );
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

  @override
  Map<String, dynamic> toJson() => {
        'type': 'contrast',
        'labelAr': labelAr,
        'rightHeaderAr': rightHeaderAr,
        'rightColor': rightColor.name,
        'rightVerses': rightVerses,
        'rightWarshVerses': rightWarshVerses,
        'leftHeaderAr': leftHeaderAr,
        'leftColor': leftColor.name,
        'leftVerses': leftVerses,
        'leftWarshVerses': leftWarshVerses,
      };

  factory ContrastColumnsBlock.fromJson(Map<String, dynamic> json) => ContrastColumnsBlock(
        labelAr: json['labelAr'] as String,
        rightHeaderAr: json['rightHeaderAr'] as String,
        rightColor: ThematicColorKey.values.firstWhere((c) => c.name == json['rightColor']),
        rightVerses: (json['rightVerses'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
        rightWarshVerses: (json['rightWarshVerses'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
        leftHeaderAr: json['leftHeaderAr'] as String,
        leftColor: ThematicColorKey.values.firstWhere((c) => c.name == json['leftColor']),
        leftVerses: (json['leftVerses'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
        leftWarshVerses: (json['leftWarshVerses'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
      );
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

  Map<String, dynamic> toJson() => {
        'branchId': branchId,
        'titleAr': titleAr,
        'hintAr': hintAr,
        'colorKey': colorKey.name,
        'headerCue': headerCue.name,
        'hafsRange': [hafsRange.$1, hafsRange.$2],
        'warshRange': [warshRange.$1, warshRange.$2],
        'blocks': [for (final b in blocks) b.toJson()],
        if (transitionFromPrevAr != null) 'transitionFromPrevAr': transitionFromPrevAr,
      };

  factory TreeBranch.fromJson(Map<String, dynamic> json) {
    final hr = json['hafsRange'] as List<dynamic>;
    final wr = json['warshRange'] as List<dynamic>;
    return TreeBranch(
      branchId: json['branchId'] as String,
      titleAr: json['titleAr'] as String,
      hintAr: json['hintAr'] as String,
      colorKey: ThematicColorKey.values.firstWhere((c) => c.name == json['colorKey']),
      headerCue: AyahCueKind.values.firstWhere((c) => c.name == json['headerCue']),
      hafsRange: ((hr[0] as num).toInt(), (hr[1] as num).toInt()),
      warshRange: ((wr[0] as num).toInt(), (wr[1] as num).toInt()),
      blocks: (json['blocks'] as List<dynamic>)
          .map((e) => TreeBlock.fromJson(e as Map<String, dynamic>))
          .toList(),
      transitionFromPrevAr: json['transitionFromPrevAr'] as String?,
    );
  }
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
    this.reviewStatus = 'beta_source_grounded',
  });

  final int surahNumber;
  final String nameAr;
  final String subtitleAr;
  final String centralThemeAr;
  final int hafsCount;
  final int warshCount;
  final List<TreeBranch> branches;
  final String reviewStatus;

  bool get isDraftStructural => reviewStatus == 'draft_structural_rhythm';

  Map<String, dynamic> toJson() => {
        'surahNumber': surahNumber,
        'nameAr': nameAr,
        'subtitleAr': subtitleAr,
        'centralThemeAr': centralThemeAr,
        'hafsCount': hafsCount,
        'warshCount': warshCount,
        'branches': [for (final b in branches) b.toJson()],
      };

  factory SurahTreeSpec.fromJson(Map<String, dynamic> json, {String? reviewStatus}) => SurahTreeSpec(
        surahNumber: (json['surahNumber'] as num).toInt(),
        nameAr: json['nameAr'] as String,
        subtitleAr: json['subtitleAr'] as String,
        centralThemeAr: json['centralThemeAr'] as String,
        hafsCount: (json['hafsCount'] as num).toInt(),
        warshCount: (json['warshCount'] as num).toInt(),
        branches: (json['branches'] as List<dynamic>)
            .map((e) => TreeBranch.fromJson(e as Map<String, dynamic>))
            .toList(),
        reviewStatus: reviewStatus ?? (json['reviewStatus'] as String?) ?? 'beta_source_grounded',
      );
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
