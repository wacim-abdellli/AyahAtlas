import '../../ui/core/widgets/ayah_visual_cue.dart';

enum ComplexityLevel { simple, standard, advanced }

enum NumeralStyle { western, eastern }

/// User-selectable visual style for Quranic ayah motifs across the tree, canvas & tables.
enum AyahIconStyle {
  brassLine('نقش نحاسي', 'دوائر نحاسية بخطوط هندسية هادئة كالمخطوطات'),
  fluent3d('ثلاثي الأبعاد', 'أيقونات 3D ملوّنة واضحة ومحبّبة للحفظ البصري'),
  storybookColor('مخطوطة ملوّنة', 'رموز مرسومة موحّدة بألوان دافئة بدون إيموجي'),
  off('بدون رموز', 'تركيز كامل على الآيات والتفريع فقط');

  const AyahIconStyle(this.labelAr, this.subtitleAr);
  final String labelAr;
  final String subtitleAr;

  static AyahIconStyle fromName(String? raw) {
    if (raw == null) return AyahIconStyle.brassLine;
    for (final s in AyahIconStyle.values) {
      if (s.name == raw) return s;
    }
    return AyahIconStyle.brassLine;
  }
}

enum QuranRiwaya { hafs, warsh, qalun }

extension QuranRiwayaX on QuranRiwaya {
  String get editionId => switch (this) {
        QuranRiwaya.hafs => 'kfgqpc-hafs-kufi-v1',
        QuranRiwaya.warsh => 'kfgqpc-warsh-madani2-v1',
        QuranRiwaya.qalun => 'kfgqpc-qalun-madani2-v1',
      };

  String get shortLabelAr => switch (this) {
        QuranRiwaya.hafs => 'حفص',
        QuranRiwaya.warsh => 'ورش',
        QuranRiwaya.qalun => 'قالون',
      };

  String get fullLabelAr => switch (this) {
        QuranRiwaya.hafs => 'حفص عن عاصم',
        QuranRiwaya.warsh => 'ورش عن نافع',
        QuranRiwaya.qalun => 'قالون عن نافع',
      };

  String get countingSystemAr => switch (this) {
        QuranRiwaya.hafs => 'العد الكوفي',
        QuranRiwaya.warsh => 'العد المدني الأخير',
        QuranRiwaya.qalun => 'العد المدني الأخير',
      };

  String get fontFamily => switch (this) {
        QuranRiwaya.hafs => 'KFGQPCHafs',
        QuranRiwaya.warsh => 'KFGQPCWarsh',
        QuranRiwaya.qalun => 'KFGQPCQaloon',
      };

  /// Warsh and Qalun share Madani II (6,214 verses) numbering.
  bool get usesMadani2 => this != QuranRiwaya.hafs;

  static QuranRiwaya fromEditionId(String id) => switch (id) {
        'kfgqpc-warsh-madani2-v1' => QuranRiwaya.warsh,
        'kfgqpc-qalun-madani2-v1' => QuranRiwaya.qalun,
        _ => QuranRiwaya.hafs,
      };
}

class ReciterInfo {
  const ReciterInfo({
    required this.readId,
    required this.riwaya,
    required this.nameAr,
    required this.serverUrl,
    this.styleAr = 'مرتل',
  });

  final int readId;
  final QuranRiwaya riwaya;
  final String nameAr;
  final String serverUrl; // Ends with '/'
  final String styleAr;

  String surahMp3Url(int surahNumber) =>
      '$serverUrl${surahNumber.toString().padLeft(3, '0')}.mp3';
}

enum RecallRating { again, hard, good, easy }

enum TreeHideMode { full, firstWords, cloze, hidden }

enum MapViewMode { tree, canvas, overview, linear }

