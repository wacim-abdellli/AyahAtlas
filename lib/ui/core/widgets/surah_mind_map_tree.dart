import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../theme.dart';
import 'ayah_visual_cue.dart';

/// Paints smooth, organic cubic-Bezier tree fork curves connecting a parent stem/hub
/// straight into the top border of 2 or 3 child ayah bubbles below.
/// When [inverted] is true, merges child branches cleanly back into a single trunk stem below!
class _TreeForkPainter extends CustomPainter {
  _TreeForkPainter({
    required this.childCount,
    required this.color,
    this.inverted = false,
  });

  final int childCount;
  final Color color;
  final bool inverted;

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
    }
  }

  @override
  bool shouldRepaint(covariant _TreeForkPainter oldDelegate) =>
      oldDelegate.childCount != childCount ||
      oldDelegate.color != color ||
      oldDelegate.inverted != inverted;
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
    required this.zoom,
    required this.playingVerse,
    required this.revealedVerses,
    required this.onPlayVerse,
    required this.onPeekVerse,
  });

  final SurahTreeSpec spec;
  final List<CanonicalVerse> verses;
  final bool isWarsh;
  final AtlasPalette palette;
  final ComplexityLevel complexity;
  final TreeHideMode hideMode;
  final double zoom;
  final int? playingVerse;
  final Set<int> revealedVerses;
  final void Function(int verseNum) onPlayVerse;
  final void Function(int verseNum) onPeekVerse;

  @override
  State<SurahMindMapTree> createState() => _SurahMindMapTreeState();
}

class _SurahMindMapTreeState extends State<SurahMindMapTree> {
  final Set<String> _collapsed = {};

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

