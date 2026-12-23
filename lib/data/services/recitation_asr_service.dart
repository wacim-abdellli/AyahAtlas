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
    this.chunkMs = 0,
    this.rmsDb = -90.0,
    this.vadSource = 'energy',
    this.hallucinationFiltered = false,
    this.error,
  });

  final String text;
  final bool isFinal;
  final int latencyMs;

  /// Actual spoken audio duration decoded (in milliseconds).
  final int chunkMs;

  /// Segment RMS loudness in dBFS (negative dB; closer to 0 = louder).
  final double rmsDb;

  /// `'silero'` or `'energy'` — useful for live hardware diagnostics.
  final String vadSource;

  /// `true` when the engine discarded a physically impossible continuation
  /// (e.g., short 0.8s clip outputting 20+ letters).
  final bool hallucinationFiltered;

  /// Non-null if the native decoder threw an error on this chunk.
  final String? error;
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
const int _kMinVadSegmentSamples = 4000; // 250 ms (keeps short words, drops clicks/breaths)
const int _kWorkerLeadPadSamples = 960; // 60 ms start-only pad (no trailing zeros to trigger completions!)
const double _kMinSegmentRms = 0.011; // Acoustic gate (~ -39 dBFS): drops silent/hiss chunks

double _computeRms(Float32List samples) {
  if (samples.isEmpty) return 0.0;
  var sumSq = 0.0;
  for (var i = 0; i < samples.length; i++) {
    final s = samples[i];
    sumSq += s * s;
  }
  return math.sqrt(sumSq / samples.length);
}