/// Logical semantic relationship expressed visually by a branching tree fork.
enum TreeBlockRelation {
  parallel('≡', 'متوازية', 'آيات متناسقة تسير في معنى واحد متكامل'),
  contrast('⇄', 'مقابلة وتضاد', 'مقارنة واضحة بين فريقين أو حالين متقابلين'),
  causeEffect('←', 'سبب ونتيجة', 'ترتّب العاقبة أو الجزاء على الفعل السابق'),
  dialogue('↵', 'حوار وردّ', 'مقولة وجوابها أو محاورة بين طرفين'),
  proof('◈', 'دليل وبرهان', 'شاهد كوني أو عقلي يؤكد الحقيقة السابقة'),
  expansion('↳', 'تفصيل', 'توضيح وتفصيل لما أجملته الآية السابقة'),
  chronological('↓', 'تسلسل القصة', 'تتابع أحداث القصة أو المشهد خطوة بخطوة'),
  oathResponse('۞', 'قسم وجوابه', 'قسم إلهي عظيم يعقبه المقسم عليه'),
  questionAnswer('؟', 'سؤال وجواب', 'تساؤل أو استنكار يعقبه البيان والحسم'),
  parableLesson('≈', 'مَثَل وعِبرة', 'مثال محسوس يقرّب المعنى والعبرة للقلب'),
  commandReward('✦', 'أمر وجزاء', 'توجيه أو أمر إلهي مقرون بوعد أو وعيد'),
  refrainAnchor('↻', 'تكرار محوري', 'لازمة تتكرر لتثبيت محور السورة في الذاكرة');

  const TreeBlockRelation(this.symbol, this.labelAr, this.hintAr);
  final String symbol;
  final String labelAr;
  final String hintAr;

  static TreeBlockRelation? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final v in TreeBlockRelation.values) {
      if (v.name == raw) return v;
    }
    return null;
  }
}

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

/// Universal 8-category semantic grammar applied consistently from Surah 1 to 114.
/// Every category maps deterministically to a meaningful Kairouan Vellum color swatch
/// so users immediately recognize Nida' calls, Creation signs, Paradise, Warnings,
/// Contrasts, Prophets' Stories, Legislation, and Hereafter/Du'a.
enum AyahCategory {
  nidaCall('نداء مباشر', ThematicColorKey.deepGold),
  tawhidCreation('آيات الكون والخلق', ThematicColorKey.amberOchre),
  paradiseMercy('الجنة والنعيم', ThematicColorKey.sageGarden),
  warningHell('الإنذار والنار', ThematicColorKey.terracotta),
  contrastPair('مقابلة وموازنة', ThematicColorKey.deepGold),
  prophetsStory('قصص الأنبياء والأمم', ThematicColorKey.slateTeal),
  legislationEthics('أحكام وتشريع وأخلاق', ThematicColorKey.emeraldEarth),
  hereafterUnseen('القيامة والغيب والدعاء', ThematicColorKey.indigo);

  const AyahCategory(this.labelAr, this.colorKey);
  final String labelAr;
  final ThematicColorKey colorKey;

  static AyahCategory? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final v in AyahCategory.values) {
      if (v.name == raw) return v;
    }
    return null;
  }
}

/// Specific Quranic direct-address (`النداء`) classification for Nida' chains & Atlas explorer.
enum NidaKind {
  believers('يا أيها الذين آمنوا'),
  mankind('يا أيها الناس'),
  baniAdam('يا بني آدم'),
  baniIsrael('يا بني إسرائيل'),
  peopleOfBook('يا أهل الكتاب'),
  prophet('يا أيها النبي'),
  messenger('يا أيها الرسول'),
  myPeople('يا قوم'),
  myServants('يا عبادي'),
  myFatherOrSon('يا أبت / يا بنيّ'),
  disbelievers('يا أيها الذين كفروا');

  const NidaKind(this.labelAr);
  final String labelAr;

  static NidaKind? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final v in NidaKind.values) {
      if (v.name == raw) return v;
    }
    return null;
  }
}

enum QuizMode {
  cloze('أكمل الآية'),
  nextAyah('ما الآية التالية؟'),
  thematicLink('ربط المقاطع والمقاصد'),
  nidaCategory('تحدي النداءات والمواضيع'),
  audioRecall('اختبار الاستماع'),
  ayahOrdering('رتّب الآيات');

