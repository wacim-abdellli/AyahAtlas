import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quranlab_tajweedformer/quranlab_tajweedformer.dart';

import '../../../data/services/tajweed_former_service.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../../domain/use_cases/tajweed_feedback_engine.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../../core/widgets/quran_motif_icon.dart';
import '../app_shell/view_models/app_view_model.dart';

/// Opens the on-device `تسميع` (recitation check) sheet powered by Quran Lab's
/// **TajweedFormer V4** SDK (`quranlab_tajweedformer`).
///
/// - **During a take:** streams what the model heard (`chunk.decoded.text`:
///   settled tokens vs changing tail) with **zero live flags**.
/// - **After the take:** evaluates the whole take with [TajweedFeedbackEngine]
///   using `model.calibration` (`strict` preset, validated checks only).
/// - **Strict Ayah-Lock:** when any calibrated flag triggers on an ayah, it
///   locks in **red** until the learner recites it cleanly.
/// - For non-Hafs riwayat (or when `model.calibration`/`model.reference` is
///   unavailable), shows what was heard without making uncalibrated judgements.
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

enum _AyahState { passed, flagged, heardOnly }

class _AyahFlagInfo {
  const _AyahFlagInfo({
    required this.wordIndex,
    required this.siteClass,
    required this.labelAr,
    this.isMadd = false,
  });

  final int wordIndex;
  final String siteClass;
  final String labelAr;
  final bool isMadd;
}

class _AyahTakeResult {
  const _AyahTakeResult({
    required this.state,
    required this.heardText,
    this.flags = const [],
    this.checkedSites = 0,
    this.wordCount = 0,
  });

  final _AyahState state;
  final String heardText;
  final List<_AyahFlagInfo> flags;
  final int checkedSites;
  final int wordCount;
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
  final ScrollController _scrollCtrl = ScrollController();
  final Map<int, GlobalKey> _verseKeys = {};

  StreamSubscription<TajweedChunk>? _chunkSub;
  StreamSubscription<TajweedEvent>? _eventSub;

  _ReciteStage _stage = _ReciteStage.loadingModel;
  String? _errorMsg;
  int _dlDone = 0;
  int _dlTotal = 0;
  bool _isListening = false;
  bool _isFinishing = false;
  bool _isSpeaking = false;
  bool _hideText = true;
  bool _showDiagnostics = false;
  String? _diagJson;

