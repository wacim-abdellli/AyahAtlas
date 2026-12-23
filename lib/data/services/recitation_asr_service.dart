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
    this.vadPath,
  });

  final SendPort replyPort;
  final String modelPath;
  final String tokensPath;
  final int numThreads;
  final String? vadPath;
}

const int _kVadWindowSamples = 512; // 32 ms @ 16 kHz (required by Silero VAD)
const int _kWorkerPadSamples = 2400; // 150 ms zero-pad before/after helps edge phonemes

Float32List _workerPadForCtc(Float32List raw) {
  final out = Float32List(raw.length + (_kWorkerPadSamples * 2));
  out.setRange(_kWorkerPadSamples, _kWorkerPadSamples + raw.length, raw);
  return out;
}

void _asrWorkerMain(_WorkerInitArgs args) {
  final cmdPort = ReceivePort();
  sherpa_onnx.OfflineRecognizer? recognizer;
  sherpa_onnx.VoiceActivityDetector? vad;
  final vadPending = <double>[];
  var vadFinalSeq = 0;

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

    // Best-effort neural Silero VAD inside the same worker Isolate (zero UI FFI).
    final vp = args.vadPath;
    if (vp != null && vp.isNotEmpty) {
      try {
        vad = sherpa_onnx.VoiceActivityDetector(
          config: sherpa_onnx.VadModelConfig(
            sileroVad: sherpa_onnx.SileroVadModelConfig(
              model: vp,
              threshold: 0.45,
              minSilenceDuration: 0.72, // protects Madd elongations
              minSpeechDuration: 0.25,
              windowSize: _kVadWindowSamples,
              maxSpeechDuration: 22.0,
            ),
            sampleRate: 16000,
            numThreads: 1,
            provider: 'cpu',
          ),
          bufferSizeInSeconds: 30.0,
        );
      } catch (_) {
        vad = null;
      }
    }

    args.replyPort.send({
      'type': 'ready',
      'cmdPort': cmdPort.sendPort,
      'usesSileroVad': vad != null,
    });
  } catch (e) {
    args.replyPort.send({'type': 'error', 'message': e.toString()});
    cmdPort.close();
    return;
  }

  void decodeAndReply(Float32List samples, {required int id, required bool isFinal}) {
    final rec = recognizer;
    if (rec == null) return;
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

  void drainVadSegments() {
    final v = vad;
    if (v == null) return;
    while (!v.isEmpty()) {
      final seg = v.front();
      v.pop();
      if (seg.samples.length >= 4800) { // >= 300 ms
        vadFinalSeq++;
        decodeAndReply(
          _workerPadForCtc(seg.samples),
          id: 1000000 + vadFinalSeq,
          isFinal: true,
        );
      }
    }
  }

  cmdPort.listen((msg) {
    if (msg is! Map<String, dynamic>) return;
    final cmd = msg['cmd'];
    if (cmd == 'dispose') {
      vad?.free();
      vad = null;
      recognizer?.free();
      recognizer = null;
      cmdPort.close();
      return;
    }
    if (cmd == 'vadReset') {
      vadPending.clear();
      vad?.reset();
      return;
    }
    if (cmd == 'vadChunk') {
      final v = vad;
      if (v == null) return;
      final samples = msg['samples'] as Float32List;
      vadPending.addAll(samples);
      var offset = 0;
      while (offset + _kVadWindowSamples <= vadPending.length) {
        final frame = Float32List(_kVadWindowSamples);
        for (var i = 0; i < _kVadWindowSamples; i++) {
          frame[i] = vadPending[offset + i];
        }
        offset += _kVadWindowSamples;
        v.acceptWaveform(frame);
        drainVadSegments();
      }
      if (offset > 0) {
        vadPending.removeRange(0, offset);
      }
      args.replyPort.send({'type': 'vadState', 'detected': v.isDetected()});
      return;
    }
    if (cmd == 'vadFlush') {
      final v = vad;
      if (v == null) return;
      if (vadPending.isNotEmpty) {
        final tail = Float32List(_kVadWindowSamples);
        for (var i = 0; i < vadPending.length && i < _kVadWindowSamples; i++) {
          tail[i] = vadPending[i];
        }
        vadPending.clear();
        v.acceptWaveform(tail);
      }
      v.flush();
      drainVadSegments();
      v.reset();
      return;
    }
    if (cmd == 'decode') {
      decodeAndReply(
        msg['samples'] as Float32List,
        id: msg['id'] as int,
        isFinal: msg['isFinal'] as bool,
      );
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
  bool _usesSileroVad = false;
  bool _isRecording = false;
  bool _sileroSpeaking = false;
  int _activeDecodes = 0;
  int _seq = 0;
  int _lastFinalDispatchedId = 0;
  int _finalGeneration = 0;
  final Map<int, int> _previewGenById = {};

  // Adaptive energy VAD buffers (also doubles as live preview buffer when Silero VAD runs!)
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
  bool get usesSileroVad => _usesSileroVad;
  bool get isRecording => _isRecording;

  /// Loads `Abdou/quran-asr-small` (and optional `silero_vad.onnx`) inside a background Isolate.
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
        _usesSileroVad = msg['usesSileroVad'] == true;
        _isModelLoaded = true;
        if (!ready.isCompleted) ready.complete();
      } else if (type == 'error') {
        if (!ready.isCompleted) {
          ready.completeError(StateError('${msg['message']}'));
        }
      } else if (type == 'vadState') {
        final nowSpeaking = msg['detected'] == true;
        if (_sileroSpeaking && !nowSpeaking) {
          // Silero ended the utterance -> clear preview buffer so next phrase starts clean.
          _utterance.clear();
          _inSpeech = false;
        }
        _sileroSpeaking = nowSpeaking;
      } else if (type == 'result') {
        final isFinal = msg['isFinal'] == true;
        final id = (msg['id'] as num?)?.toInt() ?? 0;
        if (id < 1000000 && _activeDecodes > 0) _activeDecodes--;
        if (!isFinal) {
          final gen = _previewGenById.remove(id);
          if (id < _lastFinalDispatchedId || (gen != null && gen < _finalGeneration)) {
            return;
          }
        } else {
          _finalGeneration++;
        }
        if (isFinal && _usesSileroVad) {
          // Clear rolling preview buffer on authoritative Silero commit.
          _utterance.clear();
          _preRoll.clear();
          _inSpeech = false;
        }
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
        vadPath: paths.vadPath,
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
    _sileroSpeaking = false;
    _silentSamples = 0;
    _noiseFloor = 0.008;
    _lastPreviewWallMs = 0;
    _pendingByte = -1;
    if (_usesSileroVad) {
      _workerPort?.send({'cmd': 'vadReset'});
    }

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

    if (flushFinal) {
      if (_usesSileroVad) {
        _workerPort?.send({'cmd': 'vadFlush'});
      } else if (_inSpeech && _utterance.length >= _minUtteranceSamples) {
        _dispatchDecode(_padForCtc(_utterance), isFinal: true);
      }
    }
    _preRoll.clear();
    _utterance.clear();
    _inSpeech = false;
    _sileroSpeaking = false;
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

    // Primary path: feed every frame directly into neural Silero VAD inside the worker
    // while maintaining a lightweight rolling preview buffer for snappy live word glow!
    if (_usesSileroVad) {
      _workerPort?.send({'cmd': 'vadChunk', 'samples': chunk});
      if (!_inSpeech) {
        _preRoll.addAll(chunk);
        if (_preRoll.length > _preRollSamples) {
          _preRoll.removeRange(0, _preRoll.length - _preRollSamples);
        }
        if (_sileroSpeaking || rms > math.max(0.018, _noiseFloor * 3.0)) {
          _inSpeech = true;
          _utterance
            ..clear()
            ..addAll(_preRoll);
          _lastPreviewWallMs = DateTime.now().millisecondsSinceEpoch;
        }
      } else {
        _utterance.addAll(chunk);
        if (_utterance.length > _maxUtteranceSamples) {
          _utterance.removeRange(0, _utterance.length - _maxUtteranceSamples);
        }
        final now = DateTime.now().millisecondsSinceEpoch;
        if (_sileroSpeaking &&
            _activeDecodes == 0 &&
            _utterance.length >= _minUtteranceSamples &&
            (now - _lastPreviewWallMs) >= _previewIntervalMs) {
          _lastPreviewWallMs = now;
          _dispatchDecode(_padForCtc(_utterance), isFinal: false);
        }
      }
      return;
    }

    // Fallback path: adaptive energy VAD when Silero VAD isn't downloaded yet.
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
    if (isFinal) {
      _lastFinalDispatchedId = nextId;
    } else {
      _previewGenById[nextId] = _finalGeneration;
    }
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
