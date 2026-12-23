import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quranlab_tajweedformer/quranlab_tajweedformer.dart';

import '../../../data/services/tajweed_former_service.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../../domain/use_cases/tajweed_feedback_engine.dart';
import '../../../domain/use_cases/tajweed_phoneme_formatter.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../../core/widgets/quran_motif_icon.dart';
import '../app_shell/view_models/app_view_model.dart';

/// Opens the on-device `تسميع` (recitation check) sheet powered by Quran Lab's
/// **TajweedFormer V4** SDK (`quranlab_tajweedformer`).
///
/// Key guarantees:
/// - **Continuous hands-free recitation:** tap **ابدأ التسميع** once; each
///   ayah is cleanly sliced on natural pause or `wasl` boundary and evaluated
///   independently as a single-ayah take.
/// - **Zero-shift word-by-word live tracking:** canonical Arabic word chips
///   reserve exact width at all times (`0.0 px` layout shift). While reciting,
///   words light neutrally in warm antique gold (zero live right/wrong flags!).
/// - **Calibrated post-take judgement (`ref/engine.md`):** after each ayah
///   ends, runs [TajweedFeedbackEngine] using `model.calibration` (`strict`
///   preset, `validated` checks only).
/// - **Strict red ayah-lock, zero spoilers:** flagged words lock in red and
///   stay hidden behind red pills in `مخفي` mode until fixed or peeked via
///   `تلميح`. Wrong/skipped ayahs lock cleanly with a clear message instead of
///   exploding bogus error pills.
/// - **Pure RTL Arabic live listening box:** displays TajweedFormer's phoneme
///   stream in Arabic script with harakat — zero Latin letters, zero BiDi mix.
/// - **CD-02 honesty:** for non-Hafs riwayat (or when calibration/reference is
///   missing), shows heard Arabic phonetics only with zero judgement.
Future<void> showReciteSheet({
  required BuildContext context,
  required AppViewModel vm,
  required AtlasPalette palette,
  int? initialBranchIndex,
  SurahTreeSpec? spec,
  List<CanonicalVerse>? verses,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: palette.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.xl)),
    ),
    builder: (ctx) => _ReciteSheetBody(
      vm: vm,
      palette: palette,
      initialBranchIndex: initialBranchIndex,
      specOverride: spec,
      versesOverride: verses,
    ),
  );
}

enum _ReciteStage { loadingModel, ready, error }

enum _AyahState { checking, passed, flagged, heardOnly }

class _AyahFlagInfo {
  const _AyahFlagInfo({
    required this.phoneticWordIndex,
    required this.displayWordIndex,
    required this.siteClass,
    required this.labelAr,
    this.isMadd = false,
  });

  final int phoneticWordIndex;
  final int displayWordIndex;
  final String siteClass;
  final String labelAr;
  final bool isMadd;
}

class _AyahTakeResult {
  const _AyahTakeResult({
    required this.state,
    required this.heardArabic,
    this.flags = const [],
    this.checkedSites = 0,
    this.wordCount = 0,
    this.lockNoticeAr,
    this.waslBoundary = false,
  });

  final _AyahState state;
  final String heardArabic;
  final List<_AyahFlagInfo> flags;
  final int checkedSites;
  final int wordCount;
  final String? lockNoticeAr;
  final bool waslBoundary;

  Set<int> get flaggedDisplayWordIndices => {
        for (final f in flags) f.displayWordIndex,
      };
}

String _siteClassLabelAr(String siteClass) => switch (siteClass) {
      'vowel_sub' => 'تبديل حركة',
      'vowel_del' => 'حذف حركة',
      'vowel_ins' => 'زيادة حركة',
      'short_to_long' => 'تطويل حركة قصيرة',
      'long_to_short' => 'تقصير مدّ',
      'cons_sub' => 'تبديل حرف',
      'cons_del' => 'حذف حرف',
      'madd' => 'مقدار المدّ',
      'qalqalah' => 'قلقلة',
      'gemination' => 'شدّة',
      _ => siteClass,
    };

String _sanitizeRuleId(String cls) {
  final ok = RegExp(r'^[a-z][a-z0-9_]{0,23}$');
  if (ok.hasMatch(cls)) return cls;
  return 'other';
}

class _ReciteSheetBody extends StatefulWidget {
  const _ReciteSheetBody({
    required this.vm,
    required this.palette,
    this.initialBranchIndex,
    this.specOverride,
    this.versesOverride,
  });

  final AppViewModel vm;
  final AtlasPalette palette;
  final int? initialBranchIndex;
  final SurahTreeSpec? specOverride;
  final List<CanonicalVerse>? versesOverride;

  @override
  State<_ReciteSheetBody> createState() => _ReciteSheetBodyState();
}

class _ReciteSheetBodyState extends State<_ReciteSheetBody> with WidgetsBindingObserver {
  final TajweedFormerService _tf = TajweedFormerService.instance;
  final ContinuousPcmMic _mic = ContinuousPcmMic();
  final PcmTakeBuffer _takeBuf = PcmTakeBuffer();
  final ScrollController _scrollCtrl = ScrollController();
  final Map<int, GlobalKey> _verseKeys = {};
  final List<Int16List> _handoffQueue = [];

  StreamSubscription<TajweedChunk>? _chunkSub;
  StreamSubscription<TajweedEvent>? _eventSub;
  TajweedSession? _currentSession;
  TajweedPlaceFollower? _placeFollower;

  _ReciteStage _stage = _ReciteStage.loadingModel;
  String? _errorMsg;
  int _dlDone = 0;
  int _dlTotal = 0;

  bool _isListening = false;
  bool _isUsingSampleClip = false;
  bool _isTransitioning = false; // finishing/slicing current ayah take
  bool _isSpeaking = false;
  bool _hideText = true;
  bool _showDiagnostics = false;
  String? _diagJson;

  // Monotonically bumped on every session start/cancel so stale callbacks drop safely.
  int _takeEpoch = 0;

  // Timing tracking for natural pause detection (from model's own `chunk.speech`)
  bool _sawSpeechInTake = false;
  int _lastSpeechEndMs = 0;
  int? _openingEndMs;
  bool _openingActive = false;

  // Live pure-RTL Arabic listening output (zero Latin letters, zero live flags!)
  String _settledArabic = '';
  String _tailArabic = '';
  String _lastHeardArabic = '';
  String? _calmHintAr;
  int _lastChunkMs = 0;
  String _backendName = 'cpu';

  // Live neutral word-by-word tracking inside active ayah (0-based display indices)
  int _liveFollowedDisplayCount = 0;
  int _liveCursorDisplayIdx = 0;
  int _activeRetryStartPhIdx = 0; // >0 when learner retries from closest word before mistake
  PlaceTrackResult? _lastPlace;
  List<TajweedToken> _lastTokens = const [];

  // Active Surah / branch / ayah cursor
  late SurahTreeSpec _currentSpec;
  late List<CanonicalVerse> _allVerses;
  int? _selectedBranchIdx;
  int _activeIdx = 0; // 0-based index into `_activeVerses`
  bool _switchingSurah = false;
  bool _showResults = false;
  bool _sessionSaved = false;
  int? _savedNextReviewDays;

  final Map<int, _AyahTakeResult> _resultsByVerse = {};
  final Map<int, int> _hintRevealedCountByVerse = {};
  final Map<int, Set<int>> _peekedFlagWordsByVerse = {};
  final Map<int, List<String>> _displayWordsCache = {};

  static const int _kPostAyahPauseMs = 550; // snappy natural transition after finishing an ayah

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.palette;
  bool get _isHafs => vm.riwaya == QuranRiwaya.hafs;
  bool get _canJudge =>
      _isHafs && _tf.model?.calibration != null && _tf.model?.reference != null;

  List<CanonicalVerse> get _activeVerses {
    final idx = _selectedBranchIdx;
    if (idx == null || idx < 0 || idx >= _currentSpec.branches.length) {
      return _allVerses;
    }
    final br = _currentSpec.branches[idx];
    final range = vm.isWarsh ? br.warshRange : br.hafsRange;
    return _allVerses
        .where((v) => v.verseNumber >= range.$1 && v.verseNumber <= range.$2)
        .toList();
  }

  CanonicalVerse? get _activeVerse {
    final list = _activeVerses;
    if (list.isEmpty) return null;
    return list[_activeIdx.clamp(0, list.length - 1)];
  }

  bool get _isLockedOnFlag {
    final v = _activeVerse;
    if (v == null) return false;
    return _resultsByVerse[v.verseNumber]?.state == _AyahState.flagged;
  }

  bool get _isAllComplete {
    final list = _activeVerses;
    if (list.isEmpty) return false;
    for (final v in list) {
      final st = _resultsByVerse[v.verseNumber]?.state;
      if (st != _AyahState.passed && st != _AyahState.heardOnly) return false;
    }
    return true;
  }

  List<String> _displayWordsFor(CanonicalVerse verse) {
    return _displayWordsCache.putIfAbsent(
      verse.verseNumber,
      () => TajweedPhonemeFormatter.splitDisplayWords(verse.textUthmani),
    );
  }