  // Live decoded output during the current take (zero live flags!)
  String _settledText = '';
  String _tailText = '';
  String _lastHeardFinal = '';
  int _lastChunkMs = 0;
  String _backendName = 'cpu';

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
  final Set<int> _peekedVerses = {};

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
    final i = _activeIdx.clamp(0, list.length - 1);
    return list[i];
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
        _isListening) {
      unawaited(_cancelTake());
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
    unawaited(_cancelTake());
    setState(() {
      _activeIdx = 0;
      _resultsByVerse.clear();
      _peekedVerses.clear();
      _settledText = '';
      _tailText = '';
      _lastHeardFinal = '';
      _showResults = false;
      _sessionSaved = false;
      _savedNextReviewDays = null;
      _verseKeys.clear();
    });
  }

  Future<void> _toggleListen() async {
    if (_isFinishing) return;
    if (_isListening) {
      await _finishCurrentTake();
      return;
    }
    if (vm.playingVerse != null) {
      await vm.stopAudio();
    }
    final verse = _activeVerse;
    if (verse == null) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _isListening = true;
      _isSpeaking = false;
      _settledText = '';
      _tailText = '';
      _errorMsg = null;
    });
    try {
      final session = await _tf.startListen(endOnSilenceMs: 2200);
      _attachSessionStreams(session);
    } on TajweedError catch (e) {
      if (!mounted) return;
      setState(() => _isListening = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_friendlyError(e), textDirection: TextDirection.rtl)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isListening = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر تشغيل الميكروفون: $e', textDirection: TextDirection.rtl)),
      );
    }
  }

  Future<void> _runSampleClip() async {
    final m = _tf.model;
    if (m == null || m.sampleClips.isEmpty || _isListening || _isFinishing) return;
    final clip = m.sampleClips.first;
    setState(() {
      _isListening = true;
      _isSpeaking = true;
      _settledText = '';
      _tailText = '';
    });
    try {
      final session = await _tf.startSampleClip(clip);
      _attachSessionStreams(session);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _isSpeaking = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر تشغيل العينة: $e', textDirection: TextDirection.rtl)),
      );
    }
  }

  void _attachSessionStreams(TajweedSession session) {
    unawaited(_chunkSub?.cancel());
    unawaited(_eventSub?.cancel());

    _chunkSub = session.chunks.listen((chunk) {
      if (!mounted) return;
      final d = chunk.decoded;
      final settled = d.tokens.take(d.settled).map((t) => t.name).join(' ');
      final tail = d.tokens.skip(d.settled).map((t) => t.name).join(' ');
      setState(() {
        _settledText = settled;
        _tailText = tail;
        _isSpeaking = chunk.speech;
        _lastChunkMs = chunk.endMs - chunk.startMs;
        _backendName = chunk.backend.name;
      });
    });

    _eventSub = session.events.listen((ev) {
      if (!mounted) return;
      if (ev is TajweedSpeechStarted) {
        setState(() => _isSpeaking = true);
      } else if (ev is TajweedSpeechEnded) {
        setState(() => _isSpeaking = false);
      } else if (ev is TajweedEnded) {
        if (ev.reason == TajweedEndReason.error && ev.error != null) {
          setState(() {
            _isListening = false;
            _isSpeaking = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_friendlyError(ev.error!), textDirection: TextDirection.rtl)),
          );
        } else {
          unawaited(_finishCurrentTake());
        }
      }
    });
  }

  Future<void> _finishCurrentTake() async {
    if (_isFinishing) return;
    final verse = _activeVerse;
    if (verse == null) return;
    setState(() {
      _isFinishing = true;
      _isListening = false;
      _isSpeaking = false;
    });
    await _chunkSub?.cancel();
    await _eventSub?.cancel();
    _chunkSub = null;
    _eventSub = null;

    try {
      final heads = await _tf.finishActiveSession(
        surah: _currentSpec.surahNumber,
        ayahFrom: verse.verseNumber,
        ayahTo: verse.verseNumber,
      );
      if (!mounted) return;
      if (heads == null) {
        setState(() => _isFinishing = false);
        return;
      }

      final decoded = heads.decoded();
      final heard = decoded.text.trim();
      _lastHeardFinal = heard;

      // Empty silence take — don't penalize or advance.
      if (heard.isEmpty) {
        setState(() {
          _isFinishing = false;
          _settledText = '';
          _tailText = '';
        });
        return;
      }

      _AyahTakeResult takeResult;
      if (_canJudge) {
        final eval = await _tf.evaluateAyahTake(
          heads: heads,
          surah: _currentSpec.surahNumber,
          ayah: verse.verseNumber,
          preset: 'strict',
        );
        if (eval == null) {
          takeResult = _AyahTakeResult(state: _AyahState.heardOnly, heardText: heard);
        } else {
          final flags = <_AyahFlagInfo>[];
          for (final s in eval.sites) {
            final topCls = s.flagged['strict']?.siteClass;
            if (topCls != null) {
              flags.add(_AyahFlagInfo(
                wordIndex: s.wordIndex,
                siteClass: topCls,
                labelAr: _siteClassLabelAr(topCls),
              ));
            }
          }
          for (final md in eval.maddItems) {
            if (md.flagged['strict'] == true) {
              final wIdx = md.unitIndex < eval.pathWord.length ? eval.pathWord[md.unitIndex] : 0;
              flags.add(_AyahFlagInfo(
                wordIndex: wIdx,
                siteClass: 'madd',
                labelAr: _siteClassLabelAr('madd'),
                isMadd: true,
              ));
            }
          }
          final wordSet = eval.pathWord.toSet();
          takeResult = _AyahTakeResult(
            state: flags.isEmpty ? _AyahState.passed : _AyahState.flagged,
            heardText: heard,
            flags: flags,
            checkedSites: eval.sites.length,
            wordCount: wordSet.length,
          );
        }
      } else {
        takeResult = _AyahTakeResult(state: _AyahState.heardOnly, heardText: heard);
      }

      if (!mounted) return;
      final list = _activeVerses;
      setState(() {
        _isFinishing = false;
        _settledText = '';
        _tailText = '';
        _resultsByVerse[verse.verseNumber] = takeResult;
        if (takeResult.state == _AyahState.passed || takeResult.state == _AyahState.heardOnly) {
          HapticFeedback.selectionClick();
          if (_activeIdx + 1 < list.length) {
            _activeIdx++;
          }
        } else {
          HapticFeedback.heavyImpact();
        }
      });

      final nextV = _activeVerse;
      if (nextV != null) _scrollToVerse(nextV.verseNumber);
      if (_isAllComplete) {
        unawaited(_persistCompletionIfNeeded());
      }
    } on TajweedError catch (e) {
      if (!mounted) return;
      setState(() => _isFinishing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_friendlyError(e), textDirection: TextDirection.rtl)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isFinishing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر تحليل التلاوة: $e', textDirection: TextDirection.rtl)),
      );
    }
  }

  Future<void> _cancelTake() async {
    await _chunkSub?.cancel();
    await _eventSub?.cancel();
    _chunkSub = null;
    _eventSub = null;
    await _tf.cancelActiveSession();
    if (mounted) {
      setState(() {
        _isListening = false;
        _isSpeaking = false;
        _isFinishing = false;
        _settledText = '';
        _tailText = '';
      });
    }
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
      hintCount: _peekedVerses.length,
    );
    if (mounted) setState(() => _savedNextReviewDays = days);
  }

  void _scrollToVerse(int verseNum) {
    final key = _verseKeys[verseNum];
    final ctx = key?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.35,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_chunkSub?.cancel());
    unawaited(_eventSub?.cancel());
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
    await _cancelTake();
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
      setState(() {
        _currentSpec = loadedSpec ?? fallbackSpec;
        _allVerses = loadedVerses;
        _selectedBranchIdx =
            (loadedVerses.length > 15 && _currentSpec.branches.isNotEmpty) ? 0 : null;
        _switchingSurah = false;
        _activeIdx = 0;
        _resultsByVerse.clear();
        _peekedVerses.clear();
        _settledText = '';
        _tailText = '';
        _lastHeardFinal = '';
        _showResults = false;
        _sessionSaved = false;
        _savedNextReviewDays = null;
        _verseKeys.clear();
      });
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
              _rangeChip('السورة كاملة', _selectedBranchIdx == null, () {
                _cancelTake();
                setState(() {
                  _selectedBranchIdx = null;
                  _activeIdx = 0;
                  _resultsByVerse.clear();
                  _peekedVerses.clear();
                  _showResults = false;
                });
              }),
              for (var i = 0; i < branches.length; i++) ...[
                const SizedBox(width: 6),
                _rangeChip('مقطع ${formatNum(i + 1)}', _selectedBranchIdx == i, () {
                  _cancelTake();
                  setState(() {
                    _selectedBranchIdx = i;
                    _activeIdx = 0;
                    _resultsByVerse.clear();
                    _peekedVerses.clear();
                    _showResults = false;
                  });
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
        // Ayah list
        Expanded(
          child: _showResults
              ? _buildCompletionView()
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                  itemCount: verses.length,
                  itemBuilder: (_, idx) => _buildAyahCard(verses[idx], idx),
                ),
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
        // Always-visible live listening strip (zero live flags!)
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
                    onPressed: _activeVerse == null
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _peekedVerses.add(_activeVerse!.verseNumber);
                            });
                          },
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
                            onTap: _isFinishing ? null : _toggleListen,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              height: 48,
                              decoration: BoxDecoration(
                                color: _isListening
                                    ? const Color(0xFFB33A3A)
                                    : (_isFinishing ? p.bgElevated : p.brandPrimary),
                                borderRadius: AtlasRadii.pillBorder,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_isFinishing)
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
                                    _isFinishing
                                        ? 'جارٍ التحليل...'
                                        : (_isListening ? 'إيقاف والتحقّق' : 'ابدأ التسميع'),
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: _isListening
                                          ? Colors.white
                                          : (_isFinishing ? p.textPrimary : p.brandPrimaryText),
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

  Widget _buildAyahCard(CanonicalVerse verse, int idx) {
    final res = _resultsByVerse[verse.verseNumber];
    final isCurrent = idx == _activeIdx;
    final isFlagged = res?.state == _AyahState.flagged;
    final isPassed = res?.state == _AyahState.passed;
    final isBlockedAhead = _isLockedOnFlag && idx > _activeIdx;
    final isPeeked = _peekedVerses.contains(verse.verseNumber);

    final red = p.isDark ? const Color(0xFFF08A7E) : const Color(0xFFC04A3F);
    final green = p.isDark ? const Color(0xFF7FD1AE) : const Color(0xFF1E6B4B);
    final shouldHide = _hideText && !isPassed && !isPeeked && !isFlagged;

    final key = _verseKeys.putIfAbsent(verse.verseNumber, () => GlobalKey());
    final card = InkWell(
      borderRadius: AtlasRadii.lgBorder,
      onTap: isBlockedAhead || _isListening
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
                        ? p.brandAccent.withValues(alpha: 0.50)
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
                      'صحّح هذه الآية قبل الانتقال للتالية',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: red),
                    ),
                  ),
                ] else if (isPassed) ...[
                  Icon(Icons.check_circle_rounded, size: 14, color: green),
                  const SizedBox(width: 4),
                  Text(
                    'مقبولة',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: green),
                  ),
                ] else if (isCurrent) ...[
                  Text(
                    _isListening ? 'جارٍ الاستماع...' : 'الآية الحالية — اضغط ابدأ التسميع',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.brandAccent),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            if (shouldHide)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                decoration: BoxDecoration(
                  color: p.textMuted.withValues(alpha: p.isDark ? 0.14 : 0.10),
                  borderRadius: AtlasRadii.mdBorder,
                ),
                child: Text(
                  'اقرأ الآية ${formatNum(verse.verseNumber)} غيبًا (أو اضغط «تلميح» لإظهارها)',
                  textAlign: TextAlign.center,
                  style: AtlasTypography.caption(p.textMuted),
                ),
              )
            else
              Text(
                verse.textUthmani,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: vm.riwaya.fontFamily,
                  fontSize: 22,
                  height: 1.75,
                  color: isPassed ? green : p.textPrimary,
                ),
              ),
            if (isFlagged && res!.flags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final f in res.flags)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: red.withValues(alpha: p.isDark ? 0.22 : 0.14),
                        borderRadius: AtlasRadii.pillBorder,
                        border: Border.all(color: red.withValues(alpha: 0.65)),
                      ),
                      child: Text(
                        '${f.labelAr} • كلمة ${formatNum(f.wordIndex + 1)}',
                        style: TextStyle(fontSize: 10.8, fontWeight: FontWeight.w700, color: red),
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

  Widget _buildLiveListeningPanel() {
    final red = p.isDark ? const Color(0xFFF08A7E) : const Color(0xFFC04A3F);
    final green = p.isDark ? const Color(0xFF7FD1AE) : const Color(0xFF1E6B4B);
    final hasLive = _settledText.isNotEmpty || _tailText.isNotEmpty;
    final statusColor = _isLockedOnFlag
        ? red
        : _isSpeaking
            ? green
            : (_isListening || _isFinishing)
                ? p.brandAccent
                : p.textMuted;
    final statusLabel = _isFinishing
        ? 'جارٍ التحليل المعايَر...'
        : _isSpeaking
            ? 'أسمع صوتك الآن...'
            : _isListening
                ? 'بانتظار صوتك...'
                : (_isLockedOnFlag ? 'الآية مقفلة للتصحيح' : 'ما سمعه المحرّك');

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
      decoration: BoxDecoration(
        color: p.bgElevated.withValues(alpha: p.isDark ? 0.68 : 0.88),
        borderRadius: AtlasRadii.mdBorder,
        border: Border.all(
          color: _isLockedOnFlag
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
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: p.bgSurface.withValues(alpha: p.isDark ? 0.55 : 0.78),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: p.borderSubtle.withValues(alpha: 0.65)),
            ),
            child: hasLive
                ? Text.rich(
                    TextSpan(
                      children: [
                        if (_settledText.isNotEmpty)
                          TextSpan(
                            text: _settledText,
                            style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700, color: p.textPrimary),
                          ),
                        if (_settledText.isNotEmpty && _tailText.isNotEmpty)
                          const TextSpan(text: ' '),
                        if (_tailText.isNotEmpty)
                          TextSpan(
                            text: _tailText,
                            style: TextStyle(fontSize: 12.2, color: p.textMuted),
                          ),
                      ],
                    ),
                    textDirection: TextDirection.ltr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  )
                : Text(
                    _lastHeardFinal.isNotEmpty
                        ? _lastHeardFinal
                        : (_isListening
                            ? 'تكلّم الآن — تظهر الأصوات المسموعة لحظة بلحظة'
                            : 'اضغط «ابدأ التسميع» لتشغيل TajweedFormer V4'),
                    textDirection: _lastHeardFinal.isNotEmpty ? TextDirection.ltr : TextDirection.rtl,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.4,
                      color: _lastHeardFinal.isNotEmpty
                          ? (_isLockedOnFlag ? red : p.textSecondary)
                          : p.textMuted,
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
