import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import '../../domain/models/quran_models.dart';
import 'audio_cache_service.dart';

class AudioPlaybackSnapshot {
  const AudioPlaybackSnapshot({
    this.playingVerse,
    this.previousVerse,
    this.endVerse,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.isPaused = false,
  });

  final int? playingVerse;
  final int? previousVerse;
  final int? endVerse;
  final Duration position;
  final Duration duration;
  final bool isPaused;

  bool get isActive => playingVerse != null;

  double get progressFraction {
    if (duration.inMilliseconds <= 0) return 0;
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }
}

class AudioPlaybackService {
  AudioPlaybackService({AudioCacheService? cacheService}) : _cacheService = cacheService {
    _posSub = _player.onPositionChanged.listen((pos) {
      if (_playingVerse == null) return;
      _position = pos;
      _emitSnapshot();
    });
    _durSub = _player.onDurationChanged.listen((dur) {
      if (_playingVerse == null) return;
      _duration = dur;
      _emitSnapshot();
    });
  }

  final AudioCacheService? _cacheService;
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
  void Function(AudioPlaybackSnapshot snapshot)? _onSnapshot;

  int? get playingVerse => _playingVerse;

  void _emitSnapshot() {
    _onSnapshot?.call(AudioPlaybackSnapshot(
      playingVerse: _playingVerse,
      previousVerse: _previousVerse,
      endVerse: _endVerse,
      position: _position,
      duration: _duration,
      isPaused: _isPaused,
    ));
  }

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

    // Prefer verified offline local MP3 cache when available; stream otherwise.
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

  Future<void> pause() async {
    if (_playingVerse == null || _isPaused) return;
    await _player.pause();
    _isPaused = true;
    _emitSnapshot();
  }

  Future<void> resume() async {
    if (_playingVerse == null || !_isPaused) return;
    await _player.resume();
    _isPaused = false;
    _emitSnapshot();
  }

  Future<void> seek(Duration position) async {
    if (_playingVerse == null) return;
    await _player.seek(position);
    _position = position;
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
    onStateChange?.call(null);
    _emitSnapshot();
  }

  void dispose() {
    _completeSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _player.dispose();
  }
}
