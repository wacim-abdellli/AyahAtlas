import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:record/record.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;

import 'recitation_model_service.dart';

/// Event emitted from the background `sherpa_onnx` Isolate.
class AsrTranscriptEvent {
  const AsrTranscriptEvent({
    required this.text,
    required this.isFinal,
    required this.latencyMs,
  });

  final String text;
  final bool isFinal;
  final int latencyMs;
}

class _WorkerInitArgs {
  const _WorkerInitArgs({
    required this.replyPort,
    required this.modelPath,
    required this.tokensPath,
    required this.numThreads,
  });

  final SendPort replyPort;
  final String modelPath;
  final String tokensPath;
  final int numThreads;
}

void _asrWorkerMain(_WorkerInitArgs args) {
  final cmdPort = ReceivePort();
  sherpa_onnx.OfflineRecognizer? recognizer;
  try {
    sherpa_onnx.initBindings();
    final config = sherpa_onnx.OfflineRecognizerConfig(
      model: sherpa_onnx.OfflineModelConfig(
        zipformerCtc: sherpa_onnx.OfflineZipformerCtcModelConfig(
          model: args.modelPath,
        ),
        tokens: args.tokensPath,
        numThreads: args.numThreads,
        provider: 'cpu',
      ),
    );
    recognizer = sherpa_onnx.OfflineRecognizer(config);
    args.replyPort.send({'type': 'ready', 'cmdPort': cmdPort.sendPort});
  } catch (e) {
    args.replyPort.send({'type': 'error', 'message': e.toString()});
    cmdPort.close();
    return;
  }

  cmdPort.listen((msg) {
    if (msg is! Map<String, dynamic>) return;
    final cmd = msg['cmd'];
    if (cmd == 'dispose') {
      recognizer?.free();
      recognizer = null;
      cmdPort.close();
      return;
    }
    if (cmd == 'decode') {
      final rec = recognizer;
      if (rec == null) return;
      final id = msg['id'] as int;
      final samples = msg['samples'] as Float32List;
      final isFinal = msg['isFinal'] as bool;
      final sw = Stopwatch()..start();
      sherpa_onnx.OfflineStream? stream;
      try {
        stream = rec.createStream();
        stream.acceptWaveform(samples: samples, sampleRate: 16000);
        rec.decode(stream);
        final rawText = rec.getResult(stream).text;
        sw.stop();
        args.replyPort.send({
          'type': 'result',
          'id': id,
          'text': rawText,
          'isFinal': isFinal,
          'latencyMs': sw.elapsedMilliseconds,
        });
      } catch (e) {
        sw.stop();
        args.replyPort.send({
          'type': 'result',
          'id': id,
          'text': '',
          'isFinal': isFinal,
          'latencyMs': sw.elapsedMilliseconds,
          'error': e.toString(),
        });
      } finally {
        stream?.free();
      }
    }
  });
}

/// On-device streaming microphone + adaptive-VAD + `sherpa_onnx` Zipformer CTC
/// engine powered by `Abdou/quran-asr-small` (MIT, 34.4 MB int8 ONNX).
///
/// Runs all neural inference inside a dedicated background Dart `Isolate` so
/// Flutter stays locked at 60/120 fps. Zero audio ever leaves the device.
class RecitationAsrService {
  static const int sampleRate = 16000;
  static const int _preRollSamples = 4800; // 300 ms pre-roll so first letter never clips
  static const int _minUtteranceSamples = 5600; // 350 ms minimum speech for responsive tracking
  static const int _pauseSamplesToCommit = 11520; // 720 ms silence commits phrase cleanly (protects Madd)
  static const int _maxUtteranceSamples = 352000; // 22 s safety split
  static const int _previewIntervalMs = 520; // Snappy live word-by-word preview
  static const int _ctcSilencePadSamples = 2400; // 150 ms zero-pad before/after helps edge phonemes

  final AudioRecorder _recorder = AudioRecorder();
  Isolate? _isolate;
  ReceivePort? _replyPort;
  SendPort? _workerPort;
  StreamSubscription<Uint8List>? _micSub;

  bool _isModelLoaded = false;
  bool _isRecording = false;
  int _activeDecodes = 0;
  int _seq = 0;
  int _lastFinalDispatchedId = 0;

