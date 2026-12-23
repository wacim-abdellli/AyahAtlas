import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:quranlab_tajweedformer/quranlab_tajweedformer.dart';
import 'package:record/record.dart';

import '../../domain/use_cases/tajweed_feedback_engine.dart';
import '../../domain/use_cases/tajweed_phoneme_formatter.dart';

/// Singleton service wrapping Quran Lab's `quranlab_tajweedformer` SDK 4.2.2
/// (`TajweedFormer V4`) for continuous streaming, on-device Quranic recitation.
///
/// Follows the official Quran Lab SDK contract:
/// - **During a take:** streams what the model heard (`chunk.decoded`:
///   settled leading tokens vs changing tail) with **zero live flags**.
/// - **After each ayah take:** runs [TajweedFeedbackEngine] on the whole
///   single-ayah take's five heads (`log_probs`, `inter1_log_probs`,
///   `timing_log_probs`, `attr_qalqalah`, `gem`) using `model.calibration`.
/// - **No hardcoded thresholds, no decoded-text diff, no silent fallback:**
///   if `model.calibration` or reference units are unavailable, the UI shows
///   what was heard and judges nothing.
/// - Reports the learner's known ayah range once per take via
///   `session.reportRecited(...)`.
class TajweedFormerService {
  TajweedFormerService._();
  static final TajweedFormerService instance = TajweedFormerService._();

  static const String _kEnvKey = String.fromEnvironment('QURANLAB_KEY');
  static const int pcmSampleRate = 16000;

  /// The five heads read by the documented feedback engine (`ref/engine.md`).
  static const List<String> engineHeads = [
    'log_probs',
    'inter1_log_probs',
    'timing_log_probs',
    'attr_qalqalah',
    'gem',
  ];

  TajweedClient? _client;
  TajweedModel? _model;
  TajweedSession? _activeSession;
  String? _activeContext;

  final Map<(int, int), TajweedAyahUnits> _unitsCache = {};
  final Map<(int, int), List<TajweedReferenceWord>> _wordsCache = {};
  List<List<int>>? _basmalahCache;

  bool get hasKey => _kEnvKey.isNotEmpty;
  bool get isModelReady => _model != null;
  bool get isListening => _activeSession != null;
  TajweedModel? get model => _model;
  String? get activeContext => _activeContext ?? _model?.defaultContext;

  /// Ensures the process-wide `TajweedClient` exists and returns it.
  Future<TajweedClient> ensureClient() async {
    if (_client != null) return _client!;
    if (TajweedClient.current != null) {
      _client = TajweedClient.current!;
      return _client!;
    }
    if (_kEnvKey.isEmpty) {
      throw const TajweedError(
        TajweedErrorCode.invalidKey,
        'QURANLAB_KEY is not configured in this build.',
        fix: 'Build with --dart-define-from-file=quranlab.json.',
      );
    }
    _client = await TajweedClient.create(_kEnvKey);
    return _client!;
  }

  /// Downloads (first run only, ~56 MB encrypted), verifies, and opens the model.
  Future<TajweedModel> ensureModel({
    void Function(int done, int total)? onProgress,
  }) async {
    if (_model != null) return _model!;
    final client = await ensureClient();
    final m = await client.model(onProgress: onProgress);
    _model = m;

    // Read the active context from diagnose() when available.
    try {
      final diag = await client.diagnose();
      _activeContext = diag.context ?? m.defaultContext;
    } catch (_) {
      _activeContext = m.defaultContext;
    }

    // Fetch ayah reference pack once in the background if advertised.
    final ref = m.reference;
    if (ref != null) {
      try {
        if (!await ref.isDownloaded()) {
          await ref.fetch();
        }
      } catch (e) {
        debugPrint('QuranLab reference fetch skipped: $e');
      }
    }
    return m;
  }

  /// Cached lookup of canonical Hafs ayah units from `model.reference`.
  Future<TajweedAyahUnits?> referenceUnits(int surah, int ayah) async {
    final key = (surah, ayah);
    final cached = _unitsCache[key];
    if (cached != null) return cached;
    final ref = _model?.reference;
    if (ref == null) return null;
    try {
      final u = await ref.units(surah, ayah);
      _unitsCache[key] = u;
      return u;
    } catch (e) {
      debugPrint('reference.units($surah:$ayah) failed: $e');
      return null;
    }
  }

