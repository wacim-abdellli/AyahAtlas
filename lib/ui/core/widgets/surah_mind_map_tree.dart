import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/services/word_timing_service.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../design_system/atlas_motion_widgets.dart';
import '../design_system/atlas_tokens.dart';
import '../theme.dart';
import 'ayah_rosette.dart';
import 'ayah_sub_tree_sheet.dart';
import 'ayah_visual_cue.dart';
import 'muqattaat_hub_badge.dart';
import 'word_sync_text.dart';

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
    return RepaintBoundary(
      child: SizedBox(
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
        // Delicate manuscript anchor dot where each Bezier curve meets the ayah card
        canvas.drawCircle(
          Offset(branchX, endY - 1.5),
          2.6,
          Paint()..color = color.withValues(alpha: 0.90),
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

sealed class _TreeListItem {
  const _TreeListItem();
}

class _ThesisHeaderItem extends _TreeListItem {
  const _ThesisHeaderItem();
}

class _BranchHeaderItem extends _TreeListItem {
  const _BranchHeaderItem({required this.branchIndex, required this.branch});
  final int branchIndex;
  final TreeBranch branch;
}

class _TreeBlockItem extends _TreeListItem {
  const _TreeBlockItem({
    required this.branchIndex,
    required this.blockIndex,
    required this.branch,
    required this.block,
  });
  final int branchIndex;
  final int blockIndex;
  final TreeBranch branch;
  final TreeBlock block;
}

class _BranchFooterItem extends _TreeListItem {
  const _BranchFooterItem({required this.branchIndex, required this.branch});
  final int branchIndex;
  final TreeBranch branch;
}

class _SurahFinalExamItem extends _TreeListItem {
  const _SurahFinalExamItem();
}

class SurahMindMapTree extends StatefulWidget {
  const SurahMindMapTree({
    super.key,
    required this.spec,
    required this.verses,
    this.isWarsh = false,
    this.riwaya,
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
    this.activeWordListenable,
    this.activeWordSyncListenable,
    this.revealedClozeWords = const {},
    this.onRevealClozeWord,
    this.onInspectVerse,
    this.onStartGuidedBranch,
    this.onStartSurahExam,
    this.onPreviousSurah,
    this.onNextSurah,
    this.previousSurahName,
    this.nextSurahName,
    this.branchProgress = const {},
    this.onRateBranch,
    this.focusBranchId,
    this.jumpBranchId,
    this.jumpVerseNumber,
    this.jumpNonce = 0,
    this.scrollController,
    this.padding = const EdgeInsets.fromLTRB(10, 8, 10, 28),
    this.virtualized = true,
    this.highlightedVerse,
    this.onVisibleVerseChanged,
    this.activeCategoryFilter,
    this.memorizeMode = false,
    this.showStoryIcons = true,
    this.bookmarkedVerses = const {},
  });

  final SurahTreeSpec spec;
  final List<CanonicalVerse> verses;
  final bool isWarsh;
  final QuranRiwaya? riwaya;
  final AtlasPalette palette;
  final ComplexityLevel complexity;
  final TreeHideMode hideMode;
  final double fontScale;
  final int? playingVerse;
  final bool isAudioPaused;
  final ValueListenable<int?>? activeWordListenable;
  final ValueListenable<WordSyncState?>? activeWordSyncListenable;
  final Set<int> revealedVerses;
  final Map<int, Set<int>> revealedClozeWords;
  final Map<String, SectionProgress> branchProgress;
  final void Function(int verseNum) onPlayVerse;
  final void Function(TreeBranch branch) onPlayBranch;
  final void Function(int verseNum) onPeekVerse;
  final void Function(int verseNum, int blankIndex)? onRevealClozeWord;
  final void Function(CanonicalVerse verse, ThematicSwatch swatch)? onInspectVerse;
  final void Function(int branchIndex)? onStartGuidedBranch;
  final VoidCallback? onStartSurahExam;
  final VoidCallback? onPreviousSurah;
  final VoidCallback? onNextSurah;
  final String? previousSurahName;
  final String? nextSurahName;
  final void Function(TreeBranch branch, RecallRating rating)? onRateBranch;
  final String? focusBranchId;
  final String? jumpBranchId;
  final int? jumpVerseNumber;
  final int jumpNonce;
  final ScrollController? scrollController;
  final EdgeInsetsGeometry padding;
  final bool virtualized;
  final int? highlightedVerse;
  final void Function(int verseNumber, String branchId)? onVisibleVerseChanged;
  final AyahCategory? activeCategoryFilter;
  final bool memorizeMode;

  /// Displays colorful 3D storybook illustrations beside every ayah across all
  /// complexity levels (toggleable directly from the study toolbar).
  final bool showStoryIcons;

  /// Verse numbers currently saved/bookmarked in the active edition.
  final Set<int> bookmarkedVerses;

  @override
  State<SurahMindMapTree> createState() => _SurahMindMapTreeState();
}

class _SurahMindMapTreeState extends State<SurahMindMapTree> {
  final Set<String> _collapsed = {};
  final Set<String> _expandedRatings = {};
  final Map<int, GlobalKey> _verseKeys = {};
  final Map<String, GlobalKey> _branchKeys = {};

  ScrollController? _internalController;
  ScrollController get _scrollCtrl => widget.scrollController ?? (_internalController ??= ScrollController());

  // Cached lookup maps — eliminates repeated O(N) rebuilds during build()!
  List<CanonicalVerse>? _lastVersesRef;
  int _lastVersesLen = -1;
  Map<int, CanonicalVerse> _verseMap = const {};

  List<_TreeListItem> _items = const [];
  Map<String, int> _branchItemIndex = const {};
  Map<int, int> _verseItemIndex = const {};
  Map<int, String> _verseBranchId = const {};
  bool _itemsDirty = true;

  GlobalKey _keyForVerse(int verseNum) =>
      _verseKeys.putIfAbsent(verseNum, () => GlobalKey());

  GlobalKey _keyForBranch(String branchId) =>
      _branchKeys.putIfAbsent(branchId, () => GlobalKey());

  Color _onStroke(Color stroke) =>
      stroke.computeLuminance() > 0.45 ? const Color(0xFF1A140F) : Colors.white;

  void _syncVerseMap() {
    if (identical(_lastVersesRef, widget.verses) && _lastVersesLen == widget.verses.length) return;
    _lastVersesRef = widget.verses;
    _lastVersesLen = widget.verses.length;
    _verseMap = {for (final v in widget.verses) v.verseNumber: v};
  }

  void _rebuildItemsIfNeeded() {
    if (!_itemsDirty) return;
    _itemsDirty = false;
    final list = <_TreeListItem>[const _ThesisHeaderItem()];
    final bIdx = <String, int>{};
    final vIdx = <int, int>{};
    final vBranch = <int, String>{};
    final isWarsh = widget.isWarsh;

    for (var i = 0; i < widget.spec.branches.length; i++) {
      final branch = widget.spec.branches[i];
      bIdx[branch.branchId] = list.length;
      list.add(_BranchHeaderItem(branchIndex: i, branch: branch));

      final r = isWarsh ? branch.warshRange : branch.hafsRange;
      for (var vn = r.$1; vn <= r.$2; vn++) {
        vBranch[vn] = branch.branchId;
      }

      if (!_collapsed.contains(branch.branchId)) {
        for (var bi = 0; bi < branch.blocks.length; bi++) {
          final blk = branch.blocks[bi];
          final itemPos = list.length;
          switch (blk) {
            case SingleBlock(:final slot):
              if (slot.appliesTo(isWarsh)) {
                vIdx[slot.resolvedNumber(isWarsh)] = itemPos;
              }
            case ForkRowBlock(:final slots, :final leadSlot):
              if (leadSlot != null && leadSlot.appliesTo(isWarsh)) {
                vIdx[leadSlot.resolvedNumber(isWarsh)] = itemPos;
              }
              for (final sl in slots) {
                if (sl.appliesTo(isWarsh)) {
                  vIdx[sl.resolvedNumber(isWarsh)] = itemPos;
                }
              }
            case ContrastColumnsBlock(
                :final rightVerses,
                :final rightWarshVerses,
                :final leftVerses,
                :final leftWarshVerses,
                :final splitVerse,
                :final splitWarshVerse,
              ):
              if (splitVerse != null) {
                vIdx[isWarsh ? (splitWarshVerse ?? splitVerse) : splitVerse] = itemPos;
              }
              final all = isWarsh
                  ? [...rightWarshVerses, ...leftWarshVerses]
                  : [...rightVerses, ...leftVerses];
              for (final vn in all) {
                vIdx[vn] = itemPos;
              }
          }
          list.add(_TreeBlockItem(branchIndex: i, blockIndex: bi, branch: branch, block: blk));
        }
      }
    }

    if (widget.onStartSurahExam != null ||
        widget.onPreviousSurah != null ||
        widget.onNextSurah != null) {
      list.add(const _SurahFinalExamItem());
    }

    _items = list;
    _branchItemIndex = bIdx;
    _verseItemIndex = vIdx;
    _verseBranchId = vBranch;
  }

  double _estimateSlotHeight(TreeVerseSlot sl, {required bool compact}) {
    final wc = _wordCountForSlot(sl);
    final lines = compact ? (wc / 3.2).ceil().clamp(1, 10) : (wc / 6.0).ceil().clamp(1, 8);
    return (compact ? 42.0 : 38.0) + (lines * (compact ? 25.0 : 32.0));
  }

  double _estimateItemHeight(_TreeListItem item) {
    final scale = widget.fontScale.clamp(0.85, 1.4);
    return switch (item) {
      _ThesisHeaderItem() => 68.0,
      _BranchHeaderItem() => 148.0,
      _BranchFooterItem() => 78.0,
      _SurahFinalExamItem() => 190.0,
      _TreeBlockItem(:final block) => switch (block) {
          SingleBlock(:final slot) => (_estimateSlotHeight(slot, compact: false) + 22.0) * scale,
          ForkRowBlock(:final slots, :final leadSlot) => () {
              final h = (leadSlot != null ? _estimateSlotHeight(leadSlot, compact: false) + 42.0 : 28.0) +
                  slots.fold<double>(0.0, (acc, s) => acc + _estimateSlotHeight(s, compact: slots.length > 1) * 0.55) +
                  44.0;
              return h.clamp(120.0, 720.0) * scale;
            }(),
          ContrastColumnsBlock(:final rightVerses, :final leftVerses, :final splitVerse) => splitVerse != null
              ? 184.0 * scale
              : (96.0 + (math.max(rightVerses.length, leftVerses.length) * 96.0)) * scale,
        },
    };
  }

  double _estimateOffsetForIndex(int targetIndex) {
    var sum = 0.0;
    final clamped = targetIndex.clamp(0, _items.length);
    for (var i = 0; i < clamped; i++) {
      sum += _estimateItemHeight(_items[i]);
    }
    return sum;
  }

  /// Smoothly animates `_scrollCtrl` to reveal `exactKey` at `alignment` without
  /// abrupt snapping or micro-jitter. Falls back to estimated jump only when
  /// the target card is far outside the pre-mounted cache window.
  void _jumpToItemIndex(
    int targetIndex, {
    GlobalKey? exactKey,
    double alignment = 0.14,
    int attemptsLeft = 3,
    bool smoothAutoFollow = false,
  }) {
    if (!_scrollCtrl.hasClients) return;
    final exactCtx = exactKey?.currentContext;
    if (exactCtx != null && exactCtx.mounted) {
      if (smoothAutoFollow) {
        final ro = exactCtx.findRenderObject();
        if (ro is RenderBox && ro.hasSize && ro.attached) {
          final mq = MediaQuery.maybeOf(context);
          final vh = mq?.size.height ?? 800.0;
          final currentTop = ro.localToGlobal(Offset.zero).dy;
          final desiredTop = (vh * alignment) - (ro.size.height * 0.5);
          final delta = currentTop - desiredTop;
          if (delta.abs() < 18.0) return;
          final target = (_scrollCtrl.offset + delta)
              .clamp(0.0, _scrollCtrl.position.maxScrollExtent);
          _scrollCtrl.animateTo(
            target,
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeInOutCubic,
          );
          return;
        }
      }
      Scrollable.ensureVisible(
        exactCtx,
        alignment: alignment,
        duration: smoothAutoFollow ? const Duration(milliseconds: 520) : AtlasMotion.normal,
        curve: smoothAutoFollow ? Curves.easeInOutCubic : AtlasMotion.easeOut,
      );
      return;
    }
    final est = _estimateOffsetForIndex(targetIndex);
    final maxExtent = _scrollCtrl.position.maxScrollExtent;
    _scrollCtrl.jumpTo((est - 80).clamp(0.0, maxExtent));
    if (attemptsLeft > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _jumpToItemIndex(
          targetIndex,
          exactKey: exactKey,
          alignment: alignment,
          attemptsLeft: attemptsLeft - 1,
          smoothAutoFollow: smoothAutoFollow,
        );
      });
    }
  }

  void _scrollToBranch(String branchId) {
    if (_collapsed.remove(branchId)) {
      _itemsDirty = true;
      setState(() {});
    }
    _rebuildItemsIfNeeded();
    final idx = _branchItemIndex[branchId];
    if (idx == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _jumpToItemIndex(idx, exactKey: _branchKeys[branchId], alignment: 0.06);
    });
  }

  /// Returns true ONLY when the verse card is comfortably inside the middle
  /// reading band of the screen (clear of both the top study header and the
  /// bottom navigation bar). If the card is offscreen or drifting near either
  /// edge, auto-follow smoothly centers it at `alignment: 0.44`.
  bool _isVerseComfortablyVisible(int verseNum) {
    final ctx = _verseKeys[verseNum]?.currentContext;
    if (ctx == null || !ctx.mounted) return false;
    final ro = ctx.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize || !ro.attached) return false;
    final mq = MediaQuery.maybeOf(context);
    final vh = mq?.size.height ?? 800.0;
    final top = ro.localToGlobal(Offset.zero).dy;
    final bottom = top + ro.size.height;
    return top >= vh * 0.22 && bottom <= vh * 0.68;
  }

  void _scrollToVerse(int verseNum, {double alignment = 0.3, bool onlyIfOffscreen = false}) {
    if (onlyIfOffscreen && _isVerseComfortablyVisible(verseNum)) return;
    final bId = _verseBranchId[verseNum];
    if (bId != null && _collapsed.remove(bId)) {
      _itemsDirty = true;
      setState(() {});
    }
    _rebuildItemsIfNeeded();
    final idx = _verseItemIndex[verseNum];
    if (idx == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (onlyIfOffscreen && _isVerseComfortablyVisible(verseNum)) return;
      _jumpToItemIndex(
        idx,
        exactKey: _verseKeys[verseNum],
        alignment: alignment,
        smoothAutoFollow: onlyIfOffscreen,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.focusBranchId != null) {
      _collapsed.remove(widget.focusBranchId);
    }
    _syncVerseMap();
    _rebuildItemsIfNeeded();
  }

  @override
  void didUpdateWidget(covariant SurahMindMapTree oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncVerseMap();
    if (widget.spec.surahNumber != oldWidget.spec.surahNumber) {
      _verseKeys.clear();
      _branchKeys.clear();
      _itemsDirty = true;
    }
    if (!identical(widget.spec, oldWidget.spec) ||
        widget.isWarsh != oldWidget.isWarsh ||
        (widget.onRateBranch != null) != (oldWidget.onRateBranch != null)) {
      _itemsDirty = true;
    }
    if (widget.focusBranchId != null && widget.focusBranchId != oldWidget.focusBranchId) {
      if (_collapsed.remove(widget.focusBranchId)) _itemsDirty = true;
    }
    if (widget.jumpNonce != oldWidget.jumpNonce) {
      if (widget.jumpVerseNumber != null) {
        _scrollToVerse(widget.jumpVerseNumber!, alignment: 0.25);
      } else if (widget.jumpBranchId != null) {
        _scrollToBranch(widget.jumpBranchId!);
      }
    }
    if (widget.playingVerse != null && widget.playingVerse != oldWidget.playingVerse) {
      _scrollToVerse(widget.playingVerse!, alignment: 0.44, onlyIfOffscreen: true);
    }
  }

  @override
  void dispose() {
    _internalController?.dispose();
    super.dispose();
  }

  String get _fontFamily =>
      widget.riwaya != null ? widget.riwaya!.fontFamily : (widget.isWarsh ? 'KFGQPCWarsh' : 'KFGQPCHafs');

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

  Widget _buildClauseStackBubble(
    TreeVerseSlot slot,
    CanonicalVerse rawVerse,
    ThematicSwatch swatch, {
    required bool compact,
  }) {
    final p = widget.palette;
    final vNum = rawVerse.verseNumber;
    final full = rawVerse.textUthmani;
    final isPlaying = widget.playingVerse == vNum;
    final isHidden = widget.hideMode != TreeHideMode.full && !widget.revealedVerses.contains(vNum);
    final activeBorder = isPlaying ? p.playingGlow : swatch.stroke;

    final activeClauses = slot.clausesFor(widget.isWarsh);

    Widget buildClauseNode(int ci, {required bool isCompact}) {
      final cl = activeClauses[ci];
      final sliceRaw = sliceWordRange(full, cl.startWord, cl.endWord);
      final cleanSlice = stripTrailingMarkerForDisplay(sliceRaw).trim();
      final kindAccent = _connectorAccent(cl.linkKind, swatch);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => isHidden ? widget.onPeekVerse(vNum) : widget.onPlayVerse(vNum),
              onLongPress: () => widget.onInspectVerse?.call(rawVerse, swatch),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(isCompact ? 7 : 12, ci == 0 ? 15 : 10, isCompact ? 7 : 12, 9),
                decoration: BoxDecoration(
                  color: isPlaying ? p.swatch(ThematicColorKey.slateTeal).fill : swatch.fill,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: activeBorder,
                    width: isPlaying ? 2.0 : 1.25,
                  ),
                  boxShadow: AtlasShadows.soft(p.isDark, tint: swatch.stroke),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (cl.cueLabelAr != null && cl.cueLabelAr!.isNotEmpty) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 5),
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: p.bgSurface.withValues(alpha: p.isDark ? 0.85 : 0.94),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: kindAccent.withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (cl.linkKind != null) ...[
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: kindAccent,
                                ),
                              ),
                              const SizedBox(width: 4),
                            ],
                            Flexible(
                              child: Text(
                                cl.cueLabelAr!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 9.2,
                                  fontWeight: FontWeight.w800,
                                  color: cl.linkKind != null ? kindAccent : swatch.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    _buildBubbleText(
                      vNum,
                      cleanSlice,
                      swatch.text,
                      compact: isCompact,
                      isPlaying: isPlaying,
                      wordOffset: spokenWordOffset(full, cl.startWord),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (cl.cueKind != null && widget.showStoryIcons)
            Positioned(
              top: -15,
              right: isCompact ? 4 : 10,
              child: Tooltip(
                message: cl.cueLabelAr ?? '',
                child: AyahVisualCue(
                  kind: cl.cueKind!,
                  color: swatch.stroke,
                  backgroundColor: p.bgSurface,
                  stickerMode: true,
                  size: isCompact ? 30 : 34,
                ),
              ),
            ),
          if (ci == 0)
            Positioned(
              top: -11,
              left: isCompact ? 6 : 10,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => widget.onInspectVerse?.call(rawVerse, swatch),
                    child: AyahRosette(
                      label: formatNum(vNum),
                      strokeColor: p.brandAccent,
                      fillColor: p.bgSurface,
                      textColor: p.brandAccent,
                      size: isCompact ? 23 : 26,
                    ),
                  ),
                  if (widget.bookmarkedVerses.contains(vNum)) ...[
                    const SizedBox(width: 3),
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: p.brandPrimary,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.bgSurface, width: 1.5),
                      ),
                      child: Icon(Icons.bookmark_rounded, size: 12, color: p.brandPrimaryText),
                    ),
                  ],
                ],
              ),
            ),
        ],
      );
    }

    // Group clauses into crisp 2-column branching rows (never a dull mini-list!)
    final pairRows = <List<int>>[];
    if (compact || activeClauses.length <= 1) {
      for (var ci = 0; ci < activeClauses.length; ci++) {
        pairRows.add([ci]);
      }
    } else {
      for (var ci = 0; ci < activeClauses.length; ci += 2) {
        if (ci + 1 < activeClauses.length) {
          pairRows.add([ci, ci + 1]);
        } else {
          pairRows.add([ci]);
        }
      }
    }

    return Padding(
      key: _keyForVerse(vNum),
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        children: [
          // V10 Long-Ayah Header Bar with 1-tap full-screen "شجرة الآية" Focus Sheet
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: swatch.stroke.withValues(alpha: 0.55)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.account_tree_outlined, size: 13.5, color: swatch.stroke),
                const SizedBox(width: 5),
                Text(
                  'آية ${formatNum(vNum)} • ${formatNum(activeClauses.length)} مقاطع',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: p.textSecondary),
                ),
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => showAyahSubTreeSheet(
                    context: context,
                    spec: widget.spec,
                    verse: rawVerse,
                    clauses: activeClauses,
                    fontFamily: _fontFamily,
                    palette: p,
                    swatch: swatch,
                    onPlayVerse: () => widget.onPlayVerse(vNum),
                    onOpenTafsir: widget.onInspectVerse != null
                        ? () => widget.onInspectVerse!(rawVerse, swatch)
                        : null,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: p.brandPrimary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'شجرة الآية',
                      style: TextStyle(
                        fontSize: 9.8,
                        fontWeight: FontWeight.w800,
                        color: p.brandPrimaryText,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (var ri = 0; ri < pairRows.length; ri++) ...[
            if (ri > 0) ...[
              if ((activeClauses[pairRows[ri].first].edgeFromPrevAr ?? '').trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: _buildRelationPill(
                    activeClauses[pairRows[ri].first].edgeFromPrevAr!,
                    _connectorAccent(activeClauses[pairRows[ri].first].linkKind, swatch),
                    p.bgSurface,
                    _connectorAccent(activeClauses[pairRows[ri].first].linkKind, swatch),
                    linkKind: activeClauses[pairRows[ri].first].linkKind,
                  ),
                ),
              pairRows[ri].length == 2
                  ? _forkCurves(2, swatch.stroke, height: 18)
                  : _verticalStem(swatch.stroke, height: 10),
            ],
            if (pairRows[ri].length == 1)
              buildClauseNode(pairRows[ri].first, isCompact: compact)
            else
              Row(
                textDirection: TextDirection.rtl,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: buildClauseNode(pairRows[ri][0], isCompact: true)),
                  const SizedBox(width: 7),
                  Expanded(child: buildClauseNode(pairRows[ri][1], isCompact: true)),
                ],
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildBubbleText(
    int verseNum,
    String text,
    Color textColor, {
    required bool compact,
    bool isPlaying = false,
    int wordOffset = 0,
  }) {
    final p = widget.palette;
    final revealed = widget.revealedVerses.contains(verseNum);
    final baseSize = ((compact ? 15.0 : 20.5) + (isPlaying ? (compact ? 1.8 : 2.2) : 0.0)) * widget.fontScale;

    if (widget.hideMode == TreeHideMode.full || revealed) {
      final syncListenable = widget.activeWordSyncListenable;
      if (isPlaying && syncListenable != null) {
        return ValueListenableBuilder<WordSyncState?>(
          valueListenable: syncListenable,
          builder: (_, sync, _) {
            if (sync == null) {
              return Text(
                text,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: _fontFamily,
                  fontSize: baseSize,
                  height: 1.9,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              );
            }
            return WordSyncText(
              text: text,
              sync: sync,
              palette: p,
              fontFamily: _fontFamily,
              fontSize: baseSize,
              textColor: textColor,
              fontWeight: FontWeight.w600,
              wordOffset: wordOffset,
              compact: compact,
            );
          },
        );
      }
      return Text(
        text,
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: _fontFamily,
          fontSize: baseSize,
          height: 1.9,
          fontWeight: isPlaying ? FontWeight.w600 : FontWeight.w400,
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
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: p.bgSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: p.brandAccent.withValues(alpha: 0.7), width: 1.2),
                  ),
                  child: Text(
                    '؟',
                    style: TextStyle(
                      fontSize: compact ? 10.5 : 12.0,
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

  int _wordCountForSlot(TreeVerseSlot slot) {
    if (slot.clausesFor(widget.isWarsh).isNotEmpty) return 99;
    final vNum = slot.resolvedNumber(widget.isWarsh);
    final text = _textFor(vNum, skipLeading: slot.skipLeadingWords).trim();
    if (text.isEmpty) return 0;
    return text.split(RegExp(r'\s+')).length;
  }

  /// Splits sibling fork slots into a crisp semantic 2-column mind-map layout
  /// on 360dp phones (only truly massive >24-word unsplit ayahs stay full-width!).
  List<List<TreeVerseSlot>> _chunkForkSlots(List<TreeVerseSlot> slots, {required bool hasStemHub}) {
    if (hasStemHub || slots.length <= 1) return [slots];
    final counts = [for (final s in slots) _wordCountForSlot(s)];
    final maxWords = counts.reduce(math.max);
    if (maxWords <= 6) return [slots];

    final rows = <List<TreeVerseSlot>>[];
    var i = 0;
    while (i < slots.length) {
      final w = counts[i];
      if (w > 24) {
        rows.add([slots[i]]);
        i += 1;
      } else if (i + 1 < slots.length && counts[i + 1] <= 24) {
        rows.add([slots[i], slots[i + 1]]);
        i += 2;
      } else {
        rows.add([slots[i]]);
        i += 1;
      }
    }
    return rows;
  }

  Widget _buildAyahBubble(
    TreeVerseSlot slot,
    ThematicSwatch swatch, {
    bool compact = false,
    bool showCueInsideCorner = true,
    bool includeTopPadding = true,
  }) {
    final p = widget.palette;
    final vNum = slot.resolvedNumber(widget.isWarsh);
    final effectiveSwatch = slot.category != null ? p.swatch(slot.category!.colorKey) : swatch;
    final rawVerse = _verseMap[vNum];
    if (slot.clausesFor(widget.isWarsh).isNotEmpty && rawVerse != null) {
      return _buildClauseStackBubble(slot, rawVerse, effectiveSwatch, compact: compact);
    }
    final text = _textFor(vNum, skipLeading: slot.skipLeadingWords);
    final isPlaying = widget.playingVerse == vNum;
    final isHighlighted = widget.highlightedVerse == vNum;
    final isHidden = widget.hideMode != TreeHideMode.full && !widget.revealedVerses.contains(vNum);
    final filter = widget.activeCategoryFilter;
    final dimmed = filter != null && slot.category != filter;
    final activeFill = isPlaying ? p.swatch(ThematicColorKey.slateTeal).fill : effectiveSwatch.fill;
    final activeBorder = isPlaying
        ? p.playingGlow
        : (isHighlighted ? p.brandAccent : effectiveSwatch.stroke);
    final rosetteSize = compact ? 24.0 : 28.0;
    final showNidaRibbon = slot.nidaKind != null || slot.refrainGroup != null;

    final bubble = Padding(
      key: _keyForVerse(vNum),
      padding: EdgeInsets.only(top: includeTopPadding ? (showNidaRibbon ? 6 : (showCueInsideCorner && slot.cueKind != null && widget.showStoryIcons ? 22 : 14)) : 0),
      child: AnimatedOpacity(
        duration: AtlasMotion.fast,
        opacity: dimmed ? 0.25 : 1.0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showNidaRibbon)
              Container(
                margin: const EdgeInsets.only(bottom: 22),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                decoration: BoxDecoration(
                  color: p.swatch(ThematicColorKey.deepGold).fill,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.brandAccent, width: 1.1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (slot.nidaKind != null && widget.showStoryIcons) ...[
                      AyahVisualCue(
                        kind: AyahCueKind.nidaCallBanner,
                        color: p.brandAccent,
                        backgroundColor: Colors.transparent,
                        size: 16,
                        stickerMode: true,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Flexible(
                      child: Text(
                        slot.nidaKind != null
                            ? (slot.refrainIndex != null && slot.refrainTotal != null
                                ? '${slot.nidaKind!.labelAr} • ${formatNum(slot.refrainIndex!)}/${formatNum(slot.refrainTotal!)}'
                                : slot.nidaKind!.labelAr)
                            : 'تكرار ${formatNum(slot.refrainIndex ?? 1)}/${formatNum(slot.refrainTotal ?? 1)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: p.swatch(ThematicColorKey.deepGold).text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // Zero Transform.scale on text so every Arabic glyph & diacritic renders
            // at exact native pixel density (0% bilinear blur!).
            Stack(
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
                          widget.onInspectVerse!(v, effectiveSwatch);
                        }
                      },
                      child: AnimatedContainer(
                        duration: AtlasMotion.normal,
                        curve: AtlasMotion.easeOut,
                        width: compact ? double.infinity : null,
                        constraints: compact
                            ? null
                            : const BoxConstraints(minWidth: 168, maxWidth: 332),
                        padding: EdgeInsets.fromLTRB(
                          compact ? 8 : 18,
                          compact ? 20 : (showCueInsideCorner && slot.cueKind != null && widget.showStoryIcons ? 22 : 16),
                          compact ? 8 : 18,
                          compact ? 10 : 12,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color.alphaBlend(
                                (p.isDark ? Colors.white : Colors.white).withValues(alpha: p.isDark ? 0.045 : 0.62),
                                activeFill,
                              ),
                              activeFill,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(compact ? 18 : 22),
                          border: Border.all(color: activeBorder, width: isPlaying ? 2.4 : 1.35),
                          boxShadow: isPlaying
                              ? [
                                  BoxShadow(
                                    color: p.playingGlow.withValues(alpha: 0.34),
                                    blurRadius: 16,
                                    spreadRadius: 1.5,
                                  ),
                                ]
                              : AtlasShadows.soft(p.isDark, tint: effectiveSwatch.stroke),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildBubbleText(
                              vNum,
                              text,
                              effectiveSwatch.text,
                              compact: compact,
                              isPlaying: isPlaying,
                              wordOffset: spokenWordOffset(
                                rawVerse?.textUthmani ?? '',
                                slot.skipLeadingWords,
                              ),
                            ),
                            if (isPlaying)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                                    decoration: BoxDecoration(
                                      color: p.brandPrimary,
                                      borderRadius: BorderRadius.circular(999),
                                      boxShadow: [
                                        BoxShadow(
                                          color: p.playingGlow.withValues(alpha: 0.28),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _AudioWaveBars(color: p.brandPrimaryText, paused: widget.isAudioPaused),
                                        const SizedBox(width: 5),
                                        Text(
                                          widget.isAudioPaused ? 'متوقف' : 'يتلو',
                                          style: TextStyle(
                                            fontSize: 9,
                                            color: p.brandPrimaryText,
                                            fontWeight: FontWeight.w700,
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
                    ),
                  ),
                  Positioned(
                    top: -12,
                    left: compact ? 6 : 12,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Tooltip(
                          message: 'اضغط لعرض التفسير والإشارة',
                          child: GestureDetector(
                            onTap: () {
                              final v = _verseMap[vNum];
                              if (v != null && widget.onInspectVerse != null) {
                                widget.onInspectVerse!(v, effectiveSwatch);
                              }
                            },
                            child: AyahRosette(
                              label: formatNum(vNum),
                              strokeColor: p.brandAccent,
                              fillColor: p.bgSurface,
                              textColor: p.brandAccent,
                              size: rosetteSize,
                            ),
                          ),
                        ),
                        if (widget.bookmarkedVerses.contains(vNum)) ...[
                          const SizedBox(width: 3),
                          Tooltip(
                            message: 'آية محفوظة في الإشارات المرجعية',
                            child: Container(
                              width: compact ? 19 : 22,
                              height: compact ? 19 : 22,
                              decoration: BoxDecoration(
                                color: p.brandPrimary,
                                shape: BoxShape.circle,
                                border: Border.all(color: p.bgSurface, width: 1.5),
                                boxShadow: p.isDark
                                    ? null
                                    : [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.14),
                                          blurRadius: 4,
                                          offset: const Offset(0, 1),
                                        ),
                                      ],
                              ),
                              child: Icon(
                                Icons.bookmark_rounded,
                                size: compact ? 11.5 : 13,
                                color: p.brandPrimaryText,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (showCueInsideCorner && slot.cueKind != null && widget.showStoryIcons)
                    Positioned(
                      top: compact ? -19 : -19,
                      right: compact ? 4 : 10,
                      child: Tooltip(
                        message: slot.cueLabelAr ?? '',
                        child: AyahVisualCue(
                          kind: slot.cueKind!,
                          color: effectiveSwatch.stroke,
                          backgroundColor: p.bgSurface,
                          stickerMode: true,
                          size: compact
                              ? (widget.complexity == ComplexityLevel.simple ? 38 : 34)
                              : 40,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
    return bubble;
  }

  Widget _buildSingleRowWithSideCue(TreeVerseSlot slot, ThematicSwatch swatch) {
    // Always place the motif icon on the top-right corner of the ayah box,
    // opposite the ayah rosette number on the top-left (never beside the box!).
    return _buildAyahBubble(slot, swatch, showCueInsideCorner: true);
  }

  Color _relationAccent(TreeBlockRelation? rel, ThematicSwatch fallback) {
    final p = widget.palette;
    return switch (rel) {
      TreeBlockRelation.oathResponse ||
      TreeBlockRelation.contrast ||
      TreeBlockRelation.commandReward ||
      TreeBlockRelation.refrainAnchor =>
        p.brandAccent,
      TreeBlockRelation.questionAnswer ||
      TreeBlockRelation.parableLesson =>
        p.swatch(ThematicColorKey.slateTeal).stroke,
      TreeBlockRelation.proof => p.swatch(ThematicColorKey.indigo).stroke,
      TreeBlockRelation.causeEffect => p.swatch(ThematicColorKey.terracotta).stroke,
      TreeBlockRelation.chronological ||
      TreeBlockRelation.dialogue =>
        p.swatch(ThematicColorKey.emeraldEarth).stroke,
      _ => fallback.stroke,
    };
  }

  Color _connectorAccent(ConnectorKind? kind, ThematicSwatch fallback) {
    final p = widget.palette;
    return switch (kind) {
      ConnectorKind.rule => p.swatch(ThematicColorKey.emeraldEarth).stroke,
      ConnectorKind.insight => p.swatch(ThematicColorKey.deepGold).stroke,
      ConnectorKind.link => p.swatch(ThematicColorKey.slateTeal).stroke,
      ConnectorKind.sign => p.swatch(ThematicColorKey.indigo).stroke,
      null => fallback.stroke,
    };
  }

  Widget _buildRelationPill(
    String text,
    Color strokeColor,
    Color fillColor,
    Color textColor, {
    String? tooltip,
    ConnectorKind? linkKind,
  }) {
    final pill = Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2.5),
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: strokeColor.withValues(alpha: 0.78), width: 1.15),
        boxShadow: widget.palette.isDark
            ? null
            : [
                BoxShadow(
                  color: strokeColor.withValues(alpha: 0.12),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (linkKind != null) ...[
            Container(
              width: 5.5,
              height: 5.5,
              decoration: BoxDecoration(shape: BoxShape.circle, color: strokeColor),
            ),
            const SizedBox(width: 4.5),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: textColor),
            ),
          ),
        ],
      ),
    );
    if (tooltip == null || tooltip.isEmpty) return pill;
    return Tooltip(
      message: linkKind != null ? '${linkKind.labelAr}: $tooltip' : tooltip,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 3),
      child: pill,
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
    final expanded = _expandedRatings.contains(branch.branchId);
    if (!expanded) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Center(
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => setState(() => _expandedRatings.add(branch.branchId)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: p.bgSurface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: swatch.stroke.withValues(alpha: 0.45)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_masteryIcon(prog?.status), size: 15, color: swatch.stroke),
                  const SizedBox(width: 6),
                  Text(
                    prog == null
                        ? 'قيّم حفظ هذا المقطع'
                        : '${masteryLabelAr(prog.status)} • ${formatNum((prog.objectiveAccuracyAvg * 100).round())}%',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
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
                    ? 'قيّم حفظك ليُعاد تذكيرك في الوقت الأنسب'
                    : '${masteryLabelAr(prog.status)} • الدقة ${formatNum((prog.objectiveAccuracyAvg * 100).round())}%',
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

  Widget _buildMuqattaatBadge() {
    final p = widget.palette;
    return MuqattaatHubBadge(
      surahNumber: widget.spec.surahNumber,
      verseMap: _verseMap,
      fontFamily: _fontFamily,
      palette: p,
      isWarsh: widget.isWarsh,
      onTap: () {
        final v1 = _verseMap[1];
        if (v1 != null && widget.onInspectVerse != null) {
          widget.onInspectVerse!(v1, p.swatch(ThematicColorKey.deepGold));
        }
      },
    );
  }

  Widget _buildBlock(TreeBlock block, TreeBranch branch, int index) {
    final p = widget.palette;
    final swatch = p.swatch(branch.colorKey);
    final isOpeningMuqattaat = isMuqattaatSurah(widget.spec.surahNumber) &&
        index == 0 &&
        branch.branchId == widget.spec.branches.first.branchId;
    final muqattaatVerses = widget.spec.surahNumber == 42 && !widget.isWarsh
        ? const {1, 2}
        : const {1};

    return switch (block) {
      SingleBlock(:final slot) when !slot.appliesTo(widget.isWarsh) => const SizedBox.shrink(),
      SingleBlock(:final slot, :final relation, :final relationLabelAr) => Builder(
          builder: (_) {
            if (isOpeningMuqattaat && muqattaatVerses.contains(slot.resolvedNumber(widget.isWarsh))) {
              return KeyedSubtree(
                key: _keyForVerse(slot.resolvedNumber(widget.isWarsh)),
                child: Column(
                  children: [
                    _buildMuqattaatBadge(),
                  ],
                ),
              );
            }
            final relText = relationLabelAr?.trim().isNotEmpty == true
                ? (relation != null && relation.symbol.isNotEmpty
                    ? '${relation.symbol} $relationLabelAr'
                    : relationLabelAr!)
                : (relation != null && relation != TreeBlockRelation.parallel
                    ? '${relation.symbol} ${relation.labelAr}'
                    : null);
            final relColor = _relationAccent(relation, swatch);
            final relFill = relation == TreeBlockRelation.oathResponse ||
                    relation == TreeBlockRelation.commandReward ||
                    relation == TreeBlockRelation.refrainAnchor
                ? p.swatch(ThematicColorKey.deepGold).fill
                : p.bgSurface;
            return Column(
              children: [
                if (index > 0) _verticalStem(swatch.stroke, height: 10),
                if (relText != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: _buildRelationPill(
                      relText,
                      relColor,
                      relFill,
                      relColor,
                      tooltip: relation?.hintAr,
                    ),
                  ),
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
            );
          },
        ),
      ForkRowBlock(:final slots, :final stemHub, :final leadSlot, :final relation, :final relationLabelAr) => Builder(
          builder: (_) {
            final rawLead = leadSlot != null && leadSlot.appliesTo(widget.isWarsh) ? leadSlot : null;
            final rawSlots = slots.where((s) => s.appliesTo(widget.isWarsh)).toList();
            final elevateMuqattaat = isOpeningMuqattaat &&
                ((rawLead != null && muqattaatVerses.contains(rawLead.resolvedNumber(widget.isWarsh))) ||
                    rawSlots.any((s) => muqattaatVerses.contains(s.resolvedNumber(widget.isWarsh))));
            final activeLead = elevateMuqattaat && rawLead != null && muqattaatVerses.contains(rawLead.resolvedNumber(widget.isWarsh))
                ? null
                : rawLead;
            final activeSlots = elevateMuqattaat
                ? rawSlots.where((s) => !muqattaatVerses.contains(s.resolvedNumber(widget.isWarsh))).toList()
                : rawSlots;
            if (!elevateMuqattaat && activeLead == null && activeSlots.isEmpty) return const SizedBox.shrink();
            if (activeLead == null && activeSlots.isEmpty && elevateMuqattaat) {
              return KeyedSubtree(
                key: _keyForVerse(1),
                child: _buildMuqattaatBadge(),
              );
            }
            if (activeLead == null && activeSlots.length == 1) {
              return Column(
                children: [
                  if (elevateMuqattaat) ...[
                    KeyedSubtree(key: _keyForVerse(1), child: _buildMuqattaatBadge()),
                    _verticalStem(p.brandAccent.withValues(alpha: 0.78), height: 12),
                  ] else if (index > 0)
                    _verticalStem(swatch.stroke, height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _buildSingleRowWithSideCue(activeSlots.first, swatch),
                  ),
                ],
              );
            }
            final rows = _chunkForkSlots(activeSlots, hasStemHub: stemHub != null);
            final isLastBranchBlock =
                index == branch.blocks.length - 1 && branch.branchId == widget.spec.branches.last.branchId;
            final relText = relationLabelAr?.trim().isNotEmpty == true
                ? (relation != null && relation.symbol.isNotEmpty
                    ? '${relation.symbol} $relationLabelAr'
                    : relationLabelAr!)
                : (relation != null && relation != TreeBlockRelation.parallel
                    ? '${relation.symbol} ${relation.labelAr}'
                    : null);
            final relColor = _relationAccent(relation, swatch);
            final relFill = relation == TreeBlockRelation.contrast ||
                    relation == TreeBlockRelation.oathResponse ||
                    relation == TreeBlockRelation.commandReward ||
                    relation == TreeBlockRelation.refrainAnchor
                ? p.swatch(ThematicColorKey.deepGold).fill
                : p.bgSurface;
            final relTextColor = relation == TreeBlockRelation.contrast ||
                    relation == TreeBlockRelation.oathResponse ||
                    relation == TreeBlockRelation.commandReward ||
                    relation == TreeBlockRelation.refrainAnchor
                ? p.swatch(ThematicColorKey.deepGold).text
                : relColor;
            return Column(
              children: [
                if (elevateMuqattaat) ...[
                  KeyedSubtree(key: _keyForVerse(1), child: _buildMuqattaatBadge()),
                  _verticalStem(p.brandAccent.withValues(alpha: 0.78), height: 10),
                ] else if (index > 0)
                  _verticalStem(swatch.stroke, height: 10),
                if (activeLead != null) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _buildSingleRowWithSideCue(activeLead, swatch),
                  ),
                  _verticalStem(relColor, height: 6),
                ],
                if (relText != null && activeSlots.isNotEmpty)
                  _buildRelationPill(
                    relText,
                    relColor,
                    relFill,
                    relTextColor,
                    tooltip: relation?.hintAr,
                  ),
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
                        fontSize: 20 * widget.fontScale,
                        height: 1.75,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                for (var ri = 0; ri < rows.length; ri++) ...[
                  if (ri > 0) _verticalStem(swatch.stroke, height: 10),
                  Builder(
                    builder: (_) {
                      final row = rows[ri];
                      final isLastSubRow = ri == rows.length - 1;
                      if (row.length == 1) {
                        return Column(
                          children: [
                            Stack(
                              alignment: Alignment.topCenter,
                              children: [
                                if (ri > 0 || index > 0 || stemHub != null || activeLead != null)
                                  Container(
                                    width: 2.2,
                                    height: 14,
                                    color: swatch.stroke.withValues(alpha: 0.72),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                  child: _buildSingleRowWithSideCue(row.first, swatch),
                                ),
                              ],
                            ),
                          ],
                        );
                      }
                      final pv = widget.playingVerse;
                      int? activeChildIdx;
                      if (pv != null) {
                        for (var si = 0; si < row.length; si++) {
                          if (row[si].resolvedNumber(widget.isWarsh) == pv) {
                            activeChildIdx = row.length - 1 - si;
                            break;
                          }
                        }
                      }
                      return Column(
                        children: [
                          _forkCurves(
                            row.length,
                            relColor,
                            height: 20,
                            activeChildIndex: activeChildIdx,
                          ),
                          if (row.every((s) => (s.edgeLabelAr ?? '').trim().isNotEmpty))
                            IntrinsicHeight(
                              child: Row(
                                textDirection: TextDirection.rtl,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (var i = 0; i < row.length; i++) ...[
                                    if (i > 0) const SizedBox(width: 7),
                                    Expanded(
                                      child: (row[i].edgeLabelAr ?? '').trim().isNotEmpty
                                          ? Column(
                                              children: [
                                                _buildRelationPill(
                                                  row[i].edgeLabelAr!,
                                                  _connectorAccent(row[i].linkKind, swatch),
                                                  p.bgSurface,
                                                  _connectorAccent(row[i].linkKind, swatch),
                                                  tooltip: row[i].linkHintAr,
                                                  linkKind: row[i].linkKind,
                                                ),
                                                Expanded(
                                                  child: Container(
                                                    width: 2.2,
                                                    color: swatch.stroke.withValues(alpha: 0.72),
                                                  ),
                                                ),
                                              ],
                                            )
                                          : Center(
                                              child: Container(
                                                width: 2.2,
                                                color: swatch.stroke.withValues(alpha: 0.72),
                                              ),
                                            ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          IntrinsicHeight(
                            child: Row(
                              textDirection: TextDirection.rtl,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0; i < row.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 7),
                                  Expanded(
                                    child: Builder(
                                      builder: (_) {
                                        final rowSlot = row[i];
                                        final hasRibbon =
                                            rowSlot.nidaKind != null || rowSlot.refrainGroup != null;
                                        return Column(
                                          children: [
                                            Container(
                                              width: 2.2,
                                              height: hasRibbon ? 6 : 0,
                                              color: swatch.stroke.withValues(alpha: 0.72),
                                            ),
                                            Stack(
                                              alignment: Alignment.topCenter,
                                              children: [
                                                if (!hasRibbon)
                                                  Container(
                                                    width: 2.2,
                                                    height: (rowSlot.cueKind != null && widget.showStoryIcons) ? 22 : 14,
                                                    color: swatch.stroke.withValues(alpha: 0.72),
                                                  ),
                                                _buildAyahBubble(
                                                  rowSlot,
                                                  swatch,
                                                  compact: true,
                                                  includeTopPadding: !hasRibbon,
                                                ),
                                              ],
                                            ),
                                            if (!isLastSubRow || !isLastBranchBlock)
                                              Expanded(
                                                child: Container(
                                                  width: 2.2,
                                                  color: swatch.stroke.withValues(alpha: 0.72),
                                                ),
                                              ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (!isLastSubRow || !isLastBranchBlock)
                            _forkCurves(row.length, swatch.stroke, height: 18, inverted: true),
                        ],
                      );
                    },
                  ),
                ],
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
        :final splitVerse,
        :final splitWarshVerse,
        :final rightClause,
        :final leftClause,
        :final verseCues,
      ) =>
        Builder(
          builder: (context) {
            final rSwatch = p.swatch(rightColor);
            final lSwatch = p.swatch(leftColor);
            final rList = widget.isWarsh ? rightWarshVerses : rightVerses;
            final lList = widget.isWarsh ? leftWarshVerses : leftVerses;

            AyahCueKind? contrastCue(int vNum) {
              if (verseCues.containsKey(vNum)) return verseCues[vNum];
              if (widget.spec.surahNumber == 78) {
                return switch (vNum) {
                  21 || 22 || 25 || 30 => AyahCueKind.warningFlame,
                  23 => AyahCueKind.hourglassTime,
                  24 || 34 => AyahCueKind.cupPure,
                  26 || 36 => AyahCueKind.scalesJustice,
                  27 => AyahCueKind.clockHour,
                  28 => AyahCueKind.bookKitab,
                  29 => AyahCueKind.penScroll,
                  31 => AyahCueKind.gateParadise,
                  32 => AyahCueKind.grainSprout,
                  33 => AyahCueKind.gardenTree,
                  35 => AyahCueKind.mercyDrop,
                  _ => null,
                };
              }
              if (widget.spec.surahNumber == 79) {
                final isFire = (!widget.isWarsh && vNum <= 39) || (widget.isWarsh && vNum <= 38);
                return isFire ? AyahCueKind.warningFlame : AyahCueKind.gateParadise;
              }
              return null;
            }

            // Single-ayah internal contrast split (e.g., 6:32 الدنيا ⇄ الآخرة)
            if (splitVerse != null && rightClause != null && leftClause != null) {
              final vNum = widget.isWarsh ? (splitWarshVerse ?? splitVerse) : splitVerse;
              final raw = _verseMap[vNum];
              if (raw == null) return const SizedBox.shrink();
              final full = raw.textUthmani;
              final rText = stripTrailingMarkerForDisplay(sliceWordRange(full, rightClause.startWord, rightClause.endWord)).trim();
              final lText = stripTrailingMarkerForDisplay(sliceWordRange(full, leftClause.startWord, leftClause.endWord)).trim();
              final isPlaying = widget.playingVerse == vNum;
              final isHidden = widget.hideMode != TreeHideMode.full && !widget.revealedVerses.contains(vNum);

              Widget splitHalf(String header, String body, ThematicSwatch sw, VerseClauseSegment cl, bool showRosette) {
                return Expanded(
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
                        decoration: BoxDecoration(
                          color: sw.stroke,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          header,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: _onStroke(sw.stroke), fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => isHidden ? widget.onPeekVerse(vNum) : widget.onPlayVerse(vNum),
                              onLongPress: () => widget.onInspectVerse?.call(raw, sw),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.fromLTRB(7, 17, 7, 10),
                                decoration: BoxDecoration(
                                  color: isPlaying ? p.swatch(ThematicColorKey.slateTeal).fill : sw.fill,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isPlaying ? p.playingGlow : sw.stroke,
                                    width: isPlaying ? 2.1 : 1.35,
                                  ),
                                  boxShadow: AtlasShadows.soft(p.isDark, tint: sw.stroke),
                                ),
                                child: _buildBubbleText(
                                  vNum,
                                  body,
                                  sw.text,
                                  compact: true,
                                  isPlaying: isPlaying,
                                  wordOffset: spokenWordOffset(full, cl.startWord),
                                ),
                              ),
                            ),
                          ),
                          if (cl.cueKind != null && widget.showStoryIcons)
                            Positioned(
                              top: -16,
                              right: 4,
                              child: Tooltip(
                                message: cl.cueLabelAr ?? '',
                                child: AyahVisualCue(
                                  kind: cl.cueKind!,
                                  color: sw.stroke,
                                  backgroundColor: p.bgSurface,
                                  stickerMode: true,
                                  size: 32,
                                ),
                              ),
                            ),
                          if (showRosette)
                            Positioned(
                              top: -11,
                              left: 6,
                              child: AyahRosette(
                                label: formatNum(vNum),
                                strokeColor: p.brandAccent,
                                fillColor: p.bgSurface,
                                textColor: p.brandAccent,
                                size: 23,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }

              return Column(
                key: _keyForVerse(vNum),
                children: [
                  _verticalStem(p.brandAccent, height: 8),
                  _buildRelationPill(
                    '⇄ $labelAr',
                    p.brandAccent,
                    p.swatch(ThematicColorKey.deepGold).fill,
                    p.swatch(ThematicColorKey.deepGold).text,
                  ),
                  _forkCurves(2, p.brandAccent, height: 18),
                  Row(
                    textDirection: TextDirection.rtl,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      splitHalf(rightHeaderAr, rText, rSwatch, rightClause, true),
                      const SizedBox(width: 7),
                      splitHalf(leftHeaderAr, lText, lSwatch, leftClause, false),
                    ],
                  ),
                ],
              );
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
                              style: TextStyle(color: _onStroke(rSwatch.stroke), fontSize: 12, fontWeight: FontWeight.w700),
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
                              style: TextStyle(color: _onStroke(lSwatch.stroke), fontSize: 12, fontWeight: FontWeight.w700),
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

  Widget _buildThesisHeader() {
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
        const SizedBox(height: 6),
        Text(
          'رحلة السورة • ${formatNum(widget.spec.branches.length)} محاور • ${formatNum(widget.isWarsh ? widget.spec.warshCount : widget.spec.hafsCount)} آية مصوّرة',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: p.brandPrimary.withValues(alpha: 0.85)),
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
                ? 'أحسنت! تجاوزت نصف السورة • بقي ${formatNum(left)} ${left == 1 ? "فرع" : "فروع"} فقط'
                : 'تقدّمك جميل: ${formatNum(done)} من ${formatNum(total)} فروع مكتملة';
            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                msg,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: p.brandPrimary),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildBranchHeader(int i, TreeBranch branch) {
    final p = widget.palette;
    final swatch = p.swatch(branch.category?.colorKey ?? branch.colorKey);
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
              border: Border.all(color: swatch.stroke.withValues(alpha: 0.55), width: 1.0),
            ),
            child: Text(
              '↓ ${branch.transitionFromPrevAr}',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: swatch.text),
            ),
          ),
          _verticalStem(swatch.stroke, height: 8),
        ],
        // Clean, spacious Branch Header Card (FULL real Arabic title + explicit action pills!)
        FractionallySizedBox(
          widthFactor: 0.96,
          child: Container(
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isFocused ? p.brandAccent : swatch.stroke.withValues(alpha: 0.72),
                width: isFocused ? 2.0 : 1.35,
              ),
              boxShadow: isFocused
                  ? [BoxShadow(color: p.brandAccent.withValues(alpha: 0.28), blurRadius: 12)]
                  : AtlasShadows.soft(p.isDark, tint: swatch.stroke),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18.5),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 5.5, color: swatch.stroke),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Top row: category badge + ayah range + mastery dot
                            Row(
                              children: [
                                if (branch.category != null) ...[
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2.5),
                                      decoration: BoxDecoration(
                                        color: swatch.fill,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        branch.category!.labelAr,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: swatch.text),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Text(
                                  'آيات',
                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: swatch.stroke),
                                ),
                                const SizedBox(width: 4),
                                Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Text(
                                    '${formatNum(range.$1)}–${formatNum(range.$2)}',
                                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: swatch.stroke),
                                  ),
                                ),
                                const Spacer(),
                                if (prog != null) ...[
                                  Icon(_masteryIcon(prog.status), size: 15, color: swatch.stroke),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${formatNum((prog.objectiveAccuracyAvg * 100).round())}%',
                                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: swatch.stroke),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 8),
                            // Full real Arabic thematic title (prominent & readable, never truncated!)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                AyahVisualCue(
                                  kind: branch.headerCue,
                                  color: swatch.stroke,
                                  backgroundColor: swatch.fill,
                                  stickerMode: true,
                                  size: 46,
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${formatNum(i + 1)}. ${branch.titleAr}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: p.textPrimary,
                                          fontSize: 17.5,
                                          fontWeight: FontWeight.w800,
                                          height: 1.32,
                                        ),
                                      ),
                                      if (branch.hintAr.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          branch.hintAr,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: p.textSecondary,
                                            fontSize: 12.5,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 11),
                            // Unmistakable, roomy labeled action row
                            Row(
                              children: [
                                _branchActionBtn(
                                  icon: Icons.play_arrow_rounded,
                                  label: 'استمع',
                                  fg: swatch.text,
                                  bg: swatch.fill,
                                  onTap: () => widget.onPlayBranch(branch),
                                ),
                                const Spacer(),
                                InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => setState(() {
                                    if (isClosed) {
                                      _collapsed.remove(branch.branchId);
                                    } else {
                                      _collapsed.add(branch.branchId);
                                    }
                                    _itemsDirty = true;
                                  }),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          isClosed ? 'عرض' : 'طيّ',
                                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.textMuted),
                                        ),
                                        Icon(
                                          isClosed ? Icons.keyboard_arrow_down_rounded : Icons.keyboard_arrow_up_rounded,
                                          color: p.textMuted,
                                          size: 18,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (!isClosed && widget.memorizeMode && widget.complexity != ComplexityLevel.advanced)
          FractionallySizedBox(
            widthFactor: 0.92,
            child: Center(child: _buildBranchAnchorStrip(branch, swatch)),
          ),
        if (!isClosed) _verticalStem(swatch.stroke, height: 8),
      ],
    );
  }

  Widget _branchActionBtn({
    required IconData icon,
    required String label,
    required Color fg,
    required Color bg,
    required VoidCallback onTap,
  }) =>
      InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 5),
              Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: fg)),
            ],
          ),
        ),
      );

  Widget _buildListItem(_TreeListItem item) => switch (item) {
        _ThesisHeaderItem() => AtlasFadeSlideEntrance(
            duration: const Duration(milliseconds: 240),
            offsetY: 8,
            child: _buildThesisHeader(),
          ),
        _BranchHeaderItem(:final branchIndex, :final branch) => AtlasFadeSlideEntrance(
            duration: const Duration(milliseconds: 260),
            offsetY: 12,
            child: _buildBranchHeader(branchIndex, branch),
          ),
        _TreeBlockItem(:final block, :final branch, :final blockIndex) => AtlasFadeSlideEntrance(
            duration: const Duration(milliseconds: 240),
            offsetY: 10,
            child: _buildBlock(block, branch, blockIndex),
          ),
        _BranchFooterItem(:final branch) => FractionallySizedBox(
            widthFactor: 0.94,
            child: _buildBranchRatingFooter(branch, widget.palette.swatch(branch.colorKey)),
          ),
        _SurahFinalExamItem() => _buildSurahFinalExamCard(),
      };

  Widget _buildSurahFinalExamCard() {
    final p = widget.palette;
    final total = widget.spec.branches.length;
    final checked = widget.spec.branches
        .where((b) => widget.branchProgress.containsKey(b.branchId))
        .length;
    final allDone = total > 0 && checked >= total;

    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 22, 6, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.onStartSurahExam != null)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: p.bgSurface,
                borderRadius: AtlasRadii.xlBorder,
                border: Border.all(
                  color: p.brandAccent.withValues(alpha: allDone ? 0.72 : 0.45),
                  width: 1.25,
                ),
                boxShadow: AtlasShadows.soft(p.isDark, tint: p.brandAccent),
              ),
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: p.brandAccent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      allDone ? Icons.verified_rounded : Icons.fact_check_rounded,
                      color: p.brandAccent,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'الاختبار الشامل • ${widget.spec.nameAr}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'يختبرك في جميع مقاطع السورة (${formatNum(total)}) دفعةً واحدة ويضيفها مباشرةً إلى المراجعة.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.2,
                      height: 1.5,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'المقاطع المفحوصة: ${formatNum(checked)} / ${formatNum(total)}',
                    style: TextStyle(
                      fontSize: 11.2,
                      fontWeight: FontWeight.w800,
                      color: allDone ? p.success : p.brandAccent,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.brandPrimary,
                        foregroundColor: p.brandPrimaryText,
                        padding: const EdgeInsets.symmetric(vertical: 12.5),
                        shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                      ),
                      onPressed: widget.onStartSurahExam,
                      icon: const Icon(Icons.quiz_rounded, size: 19),
                      label: Text(
                        allDone ? 'إعادة الاختبار الشامل للسورة' : 'ابدأ الاختبار الشامل للسورة',
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (widget.onPreviousSurah != null || widget.onNextSurah != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (widget.onPreviousSurah != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: p.textPrimary,
                        side: BorderSide(color: p.borderSubtle),
                        backgroundColor: p.bgSurface,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                        shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                      ),
                      onPressed: widget.onPreviousSurah,
                      // RTL: chevron_left_rounded visually points RIGHT (>) = previous
                      icon: Icon(Icons.chevron_left_rounded, size: 18, color: p.brandPrimary),
                      label: Text(
                        widget.previousSurahName != null
                            ? 'السابقة: ${widget.previousSurahName}'
                            : 'السورة السابقة',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.8, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                if (widget.onPreviousSurah != null && widget.onNextSurah != null)
                  const SizedBox(width: 8),
                if (widget.onNextSurah != null)
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: p.brandPrimary,
                        side: BorderSide(color: p.brandAccent.withValues(alpha: 0.55)),
                        backgroundColor: p.bgSurface,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                        shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                      ),
                      onPressed: widget.onNextSurah,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              widget.nextSurahName != null
                                  ? 'التالية: ${widget.nextSurahName}'
                                  : 'السورة التالية',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11.8, fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: 2),
                          // RTL: chevron_right_rounded visually points LEFT (<) = next
                          Icon(Icons.chevron_right_rounded, size: 18, color: p.brandAccent),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  int? _lastReportedVerse;
  bool _userScrolled = false;

  /// Measures the exact topmost visible mounted ayah on screen using live
  /// RenderBox coordinates — much more accurate than pixel-height guesses!
  void _reportVisibleVerseFromOffset(double offset) {
    final cb = widget.onVisibleVerseChanged;
    if (cb == null || _items.isEmpty) return;

    int? bestVerse;
    double bestDist = double.infinity;
    const anchorTopY = 165.0; // Just beneath the study header & toolbar

    for (final entry in _verseKeys.entries) {
      final ctx = entry.value.currentContext;
      if (ctx == null || !ctx.mounted) continue;
      final ro = ctx.findRenderObject();
      if (ro is! RenderBox || !ro.hasSize || !ro.attached) continue;
      final y = ro.localToGlobal(Offset.zero).dy;
      final bottomY = y + ro.size.height;
      // Ignore cards scrolled completely above the header or way below
      if (bottomY < anchorTopY - 12 || y > 900) continue;
      final dist = (y - anchorTopY).abs();
      if (dist < bestDist) {
        bestDist = dist;
        bestVerse = entry.key;
      }
    }

    if (bestVerse != null) {
      if (bestVerse != _lastReportedVerse) {
        _lastReportedVerse = bestVerse;
        final bId = _verseBranchId[bestVerse];
        if (bId != null) cb(bestVerse, bId);
      }
      return;
    }

    // Fallback to height-estimate lookup if no mounted RenderBox matched
    var acc = 0.0;
    _TreeListItem? hit;
    for (final item in _items) {
      acc += _estimateItemHeight(item);
      if (acc >= offset + 48) {
        hit = item;
        break;
      }
    }
    hit ??= _items.last;
    int? vNum;
    String? bId;
    switch (hit) {
      case _ThesisHeaderItem():
        return;
      case _BranchHeaderItem(:final branch):
        bId = branch.branchId;
        vNum = (widget.isWarsh ? branch.warshRange : branch.hafsRange).$1;
      case _BranchFooterItem(:final branch):
        bId = branch.branchId;
        vNum = (widget.isWarsh ? branch.warshRange : branch.hafsRange).$2;
      case _SurahFinalExamItem():
        return;
      case _TreeBlockItem(:final branch, :final block):
        bId = branch.branchId;
        vNum = switch (block) {
          SingleBlock(:final slot) => slot.resolvedNumber(widget.isWarsh),
          ForkRowBlock(:final slots, :final leadSlot) =>
            leadSlot != null
                ? leadSlot.resolvedNumber(widget.isWarsh)
                : (slots.isNotEmpty ? slots.first.resolvedNumber(widget.isWarsh) : null),
          ContrastColumnsBlock(:final rightVerses, :final rightWarshVerses, :final splitVerse, :final splitWarshVerse) =>
            splitVerse != null
                ? (widget.isWarsh ? (splitWarshVerse ?? splitVerse) : splitVerse)
                : (widget.isWarsh ? rightWarshVerses : rightVerses).firstOrNull,
        };
    }
    if (vNum != null && vNum != _lastReportedVerse) {
      _lastReportedVerse = vNum;
      cb(vNum, bId);
    }
  }

  @override
  Widget build(BuildContext context) {
    _syncVerseMap();
    _rebuildItemsIfNeeded();

    if (!widget.virtualized) {
      return Padding(
        padding: widget.padding,
        child: Column(
          children: [
            for (final item in _items) _buildListItem(item),
          ],
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n is UserScrollNotification) {
          _userScrolled = true;
        } else if (n is ScrollEndNotification && _userScrolled) {
          _reportVisibleVerseFromOffset(n.metrics.pixels);
        }
        return false;
      },
      child: CustomScrollView(
        controller: _scrollCtrl,
        cacheExtent: 1200,
        slivers: [
          SliverPadding(
            padding: widget.padding,
            sliver: SliverList.builder(
              itemCount: _items.length,
              itemBuilder: (_, idx) => RepaintBoundary(
                child: Center(child: _buildListItem(_items[idx])),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
