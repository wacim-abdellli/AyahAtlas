import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/services/recitation_asr_service.dart';
import '../../../data/services/recitation_model_service.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../../domain/use_cases/recitation_aligner.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../../core/widgets/quran_motif_icon.dart';
import '../app_shell/view_models/app_view_model.dart';

/// Opens the offline, on-device Tartil-style `تسميع` (recitation check) sheet
/// for the active Surah in [vm]. Runs 100% locally via `sherpa_onnx` +
/// `Abdou/quran-asr-small` (MIT, 34.4 MB opt-in download).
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

enum _ReciteStage { checking, needsDownload, downloading, loadingModel, ready, error }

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
  final RecitationModelService _modelService = RecitationModelService();
  final RecitationAsrService _asr = RecitationAsrService();
  final ScrollController _scrollCtrl = ScrollController();
  final Map<int, GlobalKey> _verseKeys = {};

  StreamSubscription<AsrTranscriptEvent>? _transcriptSub;
  StreamSubscription<double>? _levelSub;
  StreamSubscription<bool>? _speakingSub;
  StreamSubscription<bool>? _decodingSub;
  StreamSubscription<String>? _errorSub;

  _ReciteStage _stage = _ReciteStage.checking;
  String? _errorMsg;
  String? _liveEngineError;
  double _dlProgress = 0.0;
  int _dlReceived = 0;
  int _dlTotal = RecitationModelService.expectedModelBytes;
  double _micLevel = 0.0;
  bool _isSpeaking = false;
  bool _isDecoding = false;
  int _lastLatencyMs = 0;
  int _lastChunkMs = 0;
  double _lastSegmentRmsDb = -90.0;
  bool _lastHallucinationFiltered = false;
  String _lastVadSource = 'energy';
  String _lastRawText = '';
  String _livePreviewText = '';
  String _sessionTranscriptLog = '';
  bool _showDiagnostics = false;
  bool _hideText = true;
  int? _selectedBranchIdx; // null == full Surah
  List<int>? _retryVerseFilter; // non-null when retrying only missed ayahs
  int _hintCount = 0;
  bool _sessionSaved = false;
  bool _showResults = false;
  Timer? _completeTimer;
  int? _savedNextReviewDays;

  late RecitationAligner _aligner;
  late RecitationEvaluation _eval;
  int? _lastScrolledVerse;

  late SurahTreeSpec _currentSpec;
  late List<CanonicalVerse> _currentVerses;
  bool _switchingSurah = false;

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.palette;
  SurahTreeSpec get _spec => _currentSpec;
  List<CanonicalVerse> get _allVerses => _currentVerses;

  @override
  void initState() {
    super.initState();
    _currentSpec = widget.specOverride ?? vm.activeSurah;
    _currentVerses = widget.versesOverride ?? vm.verses;
    final branches = _spec.branches;
    if (widget.initialBranchIndex != null &&
        widget.initialBranchIndex! >= 0 &&
        widget.initialBranchIndex! < branches.length) {
      _selectedBranchIdx = widget.initialBranchIndex;
    } else if (_allVerses.length > 15 && branches.isNotEmpty) {
      _selectedBranchIdx = 0;
    } else {
      _selectedBranchIdx = null;
    }
    _rebuildAligner();

    WidgetsBinding.instance.addObserver(this);
    _transcriptSub = _asr.transcriptStream.listen(_onTranscript);
    _levelSub = _asr.micLevelStream.listen((lvl) {
      if (mounted) setState(() => _micLevel = lvl);
    });
    _speakingSub = _asr.speakingStream.listen((sp) {
      if (mounted) setState(() => _isSpeaking = sp);
    });
    _decodingSub = _asr.decodingStream.listen((dec) {
      if (mounted) setState(() => _isDecoding = dec);
    });
    _errorSub = _asr.errorStream.listen((err) {
      if (mounted) setState(() => _liveEngineError = err);
    });

    unawaited(_initModel());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused || state == AppLifecycleState.detached) &&
        _asr.isRecording) {
      unawaited(_asr.stopListening(flushFinal: false).then((_) {
        if (mounted) setState(() => _isSpeaking = false);
      }));
    }
  }

  List<CanonicalVerse> _activeVerses() {
    final all = _allVerses;
    if (_retryVerseFilter != null && _retryVerseFilter!.isNotEmpty) {
      final allowed = _retryVerseFilter!.toSet();
      return all.where((v) => allowed.contains(v.verseNumber)).toList();
    }
    final idx = _selectedBranchIdx;
    if (idx == null || idx < 0 || idx >= _spec.branches.length) return all;
    final br = _spec.branches[idx];
    final range = vm.isWarsh ? br.warshRange : br.hafsRange;
    return all
        .where((v) => v.verseNumber >= range.$1 && v.verseNumber <= range.$2)
        .toList();
  }

  void _rebuildAligner({List<int>? retryVerses}) {
    _completeTimer?.cancel();
    _completeTimer = null;
    _retryVerseFilter = retryVerses;
    _aligner = RecitationAligner(verses: _activeVerses());
    _eval = _aligner.snapshot();
    _lastScrolledVerse = null;
    _hintCount = 0;
    _sessionSaved = false;
    _showResults = false;
    _savedNextReviewDays = null;
    _livePreviewText = '';
    _sessionTranscriptLog = '';
    _lastRawText = '';
    _lastSegmentRmsDb = -90.0;
    _lastHallucinationFiltered = false;
    _liveEngineError = null;
    _verseKeys.clear();
  }

  void _scheduleCompletionReveal(RecitationEvaluation completed) {
    unawaited(_persistCompletionIfNeeded(completed));
    HapticFeedback.mediumImpact();
    // Do NOT kill the mic mid-breath here — let any trailing spoken word arrive
    // and be audited against the end of the ayah. Mic stops cleanly when user
    // taps «عرض النتيجة» or «إيقاف».
  }

  Future<void> _persistCompletionIfNeeded(RecitationEvaluation completed) async {
    // Only record full-Surah or full-branch sessions (not partial retry drills)
    if (_sessionSaved || _retryVerseFilter != null || completed.evaluatedCount == 0) return;
    _sessionSaved = true;
    final brIdx = _selectedBranchIdx;
    final brId = (brIdx != null && brIdx >= 0 && brIdx < _spec.branches.length)
        ? _spec.branches[brIdx].branchId
        : null;
    final days = await vm.recordReciteSession(
      spec: _spec,
      branchId: brId,
      verseScores: completed.scoresByVerse,
      hintCount: _hintCount,
    );
    if (mounted) {
      setState(() => _savedNextReviewDays = days);
    }
  }

  Future<void> _initModel() async {
    setState(() {
      _stage = _ReciteStage.checking;
      _errorMsg = null;
    });
    final ready = await _modelService.getReadyModel();
    if (!mounted) return;
    if (ready == null) {
      setState(() => _stage = _ReciteStage.needsDownload);
      return;
    }
    // Backfill optional Silero VAD (629 KB) silently for older installs
    // without blocking offline startup.
    if (ready.vadPath == null) {
      unawaited(_modelService.ensureVadIfMissing(ready));
    }
    await _loadModelIntoEngine(ready);
  }

  Future<void> _loadModelIntoEngine(RecitationModelPaths paths) async {
    setState(() {
      _stage = _ReciteStage.loadingModel;
      _errorMsg = null;
    });
    try {
      await _asr.loadModel(paths, numThreads: 2);
      if (!mounted) return;
      setState(() => _stage = _ReciteStage.ready);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _stage = _ReciteStage.error;
        _errorMsg = 'تعذّر تحميل محرّك التسميع على الجهاز.\n$e';
      });
    }
  }

  Future<void> _startDownload() async {
    setState(() {
      _stage = _ReciteStage.downloading;
      _dlProgress = 0;
      _dlReceived = 0;
      _errorMsg = null;
    });
    try {
      final paths = await _modelService.downloadModel(
        onProgress: (prog, got, total) {
          if (!mounted) return;
          setState(() {
            _dlProgress = prog;
            _dlReceived = got;
            _dlTotal = total;
          });
        },
      );
      if (!mounted) return;
      if (paths == null) {
        setState(() => _stage = _ReciteStage.needsDownload);
        return;
      }
      await _loadModelIntoEngine(paths);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _stage = _ReciteStage.error;
        _errorMsg = 'تعذّر تحميل النموذج الصوتي. تحقّق من الاتصال بالإنترنت وأعد المحاولة.';
      });
    }
  }

  void _onTranscript(AsrTranscriptEvent ev) {
    if (!mounted || _showResults) return;
    if (ev.hallucinationFiltered) {
      setState(() {
        _livePreviewText = '';
        _lastHallucinationFiltered = true;
        _lastChunkMs = ev.chunkMs;
        _lastSegmentRmsDb = ev.rmsDb;
        _lastLatencyMs = ev.latencyMs;
        _lastVadSource = ev.vadSource;
      });
      return;
    }
    if (!ev.isFinal) {
      if (ev.text.isNotEmpty) {
        setState(() {
          _livePreviewText = ev.text;
          _lastHallucinationFiltered = false;
          _lastLatencyMs = ev.latencyMs;
          _lastChunkMs = ev.chunkMs;
          _lastSegmentRmsDb = ev.rmsDb;
          _lastVadSource = ev.vadSource;
          _lastRawText = ev.text;
        });
      }
      return;
    }

    final prevCorrect = _eval.correctCount;
    final prevWrong = _eval.wrongAttemptsCount;
    final next = _aligner.commitTranscript(ev.text);
    if (next.wrongAttemptsCount > prevWrong || next.trailingWrongWords.isNotEmpty) {
      HapticFeedback.heavyImpact();
    } else if (next.correctCount > prevCorrect || next.cursor > _eval.cursor) {
      HapticFeedback.selectionClick();
    }
    // Show ONLY the latest clean spoken utterance (never pile up noisy history).
    if (ev.text.isNotEmpty) {
      _sessionTranscriptLog = ev.text;
    }
    setState(() {
      _eval = next;
      _livePreviewText = '';
      _lastHallucinationFiltered = false;
      _lastLatencyMs = ev.latencyMs;
      _lastChunkMs = ev.chunkMs;
      _lastSegmentRmsDb = ev.rmsDb;
      _lastVadSource = ev.vadSource;
      _lastRawText = ev.text;
    });
    final activeVerse = next.activeVerseNumber;
    if (activeVerse != null && activeVerse != _lastScrolledVerse) {
      _lastScrolledVerse = activeVerse;
      _scrollToVerse(activeVerse);
    }
    if (next.isComplete) {
      _scheduleCompletionReveal(next);
    }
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

  Future<void> _toggleMic() async {
    if (_asr.isRecording) {
      HapticFeedback.lightImpact();
      await _asr.stopListening(flushFinal: true);
      if (mounted) setState(() {});
      return;
    }
    // Pause any active Quran playback so mic doesn't hear the reciter.
    if (vm.playingVerse != null) {
      await vm.stopAudio();
    }
    if (_eval.isComplete) {
      _aligner.reset();
      _eval = _aligner.snapshot();
    }
    HapticFeedback.mediumImpact();
    try {
      final ok = await _asr.startListening();
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('يرجى السماح بصلاحية الميكروفون لاستخدام ميزة التسميع.'),
          ),
        );
      }
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر تشغيل الميكروفون: $e')),
      );
    }
  }

  Future<void> _deleteModel() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dCtx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: p.bgSurface,
          title: const Text('حذف نموذج التسميع؟'),
          content: const Text(
            'سيتم تحرير 34.4 ميجابايت من مساحة الجهاز، ويمكنك إعادة تحميله لاحقًا في أي وقت.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dCtx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dCtx, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (confirm != true || !mounted) return;
    await _asr.stopListening(flushFinal: false);
    await _modelService.deleteModel();
    if (!mounted) return;
    setState(() => _stage = _ReciteStage.needsDownload);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _completeTimer?.cancel();
    _modelService.cancelDownload();
    _transcriptSub?.cancel();
    _levelSub?.cancel();
    _speakingSub?.cancel();
    _decodingSub?.cancel();
    _errorSub?.cancel();
    _scrollCtrl.dispose();
    unawaited(_asr.dispose());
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
                  ? _buildBusy('جارٍ تحميل السورة...')
                  : switch (_stage) {
                _ReciteStage.checking || _ReciteStage.loadingModel => _buildBusy(
                    _stage == _ReciteStage.checking
                        ? 'جارٍ التحقّق من النموذج المحلي...'
                        : 'جارٍ تجهيز محرّك التسميع على الجهاز...',
                  ),
                _ReciteStage.needsDownload => _buildDownloadGate(),
                _ReciteStage.downloading => _buildDownloading(),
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
                        final selected = entry.surahNumber == _spec.surahNumber;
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
    if (picked == null || picked.surahNumber == _spec.surahNumber || !mounted) return;
    await _switchToSurah(picked);
  }

  Future<void> _switchToSurah(SurahCatalogEntry entry) async {
    if (_asr.isRecording) {
      await _asr.stopListening(flushFinal: false);
    }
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
        _currentVerses = loadedVerses;
        _selectedBranchIdx =
            (loadedVerses.length > 15 && _currentSpec.branches.isNotEmpty) ? 0 : null;
        _switchingSurah = false;
        _rebuildAligner();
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
                            _spec.nameAr,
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
                      '${vm.riwaya.shortLabelAr} • اضغط لتغيير السورة',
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
                if (v == 'diag') setState(() => _showDiagnostics = !_showDiagnostics);
                if (v == 'delete') unawaited(_deleteModel());
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'diag',
                  child: Text(_showDiagnostics ? 'إخفاء التشخيص المباشر' : 'عرض التشخيص المباشر'),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('حذف النموذج (34.4 MB)'),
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

  Widget _buildBusy(String label) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: p.brandAccent, strokeWidth: 2.6),
          const SizedBox(height: 16),
          Text(label, style: AtlasTypography.body(p.textSecondary, size: 13.5)),
        ],
      ),
    );
  }

  Widget _buildDownloadGate() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: p.bgElevated.withValues(alpha: p.isDark ? 0.55 : 0.7),
              borderRadius: AtlasRadii.xlBorder,
              border: Border.all(color: p.brandAccent.withValues(alpha: 0.35)),
            ),
            child: Column(
              children: [
                Icon(Icons.graphic_eq_rounded, size: 44, color: p.brandAccent),
                const SizedBox(height: 12),
                Text(
                  'اقرأ غيبًا وتابع دقّة حفظك كلمة بكلمة',
                  textAlign: TextAlign.center,
                  style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17),
                ),
                const SizedBox(height: 8),
                Text(
                  'يتم تحميل نموذج ذكاء اصطناعي خفيف ومفتوح المصدر مرّة واحدة فقط '
                  '(34.4 ميجابايت)، ثم يعمل التسميع بالكامل داخل جهازك بدون إنترنت '
                  'وبخصوصية تامّة — لا يغادر صوتك هاتفك أبدًا.',
                  textAlign: TextAlign.center,
                  style: AtlasTypography.body(p.textSecondary, size: 13),
                ),
                const SizedBox(height: 14),
                _infoChip(Icons.offline_pin_rounded, 'يعمل 100% بدون إنترنت بعد التحميل'),
                const SizedBox(height: 6),
                _infoChip(Icons.lock_outline_rounded, 'لا يُرسل أي تسجيل صوتي لأي خادم'),
                const SizedBox(height: 6),
                _infoChip(Icons.auto_awesome_outlined, 'يكتشف الكلمات الصحيحة والمتجاوَزة والمختلفة'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (vm.riwaya == QuranRiwaya.qalun) ...[
            _noticeBanner(
              icon: Icons.info_outline_rounded,
              color: p.brandAccent,
              text: 'ملاحظة: النموذج مُدرَّب أساسًا على روايتَي حفص وورش؛ قد تكون دقّته في قالون جزئية.',
            ),
            const SizedBox(height: 10),
          ],
          _noticeBanner(
            icon: Icons.menu_book_rounded,
            color: p.textMuted,
            text:
                'تنبيه: هذه الأداة للإعانة على الحفظ وتذكّر الكلمات فقط، ولا تُغني عن معلّم مُجاز لأن القرآن يُؤخذ بالمشافهة.',
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: p.brandPrimary,
              foregroundColor: p.brandPrimaryText,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: AtlasRadii.lgBorder),
            ),
            onPressed: _startDownload,
            icon: const Icon(Icons.download_rounded),
            label: const Text(
              'تحميل النموذج الصوتي (34.4 MB)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloading() {
    final pct = (_dlProgress * 100).round();
    final gotMb = (_dlReceived / (1024 * 1024)).toStringAsFixed(1);
    final totalMb = (_dlTotal / (1024 * 1024)).toStringAsFixed(1);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_download_rounded, size: 44, color: p.brandAccent),
            const SizedBox(height: 14),
            Text(
              'جارٍ تحميل النموذج الصوتي...',
              style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 16),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: AtlasRadii.pillBorder,
              child: LinearProgressIndicator(
                value: _dlProgress,
                minHeight: 8,
                backgroundColor: p.bgElevated,
                valueColor: AlwaysStoppedAnimation(p.brandAccent),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '$pct%  •  $gotMb / $totalMb MB',
              textDirection: TextDirection.ltr,
              style: AtlasTypography.caption(p.textSecondary),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () => _modelService.cancelDownload(),
              child: const Text('إلغاء'),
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
            Icon(Icons.error_outline_rounded, size: 42, color: const Color(0xFFC04A3F)),
            const SizedBox(height: 12),
            Text(
              _errorMsg ?? 'حدث خطأ غير متوقّع.',
              textAlign: TextAlign.center,
              style: AtlasTypography.body(p.textSecondary, size: 13.5),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _initModel,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReciteStage() {
    final branches = _spec.branches;
    final wordsByVerse = <int, List<EvaluatedReciteWord>>{};
    for (final w in _eval.words) {
      wordsByVerse.putIfAbsent(w.target.verseNumber, () => []).add(w);
    }
    final verseNums = wordsByVerse.keys.toList()..sort();

    return Column(
      children: [
        // Range selector + hide toggle
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            children: [
              if (_retryVerseFilter != null) ...[
                _rangeChip('مراجعة الأخطاء (${formatNum(_retryVerseFilter!.length)})', true, () {}),
                const SizedBox(width: 6),
              ],
              _rangeChip('السورة كاملة', _retryVerseFilter == null && _selectedBranchIdx == null, () async {
                if (_asr.isRecording) await _asr.stopListening(flushFinal: false);
                setState(() {
                  _selectedBranchIdx = null;
                  _rebuildAligner();
                });
              }),
              for (var i = 0; i < branches.length; i++) ...[
                const SizedBox(width: 6),
                _rangeChip(
                  'مقطع ${formatNum(i + 1)}',
                  _retryVerseFilter == null && _selectedBranchIdx == i,
                  () async {
                    if (_asr.isRecording) await _asr.stopListening(flushFinal: false);
                    setState(() {
                      _selectedBranchIdx = i;
                      _rebuildAligner();
                    });
                  },
                ),
              ],
            ],
          ),
        ),
        // Live score + hide/show mode strip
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
              _statBadge('الدقّة', '${formatNum(_eval.accuracyPercent)}%', p.brandAccent),
              const SizedBox(width: 10),
              _statBadge('صحيح', formatNum(_eval.correctCount), const Color(0xFF2E7D5B)),
              const SizedBox(width: 8),
              _statBadge('متجاوَز', formatNum(_eval.skippedCount), p.textSecondary),
              const SizedBox(width: 8),
              _statBadge('مختلف', formatNum(_eval.mismatchCount), const Color(0xFFC04A3F)),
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
        const SizedBox(height: 6),
        // Scrollable live recitation words
        Expanded(
          child: _showResults && _eval.evaluatedCount > 0
              ? _buildCompletionView()
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                  itemCount: verseNums.length,
                  itemBuilder: (_, idx) {
                    final vNum = verseNums[idx];
                    final words = wordsByVerse[vNum]!;
                    final isCurrentVerse = _eval.activeVerseNumber == vNum;
                    final lockedVerse = _eval.lockedVerseNumber;
                    final isLockedHere = lockedVerse != null && vNum == lockedVerse;
                    final isBlockedAhead = lockedVerse != null && vNum > lockedVerse;
                    final red = p.isDark ? const Color(0xFFF08A7E) : const Color(0xFFC04A3F);
                    final key = _verseKeys.putIfAbsent(vNum, () => GlobalKey());
                    final card = Container(
                      key: key,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                      decoration: BoxDecoration(
                        color: isLockedHere
                            ? red.withValues(alpha: p.isDark ? 0.12 : 0.08)
                            : isCurrentVerse
                                ? p.brandAccent.withValues(alpha: p.isDark ? 0.08 : 0.07)
                                : p.bgElevated.withValues(alpha: p.isDark ? 0.30 : 0.45),
                        borderRadius: AtlasRadii.lgBorder,
                        border: Border.all(
                          color: isLockedHere
                              ? red.withValues(alpha: 0.78)
                              : isCurrentVerse
                                  ? p.brandAccent.withValues(alpha: 0.45)
                                  : p.borderSubtle,
                          width: isLockedHere ? 1.7 : (isCurrentVerse ? 1.4 : 0.9),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isLockedHere) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.lock_rounded, size: 13.5, color: red),
                                  const SizedBox(width: 5),
                                  Text(
                                    'صحّح هذه الآية قبل الانتقال للتالية',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: red,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          Wrap(
                            textDirection: TextDirection.rtl,
                            spacing: 6,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              for (final ew in words) _buildWordChip(ew),
                              AyahRosette(
                                label: formatNum(vNum),
                                strokeColor: isLockedHere ? red : p.brandAccent,
                                fillColor: p.bgSurface,
                                textColor: isLockedHere ? red : p.brandAccent,
                                size: 23,
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                    return isBlockedAhead
                        ? Opacity(opacity: 0.42, child: card)
                        : card;
                  },
                ),
        ),
        // Always-visible docked «ما أسمعه الآن» live transcript & mic panel.
        // Shows EXACTLY what the system is listening to and what it thinks was
        // said through the very last breath (never hidden on retry/repeat/complete!).
        if (!_showResults) _buildLiveListeningPanel(),
        // Real error banner if microphone or native ASR engine throws
        if (_liveEngineError != null && !_showResults)
          Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFC04A3F).withValues(alpha: p.isDark ? 0.18 : 0.12),
              borderRadius: AtlasRadii.mdBorder,
              border: Border.all(color: const Color(0xFFC04A3F).withValues(alpha: 0.55)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded, size: 15, color: Color(0xFFC04A3F)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _liveEngineError!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: p.isDark ? const Color(0xFFF08A7E) : const Color(0xFFA63228),
                    ),
                  ),
                ),
              ],
            ),
          ),
        // Optional live hardware/ASR diagnostics strip (zero clutter when hidden)
        if (_showDiagnostics && !_showResults)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 2),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: p.bgElevated,
              borderRadius: AtlasRadii.smBorder,
              border: Border.all(color: p.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'VAD: ${_asr.activeVadLabel} ($_lastVadSource)  •  pcm: ${_asr.pcmChunksReceived}  •  dec: ${_asr.segmentsDecoded}  •  RMS: ${_asr.lastRmsDb.toStringAsFixed(1)} dB  •  chunk: ${_lastChunkMs}ms  •  decode: ${_lastLatencyMs}ms  •  ${_eval.lastDiagnosticReason.isEmpty ? "IDLE" : _eval.lastDiagnosticReason}',
                  textDirection: TextDirection.ltr,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 9.8, color: p.textMuted, fontFamily: 'monospace'),
                ),
                if (_lastRawText.isNotEmpty)
                  Text(
                    'RAW: $_lastRawText',
                    textDirection: TextDirection.rtl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: p.textSecondary),
                  ),
              ],
            ),
          ),
        // Contextual Strict Hifz banner (mistakes ALWAYS shown in strict RED!)
        if (_eval.needsRetry && !_showResults)
          Builder(builder: (_) {
            final isJump = _eval.lastEvent == ReciteEventKind.jumpedAyahAhead;
            final isSkip = _eval.lastEvent == ReciteEventKind.skippedWordAhead;
            final accent = p.isDark ? const Color(0xFFF08A7E) : const Color(0xFFC04A3F);
            final icon = isJump
                ? Icons.directions_run_rounded
                : isSkip
                    ? Icons.skip_next_rounded
                    : Icons.error_outline_rounded;
            final sim = _eval.lastWrongSimilarity;
            final simNote = sim != null ? ' • تطابق ${formatNum(sim)}%' : '';
            final curV = formatNum(_eval.lockedVerseNumber ?? _eval.activeVerseNumber ?? 0);
            final msg = _eval.trailingWrongWords.isNotEmpty
                ? 'كلمة زائدة بعد آخر الآية: «${_eval.lastWrongHeard}»'
                : isJump
                    ? 'الآية $curV مقفلة — صحّحها أولًا ولا تنتقل إلى الآية ${formatNum(_eval.jumpedToVerse ?? 0)}'
                    : isSkip
                        ? 'صحّح الآية $curV قبل الانتقال للتالية (سمعت: «${_eval.lastWrongHeard}»)'
                        : 'صحّح الكلمة في الآية $curV • سمعت: «${_eval.lastWrongHeard}»$simNote';
            return Container(
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: p.isDark ? 0.16 : 0.10),
                borderRadius: AtlasRadii.mdBorder,
                border: Border.all(color: accent.withValues(alpha: 0.48)),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 16, color: accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      msg,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.isDark ? Colors.white.withValues(alpha: 0.92) : accent,
                      ),
                    ),
                  ),
                ],
              ),
            );
          })
        else if (_eval.lastEvent == ReciteEventKind.selfCorrected && !_showResults)
          Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF2E7D5B).withValues(alpha: p.isDark ? 0.16 : 0.10),
              borderRadius: AtlasRadii.mdBorder,
              border: Border.all(color: const Color(0xFF2E7D5B).withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline_rounded, size: 15, color: Color(0xFF2E7D5B)),
                const SizedBox(width: 7),
                Text(
                  'أحسنت — تداركت الكلمة وأكملت',
                  style: TextStyle(
                    fontSize: 11.8,
                    fontWeight: FontWeight.w700,
                    color: p.isDark ? const Color(0xFF7FD1AE) : const Color(0xFF1E6B4B),
                  ),
                ),
              ],
            ),
          )
        else if (_eval.lastEvent == ReciteEventKind.repeatIgnored && !_showResults)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Row(
              children: [
                Icon(Icons.replay_rounded, size: 13.5, color: p.textMuted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'إعادة سليمة — أكمل من الموضع المحدّد',
                    style: AtlasTypography.caption(p.textMuted),
                  ),
                ),
                Text(
                  '${formatNum(_eval.cursor)}/${formatNum(_eval.words.length)}',
                  textDirection: TextDirection.ltr,
                  style: AtlasTypography.caption(p.brandAccent),
                ),
              ],
            ),
          ),
        // Bottom tactile mic controls
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          decoration: BoxDecoration(
            color: p.bgSurface,
            border: Border(top: BorderSide(color: p.borderSubtle)),
          ),
          child: Row(
            children: [
              IconButton.outlined(
                onPressed: () async {
                  if (_asr.isRecording) await _asr.stopListening(flushFinal: false);
                  setState(_rebuildAligner);
                },
                tooltip: 'إعادة التسميع',
                icon: const Icon(Icons.replay_rounded, size: 20),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _eval.isComplete
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        final advanced = _aligner.revealNextWord();
                        if (!advanced && _eval.cursor < _eval.words.length) {
                          // Ayah is locked on a mistake: peek the word only without
                          // advancing past it — learner must speak it correctly!
                          final targetWord = _eval.words[_eval.cursor].target.displayText;
                          _hintCount++;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 3),
                              content: Text(
                                'تلميح: «$targetWord» — انطقها صحيحة لإلغاء قفل الآية',
                                textDirection: TextDirection.rtl,
                              ),
                            ),
                          );
                          return;
                        }
                        setState(() {
                          _hintCount++;
                          _eval = _aligner.snapshot();
                          if (_eval.isComplete) {
                            _scheduleCompletionReveal(_eval);
                          }
                        });
                      },
                icon: const Icon(Icons.lightbulb_outline_rounded, size: 17),
                label: const Text('تلميح'),
              ),
              const SizedBox(width: 10),
              if (_asr.isRecording) ...[
                OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    _asr.commitNow();
                  },
                  icon: const Icon(Icons.check_rounded, size: 17),
                  label: const Text('تحقّق'),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: (_eval.isComplete && !_showResults)
                    ? FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.brandAccent,
                          foregroundColor: const Color(0xFF2B1B05),
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(borderRadius: AtlasRadii.pillBorder),
                        ),
                        onPressed: () async {
                          if (_asr.isRecording) {
                            await _asr.stopListening(flushFinal: false);
                          }
                          if (mounted) setState(() => _showResults = true);
                        },
                        icon: const Icon(Icons.emoji_events_rounded, size: 20),
                        label: const Text(
                          'عرض النتيجة',
                          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                        ),
                      )
                    : GestureDetector(
                        onTap: _toggleMic,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          height: 48,
                          decoration: BoxDecoration(
                            color: _asr.isRecording
                                ? const Color(0xFFB33A3A)
                                : p.brandPrimary,
                            borderRadius: AtlasRadii.pillBorder,
                            boxShadow: _asr.isRecording
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFFB33A3A)
                                          .withValues(alpha: 0.25 + (_micLevel * 0.35)),
                                      blurRadius: 8 + (_micLevel * 14),
                                      spreadRadius: _micLevel * 3,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _asr.isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                                color: _asr.isRecording ? Colors.white : p.brandPrimaryText,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _asr.isRecording ? 'إيقاف' : 'ابدأ التسميع',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: _asr.isRecording ? Colors.white : p.brandPrimaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLiveListeningPanel() {
    final red = p.isDark ? const Color(0xFFF08A7E) : const Color(0xFFC04A3F);
    final green = p.isDark ? const Color(0xFF7FD1AE) : const Color(0xFF1E6B4B);
    final hasPreview = _livePreviewText.isNotEmpty;
    final hasHistory = _sessionTranscriptLog.isNotEmpty;
    final statusColor = _eval.needsRetry
        ? red
        : _isSpeaking
            ? green
            : _isDecoding
                ? p.brandAccent
                : _asr.isRecording
                    ? p.brandAccent
                    : p.textMuted;
    final statusLabel = _eval.isComplete
        ? 'اكتملت التلاوة — راجع ما سمعته'
        : _isSpeaking
            ? 'أسمع صوتك الآن...'
            : _isDecoding
                ? 'جارٍ التحليل...'
                : _asr.isRecording
                    ? 'بانتظار صوتك...'
                    : 'ما سمعه المحرّك';

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
      decoration: BoxDecoration(
        color: p.bgElevated.withValues(alpha: p.isDark ? 0.68 : 0.88),
        borderRadius: AtlasRadii.mdBorder,
        border: Border.all(
          color: _eval.needsRetry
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
              if (_asr.isRecording) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: AtlasRadii.pillBorder,
                    child: LinearProgressIndicator(
                      value: _micLevel.clamp(0.04, 1.0),
                      minHeight: 4,
                      backgroundColor: p.borderSubtle.withValues(alpha: 0.35),
                      valueColor: AlwaysStoppedAnimation(statusColor),
                    ),
                  ),
                ),
              ] else
                const Spacer(),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: p.bgSurface,
                  borderRadius: AtlasRadii.pillBorder,
                  border: Border.all(color: p.borderSubtle),
                ),
                child: Text(
                  _asr.activeVadLabel,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 9.2, fontWeight: FontWeight.w700, color: p.textMuted),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${formatNum(_eval.cursor)}/${formatNum(_eval.words.length)}',
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: p.brandAccent),
              ),
              if (_lastLatencyMs > 0) ...[
                const SizedBox(width: 5),
                Text(
                  '${_lastLatencyMs}ms',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 9.5, color: p.textMuted),
                ),
              ],
            ],
          ),
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: p.bgSurface.withValues(alpha: p.isDark ? 0.55 : 0.78),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: p.borderSubtle.withValues(alpha: 0.65)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_lastHallucinationFiltered)
                  Text(
                    'تجاهلت نتيجة غير متوافقة مع طول الصوت — أعد النطق بهدوء',
                    textDirection: TextDirection.rtl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.4, fontWeight: FontWeight.w600, color: p.textSecondary),
                  )
                else if (hasPreview)
                  Text(
                    'الآن: $_livePreviewText',
                    textDirection: TextDirection.rtl,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.2,
                      fontWeight: FontWeight.w700,
                      color: p.brandAccent,
                    ),
                  )
                else if (hasHistory)
                  Text(
                    _sessionTranscriptLog,
                    textDirection: TextDirection.rtl,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.0,
                      height: 1.45,
                      color: _eval.needsRetry ? red : p.textPrimary,
                    ),
                  )
                else
                  Text(
                    _asr.isRecording
                        ? 'تكلّم الآن — سيظهر هنا حرفيًا ما يسمعه المحرّك...'
                        : 'اضغط «ابدأ التسميع» ليظهر هنا ما يسمعه المحرّك لحظة بلحظة',
                    textDirection: TextDirection.rtl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.2, color: p.textMuted),
                  ),
                if (_lastChunkMs > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${(_lastChunkMs / 1000).toStringAsFixed(1)}s  •  ${_lastSegmentRmsDb > -89 ? "${_lastSegmentRmsDb.toStringAsFixed(0)} dB" : "-- dB"}',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 9.2, color: p.textMuted.withValues(alpha: 0.78)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWordChip(EvaluatedReciteWord ew) {
    return _AnimatedReciteWordChip(
      key: ValueKey('rw-${ew.target.index}'),
      ew: ew,
      isCursor: ew.target.index == _eval.cursor,
      isRecording: _asr.isRecording,
      hidePending: _hideText,
      fontFamily: vm.riwaya.fontFamily,
      p: p,
    );
  }

  Widget _buildCompletionView() {
    final missed = _eval.missedVerseNumbers;
    final nextDays = _savedNextReviewDays;
    final nextReviewText = nextDays == null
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
                '${formatNum(_eval.accuracyPercent)}%',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: p.brandAccent,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _eval.accuracyPercent >= 90
                  ? 'ما شاء الله! تلاوة متقنة'
                  : _eval.accuracyPercent >= 70
                      ? 'أداء طيّب — راجع الكلمات المظلّلة'
                      : 'بداية مباركة — أعد المحاولة لتثبيت الحفظ',
              textAlign: TextAlign.center,
              style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17),
            ),
            const SizedBox(height: 8),
            Text(
              'صحيح: ${formatNum(_eval.correctCount)}  •  متجاوَز: ${formatNum(_eval.skippedCount)}  •  مختلف: ${formatNum(_eval.mismatchCount)}',
              style: AtlasTypography.body(p.textSecondary, size: 13.5),
            ),
            if (nextReviewText != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: p.brandAccent.withValues(alpha: p.isDark ? 0.14 : 0.10),
                  borderRadius: AtlasRadii.pillBorder,
                  border: Border.all(color: p.brandAccent.withValues(alpha: 0.35)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.event_available_rounded, size: 15, color: p.brandAccent),
                    const SizedBox(width: 6),
                    Text(
                      'تم الحفظ في المراجعة • الموعد القادم: $nextReviewText',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: p.isDark ? p.brandAccent : const Color(0xFF6B460B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (missed.isNotEmpty) ...[
              const SizedBox(height: 14),
              FilledButton.tonalIcon(
                onPressed: () => setState(() => _rebuildAligner(retryVerses: missed)),
                icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                label: Text('مراجعة الآيات المختلفة فقط (${formatNum(missed.length)})'),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () => setState(() => _rebuildAligner()),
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
        Text(
          value,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color),
        ),
        Text(label, style: TextStyle(fontSize: 9.5, color: p.textMuted)),
      ],
    );
  }

  Widget _infoChip(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: p.brandAccent),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: AtlasTypography.body(p.textPrimary, size: 12.5)),
        ),
      ],
    );
  }

  Widget _noticeBanner({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: p.isDark ? 0.12 : 0.08),
        borderRadius: AtlasRadii.mdBorder,
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AtlasTypography.caption(p.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Zero-shift animated word-reveal chip for `تسميع`.
///
/// The canonical KFGQPC word is ALWAYS laid out at its exact final pixel width
/// (hidden behind a soft rounded cover while `pending`), so revealing words one
/// by one **never shifts the line horizontally or causes text reflow**.
class _AnimatedReciteWordChip extends StatelessWidget {
  const _AnimatedReciteWordChip({
    super.key,
    required this.ew,
    required this.isCursor,
    required this.isRecording,
    required this.hidePending,
    required this.fontFamily,
    required this.p,
  });

  final EvaluatedReciteWord ew;
  final bool isCursor;
  final bool isRecording;
  final bool hidePending;
  final String fontFamily;
  final AtlasPalette p;

  @override
  Widget build(BuildContext context) {
    final st = ew.status;
    final stillNeedsFix = st == RecitedWordStatus.mismatch && !ew.isFixedAfterRetry;
    final hasWrongHeard = stillNeedsFix && (ew.heardWord?.trim().isNotEmpty ?? false);
    // Keep pending words hidden behind a clean pill. On a wrong word, show the
    // learner's ACTUAL WRONG WORD in strict RED (never orange/green, and never
    // spoiling the canonical target word before they fix it or tap hint!).
    final hidden = hidePending && st == RecitedWordStatus.pending;
    final isPreview = ew.isPreview && st != RecitedWordStatus.pending;

    Color fg = p.textPrimary;
    Color bg = Colors.transparent;
    Color borderColor = Colors.transparent;
    double borderWidth = 1.0;
    TextDecoration? deco;

    if (isPreview) {
      // Soft warm antique-gold glow while rolling preview is verifying
      fg = p.isDark ? p.brandAccent : const Color(0xFF5D3A07);
      bg = p.brandAccent.withValues(alpha: p.isDark ? 0.22 : 0.18);
      borderColor = p.brandAccent.withValues(alpha: 0.45);
    } else if (st == RecitedWordStatus.correct) {
      fg = p.isDark ? const Color(0xFF7FD1AE) : const Color(0xFF1E6B4B);
      bg = fg.withValues(alpha: p.isDark ? 0.14 : 0.10);
      borderColor = fg.withValues(alpha: 0.24);
    } else if (st == RecitedWordStatus.skipped) {
      // Revealed via explicit hint (neutral muted style — never orange!)
      fg = p.textSecondary;
      bg = p.textMuted.withValues(alpha: p.isDark ? 0.16 : 0.12);
      borderColor = p.borderSubtle;
      deco = TextDecoration.underline;
    } else if (st == RecitedWordStatus.mismatch && ew.isFixedAfterRetry) {
      // Fixed after repeating correctly! Show green canonical text so user
      // immediately knows it was accepted, with a subtle red underline noting
      // the honest 1st-try slip in the score.
      fg = p.isDark ? const Color(0xFF7FD1AE) : const Color(0xFF1E6B4B);
      bg = fg.withValues(alpha: p.isDark ? 0.14 : 0.10);
      borderColor = const Color(0xFFC04A3F).withValues(alpha: 0.55);
      deco = TextDecoration.underline;
    } else if (stillNeedsFix) {
      fg = p.isDark ? const Color(0xFFF08A7E) : const Color(0xFFA63228);
      bg = fg.withValues(alpha: p.isDark ? 0.20 : 0.14);
      borderColor = fg.withValues(alpha: 0.72);
      borderWidth = 1.5;
      deco = TextDecoration.underline;
    } else if (isCursor) {
      bg = p.brandAccent.withValues(alpha: p.isDark ? (isRecording ? 0.22 : 0.15) : (isRecording ? 0.18 : 0.12));
      borderColor = p.brandAccent.withValues(alpha: isRecording ? 0.90 : 0.55);
      borderWidth = isRecording ? 1.4 : 1.1;
    }

    final displayWord = (hidePending && hasWrongHeard) ? ew.heardWord! : ew.target.displayText;

    final pill = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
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
          // Canonical Arabic word reserves EXACT pixel width at all times (0.0px shift!)
          AnimatedOpacity(
            opacity: hidden ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: AnimatedSlide(
              offset: hidden ? const Offset(0, 0.14) : Offset.zero,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: Text(
                displayWord,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: 21,
                  height: 1.65,
                  fontWeight: (!isPreview && st == RecitedWordStatus.correct)
                      ? FontWeight.w600
                      : FontWeight.w400,
                  color: fg,
                  decoration: deco,
                  decorationColor: (st == RecitedWordStatus.mismatch && ew.isFixedAfterRetry)
                      ? const Color(0xFFC04A3F)
                      : fg,
                ),
              ),
            ),
          ),
          // Soft frosted cover pill matching the word's EXACT width while hidden
          Positioned(
            left: 3,
            right: 3,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: hidden ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: stillNeedsFix
                        ? const Color(0xFFC04A3F).withValues(alpha: p.isDark ? 0.65 : 0.52)
                        : isCursor
                            ? p.brandAccent.withValues(alpha: p.isDark ? 0.58 : 0.48)
                            : p.textMuted.withValues(alpha: p.isDark ? 0.24 : 0.19),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    // Subtle damped horizontal nudge when a word locks in as a mismatch
    final animatedPill = (!isPreview && st == RecitedWordStatus.mismatch)
        ? TweenAnimationBuilder<double>(
            key: ValueKey('shake-${ew.target.index}-${ew.heardWord ?? ''}'),
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 340),
            builder: (_, t, child) {
              final dx = math.sin(t * math.pi * 4) * (1.0 - t) * 3.5;
              return Transform.translate(offset: Offset(dx, 0), child: child);
            },
            child: pill,
          )
        : pill;

    if (!isPreview && st == RecitedWordStatus.mismatch && ew.heardWord != null) {
      return Tooltip(
        message: 'المسموع: ${ew.heardWord}',
        triggerMode: TooltipTriggerMode.tap,
        child: animatedPill,
      );
    }
    return animatedPill;
  }
}
