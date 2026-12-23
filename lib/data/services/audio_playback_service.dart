import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import '../../domain/models/quran_models.dart';
import 'audio_cache_service.dart';
import 'ayat_timing_service.dart';
import 'qua_word_timing_service.dart';
import 'word_timing_service.dart';

class AudioPlaybackSnapshot {
  const AudioPlaybackSnapshot({
    this.playingVerse,
    this.previousVerse,
    this.endVerse,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.isPaused = false,
    this.isContinuousSurah = false,
    this.activeWordNumber,
    this.wordSync,
    this.hasWordSync = false,
  });

  final int? playingVerse;
  final int? previousVerse;
  final int? endVerse;
  final Duration position;
  final Duration duration;
  final bool isPaused;
  final bool isContinuousSurah;
  final int? activeWordNumber;
  final WordSyncState? wordSync;
  final bool hasWordSync;

  bool get isActive => playingVerse != null;

  double get progressFraction {
    if (duration.inMilliseconds <= 0) return 0;
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }
}

class AudioPlaybackService {
  AudioPlaybackService({
    AudioCacheService? cacheService,
    AyatTimingService? timingService,
    WordTimingService? wordTimingService,
    QuaWordTimingService? quaWordTimingService,
  })  : _cacheService = cacheService,
        _timingService = timingService ?? AyatTimingService(),
        _wordTimingService = wordTimingService ?? WordTimingService(),
        _quaWordTimingService = quaWordTimingService ?? QuaWordTimingService() {
    // Configure native media audio focus + wake lock so recitation continues
    // cleanly when the user locks the screen or switches apps.
    unawaited(
      _player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: true,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
          ),
        ),
      ).catchError((_) {}),
    );
    _posSub = _player.onPositionChanged.listen(_onPosition);
    _durSub = _player.onDurationChanged.listen((dur) {
      if (_playingVerse == null) return;
      _duration = dur;
      _emitSnapshot();
    });
  }

  final AudioCacheService? _cacheService;
  final AyatTimingService _timingService;
  final WordTimingService _wordTimingService;
  final QuaWordTimingService _quaWordTimingService;
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _completeSub;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;

  int? _playingVerse;
  int? _previousVerse;
  int? _endVerse;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPaused = false;
  bool _isContinuousSurah = false;
  SurahTimingTable? _activeTiming;
  SurahWordTimingTable? _activeWordTiming;
  int? _activeWordNumber;
  WordSyncState? _activeWordSync;
  Timer? _wordSyncTicker;
  int _anchorPosMs = 0;
  int _anchorWallMs = 0;
  /// True only after a real `onPositionChanged` event arrives following play/seek,
  /// preventing the word highlight from racing ahead while buffering over WiFi/4G.
  bool _hasRealPosTick = false;
  void Function(AudioPlaybackSnapshot snapshot)? _onSnapshot;

  // For continuous full-Surah range/repeat playback & instant same-Surah seeking
  int? _activeReadId;
  int? _activeSurahNumber;
  int? _rangeEndMs;
  int? _rangeStartMs;
  int? _pendingSeekStartMs;
  DateTime? _seekGuardUntil;
  int _remainingRepeats = 1;
  double _activeRate = 1.0;

  int? get playingVerse => _playingVerse;
  SurahTimingTable? get activeTiming => _activeTiming;

  Future<SurahTimingTable?> preloadTiming({
    required int readId,
    required int surahNumber,
    required int expectedVerseCount,
  }) =>
      _timingService.loadTiming(
        readId: readId,
        surahNumber: surahNumber,
        expectedVerseCount: expectedVerseCount,
      );

  void _setAnchorPosition(int posMs, {bool realTick = false}) {
    _anchorPosMs = posMs;
    _anchorWallMs = DateTime.now().millisecondsSinceEpoch;
    if (realTick) _hasRealPosTick = true;
  }

  void _startWordTickerIfNeeded() {
    _wordSyncTicker?.cancel();
    _wordSyncTicker = null;
    if (_activeWordTiming == null || _isPaused || _playingVerse == null) return;
    // 45ms local interpolation bridges Android's ~220ms onPositionChanged gap
    // with strict anti-runaway clamping (+300ms max lead) so highlights NEVER
    // race ahead during buffering, network stalls, or long Tajweed pauses!
    _wordSyncTicker = Timer.periodic(const Duration(milliseconds: 45), (_) {
      final wt = _activeWordTiming;
      final pv = _playingVerse;
      if (wt == null ||
          pv == null ||
          _isPaused ||
          _pendingSeekStartMs != null ||
          !_hasRealPosTick) {
        return;
      }
      final elapsedWall = DateTime.now().millisecondsSinceEpoch - _anchorWallMs;
      final rawLead = (elapsedWall * _activeRate).round();
      final clampedLead = rawLead.clamp(0, 300);
      var estPosMs = _anchorPosMs + clampedLead;
      if (wt.ayahs.isNotEmpty && estPosMs > wt.ayahs.last.endMs) {
        estPosMs = wt.ayahs.last.endMs;
      }
      final matchedAyah = wt.ayahAtPositionMs(estPosMs);
      if (matchedAyah != null && matchedAyah != _playingVerse) {
        _previousVerse = _playingVerse;
        _playingVerse = matchedAyah;
      }
      final nextSync = _playingVerse != null
          ? wt.syncStateAtPositionMs(_playingVerse!, estPosMs)
          : null;
      if (nextSync != _activeWordSync || matchedAyah != pv) {
        _activeWordSync = nextSync;
        _activeWordNumber = nextSync?.wordNumber;
        _emitSnapshot();
      }
    });
  }

  void _stopWordTicker() {
    _wordSyncTicker?.cancel();
    _wordSyncTicker = null;
  }

  void _onPosition(Duration pos) {
    if (_playingVerse == null) return;
    _position = pos;

    if (_isContinuousSurah && _activeTiming != null) {
      // Prevent Android players from flashing verse 1 while seeking to a later startVerse.
      final pendingStart = _pendingSeekStartMs;
      if (pendingStart != null) {
        final reachedTarget = pos.inMilliseconds >= (pendingStart - 450);
        final expired = _seekGuardUntil != null && DateTime.now().isAfter(_seekGuardUntil!);
        if (!reachedTarget && !expired) {
          return;
        }
        _pendingSeekStartMs = null;
        _seekGuardUntil = null;
      }

      _setAnchorPosition(pos.inMilliseconds, realTick: true);

      final matched = _activeTiming!.ayahAtPositionMs(pos.inMilliseconds);
      if (matched != null && matched != _playingVerse) {
        _previousVerse = _playingVerse;
        _playingVerse = matched;
      }

      if (_activeWordTiming != null && _playingVerse != null) {
        _activeWordSync = _activeWordTiming!.syncStateAtPositionMs(_playingVerse!, pos.inMilliseconds);
        _activeWordNumber = _activeWordSync?.wordNumber;
      } else {
        _activeWordSync = null;
        _activeWordNumber = null;
      }

      final endBound = _rangeEndMs;
      if (endBound != null && pos.inMilliseconds >= endBound) {
        if (_remainingRepeats > 1 && _rangeStartMs != null) {
          _remainingRepeats -= 1;
          unawaited(_player.seek(Duration(milliseconds: _rangeStartMs!)));
        } else {
          unawaited(stop());
          return;
        }
      }
    }

    _emitSnapshot();
  }

  void _emitSnapshot() {
    _onSnapshot?.call(AudioPlaybackSnapshot(
      playingVerse: _playingVerse,
      previousVerse: _previousVerse,
      endVerse: _endVerse,
      position: _position,
      duration: _duration,
      isPaused: _isPaused,
      isContinuousSurah: _isContinuousSurah,
      activeWordNumber: _activeWordNumber,
      wordSync: _activeWordSync,
      hasWordSync: _activeWordTiming != null,
    ));
  }

  /// Streams or plays cached continuous full-Surah MP3 from `mp3quran.net`
  /// synchronized millisecond-by-millisecond with `AyatTimingService`.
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
    // FAST PATH: same reciter & same Surah already loaded -> instant seek (zero stop/rebuffer!)
    if (_isContinuousSurah &&
        _activeReadId == reciter.readId &&
        _activeSurahNumber == surahNumber &&
        _activeTiming != null) {
      final startSpan = _activeTiming!.spanForAyah(startVerse);
      final endSpan = (endVerse != null) ? _activeTiming!.spanForAyah(endVerse) : null;
      if (startSpan != null) {
        final targetStartMs = startSpan.startMs > 0 ? startSpan.startMs : 0;
        _onSnapshot = onSnapshot;
        _previousVerse = _playingVerse;
        _playingVerse = startVerse;
        _endVerse = endVerse ?? expectedVerseCount;
        _rangeStartMs = (startVerse > 1 || endSpan != null) ? targetStartMs : null;
        _rangeEndMs = endSpan?.endMs;
        _remainingRepeats = repeatCount;
        _activeRate = playbackRate;
        _pendingSeekStartMs = targetStartMs > 0 ? targetStartMs : null;
        _seekGuardUntil = targetStartMs > 0 ? DateTime.now().add(const Duration(seconds: 2)) : null;
        _position = Duration(milliseconds: targetStartMs);
        _hasRealPosTick = false;
        _setAnchorPosition(targetStartMs);
        _activeWordSync = _activeWordTiming?.syncStateAtPositionMs(startVerse, targetStartMs);
        _activeWordNumber = _activeWordSync?.wordNumber;
        onStateChange(_playingVerse);
        _emitSnapshot();
        await _player.seek(Duration(milliseconds: targetStartMs));
        if (_isPaused) {
          _isPaused = false;
          await _player.setPlaybackRate(playbackRate);
          await _player.resume();
          _emitSnapshot();
        }
        _startWordTickerIfNeeded();
        return _activeTiming;
      }
    }

    await _completeSub?.cancel();
    _completeSub = null;
    await _player.stop();

    _onSnapshot = onSnapshot;
    _isContinuousSurah = true;
    _activeReadId = reciter.readId;
    _activeSurahNumber = surahNumber;
    _activeWordTiming = null;
    _activeWordNumber = null;
    _activeWordSync = null;
    _hasRealPosTick = false;
    _stopWordTicker();
    _previousVerse = _playingVerse;
    _playingVerse = startVerse;
    _endVerse = endVerse ?? expectedVerseCount;
    _position = Duration.zero;
    _duration = Duration.zero;
    _isPaused = false;
    _remainingRepeats = repeatCount;
    _activeRate = playbackRate;
    _rangeStartMs = null;
    _rangeEndMs = null;
    _pendingSeekStartMs = null;
    _seekGuardUntil = null;
    onStateChange(_playingVerse);
    _emitSnapshot();

    final cachedSurah = await _cacheService?.getCachedSurahFile(reciter.readId, surahNumber);

    // 1. Primary (Hafs, Warsh & Qalun): QUD Technologies QUA v5.2.0 letter-verified
    //    word timestamps — exact byte-for-byte mp3quran.net match for 36 reciters
    //    (works offline too!), plus 13 live-verified Tarteel/QDC/TVQuran streams.
    // 2. Backup (Hafs online): Quran.com API v4 (covers e.g. Husary Muallim 332).
    // 3. Fallback: mp3quran.net ayah timing + Tajweed-weighted phonetic model.
    SurahWordTimingTable? wordTable;
    if (cachedSurah != null) {
      if (_quaWordTimingService.supportsExactOfflineReadId(reciter.readId)) {
        wordTable = await _quaWordTimingService.loadWordTiming(
          readId: reciter.readId,
          riwaya: reciter.riwaya,
          surahNumber: surahNumber,
          expectedVerseCount: expectedVerseCount,
          exactMp3QuranOnly: true,
        );
      }
    } else {
      if (_quaWordTimingService.supportsStreamReadId(reciter.readId)) {
        wordTable = await _quaWordTimingService.loadWordTiming(
          readId: reciter.readId,
          riwaya: reciter.riwaya,
          surahNumber: surahNumber,
          expectedVerseCount: expectedVerseCount,
          exactMp3QuranOnly: false,
        );
      }
      if (wordTable == null &&
          reciter.riwaya == QuranRiwaya.hafs &&
          _wordTimingService.supportsReadId(reciter.readId)) {
        wordTable = await _wordTimingService.loadWordTiming(
          readId: reciter.readId,
          surahNumber: surahNumber,
          expectedVerseCount: expectedVerseCount,
          verses: verses,
        );
      }
    }

    SurahTimingTable? timing;
    if (wordTable != null) {
      _activeWordTiming = wordTable;
      timing = SurahTimingTable(
        readId: reciter.readId,
        surahNumber: surahNumber,
        hasBasmalahZero: false,
        verses: [
          for (final a in wordTable.ayahs)
            AyahTimingSpan(ayah: a.ayah, startMs: a.startMs, endMs: a.endMs),
        ],
      );
    } else {
      timing = await _timingService.loadTiming(
        readId: reciter.readId,
        surahNumber: surahNumber,
        expectedVerseCount: expectedVerseCount,
      );
      // Tier 2 (ALL other 63 reciters, Warsh, Qalun, & offline cached MP3s):
      // Build a Tajweed-aware phonetic word timing table anchored strictly to
      // the ayah's real mp3quran.net [startMs, endMs] timestamps!
      if (timing != null && verses != null && verses.isNotEmpty) {
        _activeWordTiming = SurahWordTimingTable.buildTajweedWeightedTable(
          readId: reciter.readId,
          surahNumber: surahNumber,
          ayahTiming: timing,
          verses: verses,
        );
      }
    }
    _activeTiming = timing;

    final startSpan = timing?.spanForAyah(startVerse);
    final endSpan = (endVerse != null) ? timing?.spanForAyah(endVerse) : null;
    if (startSpan != null && (startVerse > 1 || endSpan != null)) {
      _rangeStartMs = startSpan.startMs;
    }
    if (endSpan != null) {
      _rangeEndMs = endSpan.endMs;
    }

    _completeSub = _player.onPlayerComplete.listen((_) async {
      if (_remainingRepeats > 1 && _isContinuousSurah) {
        _remainingRepeats -= 1;
        await _player.seek(Duration(milliseconds: _rangeStartMs ?? 0));
        await _player.setPlaybackRate(_activeRate);
        await _player.resume();
      } else {
        await stop(onStateChange: onStateChange);
      }
    });

    final targetStartMs = (startSpan != null && startSpan.startMs > 0) ? startSpan.startMs : 0;
    if (targetStartMs > 0) {
      _pendingSeekStartMs = targetStartMs;
      _seekGuardUntil = DateTime.now().add(const Duration(seconds: 3));
      _position = Duration(milliseconds: targetStartMs);
    }
    _setAnchorPosition(targetStartMs);
    _activeWordSync = _activeWordTiming?.syncStateAtPositionMs(startVerse, targetStartMs);
    _activeWordNumber = _activeWordSync?.wordNumber;

    await _player.setPlaybackRate(playbackRate);
    if (cachedSurah != null) {
      await _player.play(
        DeviceFileSource(cachedSurah.path),
        position: targetStartMs > 0 ? Duration(milliseconds: targetStartMs) : null,
      );
    } else if (wordTable != null) {
      await _player.play(
        UrlSource(wordTable.audioUrl),
        position: targetStartMs > 0 ? Duration(milliseconds: targetStartMs) : null,
      );
    } else {
      await _player.play(
        UrlSource(reciter.surahMp3Url(surahNumber)),
        position: targetStartMs > 0 ? Duration(milliseconds: targetStartMs) : null,
      );
    }

    if (targetStartMs > 0) {
      await _player.seek(Duration(milliseconds: targetStartMs));
      _position = Duration(milliseconds: targetStartMs);
      _hasRealPosTick = false;
      _setAnchorPosition(targetStartMs);
    }
    _startWordTickerIfNeeded();
    _emitSnapshot();
    return timing;
  }

  /// Legacy per-verse playback path (EveryAyah) retained as fallback when unit tests mock it.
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
    await _completeSub?.cancel();
    _completeSub = null;
    await _player.stop();

    _isContinuousSurah = false;
    _activeReadId = null;
    _activeSurahNumber = null;
    _stopWordTicker();
    _hasRealPosTick = false;
    _activeTiming = null;
    _activeWordTiming = null;
    _activeWordNumber = null;
    _activeWordSync = null;
    _rangeStartMs = null;
    _rangeEndMs = null;
    _pendingSeekStartMs = null;
    _seekGuardUntil = null;
    _onSnapshot = onSnapshot;
    _previousVerse = _playingVerse;
    _playingVerse = verseNumber;
    _endVerse = autoAdvanceEndVerse;
    _position = Duration.zero;
    _duration = Duration.zero;
    _isPaused = false;
    onStateChange(_playingVerse);
    _emitSnapshot();

    final sStr = surahNumber.toString().padLeft(3, '0');
    final vStr = verseNumber.toString().padLeft(3, '0');
    final url = '${audioEdition.baseUrl}$sStr$vStr.mp3';

    var remaining = repeatCount;

    _completeSub = _player.onPlayerComplete.listen((_) async {
      if (remaining > 1) {
        remaining -= 1;
        _position = Duration.zero;
        await _player.seek(Duration.zero);
        await _player.setPlaybackRate(playbackRate);
        await _player.resume();
        _emitSnapshot();
      } else if (autoAdvanceEndVerse != null && verseNumber < autoAdvanceEndVerse) {
        await playVerse(
          audioEdition: audioEdition,
          surahNumber: surahNumber,
          verseNumber: verseNumber + 1,
          repeatCount: repeatCount,
          playbackRate: playbackRate,
          autoAdvanceEndVerse: autoAdvanceEndVerse,
          onStateChange: onStateChange,
          onSnapshot: onSnapshot,
        );
      } else {
        await stop(onStateChange: onStateChange);
      }
    });

    await _player.setPlaybackRate(playbackRate);

    final cached = await _cacheService?.getCachedFile(
      audioEdition.audioEditionId,
      surahNumber,
      verseNumber,
    );
    if (cached != null) {
      await _player.play(DeviceFileSource(cached.path));
    } else {
      await _player.play(UrlSource(url));
    }
  }

  Future<void> setPlaybackRateLive(double rate) async {
    _activeRate = rate;
    if (_playingVerse != null) {
      await _player.setPlaybackRate(rate);
    }
  }

  Future<void> pause() async {
    if (_playingVerse == null || _isPaused) return;
    _stopWordTicker();
    await _player.pause();
    _isPaused = true;
    _emitSnapshot();
  }

  Future<void> resume() async {
    if (_playingVerse == null || !_isPaused) return;
    await _player.resume();
    _isPaused = false;
    _setAnchorPosition(_position.inMilliseconds);
    _startWordTickerIfNeeded();
    _emitSnapshot();
  }

  Future<void> seek(Duration position) async {
    if (_playingVerse == null) return;
    await _player.seek(position);
    _position = position;
    if (_isContinuousSurah && _activeTiming != null) {
      final matched = _activeTiming!.ayahAtPositionMs(position.inMilliseconds);
      if (matched != null) {
        _previousVerse = _playingVerse;
        _playingVerse = matched;
      }
      _activeWordSync = _activeWordTiming != null && _playingVerse != null
          ? _activeWordTiming!.syncStateAtPositionMs(_playingVerse!, position.inMilliseconds)
          : null;
      _activeWordNumber = _activeWordSync?.wordNumber;
    }
    _setAnchorPosition(position.inMilliseconds);
    _emitSnapshot();
  }

  Future<void> stop({void Function(int? verse)? onStateChange}) async {
    await _completeSub?.cancel();
    _completeSub = null;
    await _player.stop();
    _previousVerse = null;
    _playingVerse = null;
    _endVerse = null;
    _position = Duration.zero;
    _duration = Duration.zero;
    _isPaused = false;
    _isContinuousSurah = false;
    _activeReadId = null;
    _activeSurahNumber = null;
    _stopWordTicker();
    _hasRealPosTick = false;
    _activeTiming = null;
    _activeWordTiming = null;
    _activeWordNumber = null;
    _activeWordSync = null;
    _rangeStartMs = null;
    _rangeEndMs = null;
    _pendingSeekStartMs = null;
    _seekGuardUntil = null;
    onStateChange?.call(null);
    _emitSnapshot();
  }

  void dispose() {
    _stopWordTicker();
    _completeSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _player.dispose();
  }
}
