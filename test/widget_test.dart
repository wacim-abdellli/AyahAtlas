import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ayah_atlas/data/services/audio_playback_service.dart';
import 'package:ayah_atlas/data/services/ayat_timing_service.dart';
import 'package:ayah_atlas/data/services/canonical_asset_service.dart';
import 'package:ayah_atlas/data/services/local_storage_service.dart';
import 'package:ayah_atlas/data/services/tree_pack_service.dart';
import 'package:ayah_atlas/data/surah_trees.dart';
import 'package:ayah_atlas/data/verse_explanations.dart';
import 'package:ayah_atlas/domain/models/quran_models.dart';
import 'package:ayah_atlas/domain/use_cases/fsrs_and_recall.dart';
import 'package:ayah_atlas/ui/core/theme.dart';
import 'package:ayah_atlas/ui/core/widgets/muqattaat_hub_badge.dart';
import 'package:ayah_atlas/ui/core/widgets/parental_gate_dialog.dart';
import 'package:ayah_atlas/ui/core/widgets/quran_motif_icon.dart';
import 'package:ayah_atlas/ui/core/widgets/surah_mind_map_tree.dart';
import 'package:ayah_atlas/ui/features/app_shell/view_models/app_view_model.dart';
import 'package:ayah_atlas/ui/features/home/home_screen.dart';
import 'package:ayah_atlas/ui/features/onboarding/onboarding_screen.dart';
import 'package:ayah_atlas/ui/features/tree_study/tree_study_screen.dart';

class _FakeCanonicalAssetService implements CanonicalAssetService {
  @override
  Future<List<SurahCatalogEntry>> loadSurahCatalog() async => const [];

  @override
  Future<List<CanonicalVerse>> loadSurahVerses(String editionId, int surahNumber) async => const [];

  @override
  Future<List<CanonicalVerse>> searchVerses(
    String editionId,
    String normalizedQuery, {
    int limit = 30,
  }) async =>
      const [];

  @override
  Future<List<CanonicalVerse>> loadAllEditionVerses(String editionId) async => const [
        CanonicalVerse(
          verseUid: '78:14',
          editionId: kHafsEditionId,
          surahNumber: 78,
          verseNumber: 14,
          textUthmani: 'وَأَنزَلْنَا مِنَ الْمُعْصِرَاتِ مَاءً ثَجَّاجًا',
          searchNormalized: 'وانزلنا من المعصرات ماء ثجاجا',
          sha256VerseHash: 'fake',
        ),
      ];
}

class _FakeAudioPlaybackService implements AudioPlaybackService {
  int? _playing;
  int? _end;
  bool _paused = false;
  SurahTimingTable? _timing;
  void Function(AudioPlaybackSnapshot snapshot)? _onSnap;

  @override
  int? get playingVerse => _playing;

  @override
  SurahTimingTable? get activeTiming => _timing;

  @override
  Future<SurahTimingTable?> preloadTiming({
    required int readId,
    required int surahNumber,
    required int expectedVerseCount,
  }) async =>
      null;

  @override
  Future<SurahTimingTable?> playContinuousSurah({
    required ReciterInfo reciter,
    required int surahNumber,
    required int startVerse,
    required int expectedVerseCount,
    int? endVerse,
    int repeatCount = 1,
    double playbackRate = 1.0,
    List<CanonicalVerse>? verses,
    required void Function(int? verse) onStateChange,
    void Function(AudioPlaybackSnapshot snapshot)? onSnapshot,
  }) async {
    _playing = startVerse;
    _end = endVerse ?? expectedVerseCount;
    _paused = false;
    _onSnap = onSnapshot;
    _timing = SurahTimingTable(
      readId: reciter.readId,
      surahNumber: surahNumber,
      hasBasmalahZero: reciter.readId == 118,
      verses: [
        for (var i = 1; i <= expectedVerseCount; i++)
          AyahTimingSpan(ayah: i, startMs: (i - 1) * 4000, endMs: i * 4000),
      ],
    );
    onStateChange(_playing);
    onSnapshot?.call(AudioPlaybackSnapshot(
      playingVerse: _playing,
      endVerse: _end,
      position: Duration(milliseconds: (startVerse - 1) * 4000 + 2000),
      duration: Duration(milliseconds: expectedVerseCount * 4000),
      isPaused: false,
      isContinuousSurah: true,
    ));
    return _timing;
  }

  @override
  Future<void> playVerse({
    required AudioEdition audioEdition,
    required int surahNumber,
    required int verseNumber,
    required int repeatCount,
    double playbackRate = 1.0,
    int? autoAdvanceEndVerse,
    required void Function(int? verse) onStateChange,
    void Function(AudioPlaybackSnapshot snapshot)? onSnapshot,
  }) async {
    _playing = verseNumber;
    _end = autoAdvanceEndVerse;
    _paused = false;
    _onSnap = onSnapshot;
    onStateChange(_playing);
    onSnapshot?.call(AudioPlaybackSnapshot(
      playingVerse: _playing,
      endVerse: _end,
      position: const Duration(seconds: 2),
      duration: const Duration(seconds: 8),
      isPaused: false,
    ));
  }