Float32List _workerLeadPadForCtc(Float32List raw) {
  final out = Float32List(raw.length + _kWorkerLeadPadSamples);
  out.setRange(_kWorkerLeadPadSamples, _kWorkerLeadPadSamples + raw.length, raw);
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

    // Neural Silero VAD inside the worker Isolate (zero UI-thread FFI).
    // Strict anti-hallucination tuning for non-streaming full-ayah CTC:
    // - threshold: 0.58 (blocks breathing, desk taps & room hiss)
    // - minSilenceDuration: 0.65 s (snappy commit without clipping final word)
    // - minSpeechDuration: 0.25 s (drops transient non-speech bursts)
    final vp = args.vadPath;
    if (vp != null && vp.isNotEmpty) {
      try {
        vad = sherpa_onnx.VoiceActivityDetector(
          config: sherpa_onnx.VadModelConfig(
            sileroVad: sherpa_onnx.SileroVadModelConfig(
              model: vp,
              threshold: 0.58,
              minSilenceDuration: 0.65,
              minSpeechDuration: 0.25,
              windowSize: _kVadWindowSamples,
              maxSpeechDuration: 24.0,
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

  void decodeAndReply(
    Float32List samples, {
    required int id,
    required bool isFinal,
    required int chunkMs,
    required double rmsDb,
    required String vadSource,
  }) {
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
        'chunkMs': chunkMs,
        'rmsDb': rmsDb,
        'vadSource': vadSource,
      });
    } catch (e) {
      sw.stop();
      args.replyPort.send({
        'type': 'result',
        'id': id,
        'text': '',
        'isFinal': isFinal,
        'latencyMs': sw.elapsedMilliseconds,
        'chunkMs': chunkMs,
        'rmsDb': rmsDb,
        'vadSource': vadSource,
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
      if (seg.samples.length < _kMinVadSegmentSamples) continue;
      final rms = _computeRms(seg.samples);
      if (rms < _kMinSegmentRms) continue; // Drop quiet breath/hiss before ONNX!
      final rmsDb = rms > 1e-5 ? (20.0 * (math.log(rms) / math.ln10)) : -90.0;
      vadFinalSeq++;
      final chunkMs = (seg.samples.length * 1000) ~/ 16000;
      decodeAndReply(
        _workerLeadPadForCtc(seg.samples),
        id: 1000000 + vadFinalSeq,
        isFinal: true,
        chunkMs: chunkMs,
        rmsDb: rmsDb,
        vadSource: 'silero',
      );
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
      final samples = msg['samples'] as Float32List;
      final rms = _computeRms(samples);
      if (rms < _kMinSegmentRms) return;
      final rmsDb = rms > 1e-5 ? (20.0 * (math.log(rms) / math.ln10)) : -90.0;
      final rawMs = ((msg['chunkMs'] as num?)?.toInt()) ?? ((samples.length * 1000) ~/ 16000);
      decodeAndReply(
        samples,
        id: msg['id'] as int,
        isFinal: msg['isFinal'] as bool,
        chunkMs: rawMs,
        rmsDb: rmsDb,
        vadSource: (msg['vadSource'] as String?) ?? 'energy',
      );
    }
  });
}

/// On-device streaming microphone + neural Silero VAD + `sherpa_onnx` Zipformer
/// CTC engine powered by `Abdou/quran-asr-small` (MIT, 34.4 MB int8 ONNX).
///
/// Key accuracy improvements:
/// - **Raw PCM16 capture** (`autoGain: false, echoCancel: false, noiseSuppress: false`)
///   so Android/MediaTek VoIP DSP never strips sustained Madd or Ghunnah vowels!
/// - **Strict Hifz mode**: disables speculative rolling reveals by default so
///   words unlock ONLY on clean, finalized speech segments.
/// - **160 ms min segment / 1.20 s pause commit**: keeps short words (`قُلْ`, `فِي`)
///   while protecting calm *tartil* breaths and Madd holds.
class RecitationAsrService {
  static const int sampleRate = 16000;
  static const int _preRollSamples = 7200; // 450 ms pre-roll so retries never clip `الـ`/`لـ`!
  static const int _minUtteranceSamples = 4000; // 250 ms drops transient clicks/breaths
  static const int _pauseSamplesToCommit = 10400; // 0.65 s silence protects final syllable
  static const int _maxUtteranceSamples = 384000; // 24 s safety split
  static const int _previewIntervalMs = 900;
  static const int _ctcLeadPadSamples = 960; // 60 ms start-only pad (no trailing completion zeros!)
  static const int _energyHistoryMaxFrames = 500; // ~15 s of 30 ms frames

  final AudioRecorder _recorder = AudioRecorder();
  Isolate? _isolate;
  ReceivePort? _replyPort;
  SendPort? _workerPort;
  StreamSubscription<Uint8List>? _micSub;

  bool _isModelLoaded = false;
  bool _usesSileroVad = false;
  bool _isRecording = false;
  bool _sileroSpeaking = false;
  // OFF by default: feeding half-finished 0.5s slices into a non-streaming
  // full-ayah CTC causes completions like `بسم الله` -> `الرحمن الرحيم`.
  bool _enableRollingPreviews = false;
  bool _useHardwareDsp = false;
  int _activeDecodes = 0;
  int _seq = 0;
  int _lastFinalDispatchedId = 0;
  int _finalGeneration = 0;
  int _pcmChunksReceived = 0;
  int _segmentsDecoded = 0;
  final Map<int, int> _previewGenById = {};

  // Fallback energy VAD buffers (p10/p70 rolling percentile modeled on recite.py)
  final List<double> _preRoll = [];
  final List<double> _utterance = [];
  final List<double> _energyHistory = [];
  bool _inSpeech = false;
  int _silentSamples = 0;
  double _lastRmsDb = -90.0;
  int _lastPreviewWallMs = 0;
  int _pendingByte = -1;

  final _transcriptCtrl = StreamController<AsrTranscriptEvent>.broadcast();
  final _levelCtrl = StreamController<double>.broadcast();
  final _speakingCtrl = StreamController<bool>.broadcast();
  final _errorCtrl = StreamController<String>.broadcast();
  final _decodingCtrl = StreamController<bool>.broadcast();

  Stream<AsrTranscriptEvent> get transcriptStream => _transcriptCtrl.stream;
  Stream<double> get micLevelStream => _levelCtrl.stream;
  Stream<bool> get speakingStream => _speakingCtrl.stream;
  Stream<String> get errorStream => _errorCtrl.stream;
  Stream<bool> get decodingStream => _decodingCtrl.stream;
  bool get isDecoding => _activeDecodes > 0;
  bool get isModelLoaded => _isModelLoaded;
  bool get usesSileroVad => _usesSileroVad;
  String get activeVadLabel => _usesSileroVad ? 'silero' : 'energy';
  bool get isRecording => _isRecording;
  bool get isSpeechDetected => _usesSileroVad ? _sileroSpeaking : _inSpeech;
  double get lastRmsDb => _lastRmsDb;
  int get pcmChunksReceived => _pcmChunksReceived;
  int get segmentsDecoded => _segmentsDecoded;
  bool get enableRollingPreviews => _enableRollingPreviews;
  bool get useHardwareDsp => _useHardwareDsp;

  void setStrictOptions({bool enableRollingPreviews = true, bool useHardwareDsp = false}) {
    _enableRollingPreviews = enableRollingPreviews;
    _useHardwareDsp = useHardwareDsp;
  }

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
        if (_sileroSpeaking != nowSpeaking) {
          _sileroSpeaking = nowSpeaking;
          if (!_speakingCtrl.isClosed) _speakingCtrl.add(nowSpeaking);
          if (!nowSpeaking) {
            // Invalidate any stale in-flight preview the instant speech stops
            // so earlier audio can never bleed into the next ayah.
            _finalGeneration++;
            _utterance.clear();
            _preRoll.clear();
            _inSpeech = false;
          }
        }
      } else if (type == 'result') {
        final isFinal = msg['isFinal'] == true;
        final id = (msg['id'] as num?)?.toInt() ?? 0;
        if (id < 1000000 && _activeDecodes > 0) {
          _activeDecodes--;
          if (_activeDecodes == 0 && !_decodingCtrl.isClosed) {
            _decodingCtrl.add(false);
          }
        }
        if (!isFinal) {
          final gen = _previewGenById.remove(id);
          if (id < _lastFinalDispatchedId || (gen != null && gen < _finalGeneration)) {
            return;
          }
        } else {
          _finalGeneration++;
          _previewGenById.clear();
          _utterance.clear();
          _preRoll.clear();
          _inSpeech = false;
        }
        final raw = (msg['text'] as String?) ?? '';
        var text = raw.replaceAll('▁', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
        final latencyMs = (msg['latencyMs'] as num?)?.toInt() ?? 0;
        final chunkMs = (msg['chunkMs'] as num?)?.toInt() ?? 0;
        final rmsDb = (msg['rmsDb'] as num?)?.toDouble() ?? -90.0;
        final vadSource = (msg['vadSource'] as String?) ?? 'energy';
        final err = msg['error'] as String?;

        // Speaking-rate hallucination sanity guard:
        // Short audio clips cannot physically carry 18+ Arabic letters/sec
        // (catches full-ayah completions like `بسم الله` -> `بسم الله الرحمن الرحيم`).
        var filtered = false;
        final letterCount = text.replaceAll(' ', '').length;
        if (chunkMs > 0 && chunkMs <= 2600 && letterCount >= 12) {
          final lettersPerSec = letterCount / (chunkMs / 1000.0);
          if (lettersPerSec > 18.0) {
            filtered = true;
            text = '';
          }
        }

        if (err != null && err.isNotEmpty && !_errorCtrl.isClosed) {
          _errorCtrl.add('خطأ في محرّك التسميع: $err');
        }
        _segmentsDecoded++;
        if (!_transcriptCtrl.isClosed &&
            (text.isNotEmpty || filtered || err != null)) {
          _transcriptCtrl.add(AsrTranscriptEvent(
            text: text,
            isFinal: isFinal,
            latencyMs: latencyMs,
            chunkMs: chunkMs,
            rmsDb: rmsDb,
            vadSource: vadSource,
            hallucinationFiltered: filtered,
            error: err,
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

  /// Requests microphone permission and begins live **raw 16 kHz PCM16** streaming.
  Future<bool> startListening() async {
    if (!_isModelLoaded) {
      throw StateError('ASR model must be loaded before listening.');
    }
    if (_isRecording) return true;

    final allowed = await _recorder.hasPermission();
    if (!allowed) return false;

    _preRoll.clear();
    _utterance.clear();
    _energyHistory.clear();
    _inSpeech = false;
    _sileroSpeaking = false;
    _silentSamples = 0;
    _lastRmsDb = -90.0;
    _lastPreviewWallMs = 0;
    _pendingByte = -1;
    _pcmChunksReceived = 0;
    _segmentsDecoded = 0;
    if (_usesSileroVad) {
      _workerPort?.send({'cmd': 'vadReset'});
    }

    // Raw mic capture (`autoGain/echoCancel/noiseSuppress = false` by default):
    // preserves sustained Madd, Ghunnah, Qalqalah, and soft consonants intact!
    final stream = await _recorder.startStream(
      RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: sampleRate,
        numChannels: 1,
        autoGain: _useHardwareDsp,
        echoCancel: _useHardwareDsp,
        noiseSuppress: _useHardwareDsp,
      ),
    );

    _isRecording = true;
    _micSub = stream.listen(
      _onPcmBytes,
      onError: (Object e) {
        if (!_errorCtrl.isClosed) {
          _errorCtrl.add('خطأ في الميكروفون: $e');
        }
      },
      cancelOnError: false,
    );
    return true;
  }

  /// Manually flushes any currently buffered speech segment immediately without
  /// stopping the microphone (great when user wants instant check after pausing).
  void commitNow() {
    if (!_isRecording) return;
    if (_usesSileroVad) {
      _workerPort?.send({'cmd': 'vadFlush'});
    } else if (_inSpeech && _utterance.length >= _minUtteranceSamples) {
      final chunkMs = (_utterance.length * 1000) ~/ sampleRate;
      _dispatchDecode(
        _padForCtc(_utterance),
        isFinal: true,
        chunkMs: chunkMs,
        vadSource: 'energy',
      );
      _utterance.clear();
      _preRoll.clear();
      _inSpeech = false;
      _silentSamples = 0;
      if (!_speakingCtrl.isClosed) _speakingCtrl.add(false);
    }
  }

  /// Stops microphone streaming and flushes any trailing voiced phrase.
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
        final chunkMs = (_utterance.length * 1000) ~/ sampleRate;
        _dispatchDecode(
          _padForCtc(_utterance),
          isFinal: true,
          chunkMs: chunkMs,
          vadSource: 'energy',
        );
      }
    }
    _preRoll.clear();
    _utterance.clear();
    _inSpeech = false;
    _sileroSpeaking = false;
    _silentSamples = 0;
    if (!_speakingCtrl.isClosed) _speakingCtrl.add(false);
    if (!_levelCtrl.isClosed) _levelCtrl.add(0.0);
  }

  void _onPcmBytes(Uint8List rawBytes) {
    if (!_isRecording || rawBytes.isEmpty) return;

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

    _pcmChunksReceived++;
    final rms = math.sqrt(sumSq / nSamples);
    _lastRmsDb = rms > 1e-5 ? (20.0 * (math.log(rms) / math.ln10)) : -90.0;
    final normalizedLevel = ((rms - 0.003) / 0.14).clamp(0.0, 1.0);
    if (!_levelCtrl.isClosed) _levelCtrl.add(normalizedLevel);

    // Primary path: feed every frame cleanly into neural Silero VAD inside the worker.
    // In Strict Hifz mode, rolling previews stay OFF so words only unlock on
    // verified finalized commits (zero premature reveal or preview/final races!).
    if (_usesSileroVad) {
      _workerPort?.send({'cmd': 'vadChunk', 'samples': chunk});
      if (_enableRollingPreviews) {
        if (!_inSpeech) {
          _preRoll.addAll(chunk);
          if (_preRoll.length > _preRollSamples) {
            _preRoll.removeRange(0, _preRoll.length - _preRollSamples);
          }
          if (_sileroSpeaking) {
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
            final chunkMs = (_utterance.length * 1000) ~/ sampleRate;
            _dispatchDecode(
              _padForCtc(_utterance),
              isFinal: false,
              chunkMs: chunkMs,
              vadSource: 'silero',
            );
          }
        }
      }
      return;
    }

    // Fallback path: rolling p10/p70 percentile energy VAD (modeled on recite.py).
    _energyHistory.add(rms);
    if (_energyHistory.length > _energyHistoryMaxFrames) {
      _energyHistory.removeAt(0);
    }
    double speechThresh = 0.015;
    if (_energyHistory.length >= 12) {
      final sorted = List<double>.from(_energyHistory)..sort();
      final quiet = sorted[(sorted.length * 0.10).floor()];
      final loud = sorted[(sorted.length * 0.70).floor().clamp(0, sorted.length - 1)];
      speechThresh = math.max(0.014, quiet + 0.24 * (loud - quiet));
    }
    final isVoiced = rms > speechThresh;

    if (!_inSpeech) {
      _preRoll.addAll(chunk);
      if (_preRoll.length > _preRollSamples) {
        _preRoll.removeRange(0, _preRoll.length - _preRollSamples);
      }
      if (isVoiced) {
        _inSpeech = true;
        _silentSamples = 0;
        if (!_speakingCtrl.isClosed) _speakingCtrl.add(true);
        _utterance
          ..clear()
          ..addAll(_preRoll);
        _lastPreviewWallMs = DateTime.now().millisecondsSinceEpoch;
      }
      return;
    }

    _utterance.addAll(chunk);
    if (isVoiced) {
      _silentSamples = 0;
    } else {
      _silentSamples += nSamples;
    }

    final shouldCommitPause = _silentSamples >= _pauseSamplesToCommit;
    final shouldCommitMax = _utterance.length >= _maxUtteranceSamples;

    if (shouldCommitPause || shouldCommitMax) {
      if (_utterance.length >= _minUtteranceSamples) {
        final chunkMs = (_utterance.length * 1000) ~/ sampleRate;
        _dispatchDecode(
          _padForCtc(_utterance),
          isFinal: true,
          chunkMs: chunkMs,
          vadSource: 'energy',
        );
      }
      _utterance.clear();
      _preRoll.clear();
      _inSpeech = false;
      _silentSamples = 0;
      if (!_speakingCtrl.isClosed) _speakingCtrl.add(false);
      return;
    }

    if (_enableRollingPreviews) {
      final now = DateTime.now().millisecondsSinceEpoch;
      if (_activeDecodes == 0 &&
          _utterance.length >= _minUtteranceSamples &&
          (now - _lastPreviewWallMs) >= _previewIntervalMs) {
        _lastPreviewWallMs = now;
        final chunkMs = (_utterance.length * 1000) ~/ sampleRate;
        _dispatchDecode(
          _padForCtc(_utterance),
          isFinal: false,
          chunkMs: chunkMs,
          vadSource: 'energy',
        );
      }
    }
  }

  Float32List _padForCtc(List<double> raw) {
    final out = Float32List(raw.length + _ctcLeadPadSamples);
    for (var i = 0; i < raw.length; i++) {
      out[_ctcLeadPadSamples + i] = raw[i];
    }
    return out;
  }

  void _dispatchDecode(
    Float32List samples, {
    required bool isFinal,
    required int chunkMs,
    required String vadSource,
  }) {
    final port = _workerPort;
    if (port == null) return;
    final nextId = ++_seq;
    if (isFinal) {
      _lastFinalDispatchedId = nextId;
    } else {
      _previewGenById[nextId] = _finalGeneration;
    }
    _activeDecodes++;
    if (!_decodingCtrl.isClosed) _decodingCtrl.add(true);
    port.send({
      'cmd': 'decode',
      'id': nextId,
      'samples': samples,
      'isFinal': isFinal,
      'chunkMs': chunkMs,
      'vadSource': vadSource,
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
    await _speakingCtrl.close();
    await _errorCtrl.close();
    await _decodingCtrl.close();
  }
}
