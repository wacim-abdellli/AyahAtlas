import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/quran_models.dart';
import '../../../../domain/use_cases/branch_quiz_engine.dart';
import '../../../../domain/use_cases/fsrs_and_recall.dart';
import '../../../core/theme.dart';
import '../../../core/widgets/ayah_rosette.dart';
import '../../../core/widgets/ayah_visual_cue.dart';
import '../../app_shell/view_models/app_view_model.dart';

/// Step 3 — «استرجع» (Zero-Fatigue Single-Ayah Focus Deck).
/// Eliminates endless scrolling & manual word-box hunting via 3 effortless modes:
/// `smartFill` (default), `quickHook`, and `freeRecite`.
class RecallBranchStep extends StatefulWidget {
  const RecallBranchStep({
    super.key,
    required this.vm,
    required this.palette,
    required this.branch,
    required this.branchVerses,
    required this.swatch,
    required this.onMetricsChanged,
    required this.onCompleteToExam,
    this.onCardAdvanceStateChanged,
  });

  final AppViewModel vm;
  final AtlasPalette palette;
  final TreeBranch branch;
  final List<CanonicalVerse> branchVerses;
  final ThematicSwatch swatch;
  final ValueChanged<SessionRecallMetrics> onMetricsChanged;
  final VoidCallback onCompleteToExam;
  /// Notifies parent bottom bar whenever the active card is answered so the
  /// Next-Card button stays pinned even on very long ayahs.
  final void Function(String? label, VoidCallback? onTap)? onCardAdvanceStateChanged;

  @override
  State<RecallBranchStep> createState() => _RecallBranchStepState();
}

class _RecallBranchStepState extends State<RecallBranchStep> {
  RecallPracticeMode _mode = RecallPracticeMode.smartFill;
  int _cursor = 0;
  bool _deckDone = false;
  List<int> _activeVerseOrder = [];

  // Per-card interaction state
  String? _selectedChoiceId;
  bool _choiceLocked = false;
  bool _missedCurrent = false;
  int _freeHintLevel = 0; // 0 = hidden, 1 = first 2 words, 2 = full verse

  // Objective session metrics
  int _totalAttempted = 0;
  int _firstTryCorrect = 0;
  int _hintsUsed = 0;
  final Set<int> _missedVerses = {};

  late final Map<int, AyahCueKind> _cueMap =
      extractBranchCueMap(widget.branch, isWarsh: widget.vm.isWarsh);
  late final Map<int, SmartFillItem> _smartFillByVerse = {
    for (final item in buildSmartFillItems(
      branchVerses: widget.branchVerses,
      allSurahVerses: widget.vm.verses,
      cueMap: _cueMap,
    ))
      item.verseNumber: item,
  };
  late final Map<int, QuickHookItem> _quickHookByVerse = {
    for (final item in buildQuickHookItems(
      branchVerses: widget.branchVerses,
      allSurahVerses: widget.vm.verses,
      cueMap: _cueMap,
    ))
      item.verseNumber: item,
  };

  AtlasPalette get p => widget.palette;
  ThematicSwatch get swatch => widget.swatch;