  // Adaptive energy VAD buffers
  final List<double> _preRoll = [];
  final List<double> _utterance = [];
  bool _inSpeech = false;
  int _silentSamples = 0;
  double _noiseFloor = 0.008;
  int _lastPreviewWallMs = 0;
  int _pendingByte = -1; // Handles odd-length PCM16 chunk boundaries cleanly

  final _transcriptCtrl = StreamController<AsrTranscriptEvent>.broadcast();
  final _levelCtrl = StreamController<double>.broadcast();

  Stream<AsrTranscriptEvent> get transcriptStream => _transcriptCtrl.stream;
  Stream<double> get micLevelStream => _levelCtrl.stream;
  bool get isModelLoaded => _isModelLoaded;
  bool get isRecording => _isRecording;

  /// Loads `Abdou/quran-asr-small` inside a background Isolate.
  Future<void> loadModel(RecitationModelPaths paths, {int numThreads = 2}) async {
    if (_isModelLoaded) return;
    await _disposeWorker();

    final replyPort = ReceivePort();
    _replyPort = replyPort;
    final ready = Completer<void>();

    replyPort.listen((msg) {
      if (msg is! Map<dynamic, dynamic>) return;
      final type = msg['type'];
      if (type == 'ready') {
        _workerPort = msg['cmdPort'] as SendPort;
        _isModelLoaded = true;
        if (!ready.isCompleted) ready.complete();
      } else if (type == 'error') {
        if (!ready.isCompleted) {
          ready.completeError(StateError('${msg['message']}'));
        }
      } else if (type == 'result') {
        if (_activeDecodes > 0) _activeDecodes--;
        final isFinal = msg['isFinal'] == true;
        final id = (msg['id'] as num?)?.toInt() ?? 0;
        if (!isFinal && id < _lastFinalDispatchedId) return;
        final text = (msg['text'] as String?) ?? '';
        final latencyMs = (msg['latencyMs'] as num?)?.toInt() ?? 0;
        if (!_transcriptCtrl.isClosed && (text.isNotEmpty || isFinal)) {
          _transcriptCtrl.add(AsrTranscriptEvent(
            text: text,
            isFinal: isFinal,
            latencyMs: latencyMs,
          ));
        }
      }
    });

    _isolate = await Isolate.spawn(
      _asrWorkerMain,
      _WorkerInitArgs(
        replyPort: replyPort.sendPort,
        modelPath: paths.modelPath,
        tokensPath: paths.tokensPath,
        numThreads: numThreads,
      ),
    );

    await ready.future.timeout(const Duration(seconds: 25));
  }

