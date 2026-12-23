import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../../../data/services/audio_cache_service.dart';
import '../../../../data/services/audio_playback_service.dart';
import '../../../../data/services/ayat_timing_service.dart';
import '../../../../data/services/canonical_asset_service.dart';
import '../../../../data/services/local_storage_service.dart';
import '../../../../data/services/mutashabihat_service.dart';
import '../../../../data/services/review_notification_service.dart';
import '../../../../data/services/tree_pack_service.dart';
import '../../../../data/services/word_timing_service.dart';
import '../../../../data/surah_trees.dart';
import '../../../../domain/models/quran_models.dart';
import '../../../../domain/use_cases/fsrs_and_recall.dart';
import '../../../../domain/use_cases/quiz_academy_engine.dart';
import '../../../core/widgets/quran_motif_icon.dart' show AtlasIconStyle;

class VerseSearchHit {
  const VerseSearchHit({
    required this.surah,
    required this.branch,
    required this.verse,
  });

  final SurahTreeSpec surah;
  final TreeBranch branch;
  final CanonicalVerse verse;
}

class BranchSearchHit {
  const BranchSearchHit({
    required this.surah,
    required this.branch,
  });

  final SurahTreeSpec surah;
  final TreeBranch branch;
}

class AppViewModel extends ChangeNotifier {
  AppViewModel({
    required CanonicalAssetService canonicalService,
    required AudioPlaybackService audioService,
    required LocalStorageService storageService,
    AudioCacheService? cacheService,
    TreePackService? treePackService,
    DateTime Function()? clock,
  })  : _canonicalService = canonicalService,
        _audioService = audioService,
        _storageService = storageService,
        _cacheService = cacheService,
        _treePackService = treePackService,
        _clock = clock ?? DateTime.now;

  final CanonicalAssetService _canonicalService;
  final AudioPlaybackService _audioService;
  final LocalStorageService _storageService;
  final AudioCacheService? _cacheService;
  final TreePackService? _treePackService;
  final DateTime Function() _clock;

  bool initialized = false;
  bool onboardingDone = false;
  bool isDark = false;
  bool inMap = false;
  bool parentalUnlocked = false;
  int tabIndex = 0; // 0=Home, 1=Surahs, 2=Memorization, 3=Revision, 4=Settings

  String activeEditionId = kHafsEditionId;
  ComplexityLevel complexity = ComplexityLevel.standard;
  NumeralStyle numeralStyle = NumeralStyle.western;
  AyahIconStyle iconStyle = AyahIconStyle.brassLine;
  TafsirSource defaultTafsir = TafsirSource.mukhtasar;
  List<SurahTreeSpec> surahTrees = kAllSurahTrees;
  Set<int> availableTreeSurahs = {for (final s in kAllSurahTrees) s.surahNumber};
  bool _allTreesWarmed = false;
  List<SurahCatalogEntry> surahCatalog = [];
  int? selectedJuzFilter;
  bool treeOnlyFilter = false;
  List<CanonicalVerse> remoteSearchVerses = [];
  SurahTreeSpec activeSurah = kSurah78Tree;
  String? focusBranchId;
  int lastSurahNumber = 78;
  String? lastBranchId;
  String searchQuery = '';
  List<CanonicalVerse> editionSearchIndex = [];
  MapViewMode viewMode = MapViewMode.tree;
  TreeHideMode hideMode = TreeHideMode.full;
  double fontScale = 1.0;
  double playbackRate = 1.0;
  int repeatCount = 1;
  int? abStartVerse;
  int? abEndVerse;
  Timer? _sleepTimer;
  int? sleepMinutesRemaining;

  List<CanonicalVerse> verses = [];
  int lastSurahOpenMs = 0;
  bool loadingVerses = false;
  String? loadError;

  int? playingVerse;
  int? playingSurahNumber;
  String? playingSurahNameAr;
  int? previousPlayingVerse;
  int? audioEndVerse;
  Duration audioPosition = Duration.zero;
  Duration audioDuration = Duration.zero;
  /// Dedicated lightweight notifier for high-frequency audio progress ticks so
  /// the Surah mind-map tree never rebuilds 5+ times per second during playback.
  final ValueNotifier<int> audioProgressNotifier = ValueNotifier<int>(0);
  /// Verified 1-indexed active word number (Quran.com exact millisecond segments,
  /// Hafs-only). Null when word-level timing is unavailable for the active stream.
  final ValueNotifier<int?> activeWordNotifier = ValueNotifier<int?>(null);
  /// High-precision 45ms-interpolated word sync state (number, progress 0..1, durationMs).
  final ValueNotifier<WordSyncState?> activeWordSyncNotifier = ValueNotifier<WordSyncState?>(null);
  bool hasWordSync = false;
  bool isAudioPaused = false;
  final Set<int> revealedVerses = {};
  final Map<int, Set<int>> revealedClozeWords = {};
  int peekCount = 0;
  String? snackMessage;

  final Map<String, SectionProgress> progress = {};
  final Map<String, FsrsCardState> schedules = {};
  final Map<String, ReadingPosition> readingPositions = {};
  final List<BookmarkEntry> bookmarks = [];
  final List<QuizResult> quizResults = [];
  final Set<int> favoriteReciters = {};
  bool reviewRemindersEnabled = false;
  bool _welcomeNotifShown = false;
  Timer? _positionSaveDebounce;
  final Map<String, AudioPackStatus> audioPacks = {};
  String? downloadingPackKey;
  int downloadDone = 0;
  int downloadTotal = 0;
  bool _cancelDownload = false;

  final Map<QuranRiwaya, int> selectedReciters = {
    QuranRiwaya.hafs: 123, // Al-Afasy
    QuranRiwaya.warsh: 14, // Yassin Al-Jazaery
    QuranRiwaya.qalun: 270, // Al-Husary (Qalun)
  };
  SurahTimingTable? activeTimingTable;

  QuranRiwaya get riwaya => QuranRiwayaX.fromEditionId(activeEditionId);
  /// True for BOTH Warsh and Qalun because they share Madani II (6,214 verses) numbering!
  bool get isWarsh => riwaya.usesMadani2;
  ReciterInfo get activeReciter =>
      resolveReciterForRiwaya(riwaya, preferredReadId: selectedReciters[riwaya]);
  List<ReciterInfo> get availableReciters => recitersForRiwaya(riwaya);

  AudioResolution get audioResolution => audioResolutionFor(activeSurah.surahNumber);
  AudioResolution audioResolutionFor(int surahNumber) => AudioResolution(
        available: true,
        edition: AudioEdition(
          audioEditionId: 'mp3quran-${activeReciter.readId}',
          reciterNameAr: activeReciter.nameAr,
          editionId: activeEditionId,
          baseUrl: activeReciter.serverUrl,
          boundaryAuditOk: true,
        ),
        reasonAr: 'تلاوة متصلة ومزامنة بالثانية (${activeReciter.nameAr})',
      );

  int? ayahAtPositionMs(int ms) => activeTimingTable?.ayahAtPositionMs(ms);

  static String packKey(String audioEditionId, int surahNumber) => '$audioEditionId:$surahNumber';

  static String progressKey(String editionId, int surahNumber, String branchId) =>
      '$editionId:$surahNumber:$branchId';

  static String scheduleKey(int surahNumber, String branchId) => '$surahNumber:$branchId';

  FsrsCardState _starterCard(DateTime now) => FsrsCardState(
        targetId: scheduleKey(78, 'naba-1'),
        surahNumber: 78,
        branchId: 'naba-1',
        titleAr: 'سورة النبأ • التساؤل والإنذار',
        stability: 0,
        difficulty: 5.0,
        reps: 0,
        lapses: 0,
        state: 'new',
        dueAt: now,
      );

  List<FsrsCardState> get dueBranches {
    final now = _clock();
    final items = schedules.values.where((c) => !c.dueAt.isAfter(now)).toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    return items;
  }

  List<FsrsCardState> get upcomingBranches {
    final now = _clock();
    final items = schedules.values.where((c) => c.dueAt.isAfter(now)).toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    return items;
  }

  List<SectionProgress> get activeEditionProgressList {
    final items = progress.values.where((p) => p.editionId == activeEditionId).toList()
      ..sort((a, b) => b.lastPracticedAt.compareTo(a.lastPracticedAt));
    return items;
  }