  Widget _verticalStem(Color color, {double height = 16}) {
    return Container(
      width: 2.2,
      height: height,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _forkCurves(int count, Color color, {double height = 24, bool inverted = false}) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _TreeForkPainter(childCount: count, color: color, inverted: inverted),
      ),
    );
  }

  Widget _buildBubbleText(int verseNum, String text, Color textColor, {required bool compact}) {
    final p = widget.palette;
    final revealed = widget.revealedVerses.contains(verseNum);
    final baseSize = (compact ? 16.5 : 20.5) * widget.zoom;

    if (widget.hideMode == TreeHideMode.full || revealed) {
      return Text(
        text,
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: _fontFamily,
          fontSize: baseSize,
          height: 1.95,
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
      return Text(
        buildClozeText(text),
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: _fontFamily,
          fontSize: (baseSize - 1.0).clamp(13.0, 24.0),
          height: 1.85,
          color: textColor,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text(
        '••• اضغط للكشف •••',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: p.textMuted, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildAyahBubble(
    TreeVerseSlot slot,
    ThematicSwatch swatch, {
    bool compact = false,
  }) {
    final p = widget.palette;
    final vNum = slot.resolvedNumber(widget.isWarsh);
    final text = _textFor(vNum, skipLeading: slot.skipLeadingWords);
    final isPlaying = widget.playingVerse == vNum;
    final isHidden = widget.hideMode != TreeHideMode.full && !widget.revealedVerses.contains(vNum);
    final activeFill = isPlaying ? p.swatch(ThematicColorKey.emeraldEarth).fill : swatch.fill;
    final activeBorder = isPlaying ? p.brandPrimary : swatch.stroke;

    return Padding(
      padding: const EdgeInsets.only(top: 13),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: activeFill,
            borderRadius: BorderRadius.circular(compact ? 16 : 20),
            elevation: p.isDark ? 0 : 1,
            shadowColor: swatch.stroke.withValues(alpha: 0.14),
            child: InkWell(
              borderRadius: BorderRadius.circular(compact ? 16 : 20),
              onTap: () => isHidden ? widget.onPeekVerse(vNum) : widget.onPlayVerse(vNum),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                  compact ? 8 : 14,
                  compact ? 16 : 14,
                  compact ? 8 : 14,
                  compact ? 10 : 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(compact ? 16 : 20),
                  border: Border.all(color: activeBorder, width: isPlaying ? 2.4 : 1.4),
                ),
                child: _buildBubbleText(vNum, text, swatch.text, compact: compact),
              ),
            ),
          ),
          // Ornate brass-gold Ayah rosette badge on top-left corner
          Positioned(
            top: -10,
            left: 8,
            child: Container(
              constraints: const BoxConstraints(minWidth: 23, minHeight: 23),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                color: p.bgSurface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.brandAccent, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                toArabicDigits(vNum),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: p.brandAccent,
                ),
              ),
            ),
          ),
          // Custom vector semantic illustration medallion on top-right corner!
          // Shown prominently for simple/standard learners; hidden on advanced Hifz focus mode.
          if (slot.cueKind != null && widget.complexity != ComplexityLevel.advanced)
            Positioned(
              top: -12,
              right: 8,
              child: Tooltip(
                message: slot.cueLabelAr ?? '',
                child: AyahVisualCue(
                  kind: slot.cueKind!,
                  color: swatch.stroke,
                  backgroundColor: p.bgSurface,
                  size: compact
                      ? (widget.complexity == ComplexityLevel.simple ? 26 : 24)
                      : (widget.complexity == ComplexityLevel.simple ? 30 : 27),
                ),
              ),
            ),
          if (isPlaying)
            Positioned(
              bottom: -7,
              right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: p.brandPrimary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '♪ يتلو الآن',
                  style: TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBlock(TreeBlock block, TreeBranch branch, int index) {
    final p = widget.palette;
    final swatch = p.swatch(branch.colorKey);

    return switch (block) {
      SingleBlock(:final slot) => Column(
          children: [
            if (index > 0) _verticalStem(swatch.stroke, height: 10),
            FractionallySizedBox(
              widthFactor: 0.92,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  if (index > 0)
                    Container(
                      width: 2.2,
                      height: 15,
                      color: swatch.stroke.withValues(alpha: 0.72),
                    ),
                  _buildAyahBubble(slot, swatch),
                ],
              ),
            ),
          ],
        ),
      ForkRowBlock(:final slots, :final stemHub) => Column(
          children: [
            if (index > 0) _verticalStem(swatch.stroke, height: 10),
            if (stemHub != null) ...[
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
                            color: p.brandAccent.withValues(alpha: 0.18),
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
                    fontSize: 21 * widget.zoom,
                    height: 1.75,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
            _forkCurves(slots.length, swatch.stroke, height: 24),
            // Connect curve tips straight through the 13px rosette overhang into each card's top border!
            Row(
              textDirection: TextDirection.rtl,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < slots.length; i++) ...[
                  if (i > 0) const SizedBox(width: 7),
                  Expanded(
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        Container(
                          width: 2.2,
                          height: 15,
                          color: swatch.stroke.withValues(alpha: 0.72),
                        ),
                        _buildAyahBubble(slots[i], swatch, compact: true),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            // Converging merge Bezier curve unifying the fork back into the central trunk!
            if (index < branch.blocks.length - 1 || branch.branchId != widget.spec.branches.last.branchId)
              _forkCurves(slots.length, swatch.stroke, height: 18, inverted: true),
          ],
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
          // Specific meaningful icons for key contrast verses too (fire / cup / garden / scales!)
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
                    31 => AyahCueKind.gardenTree,
                    32 => AyahCueKind.grainSprout,
                    34 => AyahCueKind.cupPure,
                    36 => AyahCueKind.scalesJustice,
                    _ => null,
                  };
                }
                if (widget.spec.surahNumber == 79) {
                  if (!widget.isWarsh && vNum == 39) return AyahCueKind.warningFlame;
                  if (widget.isWarsh && vNum == 38) return AyahCueKind.warningFlame;
                  if (!widget.isWarsh && vNum == 41) return AyahCueKind.gardenTree;
                  if (widget.isWarsh && vNum == 40) return AyahCueKind.gardenTree;
                }
                return null;
              }

              return Column(
                children: [
                  _verticalStem(p.brandAccent, height: 10),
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
                  _forkCurves(2, p.brandAccent, height: 26),
                  Row(
                    textDirection: TextDirection.rtl,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Right column: Transgressors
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
                      // Left column: God-fearing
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
          // Ornate Surah Root Banner (clean geometric diamond dividers — zero weird font bracket glyphs!)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: p.brandAccent, width: 2),
              boxShadow: p.isDark
                  ? null
                  : [
                      BoxShadow(
                        color: p.brandAccent.withValues(alpha: 0.14),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(width: 28, height: 1.4, color: p.brandAccent.withValues(alpha: 0.65)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Transform.rotate(
                        angle: 0.785398,
                        child: Container(width: 7, height: 7, color: p.brandAccent),
                      ),
                    ),
                    Text(
                      widget.spec.nameAr,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: _fontFamily,
                        fontSize: 28,
                        color: p.brandPrimary,
                        height: 1.5,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Transform.rotate(
                        angle: 0.785398,
                        child: Container(width: 7, height: 7, color: p.brandAccent),
                      ),
                    ),
                    Container(width: 28, height: 1.4, color: p.brandAccent.withValues(alpha: 0.65)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  widget.spec.centralThemeAr,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: p.textSecondary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  'اضغط أي فقاعة للاستماع أو كشف الآية • اضغط عنوان الفرع للطي',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10.5, color: p.textMuted),
                ),
              ],
            ),
          ),

        // Flowing Branching Tree Sections
        for (var i = 0; i < widget.spec.branches.length; i++) ...[
          Builder(
            builder: (context) {
              final branch = widget.spec.branches[i];
              final swatch = p.swatch(branch.colorKey);
              final isClosed = _collapsed.contains(branch.branchId);
              final range = widget.isWarsh ? branch.warshRange : branch.hafsRange;

              return Column(
                children: [
                  _verticalStem(swatch.stroke, height: 18),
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
                    _verticalStem(swatch.stroke, height: 10),
                  ],
                  // Collapsible Branch Header Pill
                  FractionallySizedBox(
                    widthFactor: 0.9,
                    child: Material(
                      color: swatch.stroke,
                      borderRadius: BorderRadius.circular(999),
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
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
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
                  if (!isClosed) ...[
                    const SizedBox(height: 10),
                    for (var bi = 0; bi < branch.blocks.length; bi++)
                      _buildBlock(branch.blocks[bi], branch, bi),
                  ],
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
