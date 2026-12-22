import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../design_system/atlas_tokens.dart';
import '../theme.dart';
import 'ayah_rosette.dart';
import 'ayah_visual_cue.dart';

/// Wide pinch-zoom bird's-eye poster canvas (`لوحة شجرية`) showing one Surah
/// branch at a time across a spacious 780dp board with true 2-3 column branching,
/// semantic relation pills, contrast splits, and icon-only floating stickers.
class WideBranchCanvas extends StatefulWidget {
  const WideBranchCanvas({
    super.key,
    required this.spec,
    required this.verses,
    required this.palette,
    this.isWarsh = false,
    this.riwaya,
    this.hideMode = TreeHideMode.full,
    this.fontScale = 1.0,
    this.playingVerse,
    this.highlightedVerse,
    this.revealedVerses = const {},
    this.showStoryIcons = true,
    this.initialBranchId,
    required this.onPlayVerse,
    required this.onPlayBranch,
    required this.onPeekVerse,
    this.onInspectVerse,
    this.onStartGuidedBranch,
    this.onBranchChanged,
  });

  final SurahTreeSpec spec;
  final List<CanonicalVerse> verses;
  final AtlasPalette palette;
  final bool isWarsh;
  final QuranRiwaya? riwaya;
  final TreeHideMode hideMode;
  final double fontScale;
  final int? playingVerse;
  final int? highlightedVerse;
  final Set<int> revealedVerses;
  final bool showStoryIcons;
  final String? initialBranchId;
  final void Function(int verseNum) onPlayVerse;
  final void Function(TreeBranch branch) onPlayBranch;
  final void Function(int verseNum) onPeekVerse;
  final void Function(CanonicalVerse verse, ThematicSwatch swatch)? onInspectVerse;
  final void Function(int branchIndex)? onStartGuidedBranch;
  final void Function(TreeBranch branch)? onBranchChanged;

  @override
  State<WideBranchCanvas> createState() => _WideBranchCanvasState();
}

class _WideBranchCanvasState extends State<WideBranchCanvas> {
  static const double _boardWidth = 780.0;

  late final TransformationController _tc = TransformationController();
  late int _branchIdx;
  bool _initialFitDone = false;
  bool _directScrollMode = false;
  Size _lastViewport = Size.zero;

  List<CanonicalVerse>? _lastVersesRef;
  Map<int, CanonicalVerse> _verseMap = const {};

  String get _fontFamily =>
      widget.riwaya != null ? widget.riwaya!.fontFamily : (widget.isWarsh ? 'KFGQPCWarsh' : 'KFGQPCHafs');

  @override
  void initState() {
    super.initState();
    _branchIdx = _findInitialBranchIndex();
    _syncVerseMap();
  }

  @override
  void didUpdateWidget(covariant WideBranchCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncVerseMap();
    if (widget.spec.surahNumber != oldWidget.spec.surahNumber) {
      _branchIdx = _findInitialBranchIndex();
      _initialFitDone = false;
    } else if (widget.initialBranchId != oldWidget.initialBranchId && widget.initialBranchId != null) {
      final idx = widget.spec.branches.indexWhere((b) => b.branchId == widget.initialBranchId);
      if (idx >= 0 && idx != _branchIdx) {
        _branchIdx = idx;
        _fitToScreen();
      }
    }
  }

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  int _findInitialBranchIndex() {
    final target = widget.initialBranchId;
    if (target != null) {
      final idx = widget.spec.branches.indexWhere((b) => b.branchId == target);
      if (idx >= 0) return idx;
    }
    return 0;
  }

  void _syncVerseMap() {
    if (identical(_lastVersesRef, widget.verses)) return;
    _lastVersesRef = widget.verses;
    _verseMap = {for (final v in widget.verses) v.verseNumber: v};
  }

  String _textFor(int verseNum, {int skipLeading = 0}) {
    final v = _verseMap[verseNum];
    if (v == null) return '';
    final clean = stripTrailingMarkerForDisplay(v.textUthmani);
    return skipLeading > 0 ? dropLeadingWords(clean, skipLeading) : clean;
  }

  void _fitToScreen() {
    if (_lastViewport.width <= 0) return;
    final fitScale = ((_lastViewport.width - 16) / _boardWidth).clamp(0.42, 1.0);
    final dx = (_lastViewport.width - _boardWidth * fitScale) / 2;
    _tc.value = Matrix4.identity()
      ..translateByDouble(dx, 12.0, 0.0, 1.0)
      ..scaleByDouble(fitScale, fitScale, 1.0, 1.0);
  }