  SectionProgress? branchProgressFor(int surahNumber, String branchId) =>
      progress[progressKey(activeEditionId, surahNumber, branchId)];

  Map<String, SectionProgress> get activeSurahBranchProgress {
    final map = <String, SectionProgress>{};
    for (final b in activeSurah.branches) {
      final item = branchProgressFor(activeSurah.surahNumber, b.branchId);
      if (item != null) map[b.branchId] = item;
    }
    return map;
  }

  int completedBranchCount(SurahTreeSpec spec) {
    var count = 0;
    for (final b in spec.branches) {
      final st = branchProgressFor(spec.surahNumber, b.branchId)?.status;
      if (st == MasteryStatus.memorizedSelfAssessed ||
          st == MasteryStatus.recentlyRevised ||
          st == MasteryStatus.stronglyRetained) {
        count++;
      }
    }
    return count;
  }

  int daysUntilDue(FsrsCardState card) {
    final diff = card.dueAt.difference(_clock());
    if (diff.isNegative) return 0;
    return (diff.inHours / 24.0).ceil();
  }

  void _persistSetting(String key, String value) {
    unawaited(_storageService.saveSetting(key, value).catchError((_) {}));
  }

  SurahTreeSpec get lastSurah => surahTrees.firstWhere(
        (s) => s.surahNumber == lastSurahNumber,
        orElse: () => surahTrees.first,
      );

  TreeBranch? get lastBranch {
    if (lastBranchId == null) return null;
    for (final b in lastSurah.branches) {
      if (b.branchId == lastBranchId) return b;
    }
    return null;
  }

  double surahProgressFraction(SurahTreeSpec spec) {
    if (spec.branches.isEmpty) return 0;
    return (completedBranchCount(spec) / spec.branches.length).clamp(0.0, 1.0);
  }

  void continueLastBranch() {
    openSurah(lastSurah, focusBranch: lastBranch?.branchId);
  }

  void _recordLastPosition(int surahNumber, String? branchId) {
    lastSurahNumber = surahNumber;
    _persistSetting('lastSurahNumber', surahNumber.toString());
    if (branchId != null) {
      lastBranchId = branchId;
      _persistSetting('lastBranchId', branchId);
    }
  }

  void _persistCurrentSettings() {
    _persistSetting('onboardingDone', onboardingDone.toString());
    _persistSetting('activeEditionId', activeEditionId);
    _persistSetting('complexity', complexity.name);
    _persistSetting('isDark', isDark.toString());
    _persistSetting('numeralStyle', numeralStyle.name);
    _persistSetting('iconStyle', iconStyle.name);
    _persistSetting('defaultTafsir', defaultTafsir.name);
    _persistSetting('fontScale', fontScale.toStringAsFixed(2));
    _persistSetting('playbackRate', playbackRate.toStringAsFixed(2));
    _persistSetting('repeatCount', repeatCount.toString());
    _persistSetting('lastSurahNumber', lastSurahNumber.toString());
      if (lastBranchId != null) _persistSetting('lastBranchId', lastBranchId!);
    _persistSetting('reviewRemindersEnabled', reviewRemindersEnabled.toString());
  }

  Future<void> init() async {
    try {
      final savedSettings = await _storageService.loadAllSettings();
      onboardingDone = savedSettings['onboardingDone'] == 'true';
      final savedEdition = savedSettings['activeEditionId'];
      if (savedEdition == kHafsEditionId ||
          savedEdition == kWarshEditionId ||
          savedEdition == kQalunEditionId) {
        activeEditionId = savedEdition!;
      }
      for (final r in QuranRiwaya.values) {
        final savedReciter = int.tryParse(savedSettings['reciter_${r.name}'] ?? '');
        if (savedReciter != null) selectedReciters[r] = savedReciter;
      }
      final savedComplexity = savedSettings['complexity'];
      if (savedComplexity != null) {
        complexity = ComplexityLevel.values.firstWhere(
          (c) => c.name == savedComplexity,
          orElse: () => ComplexityLevel.standard,
        );
      }
      isDark = savedSettings['isDark'] == 'true';
      final savedNumeral = savedSettings['numeralStyle'];
      if (savedNumeral != null) {
        numeralStyle = NumeralStyle.values.firstWhere(
          (n) => n.name == savedNumeral,
          orElse: () => NumeralStyle.western,
        );
      }
      AtlasDigits.style = numeralStyle;
      iconStyle = AyahIconStyle.fromName(savedSettings['iconStyle']);
      AtlasIconStyle.current = iconStyle;
      final savedTafsir = savedSettings['defaultTafsir'];
      if (savedTafsir != null) {
        defaultTafsir = TafsirSource.values.firstWhere(
          (t) => t.name == savedTafsir,
          orElse: () => TafsirSource.mukhtasar,
        );
      }
      final parsedScale = double.tryParse(savedSettings['fontScale'] ?? '');
      if (parsedScale != null) fontScale = parsedScale.clamp(0.84, 1.24);
      final parsedRate = double.tryParse(savedSettings['playbackRate'] ?? '');
      if (parsedRate != null && (parsedRate == 0.75 || parsedRate == 1.0 || parsedRate == 1.25)) {
        playbackRate = parsedRate;
      }
      final parsedRepeat = int.tryParse(savedSettings['repeatCount'] ?? '');
      if (parsedRepeat != null && parsedRepeat >= 1 && parsedRepeat <= 5) {
        repeatCount = parsedRepeat;
      }
      final savedLastSurah = int.tryParse(savedSettings['lastSurahNumber'] ?? '');
      if (savedLastSurah != null) lastSurahNumber = savedLastSurah;
      final savedLastBranch = savedSettings['lastBranchId'];
      if (savedLastBranch != null && savedLastBranch.isNotEmpty) {
        lastBranchId = savedLastBranch;
      }
      if (savedSettings.containsKey('reviewRemindersEnabled')) {
        reviewRemindersEnabled = savedSettings['reviewRemindersEnabled'] == 'true';
      }
      _welcomeNotifShown = savedSettings['welcomeNotificationShown'] == 'true';

      progress
        ..clear()
        ..addAll(await _storageService.loadAllProgress());
      schedules
        ..clear()
        ..addAll(await _storageService.loadAllSchedules());
      readingPositions
        ..clear()
        ..addAll(await _storageService.loadAllReadingPositions());
      bookmarks
        ..clear()
        ..addAll(await _storageService.loadAllBookmarks());
      quizResults
        ..clear()
        ..addAll(await _storageService.loadAllQuizResults());
      favoriteReciters
        ..clear()
        ..addAll(await _storageService.loadFavoriteReciters());
    } catch (_) {
      // Keep safe in-memory defaults if local storage is temporarily unavailable.
    }

    if (schedules.isEmpty) {
      final starter = _starterCard(_clock());
      schedules[starter.targetId] = starter;
    }

    if (_treePackService != null) {
      try {
        final idx = await _treePackService.loadIndexEntries();
        if (idx.isNotEmpty) {
          availableTreeSurahs = idx.keys.toSet();
        }
        // Lazy-load ONLY the active Surah on startup (eliminates 114-file startup stall!).
        final initialSpec = await _treePackService.loadSurahTree(lastSurahNumber) ??
            await _treePackService.loadSurahTree(activeSurah.surahNumber);
        if (initialSpec != null) {
          _upsertTreeSpec(initialSpec);
          activeSurah = initialSpec;
        }
      } catch (_) {
        // Safe fallback to built-in declarative definitions if pack missing/invalid.
      }
    }

    initialized = true;
    await loadActiveSurah();
    unawaited(_loadCatalog());
    unawaited(_refreshSearchIndex());
    unawaited(refreshAudioPackStatuses());
    ReviewNotificationService.instance.onMediaAction = _handleMediaNotificationAction;
    if (!_welcomeNotifShown) {
      _welcomeNotifShown = true;
      _persistSetting('welcomeNotificationShown', 'true');
      unawaited(() async {
        final ayah = await _shortCanonicalAyahForSurah(activeSurah.surahNumber);
        await ReviewNotificationService.instance.showWelcomeLowNotification(
          motivationalAyah: ayah,
        );
      }());
    }
    if (reviewRemindersEnabled) {
      unawaited(syncReviewNotifications());
    }
  }