  const QuizMode(this.labelAr);
  final String labelAr;
}

class QuizResult {
  const QuizResult({
    required this.id,
    required this.mode,
    required this.editionId,
    required this.surahNumber,
    this.branchId,
    required this.correctCount,
    required this.totalQuestions,
    required this.missedVerses,
    required this.durationSeconds,
    required this.createdAt,
  });

  final String id;
  final QuizMode mode;
  final String editionId;
  final int surahNumber;
  final String? branchId;
  final int correctCount;
  final int totalQuestions;
  final List<int> missedVerses;
  final int durationSeconds;
  final DateTime createdAt;

  double get accuracy => totalQuestions == 0 ? 0.0 : correctCount / totalQuestions;
}

class SurahCatalogEntry {
  const SurahCatalogEntry({
    required this.surahNumber,
    required this.nameAr,
    required this.nameEn,
    required this.revelationPlace,
    required this.hafsCount,
    required this.warshCount,
    this.qalunCount,
    required this.juzStart,
    required this.pageStart,
  });

  final int surahNumber;
  final String nameAr;
  final String nameEn;
  final String revelationPlace; // 'makki' or 'madani'
  final int hafsCount;
  final int warshCount;
  final int? qalunCount;
  final int juzStart;
  final int pageStart;

  int verseCount(bool isWarsh) => isWarsh ? warshCount : hafsCount;
  int verseCountFor(QuranRiwaya riwaya) => switch (riwaya) {
        QuranRiwaya.hafs => hafsCount,
        QuranRiwaya.warsh => warshCount,
        QuranRiwaya.qalun => qalunCount ?? warshCount,
      };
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

enum TafsirSource {
  muyassar('ar-tafsir-muyassar', 'الميسّر', 'مجمع الملك فهد لطباعة المصحف الشريف'),
  mukhtasar('ar-tafsir-al-mukhtasar', 'المختصر', 'مركز تفسير للدراسات القرآنية'),
  saadi('ar-tafsir-as-saadi', 'السعدي', 'تيسير الكريم الرحمن — الشيخ عبد الرحمن السعدي'),
  ibnKathir('ar-tafsir-ibn-kathir', 'ابن كثير', 'تفسير القرآن العظيم — الحافظ ابن كثير'),
  tabari('ar-tafsir-al-tabari', 'الطبري', 'جامع البيان — الإمام الطبري'),
  qurtubi('ar-tafseer-al-qurtubi', 'القرطبي', 'الجامع لأحكام القرآن — الإمام القرطبي'),
  jalalayn('ar-tafsir-al-jalalayn', 'الجلالين', 'تفسير الجلالين — المحلي والسيوطي'),
  gharib('al-muyassar-fi-al-gharib', 'الغريب', 'الميسر في غريب القرآن الكريم');

  const TafsirSource(this.slug, this.labelAr, this.sourceAr);
  final String slug;
  final String labelAr;
  final String sourceAr;
}

/// Four clear, dignified Islamic connector types rendered on stems between ayahs
/// and between clause cards of a long ayah so learners grasp rules, wisdom, and flow.
enum ConnectorKind {
  rule('حكم', 'قاعدة / حكم'),
  insight('عبرة', 'فائدة / عبرة'),
  link('ربط', 'ربط / انتقال'),
  sign('آية', 'علامة / أصل');

  const ConnectorKind(this.shortAr, this.labelAr);
  final String shortAr;
  final String labelAr;

  static ConnectorKind? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final v in ConnectorKind.values) {
      if (v.name == raw) return v;
    }
    return null;
  }
}

/// Non-destructive sub-ayah semantic clause range backed by exact word offsets
/// into canonical KFGQPC `text_uthmani` bytes (`join(slices) == text_uthmani`).
class VerseClauseSegment {
  const VerseClauseSegment({
    required this.startWord,
    required this.endWord,
    this.cueKind,
    this.cueLabelAr,
    this.edgeFromPrevAr,
    this.linkKind,
  });

