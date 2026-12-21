import 'package:flutter/foundation.dart';

import '../../../../data/services/audio_playback_service.dart';
import '../../../../data/services/canonical_asset_service.dart';
import '../../../../data/surah_trees.dart';
import '../../../../domain/models/quran_models.dart';
import '../../../../domain/use_cases/fsrs_and_recall.dart';

class AppViewModel extends ChangeNotifier {
  AppViewModel({
    required CanonicalAssetService canonicalService,
    required AudioPlaybackService audioService,
  })  : _canonicalService = canonicalService,
        _audioService = audioService;

  final CanonicalAssetService _canonicalService;
  final AudioPlaybackService _audioService;

  bool onboardingDone = false;
  bool isDark = false;
  bool inMap = false;
  bool parentalUnlocked = false;
  int tabIndex = 0; // 0=Home, 1=Surahs, 2=Memorization, 3=Revision, 4=Settings

  String activeEditionId = kHafsEditionId;
  ComplexityLevel complexity = ComplexityLevel.standard;
  SurahTreeSpec activeSurah = kSurah78Tree;
  MapViewMode viewMode = MapViewMode.tree;
  TreeHideMode hideMode = TreeHideMode.full;
  double fontScale = 1.0;
  double playbackRate = 1.0;
  int repeatCount = 1;

  List<CanonicalVerse> verses = [];
  bool loadingVerses = false;
  String? loadError;

  int? playingVerse;
  final Set<int> revealedVerses = {};
  int peekCount = 0;
  String? snackMessage;

  final Map<String, SectionProgress> progress = {};
  final Map<String, FsrsCardState> schedules = {
    'naba-1': FsrsCardState(
      targetId: 'naba-1',
      titleAr: 'سورة النبأ • التساؤل والإنذار',
      stability: 0,
      difficulty: 5.0,
      reps: 0,
      lapses: 0,
      state: 'new',
      dueAt: DateTime.now(),
    ),
  };

  bool get isWarsh => activeEditionId == kWarshEditionId;
  AudioResolution get audioResolution => resolveAudioForEdition(activeEditionId);

  Future<void> init() async {
    await loadActiveSurah();
  }

  Future<void> loadActiveSurah() async {
    loadingVerses = true;
    loadError = null;
    revealedVerses.clear();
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
    loadActiveSurah();
  }

  void setComplexity(ComplexityLevel level) {
    complexity = level;
    notifyListeners();
  }

  void finishOnboarding() {
    onboardingDone = true;
    notifyListeners();
  }

  void toggleTheme() {
    isDark = !isDark;
    notifyListeners();
  }

  void toggleParentalLock() {
    parentalUnlocked = !parentalUnlocked;
    notifyListeners();
  }

  void setTab(int idx) {
    stopAudio();
    inMap = false;
    tabIndex = idx;
    notifyListeners();
  }

  void openSurah(SurahTreeSpec spec, {MapViewMode mode = MapViewMode.tree}) {
    stopAudio();
    activeSurah = spec;
    viewMode = mode;
    hideMode = TreeHideMode.full;
    revealedVerses.clear();
    inMap = true;
    loadActiveSurah();
  }

  void closeMap() {
    stopAudio();
    inMap = false;
    notifyListeners();
  }

  void setViewMode(MapViewMode mode) {
    viewMode = mode;
    notifyListeners();
  }

  void setHideMode(TreeHideMode mode) {
    hideMode = mode;
    revealedVerses.clear();
    if (mode == TreeHideMode.hidden) peekCount += 1;
    notifyListeners();
  }

  void peekVerse(int verseNum) {
    revealedVerses.add(verseNum);
    peekCount += 1;
    notifyListeners();
  }

  void setFontScale(double scale) {
    fontScale = scale.clamp(0.84, 1.24);
    notifyListeners();
  }

  void cyclePlaybackRate() {
    playbackRate = playbackRate == 1.0 ? 1.25 : (playbackRate == 1.25 ? 0.75 : 1.0);
    notifyListeners();
  }

  void cycleRepeat() {
    repeatCount = repeatCount >= 5 ? 1 : repeatCount + 2;
    notifyListeners();
  }

  Future<void> playBranch(TreeBranch branch) async {
    final res = audioResolution;
    if (!res.available || res.edition == null) {
      snackMessage = res.reasonAr;
      notifyListeners();
      return;
    }
    final range = isWarsh ? branch.warshRange : branch.hafsRange;
    try {
      await _audioService.playVerse(
        audioEdition: res.edition!,
        surahNumber: activeSurah.surahNumber,
        verseNumber: range.$1,
        autoAdvanceEndVerse: range.$2,
        repeatCount: repeatCount,
        playbackRate: playbackRate,
        onStateChange: (v) {
          playingVerse = v;
          notifyListeners();
        },
      );
    } catch (_) {
      playingVerse = null;
      snackMessage = 'تعذّر تشغيل مقطع الصوت (تأكد من الاتصال بالإنترنت).';
      notifyListeners();
    }
  }

  Future<void> playVerse(int verseNum) async {
    final res = audioResolution;
    if (!res.available || res.edition == null) {
      snackMessage = res.reasonAr;
      notifyListeners();
      return;
    }
    if (playingVerse == verseNum) {
      await stopAudio();
      return;
    }
    try {
      await _audioService.playVerse(
        audioEdition: res.edition!,
        surahNumber: activeSurah.surahNumber,
        verseNumber: verseNum,
        repeatCount: repeatCount,
        playbackRate: playbackRate,
        onStateChange: (v) {
          playingVerse = v;
          notifyListeners();
        },
      );
    } catch (_) {
      playingVerse = null;
      snackMessage = 'تعذّر تشغيل مقطع الصوت (تأكد من الاتصال بالإنترنت).';
      notifyListeners();
    }
  }

  Future<void> stopAudio() async {
    await _audioService.stop(onStateChange: (v) {
      playingVerse = v;
    });
    notifyListeners();
  }

  void rateSurahRecall(RecallRating rating) {
    final now = DateTime.now();
    final key = '${activeSurah.surahNumber}:$activeEditionId';
    final accuracy = (1.0 - peekCount * 0.1).clamp(0.25, 1.0);
    final prevProg = progress[key];
    final attempts = (prevProg?.attempts ?? 0) + 1;
    final avg = prevProg == null
        ? accuracy
        : ((prevProg.objectiveAccuracyAvg * (attempts - 1)) + accuracy) / attempts;

    progress[key] = SectionProgress(
      branchId: activeSurah.nameAr,
      titleAr: activeSurah.nameAr,
      editionId: activeEditionId,
      status: classifyMastery(rating: rating, objectiveAccuracyAvg: avg, attempts: attempts),
      objectiveAccuracyAvg: avg,
      attempts: attempts,
      lastPracticedAt: now,
    );

    final schedId = 'surah-${activeSurah.surahNumber}';
    final prevCard = schedules[schedId] ??
        FsrsCardState(
          targetId: schedId,
          titleAr: activeSurah.nameAr,
          stability: 0,
          difficulty: 5.0,
          reps: 0,
          lapses: 0,
          state: 'new',
          dueAt: now,
        );
    final (nextCard, intervalDays) = scheduleNextFsrs(prevCard, rating, now);
    schedules[schedId] = nextCard;
    peekCount = 0;
    snackMessage = 'تم حفظ تقييمك • المراجعة القادمة بعد ${toArabicDigits(intervalDays)} يوم';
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
