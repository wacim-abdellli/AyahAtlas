import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ayah_atlas/data/services/audio_playback_service.dart';
import 'package:ayah_atlas/data/services/canonical_asset_service.dart';
import 'package:ayah_atlas/data/services/local_storage_service.dart';
import 'package:ayah_atlas/data/surah_trees.dart';
import 'package:ayah_atlas/data/verse_explanations.dart';
import 'package:ayah_atlas/domain/models/quran_models.dart';
import 'package:ayah_atlas/domain/use_cases/fsrs_and_recall.dart';
import 'package:ayah_atlas/ui/core/widgets/parental_gate_dialog.dart';
import 'package:ayah_atlas/ui/core/widgets/quran_motif_icon.dart';
import 'package:ayah_atlas/ui/features/app_shell/view_models/app_view_model.dart';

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
  void Function(AudioPlaybackSnapshot snapshot)? _onSnap;

  @override
  int? get playingVerse => _playing;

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
  Future<void> seek(Duration position) async {}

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
    expect(vm.audioProgressFraction, closeTo(0.25, 0.01));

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

  testWidgets('Milestone 4 renders all 60 multi-color Quranic motifs cleanly in Light & Dark', (tester) async {
    expect(AyahCueKind.values.length, 60);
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
}