  /// Cached lookup of canonical Hafs phonetic word records from `model.reference`.
  Future<List<TajweedReferenceWord>?> referenceWords(int surah, int ayah) async {
    final key = (surah, ayah);
    final cached = _wordsCache[key];
    if (cached != null) return cached;
    final ref = _model?.reference;
    if (ref == null) return null;
    try {
      final w = await ref.words(surah, ayah);
      _wordsCache[key] = w;
      return w;
    } catch (e) {
      debugPrint('reference.words($surah:$ayah) failed: $e');
      return null;
    }
  }

  /// Builds a [TajweedPlaceFollower] for the active Hafs section using
  /// `model.reference.words()` (strictly for position tracking & boundary
  /// detection — never for judging mistakes).
  ///
  /// Returns `null` if `model.reference` is unavailable.
  Future<TajweedPlaceFollower?> buildPlaceFollower({
    required int surahNumber,
    required List<({int verseNumber, int displayWordCount})> verses,
  }) async {
    final ref = _model?.reference;
    if (ref == null || verses.isEmpty) return null;

    // Load Basmalah once from 1:1 for non-Fatihah, non-Tawbah Surahs.
    if (_basmalahCache == null && surahNumber != 1 && surahNumber != 9) {
      final b = await referenceWords(1, 1);
      if (b != null && b.isNotEmpty) {
        _basmalahCache = [for (final w in b) w.units];
      }
    }

    final indexed = <TajweedPlaceAyah>[];
    for (final v in verses) {
      final rw = await referenceWords(surahNumber, v.verseNumber);
      if (rw == null || rw.isEmpty) return null;
      indexed.add(TajweedPlaceAyah(
        verseNumber: v.verseNumber,
        displayWordCount: v.displayWordCount,
        words: [
          for (final w in rw)
            TajweedPlaceWord(
              index: w.index,
              forms: [
                w.units,
                for (final f in w.forms)
                  if (f.units.isNotEmpty) f.units,
              ],
            ),
        ],
      ));
    }

    return TajweedPlaceFollower(
      surahNumber: surahNumber,
      ayahs: indexed,
      basmalahWords: _basmalahCache ?? const [],
    );
  }

  /// Starts a live microphone take using the SDK's own microphone (`model.listen()`).
  Future<TajweedSession> startListen({
    int endOnSilenceMs = 2000,
  }) async {
    final m = await ensureModel();
    await cancelActiveSession();
    final session = await m.listen(
      options: TajweedSessionOptions(
        context: activeContext,
        heads: engineHeads,
        endOnSilenceMs: endOnSilenceMs,
      ),
    );
    _activeSession = session;
    return session;
  }

  /// Starts a push-fed session (`model.session()`) for continuous hands-free
  /// multi-ayah capture at 16 kHz mono PCM16.
  ///
  /// `endOnSilenceMs` is intentionally left `null` so a mid-ayah breath or
  /// long Madd never closes the microphone prematurely; ayah boundaries are
  /// managed cleanly from `chunk.speech` + `TajweedPlaceFollower`.
  Future<TajweedSession> startPushSession() async {
    final m = await ensureModel();
    await cancelActiveSession();
    final session = await m.session(
      options: TajweedSessionOptions(
        context: activeContext,
        heads: engineHeads,
        sampleRate: pcmSampleRate,
      ),
    );
    _activeSession = session;
    return session;
  }

  /// Runs a bundled sample clip with no microphone (for diagnostics/verification).
  Future<TajweedSession> startSampleClip(
    TajweedClip clip, {
    TajweedSessionBackend backend = TajweedSessionBackend.cpu,
    TajweedPace pace = TajweedPace.fast,
  }) async {
    final m = await ensureModel();
    await cancelActiveSession();
    final session = await m.listenFrom(
      clip,
      options: TajweedSessionOptions(
        context: activeContext,
        heads: engineHeads,
        backend: backend,
        pace: pace,
      ),
    );
    _activeSession = session;
    return session;
  }

