import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import '../../domain/models/quran_models.dart';
import 'audio_cache_service.dart';

class AudioPlaybackService {
  AudioPlaybackService({AudioCacheService? cacheService}) : _cacheService = cacheService;

  final AudioCacheService? _cacheService;
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _completeSub;

  int? _playingVerse;
  int? get playingVerse => _playingVerse;

  Future<void> playVerse({
    required AudioEdition audioEdition,
    required int surahNumber,
    required int verseNumber,
    required int repeatCount,
    double playbackRate = 1.0,
    int? autoAdvanceEndVerse,
    required void Function(int? verse) onStateChange,
  }) async {
    await stop(onStateChange: onStateChange);
    final sStr = surahNumber.toString().padLeft(3, '0');
    final vStr = verseNumber.toString().padLeft(3, '0');
    final url = '${audioEdition.baseUrl}$sStr$vStr.mp3';

    var remaining = repeatCount;
    _playingVerse = verseNumber;
    onStateChange(_playingVerse);

    _completeSub = _player.onPlayerComplete.listen((_) async {
      if (remaining > 1) {
        remaining -= 1;
        await _player.seek(Duration.zero);
        await _player.setPlaybackRate(playbackRate);
        await _player.resume();
      } else if (autoAdvanceEndVerse != null && verseNumber < autoAdvanceEndVerse) {
        await playVerse(
          audioEdition: audioEdition,
          surahNumber: surahNumber,
          verseNumber: verseNumber + 1,
          repeatCount: repeatCount,
          playbackRate: playbackRate,
          autoAdvanceEndVerse: autoAdvanceEndVerse,
          onStateChange: onStateChange,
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

  Future<void> stop({void Function(int? verse)? onStateChange}) async {
    await _completeSub?.cancel();
    _completeSub = null;
    await _player.stop();
    _playingVerse = null;
    onStateChange?.call(null);
  }

  void dispose() {
    _completeSub?.cancel();
    _player.dispose();
  }
}