  final int startWord;
  final int endWord; // exclusive
  final AyahCueKind? cueKind;
  final String? cueLabelAr;
  /// Short 2-3 word connector shown on the stem between the previous clause and this one.
  final String? edgeFromPrevAr;
  final ConnectorKind? linkKind;

  Map<String, dynamic> toJson() => {
        'startWord': startWord,
        'endWord': endWord,
        if (cueKind != null) 'cueKind': cueKind!.name,
        if (cueLabelAr != null) 'cueLabelAr': cueLabelAr,
        if (edgeFromPrevAr != null) 'edgeFromPrevAr': edgeFromPrevAr,
        if (linkKind != null) 'linkKind': linkKind!.name,
      };

  factory VerseClauseSegment.fromJson(Map<String, dynamic> json) => VerseClauseSegment(
        startWord: (json['startWord'] as num).toInt(),
        endWord: (json['endWord'] as num).toInt(),
        cueKind: json['cueKind'] != null
            ? AyahCueKind.values.firstWhere(
                (c) => c.name == json['cueKind'],
                orElse: () => AyahCueKind.bookKitab,
              )
            : null,
        cueLabelAr: json['cueLabelAr'] as String?,
        edgeFromPrevAr: json['edgeFromPrevAr'] as String?,
        linkKind: ConnectorKind.tryParse(json['linkKind'] as String?),
      );
}

class TreeVerseSlot {
  const TreeVerseSlot({
    required this.verse,
    this.warshVerse,
    this.skipLeadingWords = 0,
    this.cueKind,
    this.cueLabelAr,
    this.edgeLabelAr,
    this.linkKind,
    this.linkHintAr,
    this.editionOnly,
    this.clauses = const [],
    this.warshClauses = const [],
    this.category,
    this.nidaKind,
    this.refrainGroup,
    this.refrainIndex,
    this.refrainTotal,
  });

  final int verse;
  final int? warshVerse;
  final int skipLeadingWords;
  final AyahCueKind? cueKind;
  final String? cueLabelAr;
  /// Short semantic connector text shown on the Bezier stem leading into this node.
  final String? edgeLabelAr;
  /// Optional 4-type Islamic connector classification (`rule`, `insight`, `link`, `sign`).
  final ConnectorKind? linkKind;
  /// Optional brief plain-Arabic explanation shown when tapping the connector pill.
  final String? linkHintAr;
  /// When set (`'hafs'` or `'warsh'`), renders this slot only in that edition
  /// to handle exact 1:N / N:1 verse-count divergences without gaps or duplicates.
  final String? editionOnly;
  /// Non-destructive sub-ayah semantic clause divisions (validated byte-for-byte for Hafs!).
  final List<VerseClauseSegment> clauses;
  /// Edition-specific clause divisions when Warsh/Qalun word counts differ from Hafs (CD-02!).
  final List<VerseClauseSegment> warshClauses;
  final AyahCategory? category;
  final NidaKind? nidaKind;
  final String? refrainGroup;
  final int? refrainIndex;
  final int? refrainTotal;