  /// Runs a sliced single-ayah PCM16 buffer offline at full speed (`pace: fast`)
  /// to obtain clean whole-take heads for `TajweedFeedbackEngine` after a
  /// continuous `wasl` boundary or after stripping Ta'awwudh / Basmalah.
  ///
  /// Returns both the whole-take [TajweedHeads] and the finished [TajweedSession]
  /// so the caller can invoke [reportRecitedDeferred] with the calibrated outcome
  /// within the 30-second window.
  ///
  /// Note: caller must have already closed/cancelled any active session first,
  /// since `TajweedModel` permits one open session at a time.
  Future<({TajweedHeads heads, TajweedSession session})?> evaluateSlicedPcm({
    required Int16List pcm16,
    int sampleRate = pcmSampleRate,
    int? surah,
    int? ayah,
    TajweedRecitedOutcome? outcome,
  }) async {
    if (pcm16.length < sampleRate ~/ 5) return null; // < 200 ms slice
    final m = await ensureModel();
    await cancelActiveSession();

    final floats = Float32List(pcm16.length);
    for (var i = 0; i < pcm16.length; i++) {
      floats[i] = pcm16[i] / 32768.0;
    }

    final session = await m.listenFromSamples(
      floats,
      sampleRate,
      options: TajweedSessionOptions(
        context: activeContext,
        heads: engineHeads,
        backend: TajweedSessionBackend.cpu,
        pace: TajweedPace.fast,
      ),
    );
    _activeSession = session;

    final done = Completer<void>();
    // Drain chunks so bounded buffer never stalls.
    final chunkSub = session.chunks.listen((_) {});
    final eventSub = session.events.listen((ev) {
      if (ev is TajweedEnded && !done.isCompleted) {
        done.complete();
      }
    });

    try {
      await done.future.timeout(const Duration(seconds: 25), onTimeout: () {});
    } finally {
      await chunkSub.cancel();
      await eventSub.cancel();
    }

    final heads = await session.finish();
    if (_activeSession == session) {
      _activeSession = null;
    }
    if (surah != null && ayah != null) {
      _fireReportRecited(session, surah, ayah, ayah, outcome);
    }
    return (heads: heads, session: session);
  }

  /// Finishes the active take, returns its whole-take heads, and clears session state.
  Future<TajweedHeads?> finishActiveSession({
    int? surah,
    int? ayahFrom,
    int? ayahTo,
    TajweedRecitedOutcome? outcome,
  }) async {
    final s = _activeSession;
    _activeSession = null;
    if (s == null) return null;
    final heads = await s.finish();
    if (surah != null && ayahFrom != null && ayahTo != null) {
      _fireReportRecited(s, surah, ayahFrom, ayahTo, outcome);
    }
    return heads;
  }

  /// Reports the learner's known ayah range (plus optional app-side outcome)
  /// without blocking the recitation pipeline.
  void reportRecitedDeferred(
    TajweedSession session, {
    required int surah,
    required int ayahFrom,
    required int ayahTo,
    TajweedRecitedOutcome? outcome,
  }) {
    _fireReportRecited(session, surah, ayahFrom, ayahTo, outcome);
  }

  void _fireReportRecited(
    TajweedSession session,
    int surah,
    int ayahFrom,
    int ayahTo,
    TajweedRecitedOutcome? outcome,
  ) {
    unawaited(
      session
          .reportRecited(
            surah: surah,
            ayahFrom: ayahFrom,
            ayahTo: ayahTo,
            outcome: outcome,
          )
          .catchError((Object e) {
        debugPrint('reportRecited skipped: $e');
      }),
    );
  }

  /// Cancels any active take cleanly.
  Future<void> cancelActiveSession() async {
    final s = _activeSession;
    _activeSession = null;
    if (s != null) {
      try {
        await s.cancel();
      } catch (_) {}
    }
  }