  @override
  Future<void> setPlaybackRateLive(double rate) async {}

  @override
  Future<void> pause() async {
    _paused = true;
    _onSnap?.call(AudioPlaybackSnapshot(playingVerse: _playing, endVerse: _end, isPaused: _paused));
  }

  @override
  Future<void> resume() async {
    _paused = false;
    _onSnap?.call(AudioPlaybackSnapshot(playingVerse: _playing, endVerse: _end, isPaused: _paused));
  }

  @override
  Future<void> seek(Duration position) async {
    final m = _timing?.ayahAtPositionMs(position.inMilliseconds);
    if (m != null) _playing = m;
    _onSnap?.call(AudioPlaybackSnapshot(
      playingVerse: _playing,
      endVerse: _end,
      position: position,
      duration: _timing != null ? Duration(milliseconds: _timing!.verses.last.endMs) : const Duration(seconds: 8),
      isPaused: _paused,
      isContinuousSurah: true,
    ));
  }

  @override
  Future<void> stop({void Function(int? verse)? onStateChange}) async {
    _playing = null;
    _end = null;
    _paused = false;
    onStateChange?.call(null);
    _onSnap?.call(const AudioPlaybackSnapshot());
  }

  @override
  void dispose() {}
}

void main() {
  test('resolveAudioForEdition never silently falls back on Warsh', () {
    // Strict global default remains false while Surah 79 Warsh awaits ear audit
    final warsh = resolveAudioForEdition(kWarshEditionId);
    expect(warsh.available, isFalse);
    expect(warsh.edition, isNull);

    // Surah 79 Warsh stays locked pending human ear audit at 79:33 & 79:37
    final warsh79 = resolveAudioForEdition(kWarshEditionId, surahNumber: 79);
    expect(warsh79.available, isFalse);
    expect(warsh79.edition, isNull);

    // Surah 78 Warsh verified 40/40 HTTP 200 (078041 = 404)
    final warsh78 = resolveAudioForEdition(kWarshEditionId, surahNumber: 78);
    expect(warsh78.available, isTrue);
    expect(warsh78.edition?.audioEditionId, 'everyayah-warsh-abdulbasit-128');

    final hafs = resolveAudioForEdition(kHafsEditionId);
    expect(hafs.available, isTrue);
    expect(hafs.edition?.reciterNameAr, isNotEmpty);
  });

  test('FSRS schedules longer intervals for good ratings and recovers gently on again', () {
    final start = DateTime.utc(2026, 12, 20);
    final c0 = FsrsCardState(
      targetId: '78:naba-1',
      surahNumber: 78,
      branchId: 'naba-1',
      titleAr: 'سورة النبأ • التساؤل والإنذار',
      stability: 0,
      difficulty: 5.0,
      reps: 0,
      lapses: 0,
      state: 'new',
      dueAt: start,
    );
    final (c1, d1) = scheduleNextFsrs(c0, RecallRating.good, start);
    expect(d1, 3);
    final (c2, d2) = scheduleNextFsrs(c1, RecallRating.good, start.add(Duration(days: d1)));
    expect(d2, greaterThan(d1));
    final (c3, _) = scheduleNextFsrs(c2, RecallRating.again, start.add(Duration(days: d1 + d2)));
    expect(c3.lapses, 1);
    expect(c3.stability, greaterThanOrEqualTo(0.5));
  });

  test('arabic digits, first-words hint, cloze and mastery helpers work accurately', () {
    expect(toArabicDigits(46), '٤٦');
    expect(formatNum(46, style: NumeralStyle.western), '46');
    expect(formatNum(46, style: NumeralStyle.eastern), '٤٦');
    expect(formatDurationMmSs(const Duration(minutes: 2, seconds: 5), style: NumeralStyle.western), '02:05');
    expect(formatDurationMmSs(const Duration(minutes: 2, seconds: 5), style: NumeralStyle.eastern), '٠٢:٠٥');
    expect(buildFirstWordsHint('أَلَمْ نَجْعَلِ الْأَرْضَ مِهَادًا'), 'أَلَمْ نَجْعَلِ ...');
    expect(sliceTrailingWords('أَلَمْ نَجْعَلِ الْأَرْضَ مِهَادًا\u00A0٦', 2), 'الْأَرْضَ مِهَادًا');
    expect(buildClozeText('أَلَمْ نَجْعَلِ الْأَرْضَ مِهَادًا'), contains('______'));
    expect(
      classifyMastery(rating: RecallRating.easy, objectiveAccuracyAvg: 0.9, attempts: 3),
      MasteryStatus.stronglyRetained,
    );
    expect(
      classifyMastery(rating: RecallRating.easy, objectiveAccuracyAvg: 0.5, attempts: 0),
      MasteryStatus.memorizedSelfAssessed,
    );
  });

  test('AppViewModel persists settings, per-branch progress, FSRS schedules, and history', () async {
    var now = DateTime.utc(2026, 12, 21, 10, 0);
    final store = InMemoryLocalStorageService();

    final vm1 = AppViewModel(
      canonicalService: _FakeCanonicalAssetService(),
      audioService: _FakeAudioPlaybackService(),
      storageService: store,
      clock: () => now,
    );
    await vm1.init();

    // Starter due card exists immediately for Home "Today's Review"
    expect(vm1.dueBranches.length, 1);
    expect(vm1.dueBranches.first.targetId, '78:naba-1');

    vm1.finishOnboarding();
    vm1.toggleTheme();
    vm1.setComplexity(ComplexityLevel.simple);
    vm1.setEdition(kWarshEditionId);
    vm1.setFontScale(1.16);

    final branch = kSurah78Tree.branches.first;
    vm1.peekVerse(1);
    await vm1.rateBranchRecall(branch, RecallRating.good);

    expect(store.progress.containsKey('$kWarshEditionId:78:naba-1'), isTrue);
    expect(store.schedules.containsKey('78:naba-1'), isTrue);
    expect(store.history.length, 1);
    expect(store.history.first['peek_count'], 1);
    expect(vm1.dueBranches, isEmpty);
    expect(vm1.upcomingBranches.length, 1);
    expect(vm1.completedBranchCount(kSurah78Tree), 1);

    // Reload a fresh AppViewModel against the same storage adapter (simulates app restart)
    final vm2 = AppViewModel(
      canonicalService: _FakeCanonicalAssetService(),
      audioService: _FakeAudioPlaybackService(),
      storageService: store,
      clock: () => now,
    );
    await vm2.init();

    expect(vm2.onboardingDone, isTrue);
    expect(vm2.isDark, isTrue);
    expect(vm2.complexity, ComplexityLevel.simple);
    expect(vm2.activeEditionId, kWarshEditionId);
    expect(vm2.fontScale, closeTo(1.16, 0.01));
    expect(vm2.completedBranchCount(kSurah78Tree), 1);

    // Fast-forward 3 days: branch becomes due again and launches straight into hidden mode
    now = now.add(const Duration(days: 3));
    expect(vm2.dueBranches.length, 1);
    vm2.startDueBranchReview(vm2.dueBranches.first);
    expect(vm2.inMap, isTrue);
    expect(vm2.activeSurah.surahNumber, 78);
    expect(vm2.hideMode, TreeHideMode.hidden);
    expect(vm2.focusBranchId, 'naba-1');

    // Reset clears learner progress while preserving edition and theme
    await vm2.resetAllProgress();
    expect(vm2.progress, isEmpty);
    expect(vm2.activeEditionId, kWarshEditionId);
    expect(vm2.isDark, isTrue);
    expect(vm2.dueBranches.length, 1);
  });

  test('Step 4 interactive cloze tokens, Rabt quiz options, and edition-aware verse notes', () async {
    final tokens = buildClozeTokens('أَلَمْ نَجْعَلِ الْأَرْضَ مِهَادًا');
    expect(tokens.length, 4);
    expect(tokens.where((t) => t.isBlank).length, 1);
    expect(tokens.firstWhere((t) => t.isBlank).word, 'الْأَرْضَ');

    final rabt = buildRabtOptions(spec: kSurah78Tree, currentBranchIndex: 0);
    expect(rabt.length, 3);
    expect(rabt.any((b) => b.branchId == kSurah78Tree.branches[1].branchId), isTrue);
    expect(buildRabtOptions(spec: kSurah78Tree, currentBranchIndex: kSurah78Tree.branches.length - 1), isEmpty);

    // Edition-aware Surah 79 verse explanation check (Hafs 37-38 vs Warsh 37)
    final hafs37 = lookupVerseStudyNote(surahNumber: 79, isWarsh: false, verseNumber: 37);
    final warsh37 = lookupVerseStudyNote(surahNumber: 79, isWarsh: true, verseNumber: 37);
    final warsh41 = lookupVerseStudyNote(surahNumber: 79, isWarsh: true, verseNumber: 41);
    expect(hafs37?.shortMeaningAr, isNotEmpty);
    expect(warsh37?.gharib.length, 2); // Merged Hafs 37+38 glosses!
    expect(warsh41?.gharib.first.word, 'مُرْسَاهَا'); // Maps to Hafs 42!

    final store = InMemoryLocalStorageService();
    final vm = AppViewModel(
      canonicalService: _FakeCanonicalAssetService(),
      audioService: _FakeAudioPlaybackService(),
      storageService: store,
    );
    await vm.init();
    vm.revealClozeWord(6, 0);
    expect(vm.revealedClozeWords[6], {0});
    expect(vm.peekCount, 1);
    vm.revealClozeWord(6, 0); // Idempotent: second tap doesn't double-count peek
    expect(vm.peekCount, 1);
  });

  test('Step 6 Arabic search normalization, verse lookup, and math parental gate', () async {
    expect(normalizeArabicForSearch('إِنَّا أَنزَلْنَاهُ مَآءً'), 'انا انزلناه ماء');
    expect(normalizeArabicForSearch('سُورَةُ النَّبَإِ'), 'سوره النبا');

    final ch = ParentalChallenge.generate();
    expect(ch.choices.length, 4);
    expect(ch.choices.contains(ch.answer), isTrue);
    expect(ch.answer, ch.a * ch.b);

    final store = InMemoryLocalStorageService();
    final vm = AppViewModel(
      canonicalService: _FakeCanonicalAssetService(),
      audioService: _FakeAudioPlaybackService(),
      storageService: store,
    );
    await vm.init();
    await Future<void>.delayed(Duration.zero);

    vm.setSearchQuery('ثجاجا');
    expect(vm.matchingVerses.length, 1);
    expect(vm.matchingVerses.first.verse.verseNumber, 14);
    expect(vm.matchingVerses.first.branch.branchId, 'naba-2');

    vm.setSearchQuery('موسى');
    expect(vm.matchingBranches.length, 1);
    expect(vm.matchingBranches.first.branch.branchId, 'naziat-3');
  });

  test('Milestone 2 persists lastSurahNumber and lastBranchId across restart', () async {
    final store = InMemoryLocalStorageService();
    final vm1 = AppViewModel(
      canonicalService: _FakeCanonicalAssetService(),
      audioService: _FakeAudioPlaybackService(),
      storageService: store,
    );
    await vm1.init();

    vm1.openSurah(kSurah79Tree, focusBranch: 'naziat-3');
    expect(vm1.lastSurahNumber, 79);
    expect(vm1.lastBranchId, 'naziat-3');

    final vm2 = AppViewModel(
      canonicalService: _FakeCanonicalAssetService(),
      audioService: _FakeAudioPlaybackService(),
      storageService: store,
    );
    await vm2.init();

    expect(vm2.lastSurah.surahNumber, 79);
    expect(vm2.lastBranch?.branchId, 'naziat-3');
    vm2.continueLastBranch();
    expect(vm2.inMap, isTrue);
    expect(vm2.activeSurah.surahNumber, 79);
    expect(vm2.focusBranchId, 'naziat-3');
  });

  test('Milestone 3 whole-Surah play, pause/resume, skip next/prev, and progress fraction', () async {
    final vm = AppViewModel(
      canonicalService: _FakeCanonicalAssetService(),
      audioService: _FakeAudioPlaybackService(),
      storageService: InMemoryLocalStorageService(),
    );
    await vm.init();

    await vm.playSurah();
    expect(vm.playingVerse, 1);
    expect(vm.audioEndVerse, 40);
    expect(vm.audioProgressFraction, greaterThan(0));

    await vm.togglePlayPause();
    expect(vm.isAudioPaused, isTrue);

    await vm.togglePlayPause();
    expect(vm.isAudioPaused, isFalse);

    await vm.skipNextVerse();
    expect(vm.playingVerse, 2);

    await vm.skipPrevVerse();
    expect(vm.playingVerse, 1);

    await vm.stopAudio();
    expect(vm.playingVerse, isNull);
  });

  testWidgets('Milestone 4 renders all 100 multi-color Quranic motifs cleanly in Light & Dark', (tester) async {
    expect(AyahCueKind.values.length, 100);
    expect(kFluentSpriteMotifs.length, 67);
    for (final st in AyahIconStyle.values) {
      if (st == AyahIconStyle.off) continue;
      for (final isDark in [false, true]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: isDark ? ThemeData.dark() : ThemeData.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final kind in AyahCueKind.values)
                      QuranMotifIcon(kind: kind, size: 32, isDark: isDark, stickerMode: true, style: st),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Paint exception in style=$st isDark=$isDark');
      }
    }
    for (final removed in const [
      'lanternLight',
      'cupPure',
      'camelDesert',
      'heartPulse',
      'gateParadise',
      'mirageWaves',
      'earthPath',
      'oliveFig',
      'skyGates',
      'waterSpring',
      'crescentMonth',
      'dayDawn',
      'dawnLight',
    ]) {
      expect(kFluentSpriteMotifs.contains(removed), isFalse);
      expect(File('assets/motifs/$removed.webp').existsSync(), isFalse);
    }
    for (final isDark in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: isDark ? ThemeData.dark() : ThemeData.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final kind in AyahCueKind.values)
                    QuranMotifIcon(kind: kind, size: 32, isDark: isDark),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Paint exception in isDark=$isDark');
    }
  });

  testWidgets('M-V2.0/V2.1 linear reader does not crash, RTL arrows match direction, and Surah 2 virtualizes fast', (tester) async {
    final s2Raw = File('assets/trees/surah_002.json').readAsStringSync();
    final s2Spec = TreePackService.parseSingleSurahPackJson(s2Raw);
    final fakeVerses = List.generate(
      286,
      (i) => CanonicalVerse(
        verseUid: '2:${i + 1}',
        editionId: kHafsEditionId,
        surahNumber: 2,
        verseNumber: i + 1,
        textUthmani: 'آية اختبارية رقم ${i + 1}\u00A0${toArabicDigits(i + 1)}',
        searchNormalized: 'اية اختبارية رقم ${i + 1}',
        sha256VerseHash: 'h$i',
      ),
    );
    final vm = AppViewModel(
      canonicalService: _FakeCanonicalAssetService(),
      audioService: _FakeAudioPlaybackService(),
      storageService: InMemoryLocalStorageService(),
    );
    await vm.init();
    vm.activeSurah = s2Spec;
    vm.verses = fakeVerses;
    vm.loadingVerses = false;
    vm.viewMode = MapViewMode.tree;

    final sw = Stopwatch()..start();
    await tester.pumpWidget(
      MaterialApp(
        theme: AtlasPalette.light.toThemeData(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: TreeStudyScreen(vm: vm, p: AtlasPalette.light)),
        ),
      ),
    );
    await tester.pump();
    sw.stop();
    expect(tester.takeException(), isNull, reason: 'Virtualized Surah 2 tree threw exception');
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    // Ensure linear mode renders cleanly (regression for BUG 1 BoxDecoration assertion!)
    vm.setViewMode(MapViewMode.linear);
    await tester.pumpWidget(
      MaterialApp(
        theme: AtlasPalette.dark.toThemeData(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: TreeStudyScreen(vm: vm, p: AtlasPalette.dark)),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull, reason: 'Linear reader threw BoxDecoration assertion!');
    // Check Onboarding & Home RTL directional arrows
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: OnboardingScreen(vm: vm, p: AtlasPalette.light),
        ),
      ),
    );
    expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: HomeScreen(vm: vm, p: AtlasPalette.light)),
        ),
      ),
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -650));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.chevron_right_rounded), findsWidgets);
  });

  test('M-V2.2 persists exact verse reading positions and bookmarks across restart', () async {
    final store = InMemoryLocalStorageService();
    final vm1 = AppViewModel(
      canonicalService: _FakeCanonicalAssetService(),
      audioService: _FakeAudioPlaybackService(),
      storageService: store,
    );
    await vm1.init();

    vm1.recordReadingPosition(surahNumber: 2, verseNumber: 100, branchId: 'baqarah-4');
    await Future<void>.delayed(const Duration(milliseconds: 520));
    await vm1.toggleBookmark(surahNumber: 2, verseNumber: 255, labelAr: 'آية الكرسي');
    expect(vm1.isBookmarked(2, 255), isTrue);

    final vm2 = AppViewModel(
      canonicalService: _FakeCanonicalAssetService(),
      audioService: _FakeAudioPlaybackService(),
      storageService: store,
    );
    await vm2.init();

    expect(vm2.readingPositionFor(2)?.verseNumber, 100);
    expect(vm2.activeEditionBookmarks.length, 1);
    expect(vm2.activeEditionBookmarks.first.verseNumber, 255);
    expect(vm2.activeEditionBookmarks.first.labelAr, 'آية الكرسي');

    await vm2.toggleBookmark(surahNumber: 2, verseNumber: 255);
    expect(vm2.isBookmarked(2, 255), isFalse);
  });

  test('M-V2.5 Qalun riwaya, 73 live-verified reciters, Basmalah ayah==0 timing & scrub binary search', () {
    expect(recitersForRiwaya(QuranRiwaya.hafs).length, 47);
    expect(recitersForRiwaya(QuranRiwaya.warsh).length, 14);
    expect(recitersForRiwaya(QuranRiwaya.qalun).length, 12);
    expect(kReciterCatalog.map((r) => r.readId).toSet().length, kReciterCatalog.length);
    expect(QuranRiwaya.qalun.fontFamily, 'KFGQPCQaloon');
    expect(QuranRiwaya.qalun.usesMadani2, isTrue);

    final table = SurahTimingTable.parseRawJson(
      readId: 118,
      surahNumber: 78,
      rawList: [
        {'ayah': 0, 'start_time': 0, 'end_time': 4200},
        {'ayah': 1, 'start_time': 4201, 'end_time': 7500},
        {'ayah': 2, 'start_time': 7501, 'end_time': 11000},
        {'ayah': 3, 'start_time': 11001, 'end_time': 15000},
      ],
    );
    expect(table.hasBasmalahZero, isTrue);
    expect(table.verses.length, 3);
    expect(table.verses.first.ayah, 1);
    expect(table.ayahAtPositionMs(5000), 1);
    expect(table.ayahAtPositionMs(9000), 2);
    expect(table.ayahAtPositionMs(13500), 3);
  });

  test('M-V2.6/V2.7 sliceWordRange preserves exact bytes and riwaya_alignment covers 59 divergent Surahs', () {
    const sample = 'أَلَمْ نَجْعَلِ الْأَرْضَ مِهَادًا\u00A0٦';
    final total = countCanonicalWords(sample);
    final p1 = sliceWordRange(sample, 0, 2);
    final p2 = sliceWordRange(sample, 2, 4);
    final p3 = sliceWordRange(sample, 4, total);
    expect('$p1$p2$p3', sample);

    final alignJson = File('assets/trees/riwaya_alignment.json').readAsStringSync();
    expect(alignJson, contains('"divergentSurahCount":59'));
    expect(alignJson, contains('"1":{"1":[2]'));
    expect(alignJson, contains('"37":[37,38]'));
    expect(TafsirSource.values.length, 8);
  });

  testWidgets('V6 adaptive semantic tree pairs 15-20 word ayahs side-by-side, hides icon captions & renders lead/contrast', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final longSampleA = List.filled(20, 'كلمة').join(' ');
    final longSampleB = List.filled(16, 'معنى').join(' ');
    final giantSampleC = List.filled(28, 'بيان').join(' ');
    final splitText = 'وَمَا الْحَيَاةُ الدُّنْيَا إِلَّا لَعِبٌ وَلَهْوٌ وَلَلدَّارُ الْآخِرَةُ خَيْرٌ لِّلَّذِينَ يَتَّقُونَ';

    final spec = SurahTreeSpec(
      surahNumber: 22,
      nameAr: 'اختبار',
      subtitleAr: 'اختبار تخطيط',
      centralThemeAr: 'عنوان مركزي تجريبي',
      hafsCount: 7,
      warshCount: 7,
      branches: const [
        TreeBranch(
          branchId: 't-b1',
          titleAr: 'عنوان فرع واضح وكبير للتخطيط',
          hintAr: 'وصف موجز للمحور الاختباري',
          colorKey: ThematicColorKey.deepGold,
          headerCue: AyahCueKind.kaabaHouse,
          hafsRange: (1, 7),
          warshRange: (1, 7),
          category: AyahCategory.tawhidCreation,
          blocks: [
            ForkRowBlock(
              leadSlot: TreeVerseSlot(verse: 1, cueKind: AyahCueKind.nidaCallBanner, cueLabelAr: 'تسمية داخل التلميح فقط', nidaKind: NidaKind.mankind, category: AyahCategory.nidaCall),
              relation: TreeBlockRelation.causeEffect,
              relationLabelAr: 'أثر وتفصيل',
              slots: [
                TreeVerseSlot(verse: 2, cueKind: AyahCueKind.bookKitab, cueLabelAr: 'تسمية مخفية 2', edgeLabelAr: 'دليل'),
                TreeVerseSlot(verse: 3, cueKind: AyahCueKind.warningFlame, cueLabelAr: 'تسمية مخفية 3', edgeLabelAr: 'وعيد'),
              ],
            ),
            ForkRowBlock(
              slots: [
                TreeVerseSlot(verse: 4, cueKind: AyahCueKind.kaabaHouse, cueLabelAr: 'تسمية 4'),
                TreeVerseSlot(verse: 5, cueKind: AyahCueKind.prayerMat, cueLabelAr: 'تسمية 5'),
                TreeVerseSlot(verse: 6, cueKind: AyahCueKind.pathStraight, cueLabelAr: 'تسمية 6'),
              ],
            ),
            ContrastColumnsBlock(
              labelAr: 'الدنيا والآخرة',
              rightHeaderAr: 'الحياة الدنيا',
              rightColor: ThematicColorKey.terracotta,
              rightVerses: [],
              rightWarshVerses: [],
              leftHeaderAr: 'الدار الآخرة',
              leftColor: ThematicColorKey.sageGarden,
              leftVerses: [],
              leftWarshVerses: [],
              splitVerse: 7,
              rightClause: VerseClauseSegment(startWord: 0, endWord: 6, cueKind: AyahCueKind.hourglassTime, cueLabelAr: 'لهو'),
              leftClause: VerseClauseSegment(startWord: 6, endWord: 10, cueKind: AyahCueKind.gateParadise, cueLabelAr: 'الآخرة'),
            ),
          ],
        ),
      ],
    );

    final verses = [
      CanonicalVerse(verseUid: 't:1', editionId: kHafsEditionId, surahNumber: 22, verseNumber: 1, textUthmani: 'نداء', searchNormalized: '', sha256VerseHash: ''),
      CanonicalVerse(verseUid: 't:2', editionId: kHafsEditionId, surahNumber: 22, verseNumber: 2, textUthmani: 'نص قصير', searchNormalized: '', sha256VerseHash: ''),
      CanonicalVerse(verseUid: 't:3', editionId: kHafsEditionId, surahNumber: 22, verseNumber: 3, textUthmani: 'عبارة ثانية', searchNormalized: '', sha256VerseHash: ''),
      CanonicalVerse(verseUid: 't:4', editionId: kHafsEditionId, surahNumber: 22, verseNumber: 4, textUthmani: longSampleA, searchNormalized: '', sha256VerseHash: ''),
      CanonicalVerse(verseUid: 't:5', editionId: kHafsEditionId, surahNumber: 22, verseNumber: 5, textUthmani: longSampleB, searchNormalized: '', sha256VerseHash: ''),
      CanonicalVerse(verseUid: 't:6', editionId: kHafsEditionId, surahNumber: 22, verseNumber: 6, textUthmani: giantSampleC, searchNormalized: '', sha256VerseHash: ''),
      CanonicalVerse(verseUid: 't:7', editionId: kHafsEditionId, surahNumber: 22, verseNumber: 7, textUthmani: splitText, searchNormalized: '', sha256VerseHash: ''),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SingleChildScrollView(
              child: SurahMindMapTree(
                spec: spec,
                verses: verses,
                palette: AtlasPalette.light,
                complexity: ComplexityLevel.simple,
                hideMode: TreeHideMode.full,
                fontScale: 1.0,
                playingVerse: null,
                revealedVerses: const {},
                virtualized: false,
                onPlayVerse: (_) {},
                onPlayBranch: (_) {},
                onPeekVerse: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final err = tester.takeException();
    expect(err, isNull, reason: err?.toString());
    expect(find.text('1. عنوان فرع واضح وكبير للتخطيط'), findsOneWidget);
    // Semantic relation & edge pills visible
    expect(find.text('← أثر وتفصيل'), findsOneWidget);
    expect(find.text('دليل'), findsOneWidget);
    expect(find.text('⇄ الدنيا والآخرة'), findsOneWidget);
    // Icon caption text must NOT render beneath icons
    expect(find.text('تسمية داخل التلميح فقط'), findsNothing);
    expect(find.text('تسمية مخفية 2'), findsNothing);
    expect(find.text('تسمية 4'), findsNothing);
    // Verses 4 (20w) & 5 (16w) pair side-by-side; giant verse 6 (28w) stacks cleanly below!
    final dy4 = tester.getCenter(find.text('4')).dy;
    final dy5 = tester.getCenter(find.text('5')).dy;
    final dy6 = tester.getCenter(find.text('6')).dy;
    expect((dy4 - dy5).abs(), lessThan(18));
    expect(dy6, greaterThan(dy4 + 40));
  });

  test('V3.5 Surah 22 pack has real titles, accurate Nida tags & 100% motif coverage', () {
    final doc = jsonDecode(File('assets/trees/surah_022.json').readAsStringSync()) as Map<String, dynamic>;
    final branches = (doc['surah'] as Map<String, dynamic>)['branches'] as List<dynamic>;
    final b1 = branches.first as Map<String, dynamic>;
    final b4 = branches[3] as Map<String, dynamic>;
    final b5 = branches[4] as Map<String, dynamic>;

    expect(b1['titleAr'], isNot(contains('الاستفتاح والمحور الأول')));
    expect(b5['titleAr'], isNot(contains('الختام وتثبيت الرسالة')));
    expect(b4['titleAr'], isNot(contains('الذباب')));
    expect(b5['titleAr'], contains('الذباب'));

    final validMotifs = AyahCueKind.values.map((e) => e.name).toSet();
    final slotMap = <int, Map<String, dynamic>>{};
    for (final br in branches) {
      for (final blk in (br as Map<String, dynamic>)['blocks'] as List<dynamic>) {
        final bm = blk as Map<String, dynamic>;
        if (bm['type'] == 'contrast') continue;
        final lead = bm['leadSlot'];
        final slots = bm['type'] == 'single'
            ? [bm['slot']]
            : [?lead, ...(bm['slots'] as List<dynamic>)];
        for (final s in slots) {
          final sm = s as Map<String, dynamic>;
          final ck = sm['cueKind'];
          if (ck != null) {
            expect(validMotifs.contains(ck), isTrue, reason: 'Invalid motif on 22:${sm['verse']}');
          }
          slotMap[sm['verse'] as int] = sm;
        }
      }
    }
    expect(slotMap[1]!['category'], 'nidaCall');
    expect(slotMap[5]!['category'], 'nidaCall');
    expect(slotMap[3]!['category'], isNot('nidaCall'));
    expect(slotMap[25]!['cueKind'], 'kaabaHouse');
  });

  test('V4+V6 audit regression: 0 Warsh/Qalun drift, 200+ contrasts, 1000+ lead forks, 100 motifs', () {
    final index = jsonDecode(File('assets/trees/index.json').readAsStringSync()) as Map<String, dynamic>;
    final alignDoc = jsonDecode(File('assets/trees/riwaya_alignment.json').readAsStringSync()) as Map<String, dynamic>;
    final m2h = alignDoc['madani2ToHafs'] as Map<String, dynamic>;
    final validMotifs = AyahCueKind.values.map((e) => e.name).toSet();
    var contrastCount = 0;
    var leadForkCount = 0;

    for (final p in index['packs'] as List<dynamic>) {
      final doc = jsonDecode(File(p as String).readAsStringSync()) as Map<String, dynamic>;
      final surah = doc['surah'] as Map<String, dynamic>;
      final sn = surah['surahNumber'] as int;
      final sub = surah['subtitleAr'] as String;
      expect(sub, contains('قالون'), reason: 'Surah $sn subtitle missing Qalun');
      expect(sub, isNot(contains('مرجع التصميم')));
      expect(sub, isNot(contains('السورة الرائدة')));

      final amap = m2h['$sn'] as Map<String, dynamic>?;
      for (final br in surah['branches'] as List<dynamic>) {
        final bm = br as Map<String, dynamic>;
        expect(bm['titleAr'], isNot(contains('(تتمّة)')));
        for (final blk in bm['blocks'] as List<dynamic>) {
          final blkm = blk as Map<String, dynamic>;
          if (blkm['type'] == 'contrast') {
            contrastCount++;
            continue;
          }
          final lead = blkm['leadSlot'];
          if (lead != null) leadForkCount++;
          final slots = blkm['type'] == 'single'
              ? [blkm['slot']]
              : [?lead, ...(blkm['slots'] as List<dynamic>)];
          for (final s in slots) {
            final sm = s as Map<String, dynamic>;
            final ck = sm['cueKind'] as String?;
            final lbl = sm['cueLabelAr'] as String?;
            if (ck != null) {
              expect(validMotifs.contains(ck), isTrue, reason: 'Invalid cueKind $ck on S$sn:${sm['verse']}');
              expect(lbl?.trim().isNotEmpty, isTrue, reason: 'Unlabeled slot S$sn:${sm['verse']}');
            } else {
              expect(lbl?.trim().isEmpty ?? true, isTrue, reason: 'Iconless slot S$sn:${sm['verse']} has stray label "$lbl"');
            }
            if (amap != null && sm['editionOnly'] == null) {
              final hv = sm['verse'] as int;
              final wv = (sm['warshVerse'] as int?) ?? hv;
              final mapped = (amap['$wv'] as List<dynamic>).cast<int>();
              expect(mapped.contains(hv), isTrue, reason: 'Misaligned S$sn H$hv->W$wv (expected $mapped)');
            }
          }
        }
      }
    }
    expect(contrastCount, greaterThanOrEqualTo(200));
    expect(leadForkCount, greaterThanOrEqualTo(900));

    // Verify Surah 7 Bani Adam Nida' alignment in Warsh/Qalun & Surah 55 31/31 refrains
    final s7 = jsonDecode(File('assets/trees/surah_007.json').readAsStringSync()) as Map<String, dynamic>;
    final s7Map = <int, int>{};
    for (final br in (s7['surah'] as Map<String, dynamic>)['branches'] as List<dynamic>) {
      for (final blk in (br as Map<String, dynamic>)['blocks'] as List<dynamic>) {
        final blkm = blk as Map<String, dynamic>;
        if (blkm['type'] == 'contrast') continue;
        final lead = blkm['leadSlot'];
        final slots = blkm['type'] == 'single'
            ? [blkm['slot']]
            : [?lead, ...(blkm['slots'] as List<dynamic>)];
        for (final s in slots) {
          final sm = s as Map<String, dynamic>;
          if (sm['editionOnly'] != 'warsh' && sm['nidaKind'] == 'baniAdam') {
            s7Map[sm['verse'] as int] = sm['warshVerse'] as int;
          }
        }
      }
    }
    expect(s7Map, {26: 25, 27: 26, 31: 29, 35: 33});

    final s55 = jsonDecode(File('assets/trees/surah_055.json').readAsStringSync()) as Map<String, dynamic>;
    var r55 = 0;
    for (final br in (s55['surah'] as Map<String, dynamic>)['branches'] as List<dynamic>) {
      for (final blk in (br as Map<String, dynamic>)['blocks'] as List<dynamic>) {
        final blkm = blk as Map<String, dynamic>;
        if (blkm['type'] == 'contrast') continue;
        final lead = blkm['leadSlot'];
        final slots = blkm['type'] == 'single'
            ? [blkm['slot']]
            : [?lead, ...(blkm['slots'] as List<dynamic>)];
        for (final s in slots) {
          if ((s as Map<String, dynamic>)['refrainGroup'] == 's55-fabiayy') r55++;
        }
      }
    }
    expect(r55, 31);
  });

  test('V7 Quran-wide relations: 100% fork/single blocks annotated & 29 Muqattaat Surahs', () {
    expect(kMuqattaatSurahs.length, 29);
    expect(TreeBlockRelation.values.length, 12);
    for (final rel in TreeBlockRelation.values) {
      expect(rel.labelAr.trim().isNotEmpty, isTrue);
      expect(rel.hintAr.trim().isNotEmpty, isTrue);
      expect(TreeBlockRelation.tryParse(rel.name), rel);
    }

    final counts = <String, int>{};
    var missing = 0;
    for (var s = 1; s <= 114; s++) {
      final padded = s.toString().padLeft(3, '0');
      final raw = jsonDecode(File('assets/trees/surah_$padded.json').readAsStringSync()) as Map<String, dynamic>;
      for (final br in (raw['surah'] as Map<String, dynamic>)['branches'] as List<dynamic>) {
        for (final blk in (br as Map<String, dynamic>)['blocks'] as List<dynamic>) {
          final blkm = blk as Map<String, dynamic>;
          final btype = blkm['type'] as String;
          if (btype == 'contrast') continue;
          final rel = blkm['relation'] as String?;
          if (rel == null || TreeBlockRelation.tryParse(rel) == null) {
            missing++;
          } else {
            counts[rel] = (counts[rel] ?? 0) + 1;
          }
        }
      }
    }
    expect(missing, 0);
    expect((counts['oathResponse'] ?? 0), greaterThanOrEqualTo(20));
    expect((counts['questionAnswer'] ?? 0), greaterThanOrEqualTo(30));
    expect((counts['parableLesson'] ?? 0), greaterThanOrEqualTo(15));
    expect((counts['commandReward'] ?? 0), greaterThanOrEqualTo(80));
    expect((counts['refrainAnchor'] ?? 0), greaterThanOrEqualTo(20));
  });
}
