import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/models/quran_models.dart';

class AudioPackStatus {
  const AudioPackStatus({
    required this.audioEditionId,
    required this.surahNumber,
    required this.cachedCount,
    required this.totalVerses,
    required this.bytes,
  });

  final String audioEditionId;
  final int surahNumber;
  final int cachedCount;
  final int totalVerses;
  final int bytes;

  bool get isComplete => totalVerses > 0 && cachedCount >= totalVerses;
}

/// Manages local offline MP3 downloads inside app support storage.
/// Atomic `.part` writes ensure interrupted downloads never leave corrupt audio files.
class AudioCacheService {
  static const int _minValidBytes = 1024;

  Future<Directory> _baseDir() async {
    final root = await getApplicationSupportDirectory();
    final dir = Directory(p.join(root.path, 'audio_cache'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> _surahDir(String audioEditionId, int surahNumber) async {
    final base = await _baseDir();
    final sStr = surahNumber.toString().padLeft(3, '0');
    return Directory(p.join(base.path, audioEditionId, sStr));
  }

  String _fileName(int surahNumber, int verseNumber) =>
      '${surahNumber.toString().padLeft(3, '0')}${verseNumber.toString().padLeft(3, '0')}.mp3';

  Future<File?> getCachedSurahFile(int readId, int surahNumber) async {
    final base = await _baseDir();
    final sStr = surahNumber.toString().padLeft(3, '0');
    final file = File(p.join(base.path, 'mp3quran', '$readId', '$sStr.mp3'));
    if (await file.exists() && await file.length() > 16384) {
      return file;
    }
    return null;
  }

  Future<File> downloadFullSurahMp3({
    required ReciterInfo reciter,
    required int surahNumber,
    required void Function(int receivedBytes, int totalBytes) onProgress,
    bool Function()? isCancelled,
  }) async {
    final base = await _baseDir();
    final sStr = surahNumber.toString().padLeft(3, '0');
    final target = File(p.join(base.path, 'mp3quran', '${reciter.readId}', '$sStr.mp3'));
    await target.parent.create(recursive: true);
    if (await target.exists() && await target.length() > 16384) {
      return target;
    }
    final temp = File('${target.path}.part');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(Uri.parse(reciter.surahMp3Url(surahNumber)));
      final res = await req.close();
      if (res.statusCode != 200) {
        throw HttpException('HTTP ${res.statusCode} for ${reciter.surahMp3Url(surahNumber)}');
      }
      final total = res.contentLength;
      var received = 0;
      final sink = temp.openWrite();
      try {
        await for (final chunk in res) {
          if (isCancelled?.call() == true) {
            await sink.close();
            if (await temp.exists()) await temp.delete();
            throw const FileSystemException('Download cancelled');
          }
          sink.add(chunk);
          received += chunk.length;
          onProgress(received, total);
        }
      } finally {
        await sink.close();
      }
      if (await temp.length() <= 16384) {
        await temp.delete();
        throw const FormatException('Downloaded MP3 too small');
      }
      await temp.rename(target.path);
      return target;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> deleteFullSurahMp3(int readId, int surahNumber) async {
    final base = await _baseDir();
    final sStr = surahNumber.toString().padLeft(3, '0');
    final file = File(p.join(base.path, 'mp3quran', '$readId', '$sStr.mp3'));
    if (await file.exists()) await file.delete();
  }

  Future<File?> getCachedFile(String audioEditionId, int surahNumber, int verseNumber) async {
    final dir = await _surahDir(audioEditionId, surahNumber);
    final file = File(p.join(dir.path, _fileName(surahNumber, verseNumber)));
    if (await file.exists() && await file.length() > _minValidBytes) {
      return file;
    }
    return null;
  }

  Future<AudioPackStatus> inspectSurahPack({
    required String audioEditionId,
    required int surahNumber,
    required int totalVerses,
  }) async {
    final dir = await _surahDir(audioEditionId, surahNumber);
    if (!await dir.exists()) {
      return AudioPackStatus(
        audioEditionId: audioEditionId,
        surahNumber: surahNumber,
        cachedCount: 0,
        totalVerses: totalVerses,
        bytes: 0,
      );
    }
    var count = 0;
    var bytes = 0;
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.mp3')) {
        final len = await entity.length();
        if (len > _minValidBytes) {
          count++;
          bytes += len;
        }
      }
    }
    return AudioPackStatus(
      audioEditionId: audioEditionId,
      surahNumber: surahNumber,
      cachedCount: count,
      totalVerses: totalVerses,
      bytes: bytes,
    );
  }

  Future<void> downloadSurahPack({
    required AudioEdition edition,
    required int surahNumber,
    required int totalVerses,
    required void Function(int done, int total) onProgress,
    bool Function()? isCancelled,
  }) async {
    final dir = await _surahDir(edition.audioEditionId, surahNumber);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      for (var v = 1; v <= totalVerses; v++) {
        if (isCancelled?.call() == true) break;

        final fileName = _fileName(surahNumber, v);
        final target = File(p.join(dir.path, fileName));
        if (await target.exists() && await target.length() > _minValidBytes) {
          onProgress(v, totalVerses);
          continue;
        }

        final temp = File('${target.path}.part');
        final uri = Uri.parse('${edition.baseUrl}$fileName');
        final req = await client.getUrl(uri);
        final res = await req.close();
        if (res.statusCode != 200) {
          throw HttpException('HTTP ${res.statusCode} for $fileName', uri: uri);
        }

        final sink = temp.openWrite();
        try {
          await res.pipe(sink);
        } finally {
          await sink.close();
        }

        if (await temp.length() <= _minValidBytes) {
          await temp.delete();
          throw FormatException('Empty/invalid MP3 received for $fileName');
        }
        await temp.rename(target.path);
        onProgress(v, totalVerses);
      }
    } finally {
      client.close(force: true);
    }
  }

  Future<void> deleteSurahPack(String audioEditionId, int surahNumber) async {
    final dir = await _surahDir(audioEditionId, surahNumber);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }
}