  List<VerseClauseSegment> clausesFor(bool isWarsh) =>
      (isWarsh && warshClauses.isNotEmpty) ? warshClauses : clauses;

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
        if (edgeLabelAr != null) 'edgeLabelAr': edgeLabelAr,
        if (linkKind != null) 'linkKind': linkKind!.name,
        if (linkHintAr != null) 'linkHintAr': linkHintAr,
        if (editionOnly != null) 'editionOnly': editionOnly,
        if (clauses.isNotEmpty) 'clauses': [for (final c in clauses) c.toJson()],
        if (warshClauses.isNotEmpty) 'warshClauses': [for (final c in warshClauses) c.toJson()],
        if (category != null) 'category': category!.name,
        if (nidaKind != null) 'nidaKind': nidaKind!.name,
        if (refrainGroup != null) 'refrainGroup': refrainGroup,
        if (refrainIndex != null) 'refrainIndex': refrainIndex,
        if (refrainTotal != null) 'refrainTotal': refrainTotal,
      };

  factory TreeVerseSlot.fromJson(Map<String, dynamic> json) => TreeVerseSlot(
        verse: (json['verse'] as num).toInt(),
        warshVerse: (json['warshVerse'] as num?)?.toInt(),
        skipLeadingWords: (json['skipLeadingWords'] as num?)?.toInt() ?? 0,
        cueKind: json['cueKind'] != null
            ? AyahCueKind.values.firstWhere(
                (c) => c.name == json['cueKind'],
                orElse: () => AyahCueKind.bookKitab,
              )
            : null,
        cueLabelAr: json['cueLabelAr'] as String?,
        edgeLabelAr: json['edgeLabelAr'] as String?,
        linkKind: ConnectorKind.tryParse(json['linkKind'] as String?),
        linkHintAr: json['linkHintAr'] as String?,
        editionOnly: json['editionOnly'] as String?,
        clauses: ((json['clauses'] as List<dynamic>?) ?? const [])
            .map((e) => VerseClauseSegment.fromJson(e as Map<String, dynamic>))
            .toList(),
        warshClauses: ((json['warshClauses'] as List<dynamic>?) ?? const [])
            .map((e) => VerseClauseSegment.fromJson(e as Map<String, dynamic>))
            .toList(),
        category: AyahCategory.tryParse(json['category'] as String?),
        nidaKind: NidaKind.tryParse(json['nidaKind'] as String?),
        refrainGroup: json['refrainGroup'] as String?,
        refrainIndex: (json['refrainIndex'] as num?)?.toInt(),
        refrainTotal: (json['refrainTotal'] as num?)?.toInt(),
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
  const SingleBlock({
    required this.slot,
    this.relation,
    this.relationLabelAr,
  });
  final TreeVerseSlot slot;
  final TreeBlockRelation? relation;
  final String? relationLabelAr;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'single',
        'slot': slot.toJson(),
        if (relation != null) 'relation': relation!.name,
        if (relationLabelAr != null) 'relationLabelAr': relationLabelAr,
      };

  factory SingleBlock.fromJson(Map<String, dynamic> json) => SingleBlock(
        slot: TreeVerseSlot.fromJson(json['slot'] as Map<String, dynamic>),
        relation: TreeBlockRelation.tryParse(json['relation'] as String?),
        relationLabelAr: json['relationLabelAr'] as String?,
      );
}

class ForkRowBlock extends TreeBlock {
  const ForkRowBlock({
    required this.slots,
    this.stemHub,
    this.leadSlot,
    this.relation,
    this.relationLabelAr,
  });
  final List<TreeVerseSlot> slots;
  final StemHubSpec? stemHub;
  /// Optional parent ayah sitting at the top whose curves branch into [slots] below.
  final TreeVerseSlot? leadSlot;
  final TreeBlockRelation? relation;
  final String? relationLabelAr;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'fork',
        if (leadSlot != null) 'leadSlot': leadSlot!.toJson(),
        if (relation != null) 'relation': relation!.name,
        if (relationLabelAr != null) 'relationLabelAr': relationLabelAr,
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
        leadSlot: json['leadSlot'] != null
            ? TreeVerseSlot.fromJson(json['leadSlot'] as Map<String, dynamic>)
            : null,
        relation: TreeBlockRelation.tryParse(json['relation'] as String?),
        relationLabelAr: json['relationLabelAr'] as String?,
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
    this.splitVerse,
    this.splitWarshVerse,
    this.rightClause,
    this.leftClause,
    this.verseCues = const {},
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
  /// Optional single-ayah internal contrast split (e.g., 6:32 الدنيا ⇄ الآخرة).
  final int? splitVerse;
  final int? splitWarshVerse;
  final VerseClauseSegment? rightClause;
  final VerseClauseSegment? leftClause;
  /// Per-Hafs-verse cue motif lookup so every contrast block stays data-driven.
  final Map<int, AyahCueKind> verseCues;

