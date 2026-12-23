import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Verified local file paths for the downloaded `Abdou/quran-asr-small` model
/// and optional neural `silero_vad.onnx` voice-activity detector.
class RecitationModelPaths {
  const RecitationModelPaths({
    required this.modelPath,
    required this.tokensPath,
    required this.modelBytes,
    this.vadPath,
  });

  final String modelPath;
  final String tokensPath;
  final int modelBytes;

  /// Optional path to `silero_vad.onnx` (`643 KB`). When `null`, the engine
  /// seamlessly uses its built-in adaptive energy VAD.
  final String? vadPath;
}

/// Manages one-time opt-in download, verification, and deletion of the
/// MIT-licensed `Abdou/quran-asr-small` offline speech model (`34.4 MB` int8 ONNX).
///
/// Keeping the model outside the APK preserves Mathani's ~27 MB install size;
/// once downloaded, recitation tracking runs **100% offline on-device** with
/// zero audio ever leaving the user's phone.
class RecitationModelService {
  static const String modelRepo = 'Abdou/quran-asr-small';
  static const String modelFileName = 'model.int8.onnx';
  static const String tokensFileName = 'tokens.txt';
  static const String vadFileName = 'silero_vad.onnx';
  static const int expectedModelBytes = 36081762; // 34.4 MB exact verified size
  static const int expectedTokensBytes = 180;
  static const int expectedVadBytes = 643854; // 628.8 KB official k2-fsa Silero VAD

  static const String _modelUrl =
      'https://huggingface.co/Abdou/quran-asr-small/resolve/main/model.int8.onnx';
  static const String _tokensUrl =
      'https://huggingface.co/Abdou/quran-asr-small/resolve/main/tokens.txt';
  static const String _vadUrl =
      'https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/silero_vad.onnx';

  bool _cancelRequested = false;

  Future<Directory> _modelDir() async {
    final root = await getApplicationSupportDirectory();
    return Directory(p.join(root.path, 'asr_models', 'quran_asr_small_v1'));
  }