  /// Evaluates a finished take against one canonical Hafs ayah (or a retry
  /// span starting at [startWordIdx] when the learner restarts near a flagged
  /// word instead of repeating the whole ayah) using the documented
  /// [TajweedFeedbackEngine] and `model.calibration`.
  ///
  /// Returns `null` when `model.calibration` or `model.reference` is missing so
  /// the caller shows what was heard without making uncalibrated judgements.
  Future<EngineResult?> evaluateAyahTake({
    required TajweedHeads heads,
    required int surah,
    required int ayah,
    int startWordIdx = 0,
    String preset = 'strict',
    Set<String> optIn = const {},
    bool computeWordReadout = false,
  }) async {
    final m = _model;
    final cal = m?.calibration;
    if (m == null || cal == null || m.reference == null) return null;

    final ctx = activeContext ?? m.defaultContext;
    final logProbs = heads['log_probs'];
    final inter1 = heads['inter1_log_probs'];
    if (logProbs == null || inter1 == null) return null;

    final allRawWords = await referenceWords(surah, ayah);
    if (allRawWords == null || allRawWords.isEmpty) return null;

    final safeStart = startWordIdx.clamp(0, allRawWords.length - 1);
    final rawWords = safeStart == 0 ? allRawWords : allRawWords.sublist(safeStart);

    // Build exact bar-separated units and word indices for the target span.
    final units = <int>[];
    final wordIndices = <int>[];
    if (safeStart == 0) {
      final ayahUnits = await referenceUnits(surah, ayah);
      if (ayahUnits == null) return null;
      var w = 0;
      for (final u in ayahUnits.units) {
        units.add(u);
        wordIndices.add(w);
        if (u == TajweedFeedbackEngine.wordBarId) w++;
      }
    } else {
      for (var w = 0; w < rawWords.length; w++) {
        if (w > 0) {
          units.add(TajweedFeedbackEngine.wordBarId);
          wordIndices.add(w - 1);
        }
        for (final u in rawWords[w].units) {
          units.add(u);
          wordIndices.add(w);
        }
      }
    }

    // Extract lengthening & geminate positions in bar-free path coordinates.
    final lengthening = <EngineLengtheningEntry>[];
    final geminate = <int>[];
    var pathCursor = 0;
    for (final rw in rawWords) {
      for (var k = 0; k < rw.units.length; k++) {
        final unitIdx = pathCursor + k;
        if (k < rw.flags.length && rw.flags[k].geminate) {
          geminate.add(unitIdx);
        }
      }
      for (final md in rw.madd) {
        if (!md.maddLetter) continue;
        final cls = switch (md.maddClass) {
          TajweedMaddClass.lazim => 'lazim',
          TajweedMaddClass.muttasil => 'muttasil',
          TajweedMaddClass.free => 'free',
          _ => 'fixed2',
        };
        lengthening.add(EngineLengtheningEntry(
          unit: pathCursor + md.unit,
          maddClass: cls,
          scoring: md.accepted.isNotEmpty ? md.accepted : md.allowed,
        ));
      }
      pathCursor += rw.units.length;
    }

    final headMatrices = <String, EngineHeadMatrix>{
      for (final name in engineHeads)
        if (heads[name] != null)
          name: EngineHeadMatrix(
            frames: heads[name]!.frames,
            classes: heads[name]!.classes,
            values: heads[name]!.values,
          ),
    };

    final input = EngineInput(
      units: units,
      words: wordIndices,
      lengthening: lengthening,
      geminate: geminate,
    );
    final calJson = cal.json;

    // Run CTC forward-backward + calibrated scoring off the Flutter UI thread
    // so animations, word chips, and live audio remain silky smooth at 60 FPS.
    return Isolate.run(
      () => TajweedFeedbackEngine.evaluate(
        input: input,
        heads: headMatrices,
        calibrationJson: calJson,
        context: ctx,
        preset: preset,
        optIn: optIn,
        computeWordReadout: computeWordReadout,
      ),
    );
  }

  /// Opens Quran Lab's own sharing consent settings sheet.
  Future<void> openSharingSettings() async {
    final c = await ensureClient();
    await c.sharing.openSettings();
  }

  /// Returns `client.diagnose()` JSON report for debugging.
  Future<TajweedDiagnosis?> diagnose() async {
    try {
      final c = await ensureClient();
      return await c.diagnose();
    } catch (_) {
      return null;
    }
  }
}

/// Captures raw 16 kHz mono signed-16-bit PCM continuously with safe odd-byte
/// carryover and zero hardware DSP (`autoGain/echoCancel/noiseSuppress = false`)
/// so TajweedFormer receives authentic acoustic cues for Madd, Qalqalah, and
/// Ghunna.
class ContinuousPcmMic {
  ContinuousPcmMic({this.sampleRate = TajweedFormerService.pcmSampleRate});

