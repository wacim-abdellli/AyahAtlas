import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../design_system/atlas_tokens.dart';
import '../theme.dart';
import 'ayah_rosette.dart';
import 'ayah_visual_cue.dart';

/// Compact 3-bar animated audio equalizer indicating the active playing ayah bubble.
class _AudioWaveBars extends StatefulWidget {
  const _AudioWaveBars({required this.color, required this.paused});
  final Color color;
  final bool paused;

  @override
  State<_AudioWaveBars> createState() => _AudioWaveBarsState();
}

class _AudioWaveBarsState extends State<_AudioWaveBars> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );

  @override
  void initState() {
    super.initState();
    if (!widget.paused) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant _AudioWaveBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.paused && _ctrl.isAnimating) {
      _ctrl.stop();
    } else if (!widget.paused && !_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 14,
      height: 11,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, _) {
          final t = _ctrl.value * 2 * math.pi;
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                  width: 3,
                  height: widget.paused
                      ? 4.0
                      : 3.5 + (math.sin(t + i * 1.4).abs() * 7.5),
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Paints smooth, organic cubic-Bezier tree fork curves connecting a parent stem/hub
/// straight into the top border of 2 or 3 child ayah bubbles below.
/// When [inverted] is true, merges child branches cleanly back into a single trunk stem below.
/// Supports an optional animated light pulse traveling along the active branch curve.
class _TreeForkPainter extends CustomPainter {
  _TreeForkPainter({
    required this.childCount,
    required this.color,
    this.inverted = false,
    this.activeChildIndex,
    this.pulseProgress = 0.0,
    this.pulseColor,
  });

  final int childCount;
  final Color color;
  final bool inverted;
  final int? activeChildIndex;
  final double pulseProgress;
  final Color? pulseColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.72)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final midX = size.width / 2;
    final startY = inverted ? size.height : 0.0;
    final endY = inverted ? 0.0 : size.height;

    if (childCount <= 1) {
      canvas.drawLine(Offset(midX, 0), Offset(midX, size.height), paint);
      return;
    }

    for (var i = 0; i < childCount; i++) {
      final frac = (i + 0.5) / childCount;
      final branchX = size.width * frac;
      final path = Path()
        ..moveTo(midX, startY)
        ..cubicTo(
          midX,
          inverted ? size.height * 0.45 : size.height * 0.55,
          branchX,
          inverted ? size.height * 0.65 : size.height * 0.35,
          branchX,
          endY,
        );
      canvas.drawPath(path, paint);

      if (!inverted) {
        canvas.drawCircle(
          Offset(branchX, endY - 1.5),
          2.6,
          Paint()..color = color.withValues(alpha: 0.92),
        );
      }

      if (pulseColor != null && activeChildIndex == i && pulseProgress > 0.0) {
        final glowPaint = Paint()
          ..color = pulseColor!.withValues(alpha: 0.85)
          ..strokeWidth = 3.0
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        final metrics = path.computeMetrics().toList();
        if (metrics.isNotEmpty) {
          final m = metrics.first;
          final end = m.length * pulseProgress.clamp(0.0, 1.0);
          canvas.drawPath(m.extractPath(0, end), glowPaint);
          final tip = m.getTangentForOffset(end);
          if (tip != null) {
            canvas.drawCircle(tip.position, 4.0, Paint()..color = pulseColor!);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TreeForkPainter oldDelegate) =>
      oldDelegate.childCount != childCount ||
      oldDelegate.color != color ||
      oldDelegate.inverted != inverted ||
      oldDelegate.activeChildIndex != activeChildIndex ||
      oldDelegate.pulseProgress != pulseProgress ||
      oldDelegate.pulseColor != pulseColor;
}

class SurahMindMapTree extends StatefulWidget {
  const SurahMindMapTree({
    super.key,
    required this.spec,
    required this.verses,
    required this.isWarsh,
    required this.palette,
    required this.complexity,
    required this.hideMode,
    required this.fontScale,
    required this.playingVerse,
    required this.revealedVerses,
    required this.onPlayVerse,
    required this.onPlayBranch,
    required this.onPeekVerse,
    this.isAudioPaused = false,
    this.revealedClozeWords = const {},
    this.onRevealClozeWord,
    this.onInspectVerse,
    this.onStartGuidedBranch,
    this.branchProgress = const {},
    this.onRateBranch,
    this.focusBranchId,
    this.jumpBranchId,
    this.jumpNonce = 0,
  });

  final SurahTreeSpec spec;
  final List<CanonicalVerse> verses;
  final bool isWarsh;
  final AtlasPalette palette;
  final ComplexityLevel complexity;
  final TreeHideMode hideMode;
  final double fontScale;
  final int? playingVerse;
  final bool isAudioPaused;
  final Set<int> revealedVerses;
  final Map<int, Set<int>> revealedClozeWords;
  final Map<String, SectionProgress> branchProgress;
  final void Function(int verseNum) onPlayVerse;
  final void Function(TreeBranch branch) onPlayBranch;
  final void Function(int verseNum) onPeekVerse;
  final void Function(int verseNum, int blankIndex)? onRevealClozeWord;
  final void Function(CanonicalVerse verse, ThematicSwatch swatch)? onInspectVerse;
  final void Function(int branchIndex)? onStartGuidedBranch;
  final void Function(TreeBranch branch, RecallRating rating)? onRateBranch;
  final String? focusBranchId;
  final String? jumpBranchId;
  final int jumpNonce;

  @override
  State<SurahMindMapTree> createState() => _SurahMindMapTreeState();
}

class _SurahMindMapTreeState extends State<SurahMindMapTree> {
  final Set<String> _collapsed = {};
  final Map<int, GlobalKey> _verseKeys = {};
  final Map<String, GlobalKey> _branchKeys = {};

  GlobalKey _keyForVerse(int verseNum) =>
      _verseKeys.putIfAbsent(verseNum, () => GlobalKey());

  GlobalKey _keyForBranch(String branchId) =>
      _branchKeys.putIfAbsent(branchId, () => GlobalKey());

  String? _branchIdContainingVerse(int verseNum) {
    for (final b in widget.spec.branches) {
      final range = widget.isWarsh ? b.warshRange : b.hafsRange;
      if (verseNum >= range.$1 && verseNum <= range.$2) return b.branchId;
    }
    return null;
  }

  void _scrollToBranch(String branchId) {
    if (_collapsed.contains(branchId)) {
      setState(() => _collapsed.remove(branchId));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _branchKeys[branchId]?.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.08,
          duration: AtlasMotion.normal,
          curve: AtlasMotion.easeOut,
        );
      }
    });
  }

  void _scrollToPlayingVerse(int verseNum) {
    final bId = _branchIdContainingVerse(verseNum);
    if (bId != null && _collapsed.contains(bId)) {
      setState(() => _collapsed.remove(bId));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _verseKeys[verseNum]?.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.35,
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.focusBranchId != null) {
      _collapsed.remove(widget.focusBranchId);
    }
  }

  @override
  void didUpdateWidget(covariant SurahMindMapTree oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusBranchId != null && widget.focusBranchId != oldWidget.focusBranchId) {
      _collapsed.remove(widget.focusBranchId);
    }
    if (widget.jumpBranchId != null && widget.jumpNonce != oldWidget.jumpNonce) {
      _scrollToBranch(widget.jumpBranchId!);
    }
    if (widget.playingVerse != null && widget.playingVerse != oldWidget.playingVerse) {
      _scrollToPlayingVerse(widget.playingVerse!);
    }
    if (widget.spec.surahNumber != oldWidget.spec.surahNumber) {
      _verseKeys.clear();
      _branchKeys.clear();
    }
  }

  String get _fontFamily => widget.isWarsh ? 'KFGQPCWarsh' : 'KFGQPCHafs';

  Map<int, CanonicalVerse> get _verseMap => {
        for (final v in widget.verses) v.verseNumber: v,
      };

  String _textFor(int verseNum, {int skipLeading = 0}) {
    final v = _verseMap[verseNum];
    if (v == null) return '';
    final cleanDisplay = stripTrailingMarkerForDisplay(v.textUthmani);
    return skipLeading > 0 ? dropLeadingWords(cleanDisplay, skipLeading) : cleanDisplay;
  }

  IconData _masteryIcon(MasteryStatus? status) => switch (status) {
        MasteryStatus.stronglyRetained => Icons.stars_rounded,
        MasteryStatus.recentlyRevised => Icons.check_circle_rounded,
        MasteryStatus.memorizedSelfAssessed => Icons.check_circle_outline_rounded,
        MasteryStatus.needsRevision => Icons.refresh_rounded,
        MasteryStatus.currentlyLearning => Icons.timelapse_rounded,
        _ => Icons.radio_button_unchecked_rounded,
      };

  Widget _verticalStem(Color color, {double height = 12}) {
    return Container(
      width: 2.2,
      height: height,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.68),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _forkCurves(
    int count,
    Color color, {
    double height = 22,
    bool inverted = false,
    int? activeChildIndex,
  }) {
    if (activeChildIndex == null || inverted) {
      return SizedBox(
        width: double.infinity,
        height: height,
        child: CustomPaint(
          painter: _TreeForkPainter(childCount: count, color: color, inverted: inverted),
        ),
      );
    }
    final glow = widget.palette.playingGlow;
    return SizedBox(
      width: double.infinity,
      height: height,
      child: TweenAnimationBuilder<double>(
        key: ValueKey('fork-${widget.playingVerse}-$activeChildIndex'),
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 380),
        curve: AtlasMotion.easeOut,
        builder: (_, progress, _) => CustomPaint(
          painter: _TreeForkPainter(
            childCount: count,
            color: color,
            activeChildIndex: activeChildIndex,
            pulseProgress: progress,
            pulseColor: glow,
          ),
        ),
      ),
    );
  }

  Widget _buildBubbleText(int verseNum, String text, Color textColor, {required bool compact}) {
    final p = widget.palette;
    final revealed = widget.revealedVerses.contains(verseNum);
    final baseSize = (compact ? 16.5 : 21.0) * widget.fontScale;

    if (widget.hideMode == TreeHideMode.full || revealed) {
      return Text(
        text,
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: _fontFamily,
          fontSize: baseSize,
          height: 1.9,
          color: textColor,
        ),
      );
    }

    if (widget.hideMode == TreeHideMode.firstWords) {
      return Text(
        buildFirstWordsHint(text),
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: _fontFamily,
          fontSize: (baseSize - 1.5).clamp(13.0, 24.0),
          height: 1.8,
          color: textColor,
        ),
      );
    }

    if (widget.hideMode == TreeHideMode.cloze) {
      final tokens = buildClozeTokens(text);
      final revealedBlanks = widget.revealedClozeWords[verseNum] ?? const <int>{};
      return Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 5,
        runSpacing: 5,
        textDirection: TextDirection.rtl,
        children: [
          for (final tok in tokens)
            if (!tok.isBlank || revealedBlanks.contains(tok.blankIndex))
              Text(
                tok.word,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: _fontFamily,
                  fontSize: (baseSize - 1.0).clamp(13.0, 24.0),
                  height: 1.65,
                  color: tok.isBlank ? p.brandPrimary : textColor,
                ),
              )
            else
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onRevealClozeWord?.call(verseNum, tok.blankIndex);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: p.bgSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: p.brandAccent.withValues(alpha: 0.7), width: 1.2),
                  ),
                  child: Text(
                    '؟',
                    style: TextStyle(
                      fontSize: compact ? 11 : 12.5,
                      fontWeight: FontWeight.w800,
                      color: p.brandAccent,
                    ),
                  ),
                ),
              ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
      child: Text(
        'اضغط للكشف',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: p.textMuted, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildAyahBubble(
    TreeVerseSlot slot,
    ThematicSwatch swatch, {
    bool compact = false,
    bool showCueInsideCorner = true,
  }) {
    final p = widget.palette;
    final vNum = slot.resolvedNumber(widget.isWarsh);
    final text = _textFor(vNum, skipLeading: slot.skipLeadingWords);
    final isPlaying = widget.playingVerse == vNum;
    final isHidden = widget.hideMode != TreeHideMode.full && !widget.revealedVerses.contains(vNum);
    final activeFill = isPlaying ? p.swatch(ThematicColorKey.slateTeal).fill : swatch.fill;
    final activeBorder = isPlaying ? p.playingGlow : swatch.stroke;
    final rosetteSize = compact ? 24.0 : 28.0;

    return Padding(
      key: _keyForVerse(vNum),
      padding: const EdgeInsets.only(top: 12),
      child: AnimatedScale(
        scale: isPlaying ? 1.022 : 1.0,
        duration: AtlasMotion.fast,
        curve: AtlasMotion.easeOut,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(compact ? 18 : 24),
              child: InkWell(
                borderRadius: BorderRadius.circular(compact ? 18 : 24),
                onTap: () => isHidden ? widget.onPeekVerse(vNum) : widget.onPlayVerse(vNum),
                onLongPress: () {
                  final v = _verseMap[vNum];
                  if (v != null && widget.onInspectVerse != null) {
                    widget.onInspectVerse!(v, swatch);
                  }
                },
                child: AnimatedContainer(
                  duration: AtlasMotion.normal,
                  curve: AtlasMotion.easeOut,
                  width: compact ? double.infinity : null,
                  constraints: compact
                      ? null
                      : const BoxConstraints(minWidth: 146, maxWidth: 300),
                  padding: EdgeInsets.fromLTRB(
                    compact ? 8 : 20,
                    compact ? 16 : 12,
                    compact ? 8 : 20,
                    compact ? 10 : 11,
                  ),
                  decoration: BoxDecoration(
                    color: activeFill,
                    borderRadius: BorderRadius.circular(compact ? 18 : 24),
                    border: Border.all(color: activeBorder, width: isPlaying ? 2.4 : 1.4),
                    boxShadow: isPlaying
                        ? [
                            BoxShadow(
                              color: p.playingGlow.withValues(alpha: 0.32),
                              blurRadius: 14,
                              spreadRadius: 1,
                            ),
                          ]
                        : AtlasShadows.soft(p.isDark, tint: swatch.stroke),
                  ),
                  child: _buildBubbleText(vNum, text, swatch.text, compact: compact),
                ),
              ),
            ),
            // Ornate 8-point Islamic geometric star rosette badge (tap to inspect meaning & Gharib!)
            Positioned(
              top: -12,
              left: compact ? 6 : 12,
              child: Tooltip(
                message: 'اضغط لعرض المعنى والغريب',
                child: GestureDetector(
                  onTap: () {
                    final v = _verseMap[vNum];
                    if (v != null && widget.onInspectVerse != null) {
                      widget.onInspectVerse!(v, swatch);
                    }
                  },
                  child: AyahRosette(
                    label: toArabicDigits(vNum),
                    strokeColor: p.brandAccent,
                    fillColor: p.bgSurface,
                    textColor: p.brandAccent,
                    size: rosetteSize,
                  ),
                ),
              ),
            ),
            // Compact vector icon badge perched on corner inside 2/3-col forks
            if (showCueInsideCorner && slot.cueKind != null && widget.complexity != ComplexityLevel.advanced)
              Positioned(
                top: -12,
                right: compact ? 6 : 12,
                child: Tooltip(
                  message: slot.cueLabelAr ?? '',
                  child: AyahVisualCue(
                    kind: slot.cueKind!,
                    color: swatch.stroke,
                    backgroundColor: p.bgSurface,
                    size: compact
                        ? (widget.complexity == ComplexityLevel.simple ? 26 : 24)
                        : 28,
                  ),
                ),
              ),
            if (isPlaying)
              Positioned(
                bottom: -9,
                right: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: p.brandPrimary,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: p.playingGlow.withValues(alpha: 0.35),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _AudioWaveBars(color: Colors.white, paused: widget.isAudioPaused),
                      const SizedBox(width: 5),
                      Text(
                        widget.isAudioPaused ? 'متوقف' : 'يتلو',
                        style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSingleRowWithSideCue(TreeVerseSlot slot, ThematicSwatch swatch) {
    final p = widget.palette;
    final showSideCue = slot.cueKind != null && widget.complexity != ComplexityLevel.advanced;
    final showCaption = widget.complexity == ComplexityLevel.simple && slot.cueLabelAr != null;

    if (!showSideCue) {
      return _buildAyahBubble(slot, swatch, showCueInsideCorner: false);
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      textDirection: TextDirection.rtl,
      children: [
        Flexible(child: _buildAyahBubble(slot, swatch, showCueInsideCorner: false)),
        const SizedBox(width: 10),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Tooltip(
            message: slot.cueLabelAr ?? '',
            child: AyahVisualCue(
              kind: slot.cueKind!,
              color: swatch.stroke,
              backgroundColor: p.bgSurface,
              size: widget.complexity == ComplexityLevel.simple ? 40 : 34,
              caption: showCaption ? slot.cueLabelAr : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBranchAnchorStrip(TreeBranch branch, ThematicSwatch swatch) {
    final p = widget.palette;
    final range = widget.isWarsh ? branch.warshRange : branch.hafsRange;
    final firstText = _textFor(range.$1);
    final lastText = _textFor(range.$2);
    if (firstText.isEmpty || lastText.isEmpty) return const SizedBox.shrink();
    final startCue = sliceLeadingWords(firstText, 2);
    final endCue = sliceTrailingWords(lastText, 2);

    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: p.bgElevated.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.key_outlined, size: 12, color: swatch.stroke),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              'المفتاح: $startCue  •  الخاتمة: $endCue',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: p.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBranchRatingFooter(TreeBranch branch, ThematicSwatch swatch) {
    final p = widget.palette;
    final prog = widget.branchProgress[branch.branchId];
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
      width: double.infinity,
      decoration: BoxDecoration(
        color: p.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: swatch.stroke.withValues(alpha: 0.35), width: 1.1),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_masteryIcon(prog?.status), size: 14, color: swatch.stroke),
              const SizedBox(width: 5),
              Text(
                prog == null
                    ? 'قيّم هذا الفرع لجدولته بـ FSRS'
                    : '${masteryLabelAr(prog.status)} • الدقة ${toArabicDigits((prog.objectiveAccuracyAvg * 100).round())}%',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: p.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final rt in RecallRating.values)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2.5),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.onRateBranch!(branch, rt);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: switch (rt) {
                            RecallRating.again => p.swatch(ThematicColorKey.terracotta).fill,
                            RecallRating.hard => p.swatch(ThematicColorKey.amberOchre).fill,
                            RecallRating.good => p.swatch(ThematicColorKey.emeraldEarth).fill,
                            RecallRating.easy => p.swatch(ThematicColorKey.sageGarden).fill,
                          },
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: switch (rt) {
                              RecallRating.again => p.swatch(ThematicColorKey.terracotta).stroke,
                              RecallRating.hard => p.swatch(ThematicColorKey.amberOchre).stroke,
                              RecallRating.good => p.swatch(ThematicColorKey.emeraldEarth).stroke,
                              RecallRating.easy => p.swatch(ThematicColorKey.sageGarden).stroke,
                            }.withValues(alpha: 0.45),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          ratingLabelAr(rt),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: switch (rt) {
                              RecallRating.again => p.swatch(ThematicColorKey.terracotta).text,
                              RecallRating.hard => p.swatch(ThematicColorKey.amberOchre).text,
                              RecallRating.good => p.swatch(ThematicColorKey.emeraldEarth).text,
                              RecallRating.easy => p.swatch(ThematicColorKey.sageGarden).text,
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBlock(TreeBlock block, TreeBranch branch, int index) {
    final p = widget.palette;
    final swatch = p.swatch(branch.colorKey);

    return switch (block) {
      SingleBlock(:final slot) when !slot.appliesTo(widget.isWarsh) => const SizedBox.shrink(),
      SingleBlock(:final slot) => Column(
          children: [
            if (index > 0) _verticalStem(swatch.stroke, height: 10),
            Stack(
              alignment: Alignment.topCenter,
              children: [
                if (index > 0)
                  Container(
                    width: 2.2,
                    height: 14,
                    color: swatch.stroke.withValues(alpha: 0.72),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: _buildSingleRowWithSideCue(slot, swatch),
                ),
              ],
            ),
          ],
        ),
      ForkRowBlock(:final slots, :final stemHub) => Builder(
          builder: (_) {
            final activeSlots = slots.where((s) => s.appliesTo(widget.isWarsh)).toList();
            if (activeSlots.isEmpty) return const SizedBox.shrink();
            if (activeSlots.length == 1) {
              return Column(
                children: [
                  if (index > 0) _verticalStem(swatch.stroke, height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _buildSingleRowWithSideCue(activeSlots.first, swatch),
                  ),
                ],
              );
            }
            return Column(
              children: [
                if (index > 0) _verticalStem(swatch.stroke, height: 10),
                if (stemHub != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
                    decoration: BoxDecoration(
                      color: p.bgSurface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.brandAccent, width: 2),
                      boxShadow: p.isDark
                          ? null
                          : [
                              BoxShadow(
                                color: p.brandAccent.withValues(alpha: 0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                    ),
                    child: Text(
                      sliceLeadingWords(
                        _textFor(stemHub.resolvedNumber(widget.isWarsh)),
                        stemHub.leadingWords,
                      ),
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: _fontFamily,
                        fontSize: 21 * widget.fontScale,
                        height: 1.75,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                _forkCurves(
                  activeSlots.length,
                  swatch.stroke,
                  height: 22,
                  activeChildIndex: () {
                    final pv = widget.playingVerse;
                    if (pv == null) return null;
                    for (var si = 0; si < activeSlots.length; si++) {
                      if (activeSlots[si].resolvedNumber(widget.isWarsh) == pv) {
                        return activeSlots.length - 1 - si;
                      }
                    }
                    return null;
                  }(),
                ),
                Row(
                  textDirection: TextDirection.rtl,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < activeSlots.length; i++) ...[
                      if (i > 0) const SizedBox(width: 7),
                      Expanded(
                        child: Stack(
                          alignment: Alignment.topCenter,
                          children: [
                            Container(
                              width: 2.2,
                              height: 14,
                              color: swatch.stroke.withValues(alpha: 0.72),
                            ),
                            _buildAyahBubble(activeSlots[i], swatch, compact: true),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                if (index < branch.blocks.length - 1 || branch.branchId != widget.spec.branches.last.branchId)
                  _forkCurves(activeSlots.length, swatch.stroke, height: 18, inverted: true),
              ],
            );
          },
        ),
      ContrastColumnsBlock(
        :final labelAr,
        :final rightHeaderAr,
        :final rightColor,
        :final rightVerses,
        :final rightWarshVerses,
        :final leftHeaderAr,
        :final leftColor,
        :final leftVerses,
        :final leftWarshVerses,
      ) =>
        Builder(
          builder: (context) {
            final rSwatch = p.swatch(rightColor);
            final lSwatch = p.swatch(leftColor);
            final rList = widget.isWarsh ? rightWarshVerses : rightVerses;
            final lList = widget.isWarsh ? leftWarshVerses : leftVerses;

            AyahCueKind? contrastCue(int vNum) {
              if (widget.spec.surahNumber == 78) {
                return switch (vNum) {
                  21 => AyahCueKind.warningFlame,
                  26 => AyahCueKind.scalesJustice,
                  31 => AyahCueKind.gateParadise,
                  32 => AyahCueKind.grainSprout,
                  34 => AyahCueKind.cupPure,
                  36 => AyahCueKind.scalesJustice,
                  _ => null,
                };
              }
              if (widget.spec.surahNumber == 79) {
                if (!widget.isWarsh && vNum == 39) return AyahCueKind.warningFlame;
                if (widget.isWarsh && vNum == 38) return AyahCueKind.warningFlame;
                if (!widget.isWarsh && vNum == 41) return AyahCueKind.gateParadise;
                if (widget.isWarsh && vNum == 40) return AyahCueKind.gateParadise;
              }
              return null;
            }

            return Column(
              children: [
                _verticalStem(p.brandAccent, height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.bgSurface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.brandAccent, width: 1.5),
                  ),
                  child: Text(
                    '⇄ $labelAr',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.textPrimary),
                  ),
                ),
                _forkCurves(2, p.brandAccent, height: 22),
                Row(
                  textDirection: TextDirection.rtl,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
                            decoration: BoxDecoration(
                              color: rSwatch.stroke,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              rightHeaderAr,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                          for (final vn in rList) ...[
                            _verticalStem(rSwatch.stroke, height: 8),
                            _buildAyahBubble(TreeVerseSlot(verse: vn, cueKind: contrastCue(vn)), rSwatch, compact: true),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
                            decoration: BoxDecoration(
                              color: lSwatch.stroke,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              leftHeaderAr,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                          for (final vn in lList) ...[
                            _verticalStem(lSwatch.stroke, height: 8),
                            _buildAyahBubble(TreeVerseSlot(verse: vn, cueKind: contrastCue(vn)), lSwatch, compact: true),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Column(
      children: [
        // Slim central thesis ribbon (NO duplicate Surah title card — tree owns the viewport!)
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: p.brandAccent.withValues(alpha: 0.7), width: 1.3),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Transform.rotate(
                angle: 0.785398,
                child: Container(width: 6, height: 6, color: p.brandAccent),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  widget.spec.centralThemeAr,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.textSecondary),
                ),
              ),
              const SizedBox(width: 8),
              Transform.rotate(
                angle: 0.785398,
                child: Container(width: 6, height: 6, color: p.brandAccent),
              ),
            ],
          ),
        ),
        if (widget.spec.isDraftStructural)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 16, right: 16),
            child: Text(
              'مخطط هيكلي ميسّر للحفظ (مقاصد عامة) — قيد المراجعة التفسيرية التفصيلية',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: p.textMuted),
            ),
          ),
        Builder(
          builder: (_) {
            final total = widget.spec.branches.length;
            final done = widget.branchProgress.values.where((pr) =>
                pr.status == MasteryStatus.memorizedSelfAssessed ||
                pr.status == MasteryStatus.recentlyRevised ||
                pr.status == MasteryStatus.stronglyRetained).length;
            if (done <= 0 || done >= total) return const SizedBox.shrink();
            final left = total - done;
            final msg = done * 2 >= total
                ? 'أحسنت! تجاوزت نصف السورة • بقي ${toArabicDigits(left)} ${left == 1 ? "فرع" : "فروع"} فقط'
                : 'تقدّمك جميل: ${toArabicDigits(done)} من ${toArabicDigits(total)} فروع مكتملة';
            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                msg,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: p.brandPrimary),
              ),
            );
          },
        ),

        // Flowing Branching Tree Sections
        for (var i = 0; i < widget.spec.branches.length; i++) ...[
          Builder(
            builder: (context) {
              final branch = widget.spec.branches[i];
              final swatch = p.swatch(branch.colorKey);
              final isClosed = _collapsed.contains(branch.branchId);
              final isFocused = widget.focusBranchId == branch.branchId;
              final range = widget.isWarsh ? branch.warshRange : branch.hafsRange;
              final prog = widget.branchProgress[branch.branchId];

              return Column(
                key: _keyForBranch(branch.branchId),
                children: [
                  _verticalStem(swatch.stroke, height: 14),
                  if (branch.transitionFromPrevAr != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.bgSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: swatch.stroke, width: 1.1),
                      ),
                      child: Text(
                        '↓ ${branch.transitionFromPrevAr}',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: swatch.text),
                      ),
                    ),
                    _verticalStem(swatch.stroke, height: 8),
                  ],
                  // Collapsible Branch Header Pill WITH Mastery Ring + Play Branch Button!
                  FractionallySizedBox(
                    widthFactor: 0.94,
                    child: Container(
                      decoration: isFocused
                          ? BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: [
                                BoxShadow(
                                  color: p.brandAccent.withValues(alpha: 0.5),
                                  blurRadius: 10,
                                  spreadRadius: 1,
                                ),
                              ],
                            )
                          : null,
                      child: Material(
                        color: swatch.stroke,
                        borderRadius: BorderRadius.circular(999),
                        elevation: p.isDark ? 0 : 1.5,
                        shadowColor: swatch.stroke.withValues(alpha: 0.25),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => setState(() {
                            if (isClosed) {
                              _collapsed.remove(branch.branchId);
                            } else {
                              _collapsed.add(branch.branchId);
                            }
                          }),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            child: Row(
                              textDirection: TextDirection.rtl,
                              children: [
                                AyahVisualCue(
                                  kind: branch.headerCue,
                                  color: Colors.white,
                                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                                  size: 26,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          '${toArabicDigits(i + 1)}. ${branch.titleAr}',
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.2),
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                        child: Directionality(
                                          textDirection: TextDirection.ltr,
                                          child: Text(
                                            '${toArabicDigits(range.$1)}–${toArabicDigits(range.$2)}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Mastery ring indicator
                                Tooltip(
                                  message: masteryLabelAr(prog?.status ?? MasteryStatus.notStarted),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: Icon(
                                      _masteryIcon(prog?.status),
                                      color: prog == null
                                          ? Colors.white.withValues(alpha: 0.55)
                                          : Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ),
                                // Direct Play Branch audio button right inside the header!
                                InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => widget.onPlayBranch(branch),
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.22),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 18),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                Icon(
                                  isClosed ? Icons.chevron_left : Icons.keyboard_arrow_down,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 260),
                    curve: AtlasMotion.easeOut,
                    alignment: Alignment.topCenter,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 220),
                      opacity: isClosed ? 0.0 : 1.0,
                      child: isClosed
                          ? const SizedBox.shrink()
                          : Column(
                              children: [
                                if (widget.onStartGuidedBranch != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(999),
                                      onTap: () => widget.onStartGuidedBranch!(i),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: p.bgSurface,
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(color: swatch.stroke.withValues(alpha: 0.65), width: 1.2),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.menu_book_rounded, size: 15, color: swatch.stroke),
                                            const SizedBox(width: 6),
                                            Text(
                                              'جلسة حفظ موجّهة (٤ خطوات)',
                                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: swatch.text),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                if (widget.complexity != ComplexityLevel.advanced)
                                  FractionallySizedBox(
                                    widthFactor: 0.92,
                                    child: Center(child: _buildBranchAnchorStrip(branch, swatch)),
                                  ),
                                const SizedBox(height: 8),
                                for (var bi = 0; bi < branch.blocks.length; bi++)
                                  _buildBlock(branch.blocks[bi], branch, bi),
                                if (widget.onRateBranch != null)
                                  FractionallySizedBox(
                                    widthFactor: 0.94,
                                    child: _buildBranchRatingFooter(branch, swatch),
                                  ),
                              ],
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}