  @override
  void initState() {
    super.initState();
    _currentSpec = widget.specOverride ?? vm.activeSurah;
    _allVerses = widget.versesOverride ?? vm.verses;
    final branches = _currentSpec.branches;
    if (widget.initialBranchIndex != null &&
        widget.initialBranchIndex! >= 0 &&
        widget.initialBranchIndex! < branches.length) {
      _selectedBranchIdx = widget.initialBranchIndex;
    } else if (_allVerses.length > 15 && branches.isNotEmpty) {
      _selectedBranchIdx = 0;
    }
    WidgetsBinding.instance.addObserver(this);
    unawaited(_initEngine());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused || state == AppLifecycleState.detached) &&
        (_isListening || _isTransitioning)) {
      unawaited(_stopAllListening());
    }
  }

  Future<void> _initEngine() async {
    setState(() {
      _stage = _ReciteStage.loadingModel;
      _errorMsg = null;
      _dlDone = 0;
      _dlTotal = 0;
    });
    try {
      await _tf.ensureModel(onProgress: (done, total) {
        if (!mounted) return;
        setState(() {
          _dlDone = done;
          _dlTotal = total;
        });
      });
      await _rebuildPlaceFollower();
      if (!mounted) return;
      setState(() => _stage = _ReciteStage.ready);
      if (_showDiagnostics) {
        unawaited(_refreshDiagnostics());
      }
    } on TajweedError catch (e) {
      if (!mounted) return;
      setState(() {
        _stage = _ReciteStage.error;
        _errorMsg = _friendlyError(e);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _stage = _ReciteStage.error;
        _errorMsg = 'تعذّر تجهيز محرّك التسميع.\n$e';
      });
    }
  }

  Future<void> _rebuildPlaceFollower() async {
    if (!_isHafs || _tf.model?.reference == null) {
      _placeFollower = null;
      return;
    }
    final list = _activeVerses;
    final built = await _tf.buildPlaceFollower(
      surahNumber: _currentSpec.surahNumber,
      verses: [
        for (final v in list)
          (verseNumber: v.verseNumber, displayWordCount: _displayWordsFor(v).length),
      ],
    );
    if (mounted) _placeFollower = built;
  }

  String _friendlyError(TajweedError e) => switch (e.code) {
        TajweedErrorCode.needsConnection => e.cause?.needs == TajweedErrorCause.needsModel
            ? 'يحتاج التحميل الأول للنموذج الصوتي إلى الاتصال بالإنترنت. اتصل ثم أعد المحاولة.'
            : 'يحتاج المحرّك إلى الاتصال بالإنترنت للتحقّق ثم يعود للعمل بدون إنترنت.',
        TajweedErrorCode.downloadFailed => 'تعذّر تحميل النموذج الآن. أعد المحاولة لاحقًا.',
        TajweedErrorCode.microphoneDenied =>
          'يرجى السماح بصلاحية الميكروفون من إعدادات الهاتف لاستخدام التسميع.',
        TajweedErrorCode.microphoneUnavailable => 'الميكروفون غير متاح حاليًا على هذا الجهاز.',
        TajweedErrorCode.storageFull => 'المساحة غير كافية على الجهاز لتحميل النموذج الصوتي.',
        TajweedErrorCode.invalidKey || TajweedErrorCode.serverRejected =>
          'مفتاح التسميع مرفوض حاليًا (${e.code}). تحقّق من إعدادات التطبيق.',
        _ => e.message,
      };

  Future<void> _refreshDiagnostics() async {
    final d = await _tf.diagnose();
    if (mounted && d != null) {
      setState(() => _diagJson = d.json);
    }
  }

  void _resetSession() {
    unawaited(_stopAllListening());
    setState(() {
      _activeIdx = 0;
      _resultsByVerse.clear();
      _hintRevealedCountByVerse.clear();
      _peekedFlagWordsByVerse.clear();
      _settledArabic = '';
      _tailArabic = '';
      _lastHeardArabic = '';
      _calmHintAr = null;
      _liveFollowedDisplayCount = 0;
      _liveCursorDisplayIdx = 0;
      _lastPlace = null;
      _showResults = false;
      _sessionSaved = false;
      _savedNextReviewDays = null;
      _verseKeys.clear();
    });
  }

  Future<void> _toggleListen() async {
    if (_isTransitioning) return;
    if (_isListening) {
      await _finalizeManualStop();
      return;
    }
    if (vm.playingVerse != null) {
      await vm.stopAudio();
    }
    final verse = _activeVerse;
    if (verse == null) return;

    final hasPerm = await _mic.hasPermission();
    if (!hasPerm) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'يرجى السماح بصلاحية الميكروفون من إعدادات الهاتف لاستخدام التسميع.',
            textDirection: TextDirection.rtl,
          ),
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    _handoffQueue.clear();
    _takeBuf.clear();
    setState(() {
      _isListening = true;
      _isUsingSampleClip = false;
      _isSpeaking = false;
      _settledArabic = '';
      _tailArabic = '';
      _calmHintAr = null;
      _liveFollowedDisplayCount = 0;
      _liveCursorDisplayIdx = 0;
      _lastPlace = null;
    });

    try {
      await _openFreshPushSession();
      await _mic.start(
        onSamples: _onMicSamples,
        onError: (err) {
          if (!mounted) return;
          debugPrint('Recite mic error: $err');
          unawaited(_stopAllListening());
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('توقّف الميكروفون بشكل مفاجئ. أعد المحاولة.', textDirection: TextDirection.rtl),
            ),
          );
        },
      );
    } on TajweedError catch (e) {
      await _stopAllListening();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_friendlyError(e), textDirection: TextDirection.rtl)),
      );
    } catch (e) {
      await _stopAllListening();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر تشغيل الميكروفون: $e', textDirection: TextDirection.rtl)),
      );
    }
  }

  void _onMicSamples(Int16List samples) {
    if (!_isListening || _isUsingSampleClip) return;
    if (_isTransitioning) {
      // Queue incoming mic PCM harmlessly while finishing/re-opening the next ayah session.
      _handoffQueue.add(samples);
      // Cap safety queue to ~8 seconds.
      while (_handoffQueue.length > 160) {
        _handoffQueue.removeAt(0);
      }
      return;
    }
    _takeBuf.add(samples);
    final s = _currentSession;
    if (s != null) {
      unawaited(s.pushInt16(samples).catchError((Object _) {}));
    }
  }

  Future<void> _openFreshPushSession({List<Int16List>? seedSamples}) async {
    final epoch = ++_takeEpoch;
    _sawSpeechInTake = false;
    _lastSpeechEndMs = 0;
    _openingEndMs = null;
    _openingActive = false;
    _lastPlace = null;
    _lastTokens = const [];
    _activeRetryStartPhIdx = 0;

    await _chunkSub?.cancel();
    await _eventSub?.cancel();
    _chunkSub = null;
    _eventSub = null;

    final session = await _tf.startPushSession();
    if (!mounted || epoch != _takeEpoch) {
      unawaited(session.cancel().catchError((Object _) {}));
      return;
    }
    _currentSession = session;
    _attachSessionStreams(session, epoch);

    if (seedSamples != null && seedSamples.isNotEmpty) {
      for (final chunk in seedSamples) {
        if (chunk.isEmpty) continue;
        _takeBuf.add(chunk);
        unawaited(session.pushInt16(chunk).catchError((Object _) {}));
      }
    }
  }

  Future<void> _runSampleClip() async {
    final m = _tf.model;
    if (m == null || m.sampleClips.isEmpty || _isListening || _isTransitioning) return;
    final clip = m.sampleClips.first;
    final epoch = ++_takeEpoch;
    setState(() {
      _isListening = true;
      _isUsingSampleClip = true;
      _isSpeaking = true;
      _settledArabic = '';
      _tailArabic = '';
      _calmHintAr = null;
      _liveFollowedDisplayCount = 0;
      _liveCursorDisplayIdx = 0;
      _lastPlace = null;
    });
    try {
      final session = await _tf.startSampleClip(clip);
      if (!mounted || epoch != _takeEpoch) {
        unawaited(session.cancel().catchError((Object _) {}));
        return;
      }
      _currentSession = session;
      _attachSessionStreams(session, epoch);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _isUsingSampleClip = false;
        _isSpeaking = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر تشغيل العينة: $e', textDirection: TextDirection.rtl)),
      );
    }
  }

  void _attachSessionStreams(TajweedSession session, int epoch) {
    unawaited(_chunkSub?.cancel());
    unawaited(_eventSub?.cancel());

    _chunkSub = session.chunks.listen((chunk) {
      if (!mounted || epoch != _takeEpoch || _isTransitioning) return;
      _handleChunk(chunk, epoch);
    });

    _eventSub = session.events.listen((ev) {
      if (!mounted || epoch != _takeEpoch) return;
      if (ev is TajweedSpeechStarted) {
        _sawSpeechInTake = true;
        if (mounted) setState(() => _isSpeaking = true);
      } else if (ev is TajweedSpeechEnded) {
        if (mounted) setState(() => _isSpeaking = false);
      } else if (ev is TajweedEnded) {
        if (ev.reason == TajweedEndReason.error && ev.error != null) {
          unawaited(_stopAllListening());
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(_friendlyError(ev.error!), textDirection: TextDirection.rtl)),
            );
          }
        } else if (!_isTransitioning) {
          unawaited(_finalizeManualStop());
        }
      }
    });
  }

  void _handleChunk(TajweedChunk chunk, int epoch) {
    final decoded = chunk.decoded;

    if (chunk.speech) {
      _sawSpeechInTake = true;
      _lastSpeechEndMs = chunk.endMs;
    }

    _lastTokens = decoded.tokens;

    final verse = _activeVerse;
    var nextFollowed = _liveFollowedDisplayCount;
    var nextCursor = _liveCursorDisplayIdx;
    var nextCalmHint = _calmHintAr;
    var openingActive = _openingActive;
    PlaceTrackResult? place;
    RetrySpanMatch? retrySpan;

    if (verse != null && _placeFollower != null) {
      final dispWords = _displayWordsFor(verse);
      final phCount = _placeFollower!
          .ayahs[_activeIdx.clamp(0, _placeFollower!.ayahs.length - 1)]
          .wordCount;
      final activeRes = _resultsByVerse[verse.verseNumber];
      final isRetryingFlagged = activeRes != null &&
          activeRes.state == _AyahState.flagged &&
          activeRes.flags.isNotEmpty;

      // If the active ayah has flagged word(s), detect whether the learner
      // restarted from the closest word/phrase before the mistake instead of
      // repeating the entire ayah!
      if (isRetryingFlagged) {
        final earliestFlagPh = activeRes.flags
            .map((f) => f.phoneticWordIndex)
            .reduce((a, b) => a < b ? a : b);
        retrySpan = _placeFollower!.detectRetrySpanStart(
          activeAyahIdx: _activeIdx,
          tokens: decoded.tokens,
          maxStartWordIdx: earliestFlagPh,
        );
      }

      if (retrySpan != null && retrySpan.startWordIdx > 0) {
        _activeRetryStartPhIdx = retrySpan.startWordIdx;
        place = PlaceTrackResult(
          status: PlaceStatus.inAyah,
          followedWordCount: retrySpan.followedWordCount,
          currentWordIdx: (retrySpan.followedWordCount - 1).clamp(0, phCount > 0 ? phCount - 1 : 0),
          reachedEnd: retrySpan.reachedEnd,
          wordBreakTokenIndices: retrySpan.wordBreakTokenIndices,
        );
        _lastPlace = place;
        openingActive = false;
        nextCalmHint =
            'أتابع تصحيحك من الكلمة ${formatNum(TajweedPhonemeFormatter.mapPhoneticWordToDisplay(retrySpan.startWordIdx, phCount, dispWords.length) + 1)}...';
        final mappedFollowed = retrySpan.reachedEnd
            ? dispWords.length
            : TajweedPhonemeFormatter.mapPhoneticWordToDisplay(
                  (retrySpan.followedWordCount - 1).clamp(0, phCount > 0 ? phCount - 1 : 0),
                  phCount,
                  dispWords.length,
                ) +
                1;
        if (mappedFollowed > nextFollowed) nextFollowed = mappedFollowed;
        nextCursor = TajweedPhonemeFormatter.mapPhoneticWordToDisplay(
          (retrySpan.followedWordCount - 1).clamp(0, phCount > 0 ? phCount - 1 : 0),
          phCount,
          dispWords.length,
        );
      } else {
        _activeRetryStartPhIdx = 0;
        place = _placeFollower!.trackTokens(
          activeAyahIdx: _activeIdx,
          tokens: decoded.tokens,
        );
        _lastPlace = place;

        if (place.openingEndTokenIdx != null &&
            place.openingEndTokenIdx! < decoded.tokens.length) {
          _openingEndMs = decoded.tokens[place.openingEndTokenIdx!].firstMs;
        }

        switch (place.status) {
          case PlaceStatus.opening:
            openingActive = true;
            nextCalmHint =
                'أستمع إلى الاستعاذة/البسملة — واصل إلى الآية ${formatNum(verse.verseNumber)}';
            nextFollowed = 0;
            nextCursor = 0;
            break;
          case PlaceStatus.inAyah:
            openingActive = false;
            nextCalmHint = null;
            // Monotone live tracking highlight (neutral warm gold — never red/green live!)
            final mappedFollowed = place.followedWordCount == 0
                ? 0
                : (place.reachedEnd
                    ? dispWords.length
                    : TajweedPhonemeFormatter.mapPhoneticWordToDisplay(
                          place.followedWordCount - 1,
                          phCount,
                          dispWords.length,
                        ) +
                        1);
            if (mappedFollowed > nextFollowed) {
              nextFollowed = mappedFollowed;
            }
            nextCursor = TajweedPhonemeFormatter.mapPhoneticWordToDisplay(
              place.currentWordIdx,
              phCount,
              dispWords.length,
            );
            break;
          case PlaceStatus.noise:
            nextCalmHint = 'لم ألتقط تلاوة واضحة — تكلّم بوضوح بالقرب من الميكروفون';
            break;
          case PlaceStatus.readyForNextAyah:
            openingActive = false;
            nextFollowed = dispWords.length;
            nextCursor = dispWords.isEmpty ? 0 : dispWords.length - 1;
            break;
          case PlaceStatus.jumpedAhead:
            openingActive = false;
            break;
          case PlaceStatus.earlierAyah:
            nextCalmHint = 'يبدو أنك تقرأ آية سابقة — أكمل الآية ${formatNum(verse.verseNumber)}';
            break;
          case PlaceStatus.waiting:
            break;
        }
      }
    }

    // Format AFTER `trackTokens` so `wordBreakTokenIndices` insert clean spaces
    // between every Arabic word even when TajweedFormer V4 omits `|` bars!
    final formatted = TajweedPhonemeFormatter.formatTokens(
      decoded.tokens,
      settledCount: decoded.settled,
      wordBarTokenId: _tf.model?.tokens.wordBar ?? TajweedPhonemeFormatter.wordBarId,
      wordBreakTokenIndices: place?.wordBreakTokenIndices ?? const {},
    );

    _openingActive = openingActive;

    setState(() {
      _settledArabic = formatted.settled;
      _tailArabic = formatted.tail;
      _isSpeaking = chunk.speech;
      _lastChunkMs = chunk.endMs - chunk.startMs;
      _backendName = chunk.backend.name;
      _liveFollowedDisplayCount = nextFollowed;
      _liveCursorDisplayIdx = nextCursor;
      _calmHintAr = nextCalmHint;
    });

    if (_isUsingSampleClip || place == null) return;

    // 1. Wrong / skipped ayah (Screenshot 2 fix!): lock cleanly with zero bogus flags!
    if (place.status == PlaceStatus.jumpedAhead && place.nextAyahIdx != null) {
      final jumpedVerse = _activeVerses[place.nextAyahIdx!].verseNumber;
      unawaited(_handleWrongAyahJump(jumpedVerse, epoch));
      return;
    }

    // 2. Continuous `wasl` into next ayah: slice cleanly & keep mic hot!
    if (place.status == PlaceStatus.readyForNextAyah &&
        place.splitTokenIdx != null &&
        place.splitTokenIdx! < decoded.tokens.length) {
      final splitMs = decoded.tokens[place.splitTokenIdx!].firstMs;
      unawaited(_commitAyahTake(
        epoch: epoch,
        waslSplitMs: splitMs,
        continueHandsFree: true,
        isManualStop: false,
      ));
      return;
    }

    // 3. Natural clean pause ONLY after reaching the end of the ayah.
    // Never auto-exit tilawa mode mid-ayah while the learner thinks/breathes!
    if (_sawSpeechInTake && !chunk.speech) {
      final silenceMs = chunk.endMs - _lastSpeechEndMs;
      if (place.reachedEnd && silenceMs >= _kPostAyahPauseMs) {
        unawaited(_commitAyahTake(
          epoch: epoch,
          waslSplitMs: null,
          continueHandsFree: true,
          isManualStop: false,
        ));
      }
    }
  }

  Future<void> _handleWrongAyahJump(int jumpedVerseNum, int epoch) async {
    if (_isTransitioning || epoch != _takeEpoch) return;
    final verse = _activeVerse;
    if (verse == null) return;

    _isTransitioning = true;
    _takeEpoch++;
    final oldSession = _currentSession;
    _currentSession = null;
    await _chunkSub?.cancel();
    await _eventSub?.cancel();
    _chunkSub = null;
    _eventSub = null;
    await oldSession?.cancel().catchError((Object _) {});
    _handoffQueue.clear();
    _takeBuf.clear();

    HapticFeedback.heavyImpact();
    if (!mounted) return;
    setState(() {
      _settledArabic = '';
      _tailArabic = '';
      _liveFollowedDisplayCount = 0;
      _liveCursorDisplayIdx = 0;
      _resultsByVerse[verse.verseNumber] = _AyahTakeResult(
        state: _AyahState.flagged,
        heardArabic: _lastHeardArabic,
        lockNoticeAr:
            'بدأت بالآية ${formatNum(jumpedVerseNum)} — ارجع لقراءة الآية ${formatNum(verse.verseNumber)} أولًا',
      );
      _calmHintAr = 'الميكروفون جاهز — أعد قراءة الآية ${formatNum(verse.verseNumber)}';
    });

    // Keep tilawa mode active hands-free so the learner can immediately fix the locked ayah!
    _isTransitioning = false;
    if (_mic.isRunning) {
      await _openFreshPushSession();
      if (mounted) setState(() => _isListening = true);
    } else if (mounted) {
      setState(() {
        _isListening = false;
        _isSpeaking = false;
      });
    }
  }

  Future<void> _finalizeManualStop() async {
    if (_isTransitioning) return;
    final place = _lastPlace;
    int? waslSplitMs;
    if (place != null &&
        place.status == PlaceStatus.readyForNextAyah &&
        place.splitTokenIdx != null &&
        place.splitTokenIdx! < _lastTokens.length) {
      waslSplitMs = _lastTokens[place.splitTokenIdx!].firstMs;
    }
    await _commitAyahTake(
      epoch: _takeEpoch,
      waslSplitMs: waslSplitMs,
      continueHandsFree: false,
      isManualStop: true,
    );
  }

  Future<void> _commitAyahTake({
    required int epoch,
    required int? waslSplitMs,
    required bool continueHandsFree,
    required bool isManualStop,
  }) async {
    if (_isTransitioning || epoch != _takeEpoch) return;
    final verse = _activeVerse;
    if (verse == null) return;

    _isTransitioning = true;
    _takeEpoch++; // freeze callbacks from the old session
    final activeSession = _currentSession;
    _currentSession = null;
    final prevPlace = _lastPlace;
    final openingStartMs = (_openingEndMs != null && _openingEndMs! > 200)
        ? (_openingEndMs! - 80).clamp(0, _takeBuf.totalMs)
        : 0;
    final wasWasl = waslSplitMs != null;

    // Capture exact PCM slices BEFORE clearing `_takeBuf`.
    Int16List? evalSlicePcm;
    Int16List? nextCarryPcm;
    if (!_isUsingSampleClip) {
      if (wasWasl) {
        final endMs = (waslSplitMs + 20).clamp(openingStartMs, _takeBuf.totalMs);
        evalSlicePcm = _takeBuf.sliceMs(startMs: openingStartMs, endMs: endMs);
        final carryStartMs = (waslSplitMs - 80).clamp(0, _takeBuf.totalMs);
        nextCarryPcm = _takeBuf.sliceMs(startMs: carryStartMs);
      } else if (openingStartMs > 0) {
        evalSlicePcm = _takeBuf.sliceMs(startMs: openingStartMs);
      }
    }

    await _chunkSub?.cancel();
    await _eventSub?.cancel();
    _chunkSub = null;
    _eventSub = null;

    if (!continueHandsFree || _isUsingSampleClip) {
      await _mic.stop();
    }

    if (mounted) {
      setState(() {
        _isSpeaking = false;
        if (!continueHandsFree || _isUsingSampleClip) {
          _isListening = false;
        }
      });
    }

    try {
      // Ignore pure silence / opening-only / dominant-noise takes gracefully.
      final heardSoFar = _settledArabic.isNotEmpty || _tailArabic.isNotEmpty;
      if (!_isUsingSampleClip &&
          !_sawSpeechInTake &&
          !heardSoFar &&
          (prevPlace == null || prevPlace.status == PlaceStatus.waiting)) {
        await activeSession?.cancel().catchError((Object _) {});
        _finishTransitionStopped(calmHint: 'لم ألتقط صوتًا — اضغط «ابدأ التسميع» وتكلّم بوضوح.');
        return;
      }
      if (!_isUsingSampleClip &&
          prevPlace != null &&
          (prevPlace.status == PlaceStatus.noise || prevPlace.status == PlaceStatus.opening)) {
        await activeSession?.cancel().catchError((Object _) {});
        final hint = prevPlace.status == PlaceStatus.opening
            ? 'واصل القراءة إلى الآية ${formatNum(verse.verseNumber)}...'
            : 'لم ألتقط تلاوة واضحة — أعد المحاولة بالقرب من الميكروفون.';
        if (continueHandsFree && !isManualStop && _mic.isRunning) {
          _handoffQueue.clear();
          _takeBuf.clear();
          if (mounted) {
            setState(() {
              _settledArabic = '';
              _tailArabic = '';
              _calmHintAr = hint;
              _isTransitioning = false;
              _isListening = true;
            });
          }
          await _openFreshPushSession();
          return;
        }
        _finishTransitionStopped(calmHint: hint);
        return;
      }

      // Guard wrong ayah on manual stop too!
      if (!_isUsingSampleClip &&
          prevPlace != null &&
          prevPlace.status == PlaceStatus.jumpedAhead &&
          prevPlace.nextAyahIdx != null) {
        await activeSession?.cancel().catchError((Object _) {});
        final jumpedNum = _activeVerses[prevPlace.nextAyahIdx!].verseNumber;
        if (!mounted) return;
        HapticFeedback.heavyImpact();
        setState(() {
          _isTransitioning = false;
          _isListening = false;
          _isUsingSampleClip = false;
          _settledArabic = '';
          _tailArabic = '';
          _liveFollowedDisplayCount = 0;
          _liveCursorDisplayIdx = 0;
          _resultsByVerse[verse.verseNumber] = _AyahTakeResult(
            state: _AyahState.flagged,
            heardArabic: _lastHeardArabic,
            lockNoticeAr:
                'بدأت بالآية ${formatNum(jumpedNum)} — ارجع لقراءة الآية ${formatNum(verse.verseNumber)} أولًا',
          );
        });
        return;
      }

      // Partial take stopped early (e.g. only 1–3 words of a 12-word ayah):
      // Do NOT run full-ayah CTC and dump 30 `حذف حرف` red pills!
      if (!_isUsingSampleClip &&
          isManualStop &&
          !wasWasl &&
          prevPlace != null &&
          prevPlace.status == PlaceStatus.inAyah &&
          !prevPlace.reachedEnd &&
          _displayWordsFor(verse).length >= 3) {
        await activeSession?.cancel().catchError((Object _) {});
        final dispLen = _displayWordsFor(verse).length;
        final phLen = _placeFollower != null && _activeIdx < _placeFollower!.ayahs.length
            ? _placeFollower!.ayahs[_activeIdx].wordCount
            : dispLen;
        final stoppedWord = TajweedPhonemeFormatter.mapPhoneticWordToDisplay(
              prevPlace.currentWordIdx,
              phLen,
              dispLen,
            ) +
            1;
        _finishTransitionStopped(
          calmHint:
              'توقّفت عند الكلمة ${formatNum(stoppedWord)} من ${formatNum(dispLen)} — اضغط «ابدأ التسميع» لإكمال الآية.',
        );
        return;
      }

      TajweedHeads? heads;
      TajweedSession? reportSession = activeSession;
      if (evalSlicePcm != null && evalSlicePcm.length >= TajweedFormerService.pcmSampleRate ~/ 5) {
        // Cancel the multi-ayah/opening live session and evaluate ONLY the pure single-ayah slice.
        await activeSession?.cancel().catchError((Object _) {});
        final sliced = await _tf.evaluateSlicedPcm(pcm16: evalSlicePcm);
        heads = sliced?.heads;
        reportSession = sliced?.session;
      } else if (activeSession != null) {
        heads = await activeSession.finish();
      }

      if (!mounted || heads == null) {
        _finishTransitionStopped();
        return;
      }

      final decoded = heads.decoded();
      final finalBreaks = _placeFollower
              ?.trackTokens(activeAyahIdx: _activeIdx, tokens: decoded.tokens)
              .wordBreakTokenIndices ??
          const <int>{};
      final heardArabic = TajweedPhonemeFormatter.formatTokens(
        decoded.tokens,
        wordBarTokenId: _tf.model?.tokens.wordBar ?? TajweedPhonemeFormatter.wordBarId,
        wordBreakTokenIndices: finalBreaks,
      ).full;
      if (heardArabic.isNotEmpty) _lastHeardArabic = heardArabic;

      if (heardArabic.isEmpty && decoded.tokens.isEmpty) {
        _finishTransitionStopped(calmHint: 'لم ألتقط صوتًا — حاول مرة أخرى.');
        return;
      }

      // Report known single-ayah range + outcome to Quran Lab SDK (`reportRecited`).
      if (reportSession != null && !_canJudge) {
        _tf.reportRecitedDeferred(
          reportSession,
          surah: _currentSpec.surahNumber,
          ayahFrom: verse.verseNumber,
          ayahTo: verse.verseNumber,
        );
      }

      final list = _activeVerses;
      final verseIdx = _activeIdx;
      final hasNextAyah = verseIdx + 1 < list.length;

      final retryStartPhIdx = _activeRetryStartPhIdx;
      _activeRetryStartPhIdx = 0;

      // Fast non-blocking hands-free advance!
      // When continuing automatically on a Hafs ayah with no `wasl` cut, advance
      // immediately into the next ayah and keep the mic hot while the calibrated
      // engine finishes in a background Isolate (~50–150 ms). If a mistake is
      // found, we stop listening and lock back onto `verse` in strict red.
      if (continueHandsFree &&
          !isManualStop &&
          hasNextAyah &&
          !_isUsingSampleClip &&
          _canJudge) {
        final queued = List<Int16List>.from(_handoffQueue);
        _handoffQueue.clear();
        _takeBuf.clear();
        final seeds = <Int16List>[
          if (nextCarryPcm != null && nextCarryPcm.isNotEmpty) nextCarryPcm,
          ...queued,
        ];

        setState(() {
          _settledArabic = '';
          _tailArabic = '';
          _liveFollowedDisplayCount = 0;
          _liveCursorDisplayIdx = 0;
          _calmHintAr = null;
          _resultsByVerse[verse.verseNumber] = _AyahTakeResult(
            state: _AyahState.checking,
            heardArabic: heardArabic,
            waslBoundary: wasWasl,
          );
          _activeIdx = verseIdx + 1;
          _isTransitioning = false;
          _isListening = true;
        });

        final nextV = _activeVerse;
        if (nextV != null) _scrollToVerse(nextV.verseNumber);

        // Immediately re-open the next ayah's live session (zero dead zone!).
        await _openFreshPushSession(seedSamples: seeds);

        // Run calibrated engine concurrently in background Isolate.
        unawaited(_evaluateAndSettleAyah(
          heads: heads,
          verse: verse,
          verseIdx: verseIdx,
          heardArabic: heardArabic,
          waslBoundary: wasWasl,
          startWordIdx: retryStartPhIdx,
          reportSession: reportSession,
          lockBackOnFlag: true,
        ));
        return;
      }

      // Standard path (manual stop, last ayah, or non-Hafs heard-only):
      final takeResult = await _buildCalibratedResult(
        heads: heads,
        verse: verse,
        heardArabic: heardArabic,
        waslBoundary: wasWasl,
        startWordIdx: retryStartPhIdx,
      );

      if (reportSession != null && _canJudge) {
        _tf.reportRecitedDeferred(
          reportSession,
          surah: _currentSpec.surahNumber,
          ayahFrom: verse.verseNumber,
          ayahTo: verse.verseNumber,
          outcome: _outcomeFor(takeResult),
        );
      }

      if (!mounted) return;
      final passed = takeResult.state == _AyahState.passed ||
          takeResult.state == _AyahState.heardOnly;

      setState(() {
        _settledArabic = '';
        _tailArabic = '';
        _liveFollowedDisplayCount = 0;
        _liveCursorDisplayIdx = 0;
        _calmHintAr = null;
        _resultsByVerse[verse.verseNumber] = takeResult;
        if (passed) {
          HapticFeedback.selectionClick();
          _peekedFlagWordsByVerse.remove(verse.verseNumber);
          if (hasNextAyah) _activeIdx++;
        } else {
          HapticFeedback.heavyImpact();
          _peekedFlagWordsByVerse.remove(verse.verseNumber);
        }
      });

      final nextV = _activeVerse;
      if (nextV != null) _scrollToVerse(nextV.verseNumber);

      if (_isAllComplete) {
        await _mic.stop();
        _handoffQueue.clear();
        _takeBuf.clear();
        if (mounted) {
          setState(() {
            _isTransitioning = false;
            _isListening = false;
            _isUsingSampleClip = false;
          });
        }
        unawaited(_persistCompletionIfNeeded());
        return;
      }

      if (continueHandsFree && passed && hasNextAyah && !_isUsingSampleClip) {
        final queued = List<Int16List>.from(_handoffQueue);
        _handoffQueue.clear();
        _takeBuf.clear();
        final seeds = <Int16List>[
          if (nextCarryPcm != null && nextCarryPcm.isNotEmpty) nextCarryPcm,
          ...queued,
        ];
        _isTransitioning = false;
        await _openFreshPushSession(seedSamples: seeds);
        if (mounted) {
          setState(() => _isListening = true);
        }
      } else {
        await _mic.stop();
        _handoffQueue.clear();
        _takeBuf.clear();
        if (mounted) {
          setState(() {
            _isTransitioning = false;
            _isListening = false;
            _isUsingSampleClip = false;
          });
        }
      }
    } on TajweedError catch (e) {
      await _mic.stop();
      _handoffQueue.clear();
      _takeBuf.clear();
      if (!mounted) return;
      setState(() {
        _isTransitioning = false;
        _isListening = false;
        _isUsingSampleClip = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_friendlyError(e), textDirection: TextDirection.rtl)),
      );
    } catch (e) {
      await _mic.stop();
      _handoffQueue.clear();
      _takeBuf.clear();
      if (!mounted) return;
      setState(() {
        _isTransitioning = false;
        _isListening = false;
        _isUsingSampleClip = false;
      });
      if (!isManualStop || kDebugMode) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر تحليل التلاوة: $e', textDirection: TextDirection.rtl)),
        );
      }
    }
  }

  Future<void> _evaluateAndSettleAyah({
    required TajweedHeads heads,
    required CanonicalVerse verse,
    required int verseIdx,
    required String heardArabic,
    required bool waslBoundary,
    int startWordIdx = 0,
    required TajweedSession? reportSession,
    required bool lockBackOnFlag,
  }) async {
    try {
      final res = await _buildCalibratedResult(
        heads: heads,
        verse: verse,
        heardArabic: heardArabic,
        waslBoundary: waslBoundary,
        startWordIdx: startWordIdx,
      );
      if (reportSession != null) {
        _tf.reportRecitedDeferred(
          reportSession,
          surah: _currentSpec.surahNumber,
          ayahFrom: verse.verseNumber,
          ayahTo: verse.verseNumber,
          outcome: _outcomeFor(res),
        );
      }
      if (!mounted) return;
      // Ignore stale result if user reset/switched surah while Isolate was running.
      if (_resultsByVerse[verse.verseNumber]?.state != _AyahState.checking) {
        return;
      }
      if (res.state == _AyahState.flagged && lockBackOnFlag) {
        HapticFeedback.heavyImpact();
        setState(() {
          _resultsByVerse[verse.verseNumber] = res;
          _peekedFlagWordsByVerse.remove(verse.verseNumber);
          _activeIdx = verseIdx;
          _settledArabic = '';
          _tailArabic = '';
          _liveFollowedDisplayCount = 0;
          _liveCursorDisplayIdx = 0;
          _calmHintAr = 'أعد قراءة الآية ${formatNum(verse.verseNumber)} — الميكروفون ما زال مفتوحًا';
        });
        _scrollToVerse(verse.verseNumber);
        // Stay in tilawa mode hands-free on a fresh session for the locked ayah
        // instead of kicking the learner out!
        if (_mic.isRunning && !_isUsingSampleClip) {
          final old = _currentSession;
          _currentSession = null;
          _takeEpoch++;
          await _chunkSub?.cancel();
          await _eventSub?.cancel();
          _chunkSub = null;
          _eventSub = null;
          await old?.cancel().catchError((Object _) {});
          _handoffQueue.clear();
          _takeBuf.clear();
          await _openFreshPushSession();
          if (mounted) setState(() => _isListening = true);
        }
        return;
      }
      setState(() {
        _resultsByVerse[verse.verseNumber] = res;
        if (res.state == _AyahState.passed) {
          HapticFeedback.selectionClick();
        }
      });
      if (_isAllComplete) {
        unawaited(_persistCompletionIfNeeded());
      }
    } catch (e) {
      debugPrint('Background ayah eval failed for ${verse.verseNumber}: $e');
      if (!mounted) return;
      if (_resultsByVerse[verse.verseNumber]?.state == _AyahState.checking) {
        setState(() {
          _resultsByVerse[verse.verseNumber] = _AyahTakeResult(
            state: _AyahState.heardOnly,
            heardArabic: heardArabic,
          );
        });
      }
    }
  }

  Future<_AyahTakeResult> _buildCalibratedResult({
    required TajweedHeads heads,
    required CanonicalVerse verse,
    required String heardArabic,
    required bool waslBoundary,
    int startWordIdx = 0,
  }) async {
    if (!_canJudge) {
      return _AyahTakeResult(state: _AyahState.heardOnly, heardArabic: heardArabic);
    }

    final eval = await _tf.evaluateAyahTake(
      heads: heads,
      surah: _currentSpec.surahNumber,
      ayah: verse.verseNumber,
      startWordIdx: startWordIdx,
      preset: 'strict',
      computeWordReadout: false,
    );
    if (eval == null) {
      return _AyahTakeResult(state: _AyahState.heardOnly, heardArabic: heardArabic);
    }

    // Total phonetic word count of the FULL ayah (for accurate display mapping).
    final fullRefWords = await _tf.referenceWords(_currentSpec.surahNumber, verse.verseNumber);
    final wordIds = eval.pathWord.toSet();
    final spanCount = wordIds.isEmpty ? 0 : (wordIds.reduce((a, b) => a > b ? a : b) + 1);
    final phoneticCount = fullRefWords != null && fullRefWords.isNotEmpty
        ? fullRefWords.length
        : (startWordIdx + spanCount);
    final lastWordIdx = phoneticCount > 0 ? phoneticCount - 1 : -1;
    final dispCount = _displayWordsFor(verse).length;

    // Deduplicate flags to at most 1 primary flag per display word so the card
    // stays clean and scannable (never a wall of 25–30 red pills!).
    final flagsByDisplayWord = <int, _AyahFlagInfo>{};
    for (final s in eval.sites) {
      final globalPhIdx = startWordIdx + s.wordIndex;
      // `ref/engine.md` ("Limits"): when joined in wasl into the next ayah,
      // the final word changes naturally — show no flag inside it.
      if (waslBoundary && globalPhIdx == lastWordIdx) continue;
      final topCls = s.flagged['strict']?.siteClass;
      if (topCls != null) {
        final dIdx = TajweedPhonemeFormatter.mapPhoneticWordToDisplay(
          globalPhIdx,
          phoneticCount,
          dispCount,
        );
        flagsByDisplayWord.putIfAbsent(
          dIdx,
          () => _AyahFlagInfo(
            phoneticWordIndex: globalPhIdx,
            displayWordIndex: dIdx,
            siteClass: topCls,
            labelAr: _siteClassLabelAr(topCls),
          ),
        );
      }
    }
    for (final md in eval.maddItems) {
      if (md.flagged['strict'] == true) {
        final localWIdx = md.unitIndex < eval.pathWord.length ? eval.pathWord[md.unitIndex] : 0;
        final globalPhIdx = startWordIdx + localWIdx;
        if (waslBoundary && globalPhIdx == lastWordIdx) continue;
        final dIdx = TajweedPhonemeFormatter.mapPhoneticWordToDisplay(
          globalPhIdx,
          phoneticCount,
          dispCount,
        );
        flagsByDisplayWord.putIfAbsent(
          dIdx,
          () => _AyahFlagInfo(
            phoneticWordIndex: globalPhIdx,
            displayWordIndex: dIdx,
            siteClass: 'madd',
            labelAr: _siteClassLabelAr('madd'),
            isMadd: true,
          ),
        );
      }
    }
    final sortedKeys = flagsByDisplayWord.keys.toList()..sort();
    final flags = [for (final k in sortedKeys) flagsByDisplayWord[k]!];

    return _AyahTakeResult(
      state: flags.isEmpty ? _AyahState.passed : _AyahState.flagged,
      heardArabic: heardArabic,
      flags: flags,
      checkedSites: eval.sites.length,
      wordCount: phoneticCount,
      waslBoundary: waslBoundary,
    );
  }

  TajweedRecitedOutcome? _outcomeFor(_AyahTakeResult res) {
    if (res.state == _AyahState.heardOnly) return null;
    if (res.state == _AyahState.passed) return const TajweedRecitedOutcome.correct();
    if (res.flags.isEmpty) return null;
    final rules = <String>{
      for (final f in res.flags) _sanitizeRuleId(f.siteClass),
    }.take(TajweedRecitedOutcome.maxRules).toList();
    return TajweedRecitedOutcome.incorrect(
      mistakes: res.flags.length.clamp(1, TajweedRecitedOutcome.maxMistakes),
      rules: rules,
    );
  }

  void _finishTransitionStopped({String? calmHint}) {
    unawaited(_mic.stop());
    _handoffQueue.clear();
    _takeBuf.clear();
    if (!mounted) return;
    setState(() {
      _isTransitioning = false;
      _isListening = false;
      _isUsingSampleClip = false;
      _isSpeaking = false;
      _settledArabic = '';
      _tailArabic = '';
      _liveFollowedDisplayCount = 0;
      _liveCursorDisplayIdx = 0;
      if (calmHint != null) _calmHintAr = calmHint;
    });
  }

  Future<void> _stopAllListening() async {
    _takeEpoch++;
    await _chunkSub?.cancel();
    await _eventSub?.cancel();
    _chunkSub = null;
    _eventSub = null;
    final s = _currentSession;
    _currentSession = null;
    await _mic.stop();
    await s?.cancel().catchError((Object _) {});
    await _tf.cancelActiveSession();
    _handoffQueue.clear();
    _takeBuf.clear();
    if (mounted) {
      setState(() {
        _isListening = false;
        _isUsingSampleClip = false;
        _isSpeaking = false;
        _isTransitioning = false;
        _settledArabic = '';
        _tailArabic = '';
        _liveFollowedDisplayCount = 0;
        _liveCursorDisplayIdx = 0;
      });
    }
  }

  void _handleHintTap() {
    final v = _activeVerse;
    if (v == null) return;
    HapticFeedback.selectionClick();
    final res = _resultsByVerse[v.verseNumber];
    final dispLen = _displayWordsFor(v).length;
    setState(() {
      if (res != null && res.state == _AyahState.flagged && res.flags.isNotEmpty) {
        // Locked on flagged word(s): peek ONLY those flagged words without unlocking!
        _peekedFlagWordsByVerse[v.verseNumber] = res.flaggedDisplayWordIndices;
      } else {
        // Unlocked: reveal 1 more pending word cleanly without spoiling the whole ayah.
        final prev = _hintRevealedCountByVerse[v.verseNumber] ?? 0;
        _hintRevealedCountByVerse[v.verseNumber] = (prev + 1).clamp(0, dispLen);
      }
    });
  }

  Future<void> _persistCompletionIfNeeded() async {
    if (_sessionSaved || !_canJudge) return;
    _sessionSaved = true;
    final brIdx = _selectedBranchIdx;
    final brId = (brIdx != null && brIdx >= 0 && brIdx < _currentSpec.branches.length)
        ? _currentSpec.branches[brIdx].branchId
        : null;
    final scores = <int, ({int correct, int total})>{};
    for (final v in _activeVerses) {
      final res = _resultsByVerse[v.verseNumber];
      if (res == null || res.checkedSites == 0) continue;
      final ok = (res.checkedSites - res.flags.length).clamp(0, res.checkedSites);
      scores[v.verseNumber] = (correct: ok, total: res.checkedSites);
    }
    if (scores.isEmpty) return;
    final days = await vm.recordReciteSession(
      spec: _currentSpec,
      branchId: brId,
      verseScores: scores,
      hintCount: _hintRevealedCountByVerse.values.fold<int>(0, (a, b) => a + b) +
          _peekedFlagWordsByVerse.length,
    );
    if (mounted) setState(() => _savedNextReviewDays = days);
  }

  void _scrollToVerse(int verseNum) {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _takeEpoch++;
    unawaited(_chunkSub?.cancel());
    unawaited(_eventSub?.cancel());
    unawaited(_mic.dispose());
    unawaited(_tf.cancelActiveSession());
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SizedBox(
        height: mq.size.height * 0.90,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: p.borderSubtle,
                  borderRadius: AtlasRadii.pillBorder,
                ),
              ),
            ),
            _buildHeader(),
            Divider(height: 1, color: p.borderSubtle),
            Expanded(
              child: _switchingSurah
                  ? _buildLoading('جارٍ تحميل السورة...')
                  : switch (_stage) {
                      _ReciteStage.loadingModel => _buildModelLoading(),
                      _ReciteStage.error => _buildError(),
                      _ReciteStage.ready => _buildReciteStage(),
                    },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSurahPicker() async {
    final catalog = vm.surahCatalog;
    if (catalog.isEmpty) return;
    var query = '';
    final picked = await showModalBottomSheet<SurahCatalogEntry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.xl)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final normQ = normalizeArabicForSearch(query);
          final list = normQ.isEmpty
              ? catalog
              : catalog.where((s) {
                  return normalizeArabicForSearch(s.nameAr).contains(normQ) ||
                      '${s.surahNumber}'.contains(normQ);
                }).toList();
          return Directionality(
            textDirection: TextDirection.rtl,
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.72,
              minChildSize: 0.45,
              maxChildSize: 0.92,
              builder: (_, sc) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: p.borderSubtle,
                        borderRadius: AtlasRadii.pillBorder,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'اختر سورة للتسميع (${formatNum(114)})',
                          style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 16.5),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          onChanged: (v) => setSheetState(() => query = v),
                          textDirection: TextDirection.rtl,
                          decoration: InputDecoration(
                            hintText: 'ابحث باسم السورة أو رقمها...',
                            prefixIcon: Icon(Icons.search_rounded, color: p.brandPrimary, size: 20),
                            filled: true,
                            fillColor: p.bgElevated,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                            border: OutlineInputBorder(
                              borderRadius: AtlasRadii.mdBorder,
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: p.borderSubtle),
                  Expanded(
                    child: ListView.separated(
                      controller: sc,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => Divider(height: 1, indent: 52, color: p.borderSubtle),
                      itemBuilder: (_, idx) {
                        final entry = list[idx];
                        final selected = entry.surahNumber == _currentSpec.surahNumber;
                        final vCount = vm.riwaya == QuranRiwaya.qalun
                            ? (entry.qalunCount ?? entry.warshCount)
                            : (vm.isWarsh ? entry.warshCount : entry.hafsCount);
                        final revLabel = entry.revelationPlace == 'makki' ? 'مكية' : 'مدنية';
                        return ListTile(
                          shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                          tileColor: selected ? p.swatch(ThematicColorKey.deepGold).fill : null,
                          leading: Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected ? p.brandPrimary : p.bgElevated,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              formatNum(entry.surahNumber),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: selected ? p.brandPrimaryText : p.brandPrimary,
                              ),
                            ),
                          ),
                          title: Text(
                            entry.nameAr,
                            style: AtlasTypography.body(
                              p.textPrimary,
                              size: 14.5,
                              weight: selected ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '${formatNum(vCount)} آية • $revLabel',
                            style: AtlasTypography.caption(p.textMuted),
                          ),
                          trailing: selected
                              ? Icon(Icons.check_circle_rounded, color: p.brandAccent, size: 20)
                              : null,
                          onTap: () => Navigator.pop(ctx, entry),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (picked == null || picked.surahNumber == _currentSpec.surahNumber || !mounted) return;
    await _switchToSurah(picked);
  }

  Future<void> _switchToSurah(SurahCatalogEntry entry) async {
    await _stopAllListening();
    if (!mounted) return;
    setState(() => _switchingSurah = true);
    try {
      final results = await Future.wait([
        vm.loadCanonicalSurahReadOnly(entry.surahNumber),
        vm.loadSurahTreeReadOnly(entry.surahNumber),
      ]);
      if (!mounted) return;
      final loadedVerses = results[0] as List<CanonicalVerse>;
      final loadedSpec = results[1] as SurahTreeSpec?;
      if (loadedVerses.isEmpty) {
        setState(() => _switchingSurah = false);
        return;
      }
      final fallbackSpec = SurahTreeSpec(
        surahNumber: entry.surahNumber,
        nameAr: entry.nameAr,
        subtitleAr: '',
        centralThemeAr: entry.nameAr,
        hafsCount: entry.hafsCount,
        warshCount: entry.warshCount,
        branches: [
          TreeBranch(
            branchId: 's${entry.surahNumber}_all',
            titleAr: entry.nameAr,
            hintAr: '',
            colorKey: ThematicColorKey.deepGold,
            headerCue: AyahCueKind.emphasisCheck,
            hafsRange: (1, entry.hafsCount),
            warshRange: (1, entry.warshCount),
            blocks: const [],
          ),
        ],
      );
      _displayWordsCache.clear();
      setState(() {
        _currentSpec = loadedSpec ?? fallbackSpec;
        _allVerses = loadedVerses;
        _selectedBranchIdx =
            (loadedVerses.length > 15 && _currentSpec.branches.isNotEmpty) ? 0 : null;
        _activeIdx = 0;
        _resultsByVerse.clear();
        _hintRevealedCountByVerse.clear();
        _peekedFlagWordsByVerse.clear();
        _settledArabic = '';
        _tailArabic = '';
        _lastHeardArabic = '';
        _calmHintAr = null;
        _showResults = false;
        _sessionSaved = false;
        _savedNextReviewDays = null;
        _verseKeys.clear();
      });
      await _rebuildPlaceFollower();
      if (mounted) setState(() => _switchingSurah = false);
    } catch (_) {
      if (mounted) setState(() => _switchingSurah = false);
    }
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: p.brandAccent.withValues(alpha: p.isDark ? 0.16 : 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.mic_rounded, color: p.brandAccent, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              borderRadius: AtlasRadii.mdBorder,
              onTap: _switchingSurah ? null : _openSurahPicker,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            _currentSpec.nameAr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 16.5),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.keyboard_arrow_down_rounded, size: 19, color: p.brandAccent),
                      ],
                    ),
                    Text(
                      '${vm.riwaya.shortLabelAr} • TajweedFormer V4 • اضغط لتغيير السورة',
                      style: AtlasTypography.caption(p.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_stage == _ReciteStage.ready)
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert_rounded, color: p.textMuted),
              onSelected: (v) {
                if (v == 'diag') {
                  setState(() => _showDiagnostics = !_showDiagnostics);
                  if (_showDiagnostics) unawaited(_refreshDiagnostics());
                } else if (v == 'sample') {
                  unawaited(_runSampleClip());
                } else if (v == 'sharing') {
                  unawaited(_tf.openSharingSettings());
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'diag',
                  child: Text(_showDiagnostics ? 'إخفاء التشخيص' : 'عرض التشخيص'),
                ),
                if (kDebugMode)
                  const PopupMenuItem(
                    value: 'sample',
                    child: Text('تشغيل عيّنة صوتية (debug)'),
                  ),
                const PopupMenuItem(
                  value: 'sharing',
                  child: Text('إعدادات مشاركة التلاوات'),
                ),
              ],
            ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.close_rounded, color: p.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading(String label) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: p.brandAccent, strokeWidth: 2.6),
          const SizedBox(height: 14),
          Text(label, style: AtlasTypography.body(p.textSecondary, size: 13.5)),
        ],
      ),
    );
  }

  Widget _buildModelLoading() {
    final hasProgress = _dlTotal > 0;
    final frac = hasProgress ? (_dlDone / _dlTotal).clamp(0.0, 1.0) : null;
    final pct = hasProgress ? '${(frac! * 100).round()}%' : '';
    final gotMb = hasProgress ? (_dlDone / (1024 * 1024)).toStringAsFixed(1) : '';
    final totMb = hasProgress ? (_dlTotal / (1024 * 1024)).toStringAsFixed(1) : '';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.graphic_eq_rounded, size: 42, color: p.brandAccent),
            const SizedBox(height: 14),
            Text(
              hasProgress ? 'جارٍ تحميل نموذج TajweedFormer V4...' : 'جارٍ تجهيز محرّك التسميع...',
              style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 16),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: AtlasRadii.pillBorder,
              child: LinearProgressIndicator(
                value: frac,
                minHeight: 7,
                backgroundColor: p.bgElevated,
                valueColor: AlwaysStoppedAnimation(p.brandAccent),
              ),
            ),
            if (hasProgress) ...[
              const SizedBox(height: 8),
              Text(
                '$pct  •  $gotMb / $totMb MB',
                textDirection: TextDirection.ltr,
                style: AtlasTypography.caption(p.textSecondary),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'يُحمَّل مرّة واحدة ثم يعمل بالكامل داخل جهازك بدون إنترنت.',
              textAlign: TextAlign.center,
              style: AtlasTypography.caption(p.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 42, color: Color(0xFFC04A3F)),
            const SizedBox(height: 12),
            Text(
              _errorMsg ?? 'حدث خطأ غير متوقّع.',
              textAlign: TextAlign.center,
              style: AtlasTypography.body(p.textSecondary, size: 13.5),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _initEngine,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReciteStage() {
    final branches = _currentSpec.branches;
    final verses = _activeVerses;
    final passedCount = _resultsByVerse.values
        .where((r) => r.state == _AyahState.passed || r.state == _AyahState.heardOnly)
        .length;
    final flaggedCount = _resultsByVerse.values.where((r) => r.state == _AyahState.flagged).length;

    return Column(
      children: [
        // Range selector chips
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            children: [
              _rangeChip('السورة كاملة', _selectedBranchIdx == null, () async {
                await _stopAllListening();
                setState(() {
                  _selectedBranchIdx = null;
                  _activeIdx = 0;
                  _resultsByVerse.clear();
                  _hintRevealedCountByVerse.clear();
                  _peekedFlagWordsByVerse.clear();
                  _showResults = false;
                });
                await _rebuildPlaceFollower();
              }),
              for (var i = 0; i < branches.length; i++) ...[
                const SizedBox(width: 6),
                _rangeChip('مقطع ${formatNum(i + 1)}', _selectedBranchIdx == i, () async {
                  await _stopAllListening();
                  setState(() {
                    _selectedBranchIdx = i;
                    _activeIdx = 0;
                    _resultsByVerse.clear();
                    _hintRevealedCountByVerse.clear();
                    _peekedFlagWordsByVerse.clear();
                    _showResults = false;
                  });
                  await _rebuildPlaceFollower();
                }),
              ],
            ],
          ),
        ),
        // Score & hide toggle strip
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: p.bgElevated.withValues(alpha: p.isDark ? 0.55 : 0.72),
            borderRadius: AtlasRadii.mdBorder,
            border: Border.all(color: p.borderSubtle),
          ),
          child: Row(
            children: [
              _statBadge('الآية', '${formatNum(_activeIdx + 1)}/${formatNum(verses.length)}', p.brandAccent),
              const SizedBox(width: 12),
              _statBadge('مقبولة', formatNum(passedCount), const Color(0xFF2E7D5B)),
              const SizedBox(width: 10),
              _statBadge('تحتاج تصحيح', formatNum(flaggedCount), const Color(0xFFC04A3F)),
              const Spacer(),
              InkWell(
                borderRadius: AtlasRadii.pillBorder,
                onTap: () => setState(() => _hideText = !_hideText),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: _hideText ? p.brandPrimary : p.bgSurface,
                    borderRadius: AtlasRadii.pillBorder,
                    border: Border.all(color: _hideText ? p.brandPrimary : p.borderSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _hideText ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                        size: 13.5,
                        color: _hideText ? p.brandPrimaryText : p.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _hideText ? 'مخفي' : 'ظاهر',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _hideText ? p.brandPrimaryText : p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!_canJudge)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: p.brandAccent.withValues(alpha: p.isDark ? 0.12 : 0.08),
              borderRadius: AtlasRadii.smBorder,
              border: Border.all(color: p.brandAccent.withValues(alpha: 0.35)),
            ),
            child: Text(
              !_isHafs
                  ? 'ملاحظة: فحص الأخطاء الآلي مخصّص لرواية حفص حاليًا؛ تُعرض هنا الأصوات المسموعة فقط.'
                  : 'تُعرض هنا الأصوات المسموعة فقط (بيانات المعايرة أو المرجع غير متوفّرة في هذا البناء).',
              style: AtlasTypography.caption(p.textSecondary),
            ),
          ),
        const SizedBox(height: 6),
        // Focused active-ayah viewport (never scrolls past the ayah being recited!)
        Expanded(
          child: _showResults
              ? _buildCompletionView()
              : _buildFocusedAyahStage(verses),
        ),
        // Optional diagnostics box
        if (_showDiagnostics && _diagJson != null && !_showResults)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 4),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: p.bgElevated,
              borderRadius: AtlasRadii.smBorder,
              border: Border.all(color: p.borderSubtle),
            ),
            child: Text(
              _diagJson!,
              textDirection: TextDirection.ltr,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 9.2, color: p.textMuted, fontFamily: 'monospace'),
            ),
          ),
        // Pure RTL Arabic live listening panel (zero Latin letters, zero live flags!)
        if (!_showResults) _buildLiveListeningPanel(),
        // Bottom controls
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: p.bgSurface,
            border: Border(top: BorderSide(color: p.borderSubtle)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton.outlined(
                    onPressed: _resetSession,
                    tooltip: 'إعادة التسميع',
                    icon: const Icon(Icons.replay_rounded, size: 20),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _activeVerse == null ? null : _handleHintTap,
                    icon: const Icon(Icons.lightbulb_outline_rounded, size: 17),
                    label: const Text('تلميح'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: (_isAllComplete && !_showResults)
                        ? FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: p.brandAccent,
                              foregroundColor: const Color(0xFF2B1B05),
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(borderRadius: AtlasRadii.pillBorder),
                            ),
                            onPressed: () => setState(() => _showResults = true),
                            icon: const Icon(Icons.emoji_events_rounded, size: 20),
                            label: const Text(
                              'عرض النتيجة',
                              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                            ),
                          )
                        : GestureDetector(
                            onTap: _isTransitioning ? null : _toggleListen,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              height: 48,
                              decoration: BoxDecoration(
                                color: _isListening
                                    ? const Color(0xFFB33A3A)
                                    : (_isTransitioning ? p.bgElevated : p.brandPrimary),
                                borderRadius: AtlasRadii.pillBorder,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_isTransitioning)
                                    SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: p.brandAccent,
                                      ),
                                    )
                                  else
                                    Icon(
                                      _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                                      color: _isListening ? Colors.white : p.brandPrimaryText,
                                      size: 22,
                                    ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _isTransitioning
                                        ? 'جارٍ التحليل...'
                                        : (_isListening ? 'إيقاف والتحقّق' : 'ابدأ التسميع'),
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: _isListening
                                          ? Colors.white
                                          : (_isTransitioning ? p.textPrimary : p.brandPrimaryText),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'التنبيهات الآلية قد تخطئ، ولا تُغني عن معلّم مُجاز.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10.2, color: p.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Focused stage anchored squarely on the active ayah so the screen NEVER
  /// scrolls past the ayah currently being recited.
  Widget _buildFocusedAyahStage(List<CanonicalVerse> verses) {
    if (verses.isEmpty) return const SizedBox.shrink();
    final safeIdx = _activeIdx.clamp(0, verses.length - 1);
    final activeVerse = verses[safeIdx];
    final prevIdx = safeIdx > 0 ? safeIdx - 1 : null;
    final nextIdx = safeIdx + 1 < verses.length ? safeIdx + 1 : null;
    final green = p.isDark ? const Color(0xFF7FD1AE) : const Color(0xFF1E6B4B);
    final red = p.isDark ? const Color(0xFFF08A7E) : const Color(0xFFC04A3F);

    Widget compactSummary(int idx, {required bool isPrev}) {
      final v = verses[idx];
      final res = _resultsByVerse[v.verseNumber];
      final isPassed = res?.state == _AyahState.passed;
      final isChecking = res?.state == _AyahState.checking;
      final isFlagged = res?.state == _AyahState.flagged;
      final blocked = _isLockedOnFlag && !isPrev;
      final words = _displayWordsFor(v);
      final canTap = !blocked && !_isListening && !_isTransitioning;

      return Opacity(
        opacity: isPrev ? 0.92 : (blocked ? 0.38 : 0.62),
        child: InkWell(
          borderRadius: AtlasRadii.mdBorder,
          onTap: canTap ? () => setState(() => _activeIdx = idx) : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isPassed
                  ? green.withValues(alpha: p.isDark ? 0.10 : 0.07)
                  : isFlagged
                      ? red.withValues(alpha: p.isDark ? 0.10 : 0.07)
                      : p.bgElevated.withValues(alpha: p.isDark ? 0.32 : 0.50),
              borderRadius: AtlasRadii.mdBorder,
              border: Border.all(
                color: isPassed
                    ? green.withValues(alpha: 0.38)
                    : isFlagged
                        ? red.withValues(alpha: 0.45)
                        : p.borderSubtle,
              ),
            ),
            child: Row(
              children: [
                AyahRosette(
                  label: formatNum(v.verseNumber),
                  strokeColor: isPassed ? green : (isFlagged ? red : p.textMuted),
                  fillColor: p.bgSurface,
                  textColor: isPassed ? green : (isFlagged ? red : p.textMuted),
                  size: 21,
                ),
                const SizedBox(width: 8),
                if (isChecking) ...[
                  SizedBox(
                    width: 11,
                    height: 11,
                    child: CircularProgressIndicator(strokeWidth: 1.7, color: p.brandAccent),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'جارٍ التحقّق...',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.brandAccent),
                  ),
                ] else if (isPassed) ...[
                  Icon(Icons.check_circle_rounded, size: 13.5, color: green),
                  const SizedBox(width: 5),
                  Text(
                    res?.waslBoundary == true ? 'مقبولة (وصل)' : 'مقبولة',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: green),
                  ),
                ] else ...[
                  Text(
                    isPrev ? 'الآية السابقة' : 'الآية التالية',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: p.textMuted),
                  ),
                ],
                const Spacer(),
                Text(
                  '${formatNum(words.length)} كلمات',
                  style: TextStyle(fontSize: 10.5, color: p.textMuted),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (prevIdx != null) ...[
            compactSummary(prevIdx, isPrev: true),
            const SizedBox(height: 8),
          ],
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollCtrl,
              padding: EdgeInsets.zero,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: KeyedSubtree(
                  key: ValueKey('focus-${activeVerse.verseNumber}'),
                  child: _buildAyahCard(activeVerse, safeIdx),
                ),
              ),
            ),
          ),
          if (nextIdx != null) ...[
            const SizedBox(height: 6),
            compactSummary(nextIdx, isPrev: false),
          ],
        ],
      ),
    );
  }

  Widget _buildAyahCard(CanonicalVerse verse, int idx) {
    final res = _resultsByVerse[verse.verseNumber];
    final isCurrent = idx == _activeIdx;
    final isChecking = res?.state == _AyahState.checking;
    final isFlagged = res?.state == _AyahState.flagged;
    final isPassed = res?.state == _AyahState.passed;
    final isBlockedAhead = _isLockedOnFlag && idx > _activeIdx;
    final words = _displayWordsFor(verse);
    final flaggedWords = res?.flaggedDisplayWordIndices ?? const <int>{};
    final peekedFlags = _peekedFlagWordsByVerse[verse.verseNumber] ?? const <int>{};
    final hintCount = _hintRevealedCountByVerse[verse.verseNumber] ?? 0;

    final red = p.isDark ? const Color(0xFFF08A7E) : const Color(0xFFC04A3F);
    final green = p.isDark ? const Color(0xFF7FD1AE) : const Color(0xFF1E6B4B);
    final key = _verseKeys.putIfAbsent(verse.verseNumber, () => GlobalKey());

    final lockMsg = res?.lockNoticeAr ?? 'صحّح هذه الآية قبل الانتقال للتالية';

    final card = InkWell(
      borderRadius: AtlasRadii.lgBorder,
      onTap: isBlockedAhead || _isListening || _isTransitioning
          ? null
          : () => setState(() => _activeIdx = idx),
      child: Container(
        key: key,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: isFlagged
              ? red.withValues(alpha: p.isDark ? 0.13 : 0.08)
              : isPassed
                  ? green.withValues(alpha: p.isDark ? 0.10 : 0.07)
                  : isCurrent
                      ? p.brandAccent.withValues(alpha: p.isDark ? 0.09 : 0.07)
                      : p.bgElevated.withValues(alpha: p.isDark ? 0.30 : 0.45),
          borderRadius: AtlasRadii.lgBorder,
          border: Border.all(
            color: isFlagged
                ? red.withValues(alpha: 0.78)
                : isPassed
                    ? green.withValues(alpha: 0.45)
                    : isCurrent
                        ? p.brandAccent.withValues(alpha: 0.55)
                        : p.borderSubtle,
            width: isFlagged ? 1.7 : (isCurrent ? 1.4 : 0.9),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                AyahRosette(
                  label: formatNum(verse.verseNumber),
                  strokeColor: isFlagged ? red : (isPassed ? green : p.brandAccent),
                  fillColor: p.bgSurface,
                  textColor: isFlagged ? red : (isPassed ? green : p.brandAccent),
                  size: 24,
                ),
                const SizedBox(width: 8),
                if (isFlagged) ...[
                  Icon(Icons.lock_rounded, size: 13.5, color: red),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      lockMsg,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: red),
                    ),
                  ),
                ] else if (isChecking) ...[
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.8,
                      color: p.brandAccent,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'جارٍ التحقّق...',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.brandAccent),
                  ),
                ] else if (isPassed) ...[
                  Icon(Icons.check_circle_rounded, size: 14, color: green),
                  const SizedBox(width: 4),
                  Text(
                    res?.waslBoundary == true ? 'مقبولة (وصل)' : 'مقبولة',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: green),
                  ),
                ] else if (isCurrent) ...[
                  Expanded(
                    child: Text(
                      _isListening
                          ? (_openingActive ? 'الاستعاذة/البسملة...' : 'جارٍ المتابعة كلمة بكلمة...')
                          : 'الآية الحالية — اضغط «ابدأ التسميع»',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.brandAccent),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            // Zero-shift word-by-word chip grid (every word reserves exact final width!)
            Wrap(
              textDirection: TextDirection.rtl,
              spacing: 5,
              runSpacing: 7,
              children: [
                for (var wIdx = 0; wIdx < words.length; wIdx++)
                  _buildWordChip(
                    word: words[wIdx],
                    wIdx: wIdx,
                    isCurrentAyah: isCurrent,
                    isPassedAyah: isPassed,
                    isFlaggedAyah: isFlagged,
                    isFlaggedWord: flaggedWords.contains(wIdx),
                    isLockNoticeOnly: isFlagged && res?.lockNoticeAr != null,
                    isFollowedLive: isCurrent && _isListening && wIdx < _liveFollowedDisplayCount,
                    isCursorWord: isCurrent && _isListening && wIdx == _liveCursorDisplayIdx,
                    isHintRevealed: wIdx < hintCount,
                    isPeekedFlag: peekedFlags.contains(wIdx),
                    red: red,
                    green: green,
                  ),
              ],
            ),
            if (isFlagged && res!.flags.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final f in res.flags.take(6))
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: red.withValues(alpha: p.isDark ? 0.22 : 0.14),
                        borderRadius: AtlasRadii.pillBorder,
                        border: Border.all(color: red.withValues(alpha: 0.65)),
                      ),
                      child: Text(
                        '${f.labelAr} • كلمة ${formatNum(f.displayWordIndex + 1)}',
                        style: TextStyle(fontSize: 10.6, fontWeight: FontWeight.w700, color: red),
                      ),
                    ),
                  if (res.flags.length > 6)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: red.withValues(alpha: p.isDark ? 0.18 : 0.12),
                        borderRadius: AtlasRadii.pillBorder,
                        border: Border.all(color: red.withValues(alpha: 0.50)),
                      ),
                      child: Text(
                        '+${formatNum(res.flags.length - 6)}',
                        style: TextStyle(fontSize: 10.6, fontWeight: FontWeight.w700, color: red),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
    return isBlockedAhead ? Opacity(opacity: 0.40, child: card) : card;
  }

  Widget _buildWordChip({
    required String word,
    required int wIdx,
    required bool isCurrentAyah,
    required bool isPassedAyah,
    required bool isFlaggedAyah,
    required bool isFlaggedWord,
    required bool isLockNoticeOnly,
    required bool isFollowedLive,
    required bool isCursorWord,
    required bool isHintRevealed,
    required bool isPeekedFlag,
    required Color red,
    required Color green,
  }) {
    // Visibility rules:
    // - Passed ayah: show all words in crisp green.
    // - Flagged ayah (wrong word): unflagged words show green; flagged words stay
    //   strictly HIDDEN behind a RED pill in `مخفي` mode unless user tapped `تلميح`!
    // - Lock notice only (e.g. skipped ayah): keep ayah hidden if `مخفي` mode.
    // - Live reciting: neutral warm-gold reveal as `TajweedPlaceFollower` tracks!
    final bool isRevealed = !_hideText ||
        isPassedAyah ||
        isFollowedLive ||
        isHintRevealed ||
        isPeekedFlag ||
        (isFlaggedAyah && !isLockNoticeOnly && !isFlaggedWord);

    final bool hiddenPending = !isRevealed && !isFlaggedWord;
    final bool hiddenRedFlag = !isRevealed && isFlaggedWord;

    Color fg = p.textPrimary;
    Color bg = Colors.transparent;
    Color borderColor = Colors.transparent;
    double borderWidth = 1.0;
    TextDecoration? deco;

    if (isFlaggedWord && isFlaggedAyah) {
      fg = red;
      bg = red.withValues(alpha: p.isDark ? 0.24 : 0.16);
      borderColor = red.withValues(alpha: 0.80);
      borderWidth = 1.5;
      deco = isRevealed ? TextDecoration.underline : null;
    } else if (isPassedAyah || (isFlaggedAyah && !isLockNoticeOnly)) {
      fg = green;
      bg = green.withValues(alpha: p.isDark ? 0.12 : 0.08);
      borderColor = green.withValues(alpha: 0.24);
    } else if (isFollowedLive) {
      // Strictly neutral warm gold/parchment reveal while reciting (zero live judgement!).
      fg = p.isDark ? p.brandAccent : const Color(0xFF5D3A07);
      bg = p.brandAccent.withValues(alpha: p.isDark ? 0.20 : 0.15);
      borderColor = p.brandAccent.withValues(alpha: 0.45);
    } else if (isCursorWord) {
      bg = p.brandAccent.withValues(alpha: p.isDark ? 0.16 : 0.12);
      borderColor = p.brandAccent.withValues(alpha: 0.85);
      borderWidth = 1.3;
    } else if (hiddenPending) {
      bg = p.textMuted.withValues(alpha: p.isDark ? 0.16 : 0.11);
      borderColor = p.borderSubtle.withValues(alpha: 0.55);
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Canonical Arabic text always occupies exact pixel width (0.0 px shift!).
          AnimatedOpacity(
            opacity: isRevealed ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: Text(
              word,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: vm.riwaya.fontFamily,
                fontSize: 22,
                height: 1.55,
                color: fg,
                decoration: deco,
                decorationColor: red,
              ),
            ),
          ),
          if (hiddenRedFlag)
            Icon(Icons.priority_high_rounded, size: 16, color: red),
          if (hiddenPending && isCursorWord)
            Container(
              width: 14,
              height: 4,
              decoration: BoxDecoration(
                color: p.brandAccent,
                borderRadius: AtlasRadii.pillBorder,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLiveListeningPanel() {
    final red = p.isDark ? const Color(0xFFF08A7E) : const Color(0xFFC04A3F);
    final green = p.isDark ? const Color(0xFF7FD1AE) : const Color(0xFF1E6B4B);
    final hasLive = _settledArabic.isNotEmpty || _tailArabic.isNotEmpty;
    final showLockedState = _isLockedOnFlag && !_isListening && !_isTransitioning;
    final statusColor = showLockedState
        ? red
        : _isSpeaking
            ? green
            : (_isListening || _isTransitioning)
                ? p.brandAccent
                : p.textMuted;
    final statusLabel = _isTransitioning
        ? 'جارٍ التحليل المعايَر...'
        : _isSpeaking
            ? 'أسمع صوتك الآن...'
            : _isListening
                ? 'بانتظار صوتك...'
                : (showLockedState ? 'الآية مقفلة للتصحيح' : 'ما سمعه المحرّك');

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
      decoration: BoxDecoration(
        color: p.bgElevated.withValues(alpha: p.isDark ? 0.68 : 0.88),
        borderRadius: AtlasRadii.mdBorder,
        border: Border.all(
          color: showLockedState
              ? red.withValues(alpha: 0.55)
              : (_isSpeaking ? green.withValues(alpha: 0.55) : p.borderSubtle),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                width: 8,
                height: 8,
                decoration: BoxDecoration(shape: BoxShape.circle, color: statusColor),
              ),
              const SizedBox(width: 6),
              Text(
                statusLabel,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: p.bgSurface,
                  borderRadius: AtlasRadii.pillBorder,
                  border: Border.all(color: p.borderSubtle),
                ),
                child: Text(
                  _backendName,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 9.2, fontWeight: FontWeight.w700, color: p.textMuted),
                ),
              ),
              if (_lastChunkMs > 0) ...[
                const SizedBox(width: 6),
                Text(
                  '${_lastChunkMs}ms',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 9.5, color: p.textMuted),
                ),
              ],
            ],
          ),
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: p.bgSurface.withValues(alpha: p.isDark ? 0.55 : 0.78),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: p.borderSubtle.withValues(alpha: 0.65)),
            ),
            child: hasLive
                ? Text.rich(
                    TextSpan(
                      children: [
                        if (_settledArabic.isNotEmpty)
                          TextSpan(
                            text: _settledArabic,
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.55,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                        if (_settledArabic.isNotEmpty && _tailArabic.isNotEmpty)
                          const TextSpan(text: ' '),
                        if (_tailArabic.isNotEmpty)
                          TextSpan(
                            text: _tailArabic,
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.55,
                              color: p.textMuted,
                            ),
                          ),
                      ],
                    ),
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  )
                : Text(
                    _calmHintAr ??
                        (_lastHeardArabic.isNotEmpty
                            ? _lastHeardArabic
                            : (_isListening
                                ? 'تكلّم الآن — تظهر الأصوات العربية لحظة بلحظة'
                                : 'اضغط «ابدأ التسميع» لتشغيل التسميع المستمر')),
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: _calmHintAr != null ? 11.6 : 13.8,
                      height: 1.45,
                      color: _calmHintAr != null
                          ? p.textSecondary
                          : (_lastHeardArabic.isNotEmpty
                              ? (_isLockedOnFlag ? red : p.textSecondary)
                              : p.textMuted),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionView() {
    final total = _activeVerses.length;
    final passed = _resultsByVerse.values.where((r) => r.state == _AyahState.passed).length;
    final pct = total == 0 ? 100 : ((passed * 100) / total).round();
    final nextDays = _savedNextReviewDays;
    final nextText = nextDays == null
        ? null
        : (nextDays <= 1 ? 'غدًا' : 'بعد ${formatNum(nextDays)} أيام');
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.brandAccent.withValues(alpha: p.isDark ? 0.18 : 0.14),
                border: Border.all(color: p.brandAccent, width: 2.2),
              ),
              alignment: Alignment.center,
              child: Text(
                '${formatNum(pct)}%',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: p.brandAccent),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _canJudge ? 'أتممت تسميع المقطع' : 'انتهت جلسة الاستماع',
              style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17),
            ),
            const SizedBox(height: 8),
            Text(
              '${formatNum(passed)} / ${formatNum(total)} آية',
              style: AtlasTypography.body(p.textSecondary, size: 13.5),
            ),
            if (nextText != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: p.brandAccent.withValues(alpha: p.isDark ? 0.14 : 0.10),
                  borderRadius: AtlasRadii.pillBorder,
                  border: Border.all(color: p.brandAccent.withValues(alpha: 0.35)),
                ),
                child: Text(
                  'تم الحفظ في المراجعة • الموعد القادم: $nextText',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: p.isDark ? p.brandAccent : const Color(0xFF6B460B),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _resetSession,
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: const Text('إعادة الكل'),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.brandPrimary,
                    foregroundColor: p.brandPrimaryText,
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('إنهاء'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _rangeChip(String label, bool active, VoidCallback onTap) {
    return InkWell(
      borderRadius: AtlasRadii.pillBorder,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? p.brandPrimary : p.bgElevated,
          borderRadius: AtlasRadii.pillBorder,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? p.brandPrimaryText : p.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _statBadge(String label, String value, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: TextStyle(fontSize: 9.5, color: p.textMuted)),
      ],
    );
  }
}