  final int sampleRate;
  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<Uint8List>? _sub;
  int? _carryByte;
  bool _running = false;

  bool get isRunning => _running;

  Future<bool> hasPermission() => _recorder.hasPermission();

  Future<void> start({
    required void Function(Int16List samples) onSamples,
    void Function(Object error)? onError,
  }) async {
    await stop();
    _carryByte = null;

    final stream = await _recorder.startStream(
      RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: sampleRate,
        numChannels: 1,
        autoGain: false,
        echoCancel: false,
        noiseSuppress: false,
      ),
    );
    _running = true;
    _sub = stream.listen(
      (bytes) {
        if (bytes.isEmpty) return;
        Uint8List aligned;
        if (_carryByte != null) {
          aligned = Uint8List(bytes.length + 1);
          aligned[0] = _carryByte!;
          aligned.setRange(1, aligned.length, bytes);
          _carryByte = null;
        } else {
          aligned = bytes;
        }

        final sampleCount = aligned.length ~/ 2;
        if (aligned.length.isOdd) {
          _carryByte = aligned.last;
        }
        if (sampleCount == 0) return;

        final bd = ByteData.sublistView(aligned, 0, sampleCount * 2);
        final out = Int16List(sampleCount);
        for (var i = 0; i < sampleCount; i++) {
          out[i] = bd.getInt16(i * 2, Endian.little);
        }
        onSamples(out);
      },
      onError: (Object err) {
        onError?.call(err);
      },
      cancelOnError: false,
    );
  }

  Future<void> stop() async {
    _running = false;
    final sub = _sub;
    _sub = null;
    await sub?.cancel();
    _carryByte = null;
    try {
      await _recorder.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await stop();
    try {
      await _recorder.dispose();
    } catch (_) {}
  }
}

/// Bounded PCM16 take buffer that records the current ayah's raw samples (up to
/// [maxSeconds]) so `wasl` boundaries and Ta'awwudh/Basmalah openings can be
/// sliced cleanly with zero clipped consonants.
class PcmTakeBuffer {
  PcmTakeBuffer({
    this.sampleRate = TajweedFormerService.pcmSampleRate,
    this.maxSeconds = 90,
  });

  final int sampleRate;
  final int maxSeconds;

  final List<Int16List> _chunks = [];
  int _totalSamples = 0;

  int get totalSamples => _totalSamples;
  int get totalMs => (_totalSamples * 1000) ~/ sampleRate;
  int get maxSamples => sampleRate * maxSeconds;

  void add(Int16List samples) {
    if (samples.isEmpty) return;
    _chunks.add(samples);
    _totalSamples += samples.length;
    while (_totalSamples > maxSamples && _chunks.length > 1) {
      final removed = _chunks.removeAt(0);
      _totalSamples -= removed.length;
    }
  }

  /// Extracts `[startMs .. endMs]` (clamped safely) as a single contiguous
  /// [Int16List]. Passing `endMs: null` slices to the end of the buffer.
  Int16List sliceMs({required int startMs, int? endMs}) {
    if (_totalSamples == 0) return Int16List(0);
    final startSample = ((startMs * sampleRate) ~/ 1000).clamp(0, _totalSamples);
    final endSample = endMs == null
        ? _totalSamples
        : ((endMs * sampleRate) ~/ 1000).clamp(startSample, _totalSamples);
    final len = math.max(0, endSample - startSample);
    if (len == 0) return Int16List(0);

    final out = Int16List(len);
    var offset = 0;
    var outPos = 0;
    for (final c in _chunks) {
      final cStart = offset;
      final cEnd = offset + c.length;
      if (cEnd <= startSample) {
        offset = cEnd;
        continue;
      }
      if (cStart >= endSample) break;
      final copyStart = math.max(0, startSample - cStart);
      final copyEnd = math.min(c.length, endSample - cStart);
      final count = copyEnd - copyStart;
      out.setRange(outPos, outPos + count, c, copyStart);
      outPos += count;
      offset = cEnd;
    }
    return out;
  }

  void clear() {
    _chunks.clear();
    _totalSamples = 0;
  }
}