  Future<String?> _shortCanonicalAyahForSurah(int surahNumber) async {
    try {
      final list = await _canonicalService.loadSurahVerses(activeEditionId, surahNumber);
      if (list.isEmpty) return null;
      // Pick the first concise verse (<= 14 words) or fall back to verse 1 cleanly trimmed.
      for (final v in list) {
        final clean = stripTrailingMarkerForDisplay(v.textUthmani).trim();
        if (clean.split(RegExp(r'\s+')).length <= 14) return clean;
      }
      final first = stripTrailingMarkerForDisplay(list.first.textUthmani).trim();
      final words = first.split(RegExp(r'\s+'));
      return words.length <= 12 ? first : '${words.take(12).join(' ')} …';
    } catch (_) {
      return null;
    }
  }

  String _surahNameForNotif(int surahNumber) => surahNameForNumber(surahNumber);

  String surahNameForNumber(int surahNumber) =>
      surahCatalog
          .where((e) => e.surahNumber == surahNumber)
          .map((e) => e.nameAr)
          .firstOrNull ??
      surahTrees
          .where((s) => s.surahNumber == surahNumber)
          .map((s) => s.nameAr)
          .firstOrNull ??
      'سورة ${formatNum(surahNumber, style: numeralStyle)}';

  Future<void> syncReviewNotifications() async {
    await ReviewNotificationService.instance.syncSchedules(
      allCards: schedules.values.toList(),
      enabled: reviewRemindersEnabled,
      now: _clock(),
      surahNameLookup: _surahNameForNotif,
      shortAyahLookup: _shortCanonicalAyahForSurah,
    );
  }

  Future<bool> setReviewRemindersEnabled(bool enabled) async {
    var allowed = true;
    if (enabled) {
      allowed = await ReviewNotificationService.instance.requestPermission();
    }
    reviewRemindersEnabled = enabled;
    _persistSetting('reviewRemindersEnabled', enabled.toString());
    notifyListeners();
    await syncReviewNotifications();
    return allowed;
  }

  Future<void> sendTestReviewNotification() async {
    await ReviewNotificationService.instance.requestPermission();
    final hasStarted = schedules.isNotEmpty;
    final ayah = hasStarted ? await _shortCanonicalAyahForSurah(activeSurah.surahNumber) : null;
    await ReviewNotificationService.instance.showTestNotification(
      surahNameAr: hasStarted ? activeSurah.nameAr : null,
      shortAyah: ayah,
      hasStarted: hasStarted,
    );
  }

  void _upsertTreeSpec(SurahTreeSpec spec) {
    final idx = surahTrees.indexWhere((s) => s.surahNumber == spec.surahNumber);
    if (idx >= 0) {
      final copy = List<SurahTreeSpec>.of(surahTrees);
      copy[idx] = spec;
      surahTrees = copy;
    } else {
      surahTrees = [...surahTrees, spec]..sort((a, b) => a.surahNumber.compareTo(b.surahNumber));
    }
  }

  Future<void> _ensureAllTreesLoaded() async {
    if (_allTreesWarmed || _treePackService == null) return;
    _allTreesWarmed = true;
    try {
      final all = await _treePackService.loadSurahTrees();
      if (all.isNotEmpty) {
        surahTrees = all;
        availableTreeSurahs = {for (final s in all) s.surahNumber};
        notifyListeners();
      }
    } catch (_) {
      _allTreesWarmed = false;
    }
  }

  Future<void> _loadCatalog() async {
    try {
      surahCatalog = await _canonicalService.loadSurahCatalog();
      notifyListeners();
    } catch (_) {}
  }

  SurahTreeSpec? treeForSurah(int surahNumber) {
    final cached = _treePackService?.getCached(surahNumber);
    if (cached != null) return cached;
    for (final s in surahTrees) {
      if (s.surahNumber == surahNumber) return s;
    }
    return null;
  }

  bool hasTreeMap(int surahNumber) =>
      availableTreeSurahs.contains(surahNumber) || treeForSurah(surahNumber) != null;

  void setJuzFilter(int? juz) {
    selectedJuzFilter = juz;
    notifyListeners();
  }

  void setTreeOnlyFilter(bool enabled) {
    treeOnlyFilter = enabled;
    notifyListeners();
  }

  Future<List<CanonicalVerse>> loadCanonicalSurahReadOnly(int surahNumber) =>
      _canonicalService.loadSurahVerses(activeEditionId, surahNumber);

  Future<SurahTreeSpec?> loadSurahTreeReadOnly(int surahNumber) async {
    final cached = treeForSurah(surahNumber);
    if (cached != null) return cached;
    return _treePackService?.loadSurahTree(surahNumber);
  }

  List<SurahCatalogEntry> get filteredCatalogSurahs {
    final q = normalizeArabicForSearch(searchQuery);
    final base = surahCatalog.isNotEmpty
        ? surahCatalog
        : [
            for (final s in surahTrees)
              SurahCatalogEntry(
                surahNumber: s.surahNumber,
                nameAr: s.nameAr,
                nameEn: '',
                revelationPlace: 'makki',
                hafsCount: s.hafsCount,
                warshCount: s.warshCount,
                juzStart: 30,
                pageStart: 582,
              ),
          ];
    return base.where((e) {
      if (treeOnlyFilter && !hasTreeMap(e.surahNumber)) return false;
      if (selectedJuzFilter != null && e.juzStart != selectedJuzFilter) return false;
      if (q.isEmpty) return true;
      return normalizeArabicForSearch(e.nameAr).contains(q) ||
          e.nameEn.toLowerCase().contains(q.toLowerCase()) ||
          e.surahNumber.toString() == q;
    }).toList();
  }

