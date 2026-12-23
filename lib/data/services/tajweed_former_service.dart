import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:quranlab_tajweedformer/quranlab_tajweedformer.dart';

import '../../domain/use_cases/tajweed_feedback_engine.dart';

/// Singleton service wrapping Quran Lab's `quranlab_tajweedformer` SDK 4.2.2
/// (`TajweedFormer V4`) for streaming, on-device Quranic recitation.
///
/// Follows the official Quran Lab SDK contract:
/// - **During a take:** streams what the model heard (`chunk.decoded.text`,
///   settled leading tokens vs changing tail) with **zero live flags**.
/// - **After the take (`session.finish()`):** runs [TajweedFeedbackEngine] on
///   the whole take's five heads (`log_probs`, `inter1_log_probs`,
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
      unawaited(
        s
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
    return heads;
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

  /// Evaluates a finished whole-take against one canonical Hafs ayah using the
  /// documented [TajweedFeedbackEngine] and `model.calibration`.
  ///
  /// Returns `null` when `model.calibration` or `model.reference` is missing so
  /// the caller shows what was heard without making uncalibrated judgements.
  Future<EngineResult?> evaluateAyahTake({
    required TajweedHeads heads,
    required int surah,
    required int ayah,
    String preset = 'strict',
    Set<String> optIn = const {},
  }) async {
    final m = _model;
    final cal = m?.calibration;
    final ref = m?.reference;
    if (m == null || cal == null || ref == null) return null;

    final ctx = activeContext ?? m.defaultContext;
    final logProbs = heads['log_probs'];
    final inter1 = heads['inter1_log_probs'];
    if (logProbs == null || inter1 == null) return null;

    final ayahUnits = await ref.units(surah, ayah);
    final rawWords = await ref.words(surah, ayah);
    final wordIndices = <int>[];
    var w = 0;
    for (final u in ayahUnits.units) {
      wordIndices.add(w);
      if (u == TajweedFeedbackEngine.wordBarId) w++;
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

    return TajweedFeedbackEngine.evaluate(
      input: EngineInput(
        units: ayahUnits.units,
        words: wordIndices,
        lengthening: lengthening,
        geminate: geminate,
      ),
      heads: headMatrices,
      calibrationJson: cal.json,
      context: ctx,
      preset: preset,
      optIn: optIn,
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