  bool get isSingleVerseSplit => splitVerse != null && rightClause != null && leftClause != null;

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
        if (splitVerse != null) 'splitVerse': splitVerse,
        if (splitWarshVerse != null) 'splitWarshVerse': splitWarshVerse,
        if (rightClause != null) 'rightClause': rightClause!.toJson(),
        if (leftClause != null) 'leftClause': leftClause!.toJson(),
        if (verseCues.isNotEmpty)
          'verseCues': {for (final e in verseCues.entries) '${e.key}': e.value.name},
      };

  factory ContrastColumnsBlock.fromJson(Map<String, dynamic> json) {
    final rawCues = json['verseCues'] as Map<String, dynamic>?;
    final cues = <int, AyahCueKind>{};
    if (rawCues != null) {
      for (final entry in rawCues.entries) {
        final vn = int.tryParse(entry.key);
        final name = entry.value as String?;
        if (vn != null && name != null) {
          for (final k in AyahCueKind.values) {
            if (k.name == name) {
              cues[vn] = k;
              break;
            }
          }
        }
      }
    }
    return ContrastColumnsBlock(
      labelAr: json['labelAr'] as String,
      rightHeaderAr: json['rightHeaderAr'] as String,
      rightColor: ThematicColorKey.values.firstWhere((c) => c.name == json['rightColor']),
      rightVerses: (json['rightVerses'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
      rightWarshVerses: (json['rightWarshVerses'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
      leftHeaderAr: json['leftHeaderAr'] as String,
      leftColor: ThematicColorKey.values.firstWhere((c) => c.name == json['leftColor']),
      leftVerses: (json['leftVerses'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
      leftWarshVerses: (json['leftWarshVerses'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
      splitVerse: (json['splitVerse'] as num?)?.toInt(),
      splitWarshVerse: (json['splitWarshVerse'] as num?)?.toInt(),
      rightClause: json['rightClause'] != null
          ? VerseClauseSegment.fromJson(json['rightClause'] as Map<String, dynamic>)
          : null,
      leftClause: json['leftClause'] != null
          ? VerseClauseSegment.fromJson(json['leftClause'] as Map<String, dynamic>)
          : null,
      verseCues: cues,
    );
  }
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
    this.category,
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
  final AyahCategory? category;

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
        if (category != null) 'category': category!.name,
      };

  factory TreeBranch.fromJson(Map<String, dynamic> json) {
    final hr = json['hafsRange'] as List<dynamic>;
    final wr = json['warshRange'] as List<dynamic>;
    return TreeBranch(
      branchId: json['branchId'] as String,
      titleAr: json['titleAr'] as String,
      hintAr: json['hintAr'] as String,
      colorKey: ThematicColorKey.values.firstWhere((c) => c.name == json['colorKey']),
      headerCue: AyahCueKind.values.firstWhere(
        (c) => c.name == json['headerCue'],
        orElse: () => AyahCueKind.bookKitab,
      ),
      hafsRange: ((hr[0] as num).toInt(), (hr[1] as num).toInt()),
      warshRange: ((wr[0] as num).toInt(), (wr[1] as num).toInt()),
      blocks: (json['blocks'] as List<dynamic>)
          .map((e) => TreeBlock.fromJson(e as Map<String, dynamic>))
          .toList(),
      transitionFromPrevAr: json['transitionFromPrevAr'] as String?,
      category: AyahCategory.tryParse(json['category'] as String?),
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

class ReadingPosition {
  const ReadingPosition({
    required this.editionId,
    required this.surahNumber,
    required this.verseNumber,
    this.branchId,
    this.viewMode = MapViewMode.tree,
    required this.updatedAt,
  });

  final String editionId;
  final int surahNumber;
  final int verseNumber;
  final String? branchId;
  final MapViewMode viewMode;
  final DateTime updatedAt;
}

class BookmarkEntry {
  const BookmarkEntry({
    required this.id,
    required this.editionId,
    required this.surahNumber,
    required this.verseNumber,
    this.branchId,
    this.labelAr,
    this.colorKey = ThematicColorKey.deepGold,
    required this.createdAt,
  });

  final String id;
  final String editionId;
  final int surahNumber;
  final int verseNumber;
  final String? branchId;
  final String? labelAr;
  final ThematicColorKey colorKey;
  final DateTime createdAt;
}