  /// Requests microphone permission and begins live 16 kHz PCM16 streaming.
  /// Returns `false` if microphone permission was denied.
  Future<bool> startListening() async {
    if (!_isModelLoaded) {
      throw StateError('ASR model must be loaded before listening.');
    }
    if (_isRecording) return true;

    final allowed = await _recorder.hasPermission();
    if (!allowed) return false;

    _preRoll.clear();
    _utterance.clear();
    _inSpeech = false;
    _silentSamples = 0;
    _noiseFloor = 0.008;
    _lastPreviewWallMs = 0;
    _pendingByte = -1;

    final stream = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: sampleRate,
        numChannels: 1,
        autoGain: true,
        echoCancel: true,
        noiseSuppress: true,
      ),
    );

    _isRecording = true;
    _micSub = stream.listen(
      _onPcmBytes,
      onError: (_) {},
      cancelOnError: false,
    );
    return true;
  }

  /// Stops microphone streaming and flushes any trailing voiced phrase so the
  /// learner's final words are always evaluated.
  Future<void> stopListening({bool flushFinal = true}) async {
    if (!_isRecording) return;
    _isRecording = false;
    await _micSub?.cancel();
    _micSub = null;
    try {
      await _recorder.stop();
    } catch (_) {}

    if (flushFinal && _inSpeech && _utterance.length >= _minUtteranceSamples) {
      _dispatchDecode(_padForCtc(_utterance), isFinal: true);
    }
    _preRoll.clear();
    _utterance.clear();
    _inSpeech = false;
    _silentSamples = 0;
    if (!_levelCtrl.isClosed) _levelCtrl.add(0.0);
  }

  void _onPcmBytes(Uint8List rawBytes) {
    if (!_isRecording || rawBytes.isEmpty) return;

    // Handle odd trailing byte across chunk boundaries.
    Uint8List aligned;
    if (_pendingByte >= 0) {
      aligned = Uint8List(rawBytes.length + 1);
      aligned[0] = _pendingByte;
      aligned.setRange(1, aligned.length, rawBytes);
      _pendingByte = -1;
    } else {
      aligned = rawBytes;
    }
    if (aligned.length.isOdd) {
      _pendingByte = aligned[aligned.length - 1];
      aligned = Uint8List.sublistView(aligned, 0, aligned.length - 1);
    }
    if (aligned.isEmpty) return;

    final nSamples = aligned.length ~/ 2;
    final bd = ByteData.sublistView(aligned);
    final chunk = Float32List(nSamples);
    var sumSq = 0.0;
    for (var i = 0; i < nSamples; i++) {
      final s = bd.getInt16(i * 2, Endian.little) / 32768.0;
      chunk[i] = s;
      sumSq += s * s;
    }

    final rms = math.sqrt(sumSq / nSamples);
    final normalizedLevel = ((rms - 0.004) / 0.14).clamp(0.0, 1.0);
    if (!_levelCtrl.isClosed) _levelCtrl.add(normalizedLevel);

    // Update adaptive ambient floor only during silence (slow EMA).
    final speechThresh = math.max(0.015, _noiseFloor * 3.0);
    final isVoiced = rms > speechThresh;
    if (!isVoiced) {
      _noiseFloor = (_noiseFloor * 0.94) + (rms * 0.06);
      if (_noiseFloor < 0.004) _noiseFloor = 0.004;
      if (_noiseFloor > 0.025) _noiseFloor = 0.025;
    }

    if (!_inSpeech) {
      _preRoll.addAll(chunk);
      if (_preRoll.length > _preRollSamples) {
        _preRoll.removeRange(0, _preRoll.length - _preRollSamples);
      }
      if (isVoiced) {
        _inSpeech = true;
        _silentSamples = 0;
        _utterance
          ..clear()
          ..addAll(_preRoll);
        _lastPreviewWallMs = DateTime.now().millisecondsSinceEpoch;
      }
      return;
    }

    // Active speech chunk accumulation
    _utterance.addAll(chunk);
    if (isVoiced) {
      _silentSamples = 0;
    } else {
      _silentSamples += nSamples;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final shouldCommitPause = _silentSamples >= _pauseSamplesToCommit;
    final shouldCommitMax = _utterance.length >= _maxUtteranceSamples;

    if (shouldCommitPause || shouldCommitMax) {
      if (_utterance.length >= _minUtteranceSamples) {
        _dispatchDecode(_padForCtc(_utterance), isFinal: true);
      }
      _utterance.clear();
      _preRoll.clear();
      _inSpeech = false;
      _silentSamples = 0;
      return;
    }

    // Rolling preview while speaking (never queues behind an active decode!)
    if (_activeDecodes == 0 &&
        _utterance.length >= _minUtteranceSamples &&
        (now - _lastPreviewWallMs) >= _previewIntervalMs) {
      _lastPreviewWallMs = now;
      _dispatchDecode(_padForCtc(_utterance), isFinal: false);
    }
  }

  Float32List _padForCtc(List<double> raw) {
    final out = Float32List(raw.length + (_ctcSilencePadSamples * 2));
    for (var i = 0; i < raw.length; i++) {
      out[_ctcSilencePadSamples + i] = raw[i];
    }
    return out;
  }

  void _dispatchDecode(Float32List samples, {required bool isFinal}) {
    final port = _workerPort;
    if (port == null) return;
    final nextId = ++_seq;
    if (isFinal) _lastFinalDispatchedId = nextId;
    _activeDecodes++;
    port.send({
      'cmd': 'decode',
      'id': nextId,
      'samples': samples,
      'isFinal': isFinal,
    });
  }

  Future<void> _disposeWorker() async {
    _isModelLoaded = false;
    final port = _workerPort;
    _workerPort = null;
    if (port != null) {
      try {
        port.send({'cmd': 'dispose'});
      } catch (_) {}
    }
    _replyPort?.close();
    _replyPort = null;
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
  }

  Future<void> dispose() async {
    await stopListening(flushFinal: false);
    await _disposeWorker();
    await _recorder.dispose();
    await _transcriptCtrl.close();
    await _levelCtrl.close();
  }
}