  void _selectBranch(int nextIdx) {
    final clamped = nextIdx.clamp(0, widget.spec.branches.length - 1);
    if (clamped == _branchIdx) return;
    HapticFeedback.selectionClick();
    setState(() => _branchIdx = clamped);
    widget.onBranchChanged?.call(widget.spec.branches[clamped]);
    WidgetsBinding.instance.addPostFrameCallback((_) => _fitToScreen());
  }

  Color _onStroke(Color stroke) =>
      stroke.computeLuminance() > 0.45 ? const Color(0xFF1A140F) : Colors.white;

  Widget _stem(Color color, {double height = 18}) => Container(
        width: 2.8,
        height: height,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(2),
        ),
      );

  Widget _curves(int count, Color color, {double height = 28, bool inverted = false}) => SizedBox(
        width: double.infinity,
        height: height,
        child: CustomPaint(
          painter: _CanvasForkPainter(childCount: count, color: color, inverted: inverted),
        ),
      );

  Widget _pill(String label, Color stroke, Color fill, Color text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: stroke.withValues(alpha: 0.78), width: 1.3),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: text),
        ),
      );

  Widget _buildPosterNode(TreeVerseSlot slot, ThematicSwatch fallbackSwatch, {String? customText}) {
    final p = widget.palette;
    final vNum = slot.resolvedNumber(widget.isWarsh);
    final sw = slot.category != null ? p.swatch(slot.category!.colorKey) : fallbackSwatch;
    final raw = _verseMap[vNum];
    final body = customText ?? _textFor(vNum, skipLeading: slot.skipLeadingWords);
    final isPlaying = widget.playingVerse == vNum;
    final isHighlighted = widget.highlightedVerse == vNum;
    final isHidden = widget.hideMode != TreeHideMode.full && !widget.revealedVerses.contains(vNum);

    final shownText = (widget.hideMode == TreeHideMode.full || widget.revealedVerses.contains(vNum))
        ? body
        : (widget.hideMode == TreeHideMode.firstWords ? buildFirstWordsHint(body) : 'اضغط للكشف');

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (slot.nidaKind != null || slot.refrainGroup != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: _pill(
              slot.nidaKind != null
                  ? (slot.refrainIndex != null && slot.refrainTotal != null
                      ? '${slot.nidaKind!.labelAr} • ${formatNum(slot.refrainIndex!)}/${formatNum(slot.refrainTotal!)}'
                      : slot.nidaKind!.labelAr)
                  : 'تكرار ${formatNum(slot.refrainIndex ?? 1)}/${formatNum(slot.refrainTotal ?? 1)}',
              p.brandAccent,
              p.swatch(ThematicColorKey.deepGold).fill,
              p.swatch(ThematicColorKey.deepGold).text,
            ),
          ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => isHidden ? widget.onPeekVerse(vNum) : widget.onPlayVerse(vNum),
                onLongPress: () {
                  if (raw != null) widget.onInspectVerse?.call(raw, sw);
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
                  decoration: BoxDecoration(
                    color: isPlaying ? p.swatch(ThematicColorKey.slateTeal).fill : sw.fill,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: isPlaying ? p.playingGlow : (isHighlighted ? p.brandAccent : sw.stroke),
                      width: isPlaying ? 2.6 : 1.7,
                    ),
                    boxShadow: AtlasShadows.soft(p.isDark, tint: sw.stroke),
                  ),
                  child: Text(
                    shownText,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: isHidden && widget.hideMode != TreeHideMode.firstWords ? null : _fontFamily,
                      fontSize: 19.5 * widget.fontScale,
                      height: 1.85,
                      color: sw.text,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: -14,
              left: 14,
              child: GestureDetector(
                onTap: () {
                  if (raw != null) widget.onInspectVerse?.call(raw, sw);
                },
                child: AyahRosette(
                  label: formatNum(vNum),
                  strokeColor: p.brandAccent,
                  fillColor: p.bgSurface,
                  textColor: p.brandAccent,
                  size: 30,
                ),
              ),
            ),
            if (slot.cueKind != null && widget.showStoryIcons)
              Positioned(
                top: -24,
                right: 12,
                child: Tooltip(
                  message: slot.cueLabelAr ?? '',
                  child: AyahVisualCue(
                    kind: slot.cueKind!,
                    color: sw.stroke,
                    backgroundColor: p.bgSurface,
                    stickerMode: true,
                    size: 48,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildPosterBlock(TreeBlock block, TreeBranch branch, int index) {
    final p = widget.palette;
    final sw = p.swatch(branch.category?.colorKey ?? branch.colorKey);
    final isLast = index == branch.blocks.length - 1;

    return switch (block) {
      SingleBlock(:final slot) when !slot.appliesTo(widget.isWarsh) => const SizedBox.shrink(),
      SingleBlock(:final slot) => Column(
          children: [
            _stem(sw.stroke, height: 18),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: _buildPosterNode(slot, sw),
            ),
          ],
        ),
      ForkRowBlock(:final slots, :final stemHub, :final leadSlot, :final relation, :final relationLabelAr) => Builder(
          builder: (_) {
            final lead = leadSlot != null && leadSlot.appliesTo(widget.isWarsh) ? leadSlot : null;
            final active = slots.where((s) => s.appliesTo(widget.isWarsh)).toList();
            if (lead == null && active.isEmpty) return const SizedBox.shrink();

            final relColor = relation == TreeBlockRelation.contrast ? p.brandAccent : sw.stroke;
            final relText = relationLabelAr?.trim().isNotEmpty == true
                ? (relation != null && relation.symbol.isNotEmpty
                    ? '${relation.symbol} $relationLabelAr'
                    : relationLabelAr!)
                : (relation != null && relation != TreeBlockRelation.parallel
                    ? '${relation.symbol} ${relation.labelAr}'
                    : null);

            // On the spacious 780dp board, keep up to 3 siblings side-by-side cleanly!
            final rowSlices = <List<TreeVerseSlot>>[];
            for (var i = 0; i < active.length; i += 3) {
              rowSlices.add(active.sublist(i, math.min(i + 3, active.length)));
            }

            return Column(
              children: [
                _stem(sw.stroke, height: 18),
                if (lead != null) ...[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: _buildPosterNode(lead, sw),
                  ),
                  _stem(relColor, height: 12),
                ],
                if (relText != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: _pill(
                      relText,
                      relColor,
                      relation == TreeBlockRelation.contrast
                          ? p.swatch(ThematicColorKey.deepGold).fill
                          : p.bgSurface,
                      relation == TreeBlockRelation.contrast
                          ? p.swatch(ThematicColorKey.deepGold).text
                          : sw.text,
                    ),
                  ),
                if (stemHub != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 8),
                      decoration: BoxDecoration(
                        color: p.bgSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.brandAccent, width: 2.2),
                      ),
                      child: Text(
                        sliceLeadingWords(_textFor(stemHub.resolvedNumber(widget.isWarsh)), stemHub.leadingWords),
                        textDirection: TextDirection.rtl,
                        style: TextStyle(fontFamily: _fontFamily, fontSize: 22 * widget.fontScale, color: p.textPrimary),
                      ),
                    ),
                  ),
                for (var ri = 0; ri < rowSlices.length; ri++) ...[
                  if (rowSlices[ri].length > 1) _curves(rowSlices[ri].length, relColor, height: 28),
                  if (rowSlices[ri].any((s) => (s.edgeLabelAr ?? '').trim().isNotEmpty))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        textDirection: TextDirection.rtl,
                        children: [
                          for (var ci = 0; ci < rowSlices[ri].length; ci++) ...[
                            if (ci > 0) const SizedBox(width: 18),
                            Expanded(
                              child: Center(
                                child: (rowSlices[ri][ci].edgeLabelAr ?? '').trim().isNotEmpty
                                    ? _pill(rowSlices[ri][ci].edgeLabelAr!, sw.stroke, p.bgSurface, sw.text)
                                    : const SizedBox.shrink(),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  Row(
                    textDirection: TextDirection.rtl,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var ci = 0; ci < rowSlices[ri].length; ci++) ...[
                        if (ci > 0) const SizedBox(width: 18),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: _buildPosterNode(rowSlices[ri][ci], sw),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (rowSlices[ri].length > 1 && (!isLast || ri < rowSlices.length - 1))
                    _curves(rowSlices[ri].length, sw.stroke, height: 24, inverted: true),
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
          builder: (_) {
            final rSw = p.swatch(rightColor);
            final lSw = p.swatch(leftColor);
            if (splitVerse != null && rightClause != null && leftClause != null) {
              final vn = widget.isWarsh ? (splitWarshVerse ?? splitVerse) : splitVerse;
              final raw = _verseMap[vn];
              if (raw == null) return const SizedBox.shrink();
              final full = raw.textUthmani;
              final rt = stripTrailingMarkerForDisplay(sliceWordRange(full, rightClause.startWord, rightClause.endWord)).trim();
              final lt = stripTrailingMarkerForDisplay(sliceWordRange(full, leftClause.startWord, leftClause.endWord)).trim();
              return Column(
                children: [
                  _stem(p.brandAccent, height: 18),
                  _pill('⇄ $labelAr', p.brandAccent, p.swatch(ThematicColorKey.deepGold).fill, p.swatch(ThematicColorKey.deepGold).text),
                  _curves(2, p.brandAccent, height: 28),
                  Row(
                    textDirection: TextDirection.rtl,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(color: rSw.stroke, borderRadius: BorderRadius.circular(14)),
                              child: Text(rightHeaderAr, textAlign: TextAlign.center, style: TextStyle(color: _onStroke(rSw.stroke), fontSize: 15, fontWeight: FontWeight.w800)),
                            ),
                            const SizedBox(height: 24),
                            _buildPosterNode(TreeVerseSlot(verse: vn, cueKind: rightClause.cueKind, cueLabelAr: rightClause.cueLabelAr), rSw, customText: rt),
                          ],
                        ),
                      ),
                      const SizedBox(width: 22),
                      Expanded(
                        child: Column(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(color: lSw.stroke, borderRadius: BorderRadius.circular(14)),
                              child: Text(leftHeaderAr, textAlign: TextAlign.center, style: TextStyle(color: _onStroke(lSw.stroke), fontSize: 15, fontWeight: FontWeight.w800)),
                            ),
                            const SizedBox(height: 24),
                            _buildPosterNode(TreeVerseSlot(verse: vn, cueKind: leftClause.cueKind, cueLabelAr: leftClause.cueLabelAr), lSw, customText: lt),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              );
            }
            final rList = widget.isWarsh ? rightWarshVerses : rightVerses;
            final lList = widget.isWarsh ? leftWarshVerses : leftVerses;
            return Column(
              children: [
                _stem(p.brandAccent, height: 18),
                _pill('⇄ $labelAr', p.brandAccent, p.swatch(ThematicColorKey.deepGold).fill, p.swatch(ThematicColorKey.deepGold).text),
                _curves(2, p.brandAccent, height: 28),
                Row(
                  textDirection: TextDirection.rtl,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(color: rSw.stroke, borderRadius: BorderRadius.circular(14)),
                            child: Text(rightHeaderAr, textAlign: TextAlign.center, style: TextStyle(color: _onStroke(rSw.stroke), fontSize: 15, fontWeight: FontWeight.w800)),
                          ),
                          for (final vn in rList) ...[
                            _stem(rSw.stroke, height: 18),
                            _buildPosterNode(TreeVerseSlot(verse: vn, cueKind: verseCues[vn]), rSw),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 22),
                    Expanded(
                      child: Column(
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(color: lSw.stroke, borderRadius: BorderRadius.circular(14)),
                            child: Text(leftHeaderAr, textAlign: TextAlign.center, style: TextStyle(color: _onStroke(lSw.stroke), fontSize: 15, fontWeight: FontWeight.w800)),
                          ),
                          for (final vn in lList) ...[
                            _stem(lSw.stroke, height: 18),
                            _buildPosterNode(TreeVerseSlot(verse: vn, cueKind: verseCues[vn]), lSw),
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
    final branches = widget.spec.branches;
    if (branches.isEmpty) return const SizedBox.shrink();
    final safeIdx = _branchIdx.clamp(0, branches.length - 1);
    final branch = branches[safeIdx];
    final sw = p.swatch(branch.category?.colorKey ?? branch.colorKey);
    final range = widget.isWarsh ? branch.warshRange : branch.hafsRange;

    return Column(
      children: [
        // Compact horizontal branch switcher strip
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            itemCount: branches.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final b = branches[i];
              final sel = i == safeIdx;
              final bSw = p.swatch(b.category?.colorKey ?? b.colorKey);
              return InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => _selectBranch(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                  decoration: BoxDecoration(
                    color: sel ? bSw.stroke : p.bgElevated,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: sel ? bSw.stroke : p.borderSubtle),
                  ),
                  child: Text(
                    '${formatNum(i + 1)}. ${b.titleAr}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: sel ? _onStroke(bSw.stroke) : p.textSecondary,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              _lastViewport = Size(constraints.maxWidth, constraints.maxHeight);
              if (!_initialFitDone && constraints.maxWidth > 0) {
                _initialFitDone = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _fitToScreen();
                });
              }
              Widget buildBoard() => SizedBox(
                    width: _boardWidth,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
                      child: Column(
                        children: [
                          // Poster header medallion
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(24, 20, 24, 18),
                            decoration: BoxDecoration(
                              gradient: sw.softGradient,
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(color: sw.stroke, width: 2.2),
                              boxShadow: AtlasShadows.elevated(p.isDark),
                            ),
                            child: Row(
                              textDirection: TextDirection.rtl,
                              children: [
                                AyahVisualCue(
                                  kind: branch.headerCue,
                                  color: sw.stroke,
                                  backgroundColor: p.bgSurface,
                                  stickerMode: true,
                                  size: 62,
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${formatNum(safeIdx + 1)}. ${branch.titleAr}',
                                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.textPrimary),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${branch.hintAr}  •  آيات ${formatNum(range.$1)}–${formatNum(range.$2)}',
                                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                ElevatedButton.icon(
                                  onPressed: () => widget.onPlayBranch(branch),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: p.brandPrimary,
                                    foregroundColor: p.brandPrimaryText,
                                  ),
                                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                  label: const Text('استمع'),
                                ),
                              ],
                            ),
                          ),
                          for (var bi = 0; bi < branch.blocks.length; bi++)
                            _buildPosterBlock(branch.blocks[bi], branch, bi),
                        ],
                      ),
                    ),
                  );

              return Stack(
                children: [
                  if (_directScrollMode)
                    SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: buildBoard(),
                      ),
                    )
                  else
                    GestureDetector(
                      onDoubleTap: _fitToScreen,
                      child: InteractiveViewer(
                        transformationController: _tc,
                        constrained: false,
                        minScale: 0.42,
                        maxScale: 2.2,
                        boundaryMargin: const EdgeInsets.all(160),
                        child: buildBoard(),
                      ),
                    ),
                  // Floating scroll/zoom & prev/next controls
                  Positioned(
                    bottom: 14,
                    left: 12,
                    right: 12,
                    child: Row(
                      children: [
                        _canvasCtrlBtn(Icons.chevron_right_rounded, 'السابق', safeIdx > 0 ? () => _selectBranch(safeIdx - 1) : null),
                        const Spacer(),
                        _canvasCtrlBtn(
                          _directScrollMode ? Icons.zoom_in_rounded : Icons.swipe_rounded,
                          _directScrollMode ? 'تكبير حر' : 'تمرير مباشر',
                          () {
                            setState(() => _directScrollMode = !_directScrollMode);
                            if (!_directScrollMode) {
                              WidgetsBinding.instance.addPostFrameCallback((_) => _fitToScreen());
                            }
                          },
                        ),
                        if (!_directScrollMode) ...[
                          const SizedBox(width: 6),
                          _canvasCtrlBtn(Icons.fit_screen_rounded, 'ملاءمة', _fitToScreen),
                        ],
                        const Spacer(),
                        _canvasCtrlBtn(Icons.chevron_left_rounded, 'التالي', safeIdx < branches.length - 1 ? () => _selectBranch(safeIdx + 1) : null),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _canvasCtrlBtn(IconData icon, String? label, VoidCallback? onTap) {
    final p = widget.palette;
    return Material(
      color: p.bgSurface.withValues(alpha: onTap == null ? 0.55 : 0.94),
      borderRadius: BorderRadius.circular(999),
      elevation: onTap == null ? 0 : 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: label != null ? 11 : 8, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: onTap == null ? p.textMuted : p.brandPrimary),
              if (label != null) ...[
                const SizedBox(width: 4),
                Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: onTap == null ? p.textMuted : p.textPrimary)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CanvasForkPainter extends CustomPainter {
  _CanvasForkPainter({required this.childCount, required this.color, this.inverted = false});
  final int childCount;
  final Color color;
  final bool inverted;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.78)
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final midX = size.width / 2;
    final startY = inverted ? size.height : 0.0;
    final endY = inverted ? 0.0 : size.height;

    for (var i = 0; i < childCount; i++) {
      final bx = size.width * ((i + 0.5) / childCount);
      final path = Path()
        ..moveTo(midX, startY)
        ..cubicTo(
          midX,
          inverted ? size.height * 0.45 : size.height * 0.55,
          bx,
          inverted ? size.height * 0.65 : size.height * 0.35,
          bx,
          endY,
        );
      canvas.drawPath(path, paint);
      if (!inverted) {
        final arrow = Path()
          ..moveTo(bx - 5, endY - 6)
          ..lineTo(bx, endY - 1)
          ..lineTo(bx + 5, endY - 6);
        canvas.drawPath(arrow, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CanvasForkPainter oldDelegate) =>
      oldDelegate.childCount != childCount || oldDelegate.color != color || oldDelegate.inverted != inverted;
}
