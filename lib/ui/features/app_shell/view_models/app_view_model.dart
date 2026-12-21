import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/services/audio_cache_service.dart';
import '../../../../data/services/audio_playback_service.dart';
import '../../../../data/services/canonical_asset_service.dart';
import '../../../../data/services/local_storage_service.dart';
import '../../../../data/services/tree_pack_service.dart';
import '../../../../data/surah_trees.dart';
import '../../../../domain/models/quran_models.dart';
import '../../../../domain/use_cases/fsrs_and_recall.dart';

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
  List<SurahTreeSpec> surahTrees = kAllSurahTrees;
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

  List<CanonicalVerse> verses = [];
  bool loadingVerses = false;
  String? loadError;

  int? playingVerse;
  int? playingSurahNumber;
  String? playingSurahNameAr;
  int? previousPlayingVerse;
  int? audioEndVerse;
  Duration audioPosition = Duration.zero;
  Duration audioDuration = Duration.zero;
  bool isAudioPaused = false;
  final Set<int> revealedVerses = {};
  final Map<int, Set<int>> revealedClozeWords = {};
  int peekCount = 0;
  String? snackMessage;

  final Map<String, SectionProgress> progress = {};
  final Map<String, FsrsCardState> schedules = {};
  final Map<String, AudioPackStatus> audioPacks = {};
  String? downloadingPackKey;
  int downloadDone = 0;
  int downloadTotal = 0;
  bool _cancelDownload = false;

  bool get isWarsh => activeEditionId == kWarshEditionId;
  AudioResolution get audioResolution => audioResolutionFor(activeSurah.surahNumber);
  AudioResolution audioResolutionFor(int surahNumber) =>
      resolveAudioForEdition(activeEditionId, surahNumber: surahNumber);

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
    _persistSetting('fontScale', fontScale.toStringAsFixed(2));
    _persistSetting('playbackRate', playbackRate.toStringAsFixed(2));
    _persistSetting('repeatCount', repeatCount.toString());
    _persistSetting('lastSurahNumber', lastSurahNumber.toString());
    if (lastBranchId != null) _persistSetting('lastBranchId', lastBranchId!);
  }

  Future<void> init() async {
    try {
      final savedSettings = await _storageService.loadAllSettings();
      onboardingDone = savedSettings['onboardingDone'] == 'true';
      final savedEdition = savedSettings['activeEditionId'];
      if (savedEdition == kHafsEditionId || savedEdition == kWarshEditionId) {
        activeEditionId = savedEdition!;
      }
      final savedComplexity = savedSettings['complexity'];
      if (savedComplexity != null) {
        complexity = ComplexityLevel.values.firstWhere(
          (c) => c.name == savedComplexity,
          orElse: () => ComplexityLevel.standard,
        );
      }
      isDark = savedSettings['isDark'] == 'true';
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

      progress
        ..clear()
        ..addAll(await _storageService.loadAllProgress());
      schedules
        ..clear()
        ..addAll(await _storageService.loadAllSchedules());
    } catch (_) {
      // Keep safe in-memory defaults if local storage is temporarily unavailable.
    }

    if (schedules.isEmpty) {
      final starter = _starterCard(_clock());
      schedules[starter.targetId] = starter;
    }

    if (_treePackService != null) {
      try {
        final loaded = await _treePackService.loadSurahTrees();
        if (loaded.isNotEmpty) {
          surahTrees = loaded;
          activeSurah = surahTrees.firstWhere(
            (s) => s.surahNumber == activeSurah.surahNumber,
            orElse: () => surahTrees.first,
          );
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
  }

  Future<void> _loadCatalog() async {
    try {
      surahCatalog = await _canonicalService.loadSurahCatalog();
      notifyListeners();
    } catch (_) {}
  }

  SurahTreeSpec? treeForSurah(int surahNumber) {
    for (final s in surahTrees) {
      if (s.surahNumber == surahNumber) return s;
    }
    return null;
  }

  bool hasTreeMap(int surahNumber) => treeForSurah(surahNumber) != null;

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

  Future<void> refreshAudioPackStatuses() async {
    final cache = _cacheService;
    if (cache == null) return;
    try {
      for (final su in surahTrees) {
        final res = audioResolutionFor(su.surahNumber);
        if (!res.available || res.edition == null) continue;
        final total = isWarsh ? su.warshCount : su.hafsCount;
        final st = await cache.inspectSurahPack(
          audioEditionId: res.edition!.audioEditionId,
          surahNumber: su.surahNumber,
          totalVerses: total,
        );
        audioPacks[packKey(res.edition!.audioEditionId, su.surahNumber)] = st;
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> downloadSurahAudio(SurahTreeSpec spec) async {
    final cache = _cacheService;
    final res = audioResolutionFor(spec.surahNumber);
    if (cache == null || !res.available || res.edition == null) {
      snackMessage = res.reasonAr;
      notifyListeners();
      return;
    }
    if (downloadingPackKey != null) return;

    final edition = res.edition!;
    final total = isWarsh ? spec.warshCount : spec.hafsCount;
    final key = packKey(edition.audioEditionId, spec.surahNumber);
    downloadingPackKey = key;
    downloadDone = 0;
    downloadTotal = total;
    _cancelDownload = false;
    notifyListeners();

    try {
      await cache.downloadSurahPack(
        edition: edition,
        surahNumber: spec.surahNumber,
        totalVerses: total,
        isCancelled: () => _cancelDownload,
        onProgress: (done, tot) {
          downloadDone = done;
          downloadTotal = tot;
          notifyListeners();
        },
      );
      if (_cancelDownload) {
        snackMessage = 'تم إيقاف تحميل ${spec.nameAr}.';
      } else {
        snackMessage = 'اكتمل تحميل تلاوة ${spec.nameAr} للاستماع بدون إنترنت!';
      }
    } catch (_) {
      snackMessage = 'تعذّر إكمال التحميل الصوتي (تحقق من الاتصال بالإنترنت).';
    } finally {
      downloadingPackKey = null;
      await refreshAudioPackStatuses();
      notifyListeners();
    }
  }

  void cancelAudioDownload() {
    _cancelDownload = true;
    notifyListeners();
  }

  Future<void> deleteSurahAudio(SurahTreeSpec spec) async {
    final cache = _cacheService;
    final res = audioResolutionFor(spec.surahNumber);
    if (cache == null || !res.available || res.edition == null) return;
    await cache.deleteSurahPack(res.edition!.audioEditionId, spec.surahNumber);
    audioPacks.remove(packKey(res.edition!.audioEditionId, spec.surahNumber));
    snackMessage = 'تم حذف الملفات الصوتية المحلية لـ ${spec.nameAr}.';
    notifyListeners();
  }

  Future<void> loadActiveSurah() async {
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
      loadingVerses = false;
      notifyListeners();
    }
  }

  void setEdition(String editionId) {
    if (activeEditionId == editionId) return;
    stopAudio();
    activeEditionId = editionId;
    _persistSetting('activeEditionId', activeEditionId);
    loadActiveSurah();
    unawaited(_refreshSearchIndex());
    unawaited(refreshAudioPackStatuses());
  }

  void setComplexity(ComplexityLevel level) {
    complexity = level;
    _persistSetting('complexity', complexity.name);
    notifyListeners();
  }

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

  void setTab(int idx) {
    stopAudio();
    inMap = false;
    focusBranchId = null;
    tabIndex = idx;
    notifyListeners();
  }

  void openSurah(
    SurahTreeSpec spec, {
    MapViewMode mode = MapViewMode.tree,
    TreeHideMode initialHideMode = TreeHideMode.full,
    String? focusBranch,
  }) {
    stopAudio();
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
    final spec = surahTrees.firstWhere(
      (s) => s.surahNumber == card.surahNumber,
      orElse: () => surahTrees.first,
    );
    openSurah(
      spec,
      mode: MapViewMode.tree,
      initialHideMode: TreeHideMode.hidden,
      focusBranch: card.branchId,
    );
  }

  void closeMap() {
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
    playbackRate = playbackRate == 1.0 ? 1.25 : (playbackRate == 1.25 ? 0.75 : 1.0);
    _persistSetting('playbackRate', playbackRate.toStringAsFixed(2));
    notifyListeners();
  }

  void cycleRepeat() {
    repeatCount = repeatCount >= 5 ? 1 : repeatCount + 2;
    _persistSetting('repeatCount', repeatCount.toString());
    notifyListeners();
  }

  double get audioProgressFraction {
    if (audioDuration.inMilliseconds <= 0) return 0;
    return (audioPosition.inMilliseconds / audioDuration.inMilliseconds).clamp(0.0, 1.0);
  }

  void _handleAudioSnapshot(AudioPlaybackSnapshot snap) {
    final changed = playingVerse != snap.playingVerse ||
        isAudioPaused != snap.isPaused ||
        (snap.position.inMilliseconds - audioPosition.inMilliseconds).abs() >= 180 ||
        audioDuration != snap.duration;
    playingVerse = snap.playingVerse;
    previousPlayingVerse = snap.previousVerse;
    audioEndVerse = snap.endVerse;
    audioPosition = snap.position;
    audioDuration = snap.duration;
    isAudioPaused = snap.isPaused;
    if (changed) notifyListeners();
  }

  Future<void> playSurah({int fromVerse = 1}) async {
    final res = audioResolution;
    if (!res.available || res.edition == null) {
      snackMessage = res.reasonAr;
      notifyListeners();
      return;
    }
    final total = isWarsh ? activeSurah.warshCount : activeSurah.hafsCount;
    final start = fromVerse.clamp(1, total);
    try {
      await _audioService.playVerse(
        audioEdition: res.edition!,
        surahNumber: activeSurah.surahNumber,
        verseNumber: start,
        autoAdvanceEndVerse: total,
        repeatCount: repeatCount,
        playbackRate: playbackRate,
        onStateChange: (v) {
          playingVerse = v;
          notifyListeners();
        },
        onSnapshot: _handleAudioSnapshot,
      );
    } catch (_) {
      playingVerse = null;
      snackMessage = 'تعذّر تشغيل مقطع الصوت (تأكد من الاتصال بالإنترنت).';
      notifyListeners();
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
      await _playRange(current + 1, endVerse: audioEndVerse);
    } else {
      await stopAudio();
    }
  }

  Future<void> skipPrevVerse() async {
    final current = playingVerse;
    if (current == null) return;
    if (current > 1) {
      await _playRange(current - 1, endVerse: audioEndVerse);
    }
  }

  Future<void> seekAudio(Duration position) async {
    await _audioService.seek(position);
  }

  Future<void> playCatalogSurah(SurahCatalogEntry entry) async {
    final res = audioResolutionFor(entry.surahNumber);
    if (!res.available || res.edition == null) {
      snackMessage = res.reasonAr;
      notifyListeners();
      return;
    }
    final total = entry.verseCount(isWarsh);
    playingSurahNumber = entry.surahNumber;
    playingSurahNameAr = entry.nameAr;
    try {
      await _audioService.playVerse(
        audioEdition: res.edition!,
        surahNumber: entry.surahNumber,
        verseNumber: 1,
        autoAdvanceEndVerse: total,
        repeatCount: repeatCount,
        playbackRate: playbackRate,
        onStateChange: (v) {
          playingVerse = v;
          notifyListeners();
        },
        onSnapshot: _handleAudioSnapshot,
      );
    } catch (_) {
      playingVerse = null;
      snackMessage = 'تعذّر تشغيل مقطع الصوت (تأكد من الاتصال بالإنترنت).';
      notifyListeners();
    }
  }

  Future<void> playCatalogVerse(SurahCatalogEntry entry, int verseNum) async {
    if (playingSurahNumber == entry.surahNumber && playingVerse == verseNum) {
      await stopAudio();
      return;
    }
    final res = audioResolutionFor(entry.surahNumber);
    if (!res.available || res.edition == null) {
      snackMessage = res.reasonAr;
      notifyListeners();
      return;
    }
    playingSurahNumber = entry.surahNumber;
    playingSurahNameAr = entry.nameAr;
    try {
      await _audioService.playVerse(
        audioEdition: res.edition!,
        surahNumber: entry.surahNumber,
        verseNumber: verseNum,
        repeatCount: repeatCount,
        playbackRate: playbackRate,
        onStateChange: (v) {
          playingVerse = v;
          notifyListeners();
        },
        onSnapshot: _handleAudioSnapshot,
      );
    } catch (_) {
      playingVerse = null;
      snackMessage = 'تعذّر تشغيل مقطع الصوت (تأكد من الاتصال بالإنترنت).';
      notifyListeners();
    }
  }

  Future<void> _playRange(int startVerse, {int? endVerse}) async {
    final res = audioResolution;
    if (!res.available || res.edition == null) {
      snackMessage = res.reasonAr;
      notifyListeners();
      return;
    }
    playingSurahNumber = activeSurah.surahNumber;
    playingSurahNameAr = activeSurah.nameAr;
    try {
      await _audioService.playVerse(
        audioEdition: res.edition!,
        surahNumber: activeSurah.surahNumber,
        verseNumber: startVerse,
        autoAdvanceEndVerse: endVerse,
        repeatCount: repeatCount,
        playbackRate: playbackRate,
        onStateChange: (v) {
          playingVerse = v;
          notifyListeners();
        },
        onSnapshot: _handleAudioSnapshot,
      );
    } catch (_) {
      playingVerse = null;
      snackMessage = 'تعذّر تشغيل مقطع الصوت (تأكد من الاتصال بالإنترنت).';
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
    notifyListeners();
  }

  Future<void> rateBranchRecall(TreeBranch branch, RecallRating rating) async {
    final now = _clock();
    final surahNum = activeSurah.surahNumber;
    final fullTitle = '${activeSurah.nameAr} • ${branch.titleAr}';
    final pKey = progressKey(activeEditionId, surahNum, branch.branchId);
    final accuracy = (1.0 - peekCount * 0.1).clamp(0.25, 1.0);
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
    final prevCard = schedules[schedId] ??
        FsrsCardState(
          targetId: schedId,
          surahNumber: surahNum,
          branchId: branch.branchId,
          titleAr: fullTitle,
          stability: 0,
          difficulty: 5.0,
          reps: 0,
          lapses: 0,
          state: 'new',
          dueAt: now,
        );
    final (nextCard, intervalDays) = scheduleNextFsrs(prevCard, rating, now);
    schedules[schedId] = nextCard;
    _recordLastPosition(surahNum, branch.branchId);
    final recordedPeeks = peekCount;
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

    snackMessage = 'تم حفظ فرع «${branch.titleAr}» • المراجعة القادمة بعد ${toArabicDigits(intervalDays)} يوم';
    notifyListeners();
  }

  Future<void> resetAllProgress() async {
    await _storageService.clearAllLearnerData();
    progress.clear();
    schedules.clear();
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
    _audioService.dispose();
    super.dispose();
  }
}