  /// Returns verified local paths if the full model is already downloaded, else `null`.
  Future<RecitationModelPaths?> getReadyModel() async {
    try {
      final dir = await _modelDir();
      final modelFile = File(p.join(dir.path, modelFileName));
      final tokensFile = File(p.join(dir.path, tokensFileName));
      final vadFile = File(p.join(dir.path, vadFileName));
      if (!await modelFile.exists() || !await tokensFile.exists()) return null;
      final mLen = await modelFile.length();
      final tLen = await tokensFile.length();
      if (mLen != expectedModelBytes || tLen < 50) return null;
      String? validVad;
      if (await vadFile.exists() && await vadFile.length() == expectedVadBytes) {
        validVad = vadFile.path;
      }
      return RecitationModelPaths(
        modelPath: modelFile.path,
        tokensPath: tokensFile.path,
        modelBytes: mLen,
        vadPath: validVad,
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> isDownloaded() async => (await getReadyModel()) != null;

  /// Best-effort background backfill of `silero_vad.onnx` (`629 KB`) for users
  /// who downloaded the Phase 1 model before neural VAD was added.
  /// Never throws or blocks offline use.
  Future<RecitationModelPaths> ensureVadIfMissing(RecitationModelPaths base) async {
    if (base.vadPath != null) return base;
    return _tryEnsureVad(base);
  }

  void cancelDownload() {
    _cancelRequested = true;
  }

  /// Downloads `tokens.txt` and `model.int8.onnx` atomically via `.part` files.
  /// Reports `progress` in `0.0..1.0` and throws a descriptive exception on failure
  /// or returns `null` if cancelled by the user.
  Future<RecitationModelPaths?> downloadModel({
    required void Function(double progress, int receivedBytes, int totalBytes) onProgress,
  }) async {
    _cancelRequested = false;
    final existing = await getReadyModel();
    if (existing != null) {
      // Backfill optional Silero VAD (629 KB) for users upgrading from Phase 1.
      final upgraded = existing.vadPath != null ? existing : await _tryEnsureVad(existing);
      onProgress(1.0, upgraded.modelBytes, upgraded.modelBytes);
      return upgraded;
    }

    final dir = await _modelDir();
    await dir.create(recursive: true);
    final tokensFile = File(p.join(dir.path, tokensFileName));
    final modelFile = File(p.join(dir.path, modelFileName));
    final vadFile = File(p.join(dir.path, vadFileName));
    final tokensPart = File('${tokensFile.path}.part');
    final modelPart = File('${modelFile.path}.part');
    final vadPart = File('${vadFile.path}.part');

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      // 1. Download tiny tokens.txt (180 B)
      await _downloadFile(
        client: client,
        url: _tokensUrl,
        dest: tokensPart,
        onChunk: (_, _) {},
      );
      if (_cancelRequested) {
        await _safeDelete(tokensPart);
        return null;
      }
      if (await tokensFile.exists()) await tokensFile.delete();
      await tokensPart.rename(tokensFile.path);

      // 2. Download optional Silero VAD (629 KB) — best effort, never blocks ASR.
      String? validVad;
      try {
        final vGot = await _downloadFile(
          client: client,
          url: _vadUrl,
          dest: vadPart,
          onChunk: (_, _) {},
        );
        if (!_cancelRequested && vGot == expectedVadBytes) {
          if (await vadFile.exists()) await vadFile.delete();
          await vadPart.rename(vadFile.path);
          validVad = vadFile.path;
        } else {
          await _safeDelete(vadPart);
        }
      } catch (_) {
        await _safeDelete(vadPart);
      }
      if (_cancelRequested) return null;

      // 3. Download model.int8.onnx (34.4 MB) with exact byte verification
      final received = await _downloadFile(
        client: client,
        url: _modelUrl,
        dest: modelPart,
        onChunk: (got, total) {
          final effTotal = total > 0 ? total : expectedModelBytes;
          onProgress((got / effTotal).clamp(0.0, 0.99), got, effTotal);
        },
      );
      if (_cancelRequested) {
        await _safeDelete(modelPart);
        return null;
      }
      if (received != expectedModelBytes) {
        await _safeDelete(modelPart);
        throw StateError('حجم النموذج غير مكتمل ($received / $expectedModelBytes)');
      }
      if (await modelFile.exists()) await modelFile.delete();
      await modelPart.rename(modelFile.path);

      onProgress(1.0, received, received);
      return RecitationModelPaths(
        modelPath: modelFile.path,
        tokensPath: tokensFile.path,
        modelBytes: received,
        vadPath: validVad,
      );
    } catch (_) {
      await _safeDelete(tokensPart);
      await _safeDelete(vadPart);
      await _safeDelete(modelPart);
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  Future<RecitationModelPaths> _tryEnsureVad(RecitationModelPaths base) async {
    final dir = await _modelDir();
    final vadFile = File(p.join(dir.path, vadFileName));
    final vadPart = File('${vadFile.path}.part');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final got = await _downloadFile(
        client: client,
        url: _vadUrl,
        dest: vadPart,
        onChunk: (_, _) {},
      );
      if (got == expectedVadBytes) {
        if (await vadFile.exists()) await vadFile.delete();
        await vadPart.rename(vadFile.path);
        return RecitationModelPaths(
          modelPath: base.modelPath,
          tokensPath: base.tokensPath,
          modelBytes: base.modelBytes,
          vadPath: vadFile.path,
        );
      }
      await _safeDelete(vadPart);
    } catch (_) {
      await _safeDelete(vadPart);
    } finally {
      client.close(force: true);
    }
    return base;
  }

  Future<int> _downloadFile({
    required HttpClient client,
    required String url,
    required File dest,
    required void Function(int received, int total) onChunk,
  }) async {
    final uri = Uri.parse(url);
    final req = await client.getUrl(uri);
    req.followRedirects = true;
    req.maxRedirects = 8;
    req.headers.set('User-Agent', 'Mathani/1.0');
    final res = await req.close().timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) {
      throw HttpException('HTTP ${res.statusCode}', uri: uri);
    }

    final total = res.contentLength;
    final sink = dest.openWrite();
    var received = 0;
    try {
      await for (final chunk in res.timeout(const Duration(seconds: 45))) {
        if (_cancelRequested) break;
        sink.add(chunk);
        received += chunk.length;
        onChunk(received, total);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
    return received;
  }

  Future<void> deleteModel() async {
    try {
      final dir = await _modelDir();
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (_) {}
  }

  Future<void> _safeDelete(File f) async {
    try {
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