  @override
  void initState() {
    super.initState();
    _activeVerseOrder = [for (final v in widget.branchVerses) v.verseNumber];
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _emitMetrics() {
    widget.onMetricsChanged(
      SessionRecallMetrics(
        totalAttempted: _totalAttempted,
        firstTryCorrect: _firstTryCorrect,
        hintsUsed: _hintsUsed,
        missedVerses: Set<int>.of(_missedVerses),
      ),
    );
  }

  void _resetCardState() {
    _selectedChoiceId = null;
    _choiceLocked = false;
    _missedCurrent = false;
    _freeHintLevel = 0;
    widget.onCardAdvanceStateChanged?.call(null, null);
  }

  void _notifyAdvanceReady() {
    final isLast = _cursor + 1 >= _activeVerseOrder.length;
    final label = isLast
        ? 'إظهار نتيجة الاسترجاع'
        : 'الآية التالية (${formatNum(_cursor + 2)}/${formatNum(_activeVerseOrder.length)})';
    widget.onCardAdvanceStateChanged?.call(label, _advanceCard);
  }

  void _switchMode(RecallPracticeMode mode) {
    if (_mode == mode) return;
    HapticFeedback.selectionClick();
    setState(() {
      _mode = mode;
      _cursor = 0;
      _deckDone = false;
      _activeVerseOrder = [for (final v in widget.branchVerses) v.verseNumber];
      _resetCardState();
    });
  }

  void _advanceCard() {
    if (!mounted) return;
    setState(() {
      if (_cursor + 1 < _activeVerseOrder.length) {
        _cursor += 1;
        _resetCardState();
      } else {
        _deckDone = true;
        widget.onCardAdvanceStateChanged?.call(null, null);
      }
    });
  }

  void _retryMissed() {
    if (_missedVerses.isEmpty) return;
    setState(() {
      _activeVerseOrder = _missedVerses.toList()..sort();
      _missedVerses.clear();
      _cursor = 0;
      _deckDone = false;
      _resetCardState();
    });
  }

  void _handleChoiceTap({
    required int verseNum,
    required String choiceId,
    required String correctId,
  }) {
    if (_choiceLocked) return;
    final isRight = choiceId == correctId;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedChoiceId = choiceId;
      if (isRight) {
        _choiceLocked = true;
        _totalAttempted += 1;
        if (!_missedCurrent) {
          _firstTryCorrect += 1;
        }
        _emitMetrics();
        _notifyAdvanceReady();
      } else {
        _missedCurrent = true;
        _missedVerses.add(verseNum);
        _emitMetrics();
      }
    });
  }

  void _handleFreeVerdict({required int verseNum, required bool remembered}) {
    HapticFeedback.selectionClick();
    setState(() {
      _totalAttempted += 1;
      if (remembered && _freeHintLevel == 0) {
        _firstTryCorrect += 1;
      } else if (!remembered) {
        _missedVerses.add(verseNum);
      }
      _emitMetrics();
      _advanceCard();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_activeVerseOrder.isEmpty) {
      return const Center(child: Text('لا توجد آيات في هذا المقطع.'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 3-mode effortless selector
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.bgElevated,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              _modeTab(RecallPracticeMode.smartFill, 'أكمل الكلمة'),
              _modeTab(RecallPracticeMode.quickHook, 'مفاتيح البداية'),
              _modeTab(RecallPracticeMode.freeRecite, 'تسميع حر'),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (_deckDone)
          _buildDeckSummary()
        else ...[
          // Progress bar + live objective counter
          Row(
            children: [
              Text(
                'آية ${formatNum(_cursor + 1)} من ${formatNum(_activeVerseOrder.length)}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.textSecondary),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: p.bgSurface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.borderSubtle),
                ),
                child: Text(
                  'صواب ${formatNum(_firstTryCorrect)} • تلميح ${formatNum(_hintsUsed)}',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (_cursor + 1) / _activeVerseOrder.length,
              minHeight: 6,
              backgroundColor: p.bgElevated,
              color: swatch.stroke,
            ),
          ),
          const SizedBox(height: 14),

          // Active Single-Ayah Focus Card
          Builder(builder: (_) {
            final vNum = _activeVerseOrder[_cursor];
            final verse = widget.branchVerses.firstWhere((v) => v.verseNumber == vNum);
            return switch (_mode) {
              RecallPracticeMode.smartFill => _buildSmartFillCard(verse),
              RecallPracticeMode.quickHook => _buildQuickHookCard(verse),
              RecallPracticeMode.freeRecite => _buildFreeReciteCard(verse),
            };
          }),
        ],
      ],
    );
  }

  Widget _buildSmartFillCard(CanonicalVerse verse) {
    final item = _smartFillByVerse[verse.verseNumber];
    if (item == null) return _buildFreeReciteCard(verse);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _focusCardShell(
          verseNumber: verse.verseNumber,
          cueKind: item.promptCueKind,
          child: RichText(
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            text: TextSpan(
              style: TextStyle(
                fontFamily: widget.vm.riwaya.fontFamily,
                fontSize: 22.5 * widget.vm.fontScale,
                height: 2.0,
                color: swatch.text,
              ),
              children: [
                if (item.beforeBlank.isNotEmpty) TextSpan(text: '${item.beforeBlank} '),
                TextSpan(
                  text: _choiceLocked ? item.missingWord : '  ــــــــ  ',
                  style: TextStyle(
                    color: _choiceLocked
                        ? p.swatch(ThematicColorKey.sageGarden).text
                        : p.brandAccent,
                    fontWeight: FontWeight.w700,
                    decoration: _choiceLocked ? TextDecoration.none : TextDecoration.underline,
                  ),
                ),
                if (item.afterBlank.isNotEmpty) TextSpan(text: ' ${item.afterBlank}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'اختر الكلمة الصحيحة لإتمام الآية:',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.textMuted),
        ),
        const SizedBox(height: 8),
        for (final ch in item.choices)
          _choiceButton(
            label: ch.label,
            isSelected: _selectedChoiceId == ch.id,
            isCorrect: ch.id == item.correctChoiceId,
            onTap: () => _handleChoiceTap(
              verseNum: verse.verseNumber,
              choiceId: ch.id,
              correctId: item.correctChoiceId,
            ),
          ),
        if (_choiceLocked) _nextDeckCardButton(),
      ],
    );
  }

  Widget _nextDeckCardButton() {
    final isLast = _cursor + 1 >= _activeVerseOrder.length;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: p.swatch(ThematicColorKey.sageGarden).stroke,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: _advanceCard,
        icon: Icon(isLast ? Icons.check_circle_outline_rounded : Icons.arrow_back_rounded, size: 19),
        label: Text(
          isLast ? 'إظهار نتيجة الاسترجاع' : 'الآية التالية (${formatNum(_cursor + 2)}/${formatNum(_activeVerseOrder.length)})',
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  Widget _buildQuickHookCard(CanonicalVerse verse) {
    final item = _quickHookByVerse[verse.verseNumber];
    if (item == null) return _buildFreeReciteCard(verse);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _focusCardShell(
          verseNumber: verse.verseNumber,
          cueKind: item.promptCueKind,
          child: Column(
            children: [
              if (item.promptCueKind != null) ...[
                AyahVisualCue(
                  kind: item.promptCueKind!,
                  color: swatch.stroke,
                  backgroundColor: p.bgSurface,
                  size: 46,
                  stickerMode: true,
                ),
                const SizedBox(height: 10),
              ],
              Text(
                'بمَ تبدأ الآية (${formatNum(verse.verseNumber)})؟',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: swatch.text),
              ),
              if (_choiceLocked) ...[
                const SizedBox(height: 8),
                Text(
                  item.fullCleanText,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: widget.vm.riwaya.fontFamily,
                    fontSize: 18.5 * widget.vm.fontScale,
                    height: 1.85,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final ch in item.choices)
          _choiceButton(
            label: ch.label,
            isSelected: _selectedChoiceId == ch.id,
            isCorrect: ch.id == item.correctChoiceId,
            onTap: () => _handleChoiceTap(
              verseNum: verse.verseNumber,
              choiceId: ch.id,
              correctId: item.correctChoiceId,
            ),
          ),
        if (_choiceLocked) _nextDeckCardButton(),
      ],
    );
  }

  Widget _buildFreeReciteCard(CanonicalVerse verse) {
    final clean = stripTrailingMarkerForDisplay(verse.textUthmani);
    final hintWords = sliceLeadingWords(clean, 2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _focusCardShell(
          verseNumber: verse.verseNumber,
          cueKind: _cueMap[verse.verseNumber],
          child: Column(
            children: [
              if (_freeHintLevel == 0)
                Text(
                  'ردّد الآية (${formatNum(verse.verseNumber)}) في صدرك أو بصوتك',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: swatch.text),
                )
              else if (_freeHintLevel == 1)
                Text(
                  '$hintWords …',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: widget.vm.riwaya.fontFamily,
                    fontSize: 22 * widget.vm.fontScale,
                    height: 1.9,
                    color: p.brandAccent,
                  ),
                )
              else
                Text(
                  clean,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: widget.vm.riwaya.fontFamily,
                    fontSize: 21.5 * widget.vm.fontScale,
                    height: 1.95,
                    color: swatch.text,
                  ),
                ),
              const SizedBox(height: 12),
              if (_freeHintLevel < 2)
                OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _freeHintLevel += 1;
                      _hintsUsed += 1;
                      _emitMetrics();
                    });
                  },
                  icon: const Icon(Icons.visibility_outlined, size: 17),
                  label: Text(
                    _freeHintLevel == 0 ? 'تلميح: أول كلمتين' : 'كشف الآية كاملة',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.swatch(ThematicColorKey.terracotta).stroke,
                  side: BorderSide(color: p.swatch(ThematicColorKey.terracotta).stroke.withValues(alpha: 0.7)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => _handleFreeVerdict(verseNum: verse.verseNumber, remembered: false),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('احتجت تذكير', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: p.swatch(ThematicColorKey.sageGarden).stroke,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => _handleFreeVerdict(verseNum: verse.verseNumber, remembered: true),
                icon: const Icon(Icons.check_rounded, size: 19),
                label: const Text('تذكّرتها بإتقان', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _focusCardShell({
    required int verseNumber,
    required AyahCueKind? cueKind,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
      decoration: BoxDecoration(
        color: swatch.fill,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: swatch.stroke.withValues(alpha: 0.8), width: 1.4),
      ),
      child: Column(
        children: [
          Row(
            children: [
              AyahRosette(
                label: formatNum(verseNumber),
                strokeColor: p.brandAccent,
                fillColor: p.bgSurface,
                textColor: p.brandAccent,
                size: 30,
              ),
              const Spacer(),
              if (cueKind != null && _mode != RecallPracticeMode.quickHook)
                AyahVisualCue(
                  kind: cueKind,
                  color: swatch.stroke,
                  backgroundColor: p.bgSurface,
                  size: 32,
                  stickerMode: true,
                ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _choiceButton({
    required String label,
    required bool isSelected,
    required bool isCorrect,
    required VoidCallback onTap,
  }) {
    Color bg = p.bgSurface;
    Color border = p.borderSubtle;
    Color txt = p.textPrimary;
    if (isSelected && isCorrect) {
      bg = p.swatch(ThematicColorKey.sageGarden).fill;
      border = p.swatch(ThematicColorKey.sageGarden).stroke;
      txt = p.swatch(ThematicColorKey.sageGarden).text;
    } else if (isSelected && !isCorrect) {
      bg = p.swatch(ThematicColorKey.terracotta).fill;
      border = p.swatch(ThematicColorKey.terracotta).stroke;
      txt = p.swatch(ThematicColorKey.terracotta).text;
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border, width: isSelected ? 2 : 1.1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: widget.vm.riwaya.fontFamily,
                      fontSize: 20,
                      height: 1.65,
                      color: txt,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(
                    isCorrect ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                    color: border,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeckSummary() {
    final pct = _totalAttempted == 0
        ? 0
        : ((_firstTryCorrect / _totalAttempted) * 100).round();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.bgSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.brandAccent.withValues(alpha: 0.65), width: 1.4),
      ),
      child: Column(
        children: [
          Icon(
            _missedVerses.isEmpty ? Icons.verified_rounded : Icons.auto_awesome_rounded,
            size: 38,
            color: _missedVerses.isEmpty
                ? p.swatch(ThematicColorKey.sageGarden).stroke
                : p.brandAccent,
          ),
          const SizedBox(height: 8),
          Text(
            _missedVerses.isEmpty ? 'أحسنت! أتممت استرجاع جميع الآيات' : 'جولة موفّقة! اقتربت من الإتقان',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            'صواب من المحاولة الأولى: ${formatNum(_firstTryCorrect)}/${formatNum(_totalAttempted)} (${formatNum(pct)}%)',
            style: TextStyle(fontSize: 12.5, color: p.textSecondary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          if (_missedVerses.isNotEmpty) ...[
            OutlinedButton.icon(
              onPressed: _retryMissed,
              icon: const Icon(Icons.replay_rounded, size: 18),
              label: Text(
                'أعد الآيات التي تحتاج تثبيت (${formatNum(_missedVerses.length)})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 8),
          ],
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: swatch.stroke,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: widget.onCompleteToExam,
            icon: const Icon(Icons.quiz_rounded, size: 18),
            label: const Text('انتقل للاختبار والتقييم', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Widget _modeTab(RecallPracticeMode m, String label) {
    final active = _mode == m;
    return Expanded(
      child: GestureDetector(
        onTap: () => _switchMode(m),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? p.bgSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active ? swatch.text : p.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