  Future<void> _refreshSearchIndex() async {
    try {
      if (surahCatalog.isEmpty) {
        editionSearchIndex = await _canonicalService.loadAllEditionVerses(activeEditionId);
      } else if (searchQuery.trim().length >= 2) {
        await runFullQuranSearch(searchQuery);
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> runFullQuranSearch(String query) async {
    final q = normalizeArabicForSearch(query);
    if (q.length < 2) {
      remoteSearchVerses = [];
      notifyListeners();
      return;
    }
    try {
      remoteSearchVerses = await _canonicalService.searchVerses(activeEditionId, q, limit: 35);
      notifyListeners();
    } catch (_) {}
  }

  void setSearchQuery(String query) {
    if (searchQuery == query) return;
    searchQuery = query;
    notifyListeners();
    if (query.trim().isNotEmpty && !_allTreesWarmed) {
      unawaited(_ensureAllTreesLoaded());
    }
    if (surahCatalog.isNotEmpty) {
      unawaited(runFullQuranSearch(query));
    }
  }

  List<SurahTreeSpec> get matchingSurahs {
    final q = normalizeArabicForSearch(searchQuery);
    if (q.isEmpty) return surahTrees;
    return surahTrees.where((s) {
      return normalizeArabicForSearch(s.nameAr).contains(q) ||
          normalizeArabicForSearch(s.subtitleAr).contains(q) ||
          normalizeArabicForSearch(s.centralThemeAr).contains(q) ||
          s.surahNumber.toString() == q;
    }).toList();
  }

  List<BranchSearchHit> get matchingBranches {
    final q = normalizeArabicForSearch(searchQuery);
    if (q.isEmpty) return const [];
    final out = <BranchSearchHit>[];
    for (final s in surahTrees) {
      for (final b in s.branches) {
        if (normalizeArabicForSearch(b.titleAr).contains(q) ||
            normalizeArabicForSearch(b.hintAr).contains(q)) {
          out.add(BranchSearchHit(surah: s, branch: b));
        }
      }
    }
    return out;
  }

  List<VerseSearchHit> get matchingVerses {
    final q = normalizeArabicForSearch(searchQuery);
    if (q.length < 2) return const [];
    final out = <VerseSearchHit>[];
    for (final v in editionSearchIndex) {
      final norm = normalizeArabicForSearch(v.searchNormalized.isNotEmpty ? v.searchNormalized : v.textUthmani);
      if (norm.contains(q)) {
        final su = surahTrees.firstWhere(
          (s) => s.surahNumber == v.surahNumber,
          orElse: () => surahTrees.first,
        );
        final branch = su.branches.firstWhere(
          (b) {
            final r = isWarsh ? b.warshRange : b.hafsRange;
            return v.verseNumber >= r.$1 && v.verseNumber <= r.$2;
          },
          orElse: () => su.branches.first,
        );
        out.add(VerseSearchHit(surah: su, branch: branch, verse: v));
        if (out.length >= 25) break;
      }
    }
    return out;
  }

  bool isSurahDownloaded(int surahNumber) {
    final key = packKey('mp3quran-${activeReciter.readId}', surahNumber);
    return audioPacks[key]?.isComplete == true;
  }

  int get downloadedSurahCount {
    final prefix = 'mp3quran-${activeReciter.readId}:';
    return audioPacks.entries.where((e) => e.key.startsWith(prefix) && e.value.isComplete).length;
  }

  int get downloadedTotalBytes {
    final prefix = 'mp3quran-${activeReciter.readId}:';
    return audioPacks.entries
        .where((e) => e.key.startsWith(prefix) && e.value.isComplete)
        .fold<int>(0, (sum, e) => sum + e.value.bytes);
  }

  Future<void> refreshAudioPackStatuses() async {
    final cache = _cacheService;
    if (cache == null) return;
    try {
      final edId = 'mp3quran-${activeReciter.readId}';
      audioPacks.removeWhere((k, _) => k.startsWith('$edId:'));
      for (var sNum = 1; sNum <= 114; sNum++) {
        final file = await cache.getCachedSurahFile(activeReciter.readId, sNum);
        if (file != null) {
          final bytes = await file.length();
          audioPacks[packKey(edId, sNum)] = AudioPackStatus(
            audioEditionId: edId,
            surahNumber: sNum,
            cachedCount: 1,
            totalVerses: 1,
            bytes: bytes,
          );
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> downloadSurahByNumber(int surahNumber, {String? nameAr}) async {
    final cache = _cacheService;
    if (cache == null) return;
    if (downloadingPackKey != null) return;

    final reciter = activeReciter;
    final edId = 'mp3quran-${reciter.readId}';
    final key = packKey(edId, surahNumber);
    final label = nameAr ??
        surahCatalog.where((e) => e.surahNumber == surahNumber).map((e) => e.nameAr).firstOrNull ??
        'سورة ${formatNum(surahNumber, style: numeralStyle)}';

    downloadingPackKey = key;
    downloadDone = 0;
    downloadTotal = 1;
    _cancelDownload = false;
    notifyListeners();

    try {
      final file = await cache.downloadFullSurahMp3(
        reciter: reciter,
        surahNumber: surahNumber,
        isCancelled: () => _cancelDownload,
        onProgress: (received, total) {
          downloadDone = received;
          downloadTotal = total > 0 ? total : received + 1;
          notifyListeners();
        },
      );
      if (_cancelDownload) {
        snackMessage = 'تم إيقاف تحميل $label.';
      } else {
        final bytes = await file.length();
        audioPacks[key] = AudioPackStatus(
          audioEditionId: edId,
          surahNumber: surahNumber,
          cachedCount: 1,
          totalVerses: 1,
          bytes: bytes,
        );
        // Also pre-cache millisecond ayah timing for offline scrubbing/sync!
        final cat = surahCatalog.where((e) => e.surahNumber == surahNumber).firstOrNull;
        final expected = cat?.verseCountFor(riwaya) ?? (isWarsh ? activeSurah.warshCount : activeSurah.hafsCount);
        unawaited(
          _audioService.preloadTiming(
            readId: reciter.readId,
            surahNumber: surahNumber,
            expectedVerseCount: expected,
          ),
        );
        snackMessage = 'اكتمل تحميل $label للاستماع بدون إنترنت!';
      }
    } catch (_) {
      snackMessage = _cancelDownload
          ? 'تم إيقاف تحميل $label.'
          : 'تعذّر تحميل $label (تحقق من الاتصال بالإنترنت).';
    } finally {
      downloadingPackKey = null;
      downloadDone = 0;
      downloadTotal = 0;
      notifyListeners();
    }
  }

  Future<void> downloadSurahAudio(SurahTreeSpec spec) =>
      downloadSurahByNumber(spec.surahNumber, nameAr: spec.nameAr);

  void cancelAudioDownload() {
    _cancelDownload = true;
    notifyListeners();
  }

  Future<void> deleteSurahAudioByNumber(int surahNumber, {String? nameAr}) async {
    final cache = _cacheService;
    if (cache == null) return;
    final reciter = activeReciter;
    final edId = 'mp3quran-${reciter.readId}';
    await cache.deleteFullSurahMp3(reciter.readId, surahNumber);
    audioPacks.remove(packKey(edId, surahNumber));
    final label = nameAr ??
        surahCatalog.where((e) => e.surahNumber == surahNumber).map((e) => e.nameAr).firstOrNull ??
        'سورة ${formatNum(surahNumber, style: numeralStyle)}';
    snackMessage = 'تم حذف التلاوة المحلية لـ $label.';
    notifyListeners();
  }

  Future<void> deleteSurahAudio(SurahTreeSpec spec) =>
      deleteSurahAudioByNumber(spec.surahNumber, nameAr: spec.nameAr);

  Future<void> loadActiveSurah() async {
    final sw = Stopwatch()..start();
    loadingVerses = true;
    loadError = null;
    revealedVerses.clear();
    revealedClozeWords.clear();
    notifyListeners();
    try {
      verses = await _canonicalService.loadSurahVerses(activeEditionId, activeSurah.surahNumber);
    } catch (e) {
      loadError = 'تعذّر قراءة حزمة الآيات المحلية: $e';
      verses = [];
    } finally {
      sw.stop();
      lastSurahOpenMs = sw.elapsedMilliseconds;
      loadingVerses = false;
      notifyListeners();
    }
  }

  void setReciter(int readId) {
    final valid = recitersForRiwaya(riwaya).any((r) => r.readId == readId);
    if (!valid || selectedReciters[riwaya] == readId) return;
    stopAudio();
    selectedReciters[riwaya] = readId;
    _persistSetting('reciter_${riwaya.name}', readId.toString());
    notifyListeners();
  }

  void setEdition(String editionId) {
    if (activeEditionId == editionId) return;
    stopAudio();
    activeEditionId = editionId;
    _persistSetting('activeEditionId', activeEditionId);
    loadActiveSurah();
    unawaited(_refreshSearchIndex());
    unawaited(refreshAudioPackStatuses());
    if (reviewRemindersEnabled) {
      unawaited(syncReviewNotifications());
    }
  }

  void setRiwaya(QuranRiwaya next) => setEdition(next.editionId);

  void setComplexity(ComplexityLevel level) {
    complexity = level;
    _persistSetting('complexity', complexity.name);
    notifyListeners();
  }

  void setNumeralStyle(NumeralStyle style) {
    if (numeralStyle == style) return;
    numeralStyle = style;
    AtlasDigits.style = style;
    _persistSetting('numeralStyle', style.name);
    notifyListeners();
  }

  void setIconStyle(AyahIconStyle style) {
    if (iconStyle == style) return;
    iconStyle = style;
    AtlasIconStyle.current = style;
    _persistSetting('iconStyle', style.name);
    notifyListeners();
  }

  void setDefaultTafsir(TafsirSource source) {
    if (defaultTafsir == source) return;
    defaultTafsir = source;
    _persistSetting('defaultTafsir', source.name);
    notifyListeners();
  }

  String fmt(Object value) => formatNum(value, style: numeralStyle);

  void finishOnboarding() {
    onboardingDone = true;
    _persistSetting('onboardingDone', 'true');
    notifyListeners();
  }

  void toggleTheme() {
    isDark = !isDark;
    _persistSetting('isDark', isDark.toString());
    notifyListeners();
  }

  void toggleParentalLock() {
    parentalUnlocked = !parentalUnlocked;
    notifyListeners();
  }

  Future<SurahTreeSpec?> ensureTreeLoaded(int surahNumber) async {
    final existing = treeForSurah(surahNumber);
    if (existing != null) return existing;
    if (_treePackService == null) return null;
    final loaded = await _treePackService.loadSurahTree(surahNumber);
    if (loaded != null) _upsertTreeSpec(loaded);
    return loaded;
  }

  void setTab(int idx) {
    flushReadingPosition();
    stopAudio();
    inMap = false;
    focusBranchId = null;
    tabIndex = idx;
    notifyListeners();
  }

  /// Opens a Surah lazily by number — loads ONLY that single Surah JSON pack on demand (< 5ms).
  Future<bool> openSurahByNumber(
    int surahNumber, {
    MapViewMode mode = MapViewMode.tree,
    TreeHideMode initialHideMode = TreeHideMode.full,
    String? focusBranch,
    int? focusVerse,
  }) async {
    SurahTreeSpec? spec = treeForSurah(surahNumber);
    if (spec == null && _treePackService != null) {
      spec = await _treePackService.loadSurahTree(surahNumber);
      if (spec != null) _upsertTreeSpec(spec);
    }
    if (spec == null) return false;
    String? targetBranch = focusBranch;
    if (targetBranch == null && focusVerse != null) {
      for (final b in spec.branches) {
        final r = isWarsh ? b.warshRange : b.hafsRange;
        if (focusVerse >= r.$1 && focusVerse <= r.$2) {
          targetBranch = b.branchId;
          break;
        }
      }
    }
    openSurah(
      spec,
      mode: mode,
      initialHideMode: initialHideMode,
      focusBranch: targetBranch,
    );
    return true;
  }

  void openSurah(
    SurahTreeSpec spec, {
    MapViewMode mode = MapViewMode.tree,
    TreeHideMode initialHideMode = TreeHideMode.full,
    String? focusBranch,
  }) {
    stopAudio();
    _upsertTreeSpec(spec);
    activeSurah = spec;
    viewMode = mode;
    hideMode = initialHideMode;
    focusBranchId = focusBranch;
    revealedVerses.clear();
    revealedClozeWords.clear();
    peekCount = 0;
    inMap = true;
    _recordLastPosition(spec.surahNumber, focusBranch ?? spec.branches.first.branchId);
    loadActiveSurah();
  }

  void startDueBranchReview(FsrsCardState card) {
    final cached = treeForSurah(card.surahNumber);
    if (cached != null) {
      openSurah(
        cached,
        mode: MapViewMode.tree,
        initialHideMode: TreeHideMode.hidden,
        focusBranch: card.branchId,
      );
    } else {
      unawaited(
        openSurahByNumber(
          card.surahNumber,
          mode: MapViewMode.tree,
          initialHideMode: TreeHideMode.hidden,
          focusBranch: card.branchId,
        ),
      );
    }
  }

  void closeMap() {
    flushReadingPosition();
    stopAudio();
    inMap = false;
    focusBranchId = null;
    notifyListeners();
  }

  void setViewMode(MapViewMode mode) {
    viewMode = mode;
    notifyListeners();
  }

  void setHideMode(TreeHideMode mode) {
    hideMode = mode;
    revealedVerses.clear();
    revealedClozeWords.clear();
    if (mode == TreeHideMode.hidden) peekCount += 1;
    notifyListeners();
  }

  void revealClozeWord(int verseNum, int blankIndex) {
    final set = revealedClozeWords.putIfAbsent(verseNum, () => <int>{});
    if (set.add(blankIndex)) {
      peekCount += 1;
      notifyListeners();
    }
  }

  void peekVerse(int verseNum) {
    revealedVerses.add(verseNum);
    peekCount += 1;
    notifyListeners();
  }

  void setFontScale(double scale) {
    fontScale = scale.clamp(0.84, 1.24);
    _persistSetting('fontScale', fontScale.toStringAsFixed(2));
    notifyListeners();
  }

  void cyclePlaybackRate() {
    const steps = [0.75, 0.9, 1.0, 1.15, 1.25, 1.5];
    final idx = steps.indexWhere((s) => (s - playbackRate).abs() < 0.03);
    playbackRate = steps[(idx + 1) % steps.length];
    _persistSetting('playbackRate', playbackRate.toStringAsFixed(2));
    unawaited(_audioService.setPlaybackRateLive(playbackRate));
    notifyListeners();
  }

  void setPlaybackRate(double rate) {
    playbackRate = rate;
    _persistSetting('playbackRate', playbackRate.toStringAsFixed(2));
    unawaited(_audioService.setPlaybackRateLive(playbackRate));
    notifyListeners();
  }

  void setSleepTimerMinutes(int? minutes) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    sleepMinutesRemaining = minutes;
    if (minutes != null && minutes > 0) {
      _sleepTimer = Timer(Duration(minutes: minutes), () {
        sleepMinutesRemaining = null;
        unawaited(stopAudio());
      });
    }
    notifyListeners();
  }

  Future<void> playAbLoop(int startVerse, int endVerse, {int repeats = 3}) async {
    abStartVerse = startVerse;
    abEndVerse = endVerse;
    repeatCount = repeats;
    await _playRange(startVerse, endVerse: endVerse);
  }

  void clearAbLoop() {
    abStartVerse = null;
    abEndVerse = null;
    notifyListeners();
  }

  void cycleRepeat() {
    const steps = [1, 3, 5, 10];
    final idx = steps.indexOf(repeatCount);
    repeatCount = steps[(idx + 1) % steps.length];
    _persistSetting('repeatCount', repeatCount.toString());
    notifyListeners();
  }

  double get audioProgressFraction {
    if (audioDuration.inMilliseconds <= 0) return 0;
    return (audioPosition.inMilliseconds / audioDuration.inMilliseconds).clamp(0.0, 1.0);
  }

  void _handleMediaNotificationAction(String actionId) {
    switch (actionId) {
      case ReviewNotificationService.mediaActionPrev:
        unawaited(skipPrevVerse());
      case ReviewNotificationService.mediaActionToggle:
        unawaited(togglePlayPause());
      case ReviewNotificationService.mediaActionNext:
        unawaited(skipNextVerse());
      case ReviewNotificationService.mediaActionStop:
        unawaited(stopAudio());
    }
  }

  void _syncMediaNotification() {
    final v = playingVerse;
    if (v == null) {
      unawaited(ReviewNotificationService.instance.cancelMediaNotification());
      return;
    }
    unawaited(
      ReviewNotificationService.instance.showMediaNotification(
        surahNameAr: playingSurahNameAr ?? activeSurah.nameAr,
        verseNumber: v,
        reciterNameAr: activeReciter.nameAr,
        isPaused: isAudioPaused,
        riwayaLabel: riwaya.fullLabelAr,
        positionMs: audioPosition.inMilliseconds,
        durationMs: audioDuration.inMilliseconds,
      ),
    );
  }

  void _handleAudioSnapshot(AudioPlaybackSnapshot snap) {
    final structuralChanged = playingVerse != snap.playingVerse ||
        isAudioPaused != snap.isPaused ||
        audioEndVerse != snap.endVerse ||
        hasWordSync != snap.hasWordSync;
    final progressChanged =
        (snap.position.inMilliseconds - audioPosition.inMilliseconds).abs() >= 180 ||
            audioDuration != snap.duration;
    playingVerse = snap.playingVerse;
    previousPlayingVerse = snap.previousVerse;
    audioEndVerse = snap.endVerse;
    audioPosition = snap.position;
    audioDuration = snap.duration;
    isAudioPaused = snap.isPaused;
    hasWordSync = snap.hasWordSync;
    if (activeWordNotifier.value != snap.activeWordNumber) {
      activeWordNotifier.value = snap.activeWordNumber;
    }
    if (activeWordSyncNotifier.value != snap.wordSync) {
      activeWordSyncNotifier.value = snap.wordSync;
    }
    if (progressChanged || structuralChanged) {
      audioProgressNotifier.value++;
    }
    if (structuralChanged) {
      _syncMediaNotification();
      notifyListeners();
    }
  }

  static const String _offlineAudioMsg =
      'لا يوجد اتصال بالإنترنت، وهذه السورة غير محمّلة للاستماع بدون إنترنت. يمكنك تحميلها من قائمة السور أو الإعدادات.';

  /// Checks fast whether playback can start: always true when cached locally
  /// or running in headless/mock tests; otherwise checks DNS reachability.
  Future<bool> _canPlayAudio(int surahNumber) async {
    final cache = _cacheService;
    if (cache == null) return true;
    if (isSurahDownloaded(surahNumber)) return true;
    try {
      final cached = await cache.getCachedSurahFile(activeReciter.readId, surahNumber);
      if (cached != null) return true;
    } catch (_) {}
    try {
      final res = await InternetAddress.lookup('cdn.mp3quran.net')
          .timeout(const Duration(seconds: 2));
      return res.isNotEmpty && res.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> playSurah({int fromVerse = 1}) async {
    final total = isWarsh ? activeSurah.warshCount : activeSurah.hafsCount;
    final start = fromVerse.clamp(1, total);
    if (!await _canPlayAudio(activeSurah.surahNumber)) {
      playingVerse = null;
      isAudioPaused = false;
      snackMessage = _offlineAudioMsg;
      notifyListeners();
      return false;
    }
    playingSurahNumber = activeSurah.surahNumber;
    playingSurahNameAr = activeSurah.nameAr;
    try {
      activeTimingTable = await _audioService.playContinuousSurah(
        reciter: activeReciter,
        surahNumber: activeSurah.surahNumber,
        startVerse: start,
        expectedVerseCount: total,
        repeatCount: repeatCount,
        playbackRate: playbackRate,
        verses: verses,
        onStateChange: (v) {
          playingVerse = v;
          notifyListeners();
        },
        onSnapshot: _handleAudioSnapshot,
      );
      return true;
    } catch (_) {
      playingVerse = null;
      snackMessage = _offlineAudioMsg;
      notifyListeners();
      return false;
    }
  }

  Future<void> togglePlayPause() async {
    if (playingVerse == null) {
      await playSurah();
      return;
    }
    if (isAudioPaused) {
      await _audioService.resume();
    } else {
      await _audioService.pause();
    }
  }

  Future<void> skipNextVerse() async {
    final current = playingVerse;
    if (current == null) return;
    final total = isWarsh ? activeSurah.warshCount : activeSurah.hafsCount;
    final end = audioEndVerse ?? total;
    if (current < end) {
      final span = activeTimingTable?.spanForAyah(current + 1);
      if (span != null) {
        await seekAudio(Duration(milliseconds: span.startMs));
      } else {
        await _playRange(current + 1, endVerse: audioEndVerse);
      }
    } else {
      await stopAudio();
    }
  }

  Future<void> skipPrevVerse() async {
    final current = playingVerse;
    if (current == null) return;
    if (current > 1) {
      final span = activeTimingTable?.spanForAyah(current - 1);
      if (span != null) {
        await seekAudio(Duration(milliseconds: span.startMs));
      } else {
        await _playRange(current - 1, endVerse: audioEndVerse);
      }
    }
  }

  Future<void> seekAudio(Duration position) async {
    await _audioService.seek(position);
    final matched = activeTimingTable?.ayahAtPositionMs(position.inMilliseconds);
    if (matched != null) {
      playingVerse = matched;
    }
    audioPosition = position;
    notifyListeners();
  }

  Future<void> playCatalogSurah(SurahCatalogEntry entry) async {
    if (!await _canPlayAudio(entry.surahNumber)) {
      playingVerse = null;
      isAudioPaused = false;
      snackMessage = _offlineAudioMsg;
      notifyListeners();
      return;
    }
    final total = entry.verseCountFor(riwaya);
    playingSurahNumber = entry.surahNumber;
    playingSurahNameAr = entry.nameAr;
    try {
      activeTimingTable = await _audioService.playContinuousSurah(
        reciter: activeReciter,
        surahNumber: entry.surahNumber,
        startVerse: 1,
        expectedVerseCount: total,
        repeatCount: repeatCount,
        playbackRate: playbackRate,
        verses: entry.surahNumber == activeSurah.surahNumber ? verses : null,
        onStateChange: (v) {
          playingVerse = v;
          notifyListeners();
        },
        onSnapshot: _handleAudioSnapshot,
      );
    } catch (_) {
      playingVerse = null;
      snackMessage = _offlineAudioMsg;
      notifyListeners();
    }
  }

  Future<void> playCatalogVerse(SurahCatalogEntry entry, int verseNum) async {
    if (playingSurahNumber == entry.surahNumber && playingVerse == verseNum) {
      await stopAudio();
      return;
    }
    if (!await _canPlayAudio(entry.surahNumber)) {
      playingVerse = null;
      isAudioPaused = false;
      snackMessage = _offlineAudioMsg;
      notifyListeners();
      return;
    }
    playingSurahNumber = entry.surahNumber;
    playingSurahNameAr = entry.nameAr;
    try {
      activeTimingTable = await _audioService.playContinuousSurah(
        reciter: activeReciter,
        surahNumber: entry.surahNumber,
        startVerse: verseNum,
        endVerse: verseNum,
        expectedVerseCount: entry.verseCountFor(riwaya),
        repeatCount: repeatCount,
        playbackRate: playbackRate,
        verses: entry.surahNumber == activeSurah.surahNumber ? verses : null,
        onStateChange: (v) {
          playingVerse = v;
          notifyListeners();
        },
        onSnapshot: _handleAudioSnapshot,
      );
    } catch (_) {
      playingVerse = null;
      snackMessage = _offlineAudioMsg;
      notifyListeners();
    }
  }

  Future<void> _playRange(int startVerse, {int? endVerse}) async {
    if (!await _canPlayAudio(activeSurah.surahNumber)) {
      playingVerse = null;
      isAudioPaused = false;
      snackMessage = _offlineAudioMsg;
      notifyListeners();
      return;
    }
    final total = isWarsh ? activeSurah.warshCount : activeSurah.hafsCount;
    playingSurahNumber = activeSurah.surahNumber;
    playingSurahNameAr = activeSurah.nameAr;
    try {
      activeTimingTable = await _audioService.playContinuousSurah(
        reciter: activeReciter,
        surahNumber: activeSurah.surahNumber,
        startVerse: startVerse,
        endVerse: endVerse,
        expectedVerseCount: total,
        repeatCount: repeatCount,
        playbackRate: playbackRate,
        verses: verses,
        onStateChange: (v) {
          playingVerse = v;
          notifyListeners();
        },
        onSnapshot: _handleAudioSnapshot,
      );
    } catch (_) {
      playingVerse = null;
      snackMessage = _offlineAudioMsg;
      notifyListeners();
    }
  }

  Future<void> playBranch(TreeBranch branch) async {
    final range = isWarsh ? branch.warshRange : branch.hafsRange;
    await _playRange(range.$1, endVerse: range.$2);
  }

  Future<void> playVerse(int verseNum) async {
    if (playingVerse == verseNum) {
      await stopAudio();
      return;
    }
    await _playRange(verseNum);
  }

  Future<void> stopAudio() async {
    await _audioService.stop(onStateChange: (v) {
      playingVerse = v;
    });
    previousPlayingVerse = null;
    playingSurahNumber = null;
    playingSurahNameAr = null;
    audioEndVerse = null;
    audioPosition = Duration.zero;
    audioDuration = Duration.zero;
    isAudioPaused = false;
    hasWordSync = false;
    activeWordNotifier.value = null;
    activeWordSyncNotifier.value = null;
    audioProgressNotifier.value++;
    _syncMediaNotification();
    notifyListeners();
  }

  FsrsCardState fsrsCardForBranch(TreeBranch branch) {
    final surahNum = activeSurah.surahNumber;
    final schedId = scheduleKey(surahNum, branch.branchId);
    final now = _clock();
    return schedules[schedId] ??
        FsrsCardState(
          targetId: schedId,
          surahNumber: surahNum,
          branchId: branch.branchId,
          titleAr: '${activeSurah.nameAr} • ${branch.titleAr}',
          stability: 0,
          difficulty: 5.0,
          reps: 0,
          lapses: 0,
          state: 'new',
          dueAt: now,
        );
  }

  Future<void> rateBranchRecall(
    TreeBranch branch,
    RecallRating rating, {
    double? objectiveAccuracy,
    int? sessionHintsUsed,
  }) async {
    final now = _clock();
    final surahNum = activeSurah.surahNumber;
    final fullTitle = '${activeSurah.nameAr} • ${branch.titleAr}';
    final pKey = progressKey(activeEditionId, surahNum, branch.branchId);
    final accuracy = (objectiveAccuracy ?? (1.0 - peekCount * 0.1)).clamp(0.25, 1.0);
    final prevProg = progress[pKey];
    final attempts = (prevProg?.attempts ?? 0) + 1;
    final avg = prevProg == null
        ? accuracy
        : ((prevProg.objectiveAccuracyAvg * (attempts - 1)) + accuracy) / attempts;

    final nextProg = SectionProgress(
      surahNumber: surahNum,
      branchId: branch.branchId,
      titleAr: fullTitle,
      editionId: activeEditionId,
      status: classifyMastery(rating: rating, objectiveAccuracyAvg: avg, attempts: attempts),
      objectiveAccuracyAvg: avg,
      attempts: attempts,
      lastPracticedAt: now,
    );
    progress[pKey] = nextProg;

    final schedId = scheduleKey(surahNum, branch.branchId);
    final prevCard = fsrsCardForBranch(branch);
    final (nextCard, intervalDays) = scheduleNextFsrs(prevCard, rating, now);
    schedules[schedId] = nextCard;
    _recordLastPosition(surahNum, branch.branchId);
    final recordedPeeks = sessionHintsUsed ?? peekCount;
    peekCount = 0;
    revealedClozeWords.clear();

    try {
      await _storageService.saveProgress(nextProg);
      await _storageService.saveSchedule(nextCard);
      await _storageService.appendRecallHistory(
        surahNumber: surahNum,
        branchId: branch.branchId,
        editionId: activeEditionId,
        rating: rating,
        accuracy: accuracy,
        peekCount: recordedPeeks,
        createdAt: now,
      );
    } catch (_) {
      // Keep UI responsive even if storage write hits a transient I/O issue.
    }

    snackMessage = 'تم حفظ فرع «${branch.titleAr}» • المراجعة القادمة بعد ${formatNum(intervalDays, style: numeralStyle)} يوم';
    unawaited(syncReviewNotifications());
    notifyListeners();
  }

  /// Checks every branch/part of [spec] after the learner finishes the unified
  /// Surah Mastery Exam and schedules all parts inside `المراجعة` in one pass.
  Future<void> recordSurahMasteryExam({
    required SurahTreeSpec spec,
    required Map<String, ({int correct, int total})> partScores,
  }) async {
    final now = _clock();
    final surahNum = spec.surahNumber;
    var totalCorrect = 0;
    var totalQuestions = 0;
    int? earliestDays;

    for (final branch in spec.branches) {
      final score = partScores[branch.branchId];
      final correct = score?.correct ?? 0;
      final total = score?.total ?? 0;
      totalCorrect += correct;
      totalQuestions += total;
      final accuracy = total > 0 ? (correct / total).clamp(0.0, 1.0) : 0.75;
      final rating = accuracy >= 0.90
          ? RecallRating.easy
          : accuracy >= 0.70
              ? RecallRating.good
              : accuracy >= 0.45
                  ? RecallRating.hard
                  : RecallRating.again;

      final pKey = progressKey(activeEditionId, surahNum, branch.branchId);
      final prevProg = progress[pKey];
      final attempts = (prevProg?.attempts ?? 0) + 1;
      final avg = prevProg == null
          ? accuracy
          : ((prevProg.objectiveAccuracyAvg * (attempts - 1)) + accuracy) / attempts;

      final nextProg = SectionProgress(
        surahNumber: surahNum,
        branchId: branch.branchId,
        titleAr: '${spec.nameAr} • ${branch.titleAr}',
        editionId: activeEditionId,
        status: classifyMastery(rating: rating, objectiveAccuracyAvg: avg, attempts: attempts),
        objectiveAccuracyAvg: avg,
        attempts: attempts,
        lastPracticedAt: now,
      );
      progress[pKey] = nextProg;

      final schedId = scheduleKey(surahNum, branch.branchId);
      final prevCard = schedules[schedId] ??
          FsrsCardState(
            targetId: schedId,
            surahNumber: surahNum,
            branchId: branch.branchId,
            titleAr: '${spec.nameAr} • ${branch.titleAr}',
            stability: 1.0,
            difficulty: 5.0,
            reps: 0,
            lapses: 0,
            state: 'new',
            dueAt: now,
          );
      final (nextCard, intervalDays) = scheduleNextFsrs(prevCard, rating, now);
      schedules[schedId] = nextCard;
      if (earliestDays == null || intervalDays < earliestDays) {
        earliestDays = intervalDays;
      }

      try {
        await _storageService.saveProgress(nextProg);
        await _storageService.saveSchedule(nextCard);
        await _storageService.appendRecallHistory(
          surahNumber: surahNum,
          branchId: branch.branchId,
          editionId: activeEditionId,
          rating: rating,
          accuracy: accuracy,
          peekCount: 0,
          createdAt: now,
        );
      } catch (_) {
        // Keep UI responsive even on transient I/O errors.
      }
    }

    if (spec.branches.isNotEmpty) {
      _recordLastPosition(surahNum, spec.branches.last.branchId);
    }
    final pct = totalQuestions > 0 ? ((totalCorrect / totalQuestions) * 100).round() : 100;
    snackMessage = 'تم اعتماد اختبار ${spec.nameAr} (${formatNum(pct, style: numeralStyle)}%) • '
        'أُضيفت جميع المقاطع (${formatNum(spec.branches.length, style: numeralStyle)}) إلى المراجعة';
    unawaited(syncReviewNotifications());
    notifyListeners();
  }

  /// Records a completed on-device `تسميع` (recitation) session into `حفظي` and
  /// schedules affected Surah branches inside `المراجعة`.
  ///
  /// Returns the earliest next review interval (in days), or `null` if no verses
  /// matched any branch.
  Future<int?> recordReciteSession({
    required SurahTreeSpec spec,
    String? branchId,
    required Map<int, ({int correct, int total})> verseScores,
    int hintCount = 0,
  }) async {
    if (verseScores.isEmpty) return null;
    final now = _clock();
    final surahNum = spec.surahNumber;
    final targetBranches = branchId != null
        ? spec.branches.where((b) => b.branchId == branchId).toList()
        : spec.branches;
    if (targetBranches.isEmpty) return null;

    int? earliestDays;
    var updatedAny = false;

    for (final branch in targetBranches) {
      final range = isWarsh ? branch.warshRange : branch.hafsRange;
      var correct = 0;
      var total = 0;
      verseScores.forEach((vNum, s) {
        if (vNum >= range.$1 && vNum <= range.$2) {
          correct += s.correct;
          total += s.total;
        }
      });
      if (total == 0) continue;
      updatedAny = true;

      final accuracy = (correct / total).clamp(0.0, 1.0);
      final rating = accuracy >= 0.92 && hintCount == 0
          ? RecallRating.easy
          : accuracy >= 0.78
              ? RecallRating.good
              : accuracy >= 0.50
                  ? RecallRating.hard
                  : RecallRating.again;

      final pKey = progressKey(activeEditionId, surahNum, branch.branchId);
      final prevProg = progress[pKey];
      final attempts = (prevProg?.attempts ?? 0) + 1;
      final avg = prevProg == null
          ? accuracy
          : ((prevProg.objectiveAccuracyAvg * (attempts - 1)) + accuracy) / attempts;

      final nextProg = SectionProgress(
        surahNumber: surahNum,
        branchId: branch.branchId,
        titleAr: '${spec.nameAr} • ${branch.titleAr}',
        editionId: activeEditionId,
        status: classifyMastery(rating: rating, objectiveAccuracyAvg: avg, attempts: attempts),
        objectiveAccuracyAvg: avg,
        attempts: attempts,
        lastPracticedAt: now,
      );
      progress[pKey] = nextProg;

      final schedId = scheduleKey(surahNum, branch.branchId);
      final prevCard = schedules[schedId] ??
          FsrsCardState(
            targetId: schedId,
            surahNumber: surahNum,
            branchId: branch.branchId,
            titleAr: '${spec.nameAr} • ${branch.titleAr}',
            stability: 1.0,
            difficulty: 5.0,
            reps: 0,
            lapses: 0,
            state: 'new',
            dueAt: now,
          );
      final (nextCard, intervalDays) = scheduleNextFsrs(prevCard, rating, now);
      schedules[schedId] = nextCard;
      if (earliestDays == null || intervalDays < earliestDays) {
        earliestDays = intervalDays;
      }

      try {
        await _storageService.saveProgress(nextProg);
        await _storageService.saveSchedule(nextCard);
        await _storageService.appendRecallHistory(
          surahNumber: surahNum,
          branchId: branch.branchId,
          editionId: activeEditionId,
          rating: rating,
          accuracy: accuracy,
          peekCount: hintCount,
          createdAt: now,
        );
      } catch (_) {}
    }

    if (updatedAny) {
      _recordLastPosition(surahNum, targetBranches.last.branchId);
      unawaited(syncReviewNotifications());
      notifyListeners();
    }
    return earliestDays;
  }

  static String readingPositionKey(String editionId, int surahNumber) => '$editionId:$surahNumber';

  ReadingPosition? readingPositionFor(int surahNumber, {String? editionId}) =>
      readingPositions[readingPositionKey(editionId ?? activeEditionId, surahNumber)];

  List<BookmarkEntry> get activeEditionBookmarks =>
      bookmarks.where((b) => b.editionId == activeEditionId).toList();

  List<BookmarkEntry> bookmarksForSurah(int surahNumber) => bookmarks
      .where((b) => b.editionId == activeEditionId && b.surahNumber == surahNumber)
      .toList()
    ..sort((a, b) => a.verseNumber.compareTo(b.verseNumber));

  bool isBookmarked(int surahNumber, int verseNumber) => bookmarks.any(
        (b) =>
            b.editionId == activeEditionId &&
            b.surahNumber == surahNumber &&
            b.verseNumber == verseNumber,
      );

  ReadingPosition? _pendingPosition;

  /// Flushes any pending debounced reading position immediately to SQLite so
  /// exiting a Surah or switching tabs NEVER loses the user's exact last ayah.
  void flushReadingPosition() {
    final pos = _pendingPosition;
    if (pos == null) return;
    _positionSaveDebounce?.cancel();
    _pendingPosition = null;
    unawaited(_storageService.saveReadingPosition(pos).catchError((_) {}));
  }

  /// Updates exact last-read ayah in memory immediately and debounces SQLite writes (~300ms).
  void recordReadingPosition({
    required int surahNumber,
    required int verseNumber,
    String? branchId,
    MapViewMode? mode,
  }) {
    if (verseNumber < 1) return;
    final pos = ReadingPosition(
      editionId: activeEditionId,
      surahNumber: surahNumber,
      verseNumber: verseNumber,
      branchId: branchId,
      viewMode: mode ?? viewMode,
      updatedAt: _clock(),
    );
    readingPositions[readingPositionKey(activeEditionId, surahNumber)] = pos;
    _pendingPosition = pos;
    _recordLastPosition(surahNumber, branchId);
    _positionSaveDebounce?.cancel();
    _positionSaveDebounce = Timer(const Duration(milliseconds: 300), () {
      _pendingPosition = null;
      unawaited(_storageService.saveReadingPosition(pos).catchError((_) {}));
    });
  }

  Future<void> toggleBookmark({
    required int surahNumber,
    required int verseNumber,
    String? branchId,
    String? labelAr,
    ThematicColorKey colorKey = ThematicColorKey.deepGold,
  }) async {
    final id = '$activeEditionId:$surahNumber:$verseNumber';
    final existingIdx = bookmarks.indexWhere((b) => b.id == id);
    if (existingIdx >= 0) {
      bookmarks.removeAt(existingIdx);
      await _storageService.deleteBookmark(id).catchError((_) {});
      snackMessage = 'تمت إزالة الإشارة المرجعية (آية ${formatNum(verseNumber, style: numeralStyle)}).';
    } else {
      final entry = BookmarkEntry(
        id: id,
        editionId: activeEditionId,
        surahNumber: surahNumber,
        verseNumber: verseNumber,
        branchId: branchId,
        labelAr: labelAr,
        colorKey: colorKey,
        createdAt: _clock(),
      );
      bookmarks.insert(0, entry);
      await _storageService.saveBookmark(entry).catchError((_) {});
      snackMessage = 'تم حفظ إشارة مرجعية عند الآية ${formatNum(verseNumber, style: numeralStyle)}.';
    }
    notifyListeners();
  }

  Future<void> toggleFavoriteReciter(int readId) async {
    if (!favoriteReciters.remove(readId)) {
      favoriteReciters.add(readId);
    }
    await _storageService.setFavoriteReciters(favoriteReciters).catchError((_) {});
    notifyListeners();
  }

  /// Last 6 visited/studied Surahs sorted by real SQLite timestamps.
  List<RecentSurahEntry> get recentSurahs {
    final latestBySurah = <int, ({DateTime ts, int verse})>{};
    for (final pos in readingPositions.values) {
      if (pos.editionId != activeEditionId) continue;
      final prev = latestBySurah[pos.surahNumber];
      if (prev == null || pos.updatedAt.isAfter(prev.ts)) {
        latestBySurah[pos.surahNumber] = (ts: pos.updatedAt, verse: pos.verseNumber);
      }
    }
    for (final pr in progress.values) {
      if (pr.editionId != activeEditionId) continue;
      final prev = latestBySurah[pr.surahNumber];
      if (prev == null || pr.lastPracticedAt.isAfter(prev.ts)) {
        latestBySurah[pr.surahNumber] = (
          ts: pr.lastPracticedAt,
          verse: prev?.verse ?? 1,
        );
      }
    }
    final sorted = latestBySurah.entries.toList()
      ..sort((a, b) => b.value.ts.compareTo(a.value.ts));
    final out = <RecentSurahEntry>[];
    for (final e in sorted.take(6)) {
      final sNum = e.key;
      final spec = surahTrees.where((s) => s.surahNumber == sNum).firstOrNull;
      final cat = surahCatalog.where((c) => c.surahNumber == sNum).firstOrNull;
      final name = spec?.nameAr ?? cat?.nameAr ?? 'سورة ${formatNum(sNum)}';
      final totalV = spec != null
          ? (isWarsh ? spec.warshCount : spec.hafsCount)
          : (cat != null ? (isWarsh ? cat.warshCount : cat.hafsCount) : 0);
      out.add(
        RecentSurahEntry(
          surahNumber: sNum,
          nameAr: name,
          lastVerseNumber: e.value.verse,
          totalVerses: totalV,
          updatedAt: e.value.ts,
          progressFraction: spec != null ? surahProgressFraction(spec) : 0.0,
          doneBranches: spec != null ? completedBranchCount(spec) : 0,
          totalBranches: spec?.branches.length ?? 0,
        ),
      );
    }
    return out;
  }

  /// Real SQLite-backed Quiz Academy XP, rank, accuracy & missed verses bank.
  QuizAcademyStats get quizAcademyStats => computeQuizAcademyStats(
        quizResults.where((r) => r.editionId == activeEditionId).toList(),
      );

  /// `0..3` mastery stars for a specific Surah × Mode on the active riwaya.
  int quizStarsFor(int surahNumber, QuizMode mode) => quizStarsForSurahMode(
        quizResults,
        surahNumber: surahNumber,
        mode: mode,
        editionId: activeEditionId,
      );

  final Map<String, String> _quizSessionCache = {};

  Future<String?> loadSavedQuizSession(String key) async {
    if (_quizSessionCache.containsKey(key)) return _quizSessionCache[key];
    final all = await _storageService.loadAllSettings();
    final v = all[key];
    if (v != null && v.isNotEmpty) {
      _quizSessionCache[key] = v;
      return v;
    }
    return null;
  }

  Future<void> saveSavedQuizSession(String key, String jsonValue) async {
    _quizSessionCache[key] = jsonValue;
    await _storageService.saveSetting(key, jsonValue).catchError((_) {});
  }

  Future<void> clearSavedQuizSession(String key) async {
    _quizSessionCache.remove(key);
    await _storageService.saveSetting(key, '').catchError((_) {});
  }

  /// Preloads the compact CC0 1.0 Mutashabihat ID graph (no-op after first call).
  Future<void> ensureMutashabihatLoaded() => MutashabihatService.instance.ensureLoaded();

  Future<void> recordQuizResult(QuizResult result) async {
    quizResults.insert(0, result);
    await _storageService.saveQuizResult(result).catchError((_) {});
    notifyListeners();
  }

  Future<void> removeBookmark(String id) async {
    bookmarks.removeWhere((b) => b.id == id);
    await _storageService.deleteBookmark(id).catchError((_) {});
    notifyListeners();
  }

  Future<void> resetAllProgress() async {
    await _storageService.clearAllLearnerData();
    progress.clear();
    schedules.clear();
    readingPositions.clear();
    bookmarks.clear();
    quizResults.clear();
    peekCount = 0;
    final starter = _starterCard(_clock());
    schedules[starter.targetId] = starter;
    _persistCurrentSettings();
    snackMessage = 'تم مسح التقدم المحلي بنجاح.';
    notifyListeners();
  }

  void clearSnack() {
    snackMessage = null;
  }

  @override
  void dispose() {
    _positionSaveDebounce?.cancel();
    _sleepTimer?.cancel();
    audioProgressNotifier.dispose();
    activeWordNotifier.dispose();
    activeWordSyncNotifier.dispose();
    _audioService.dispose();
    super.dispose();
  }
}
