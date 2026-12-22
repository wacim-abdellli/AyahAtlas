import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_visual_cue.dart';
import '../../core/widgets/go_to_ayah_sheet.dart';
import '../../core/widgets/immersive_quran_player.dart';
import '../../core/widgets/surah_mind_map_tree.dart';
import '../../core/widgets/verse_study_sheet.dart';
import '../app_shell/view_models/app_view_model.dart';
import '../memorization/guided_branch_sheet.dart';
import 'study_sheets.dart';

class TreeStudyScreen extends StatefulWidget {
  const TreeStudyScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  State<TreeStudyScreen> createState() => _TreeStudyScreenState();
}

class _TreeStudyScreenState extends State<TreeStudyScreen> {
  final ScrollController _treeScrollController = ScrollController();
  final Map<int, Offset> _activePointers = {};
  double? _pinchStartDistance;
  double _pinchStartZoom = 1.0;
  double _zoomFactor = 1.0;

  String? _jumpBranchId;
  int? _jumpVerseNumber;
  int? _highlightedVerse;
  int _jumpNonce = 0;
  bool _resumeBannerDismissed = false;
  bool _memorizeMode = false;
  bool _showStoryIcons = true;
  AyahCategory? _categoryFilter;
  int _lastSurahSeen = -1;

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  void _jumpToVerse(int verseNum) {
    String? branchId;
    for (final b in vm.activeSurah.branches) {
      final r = vm.isWarsh ? b.warshRange : b.hafsRange;
      if (verseNum >= r.$1 && verseNum <= r.$2) {
        branchId = b.branchId;
        break;
      }
    }
    setState(() {
      _jumpBranchId = branchId;
      _jumpVerseNumber = verseNum;
      _highlightedVerse = verseNum;
      _resumeBannerDismissed = true;
      _jumpNonce++;
    });
    vm.recordReadingPosition(
      surahNumber: vm.activeSurah.surahNumber,
      verseNumber: verseNum,
      branchId: branchId,
    );
  }

  Future<void> _openGoToAyah() async {
    final maxVerse = vm.isWarsh ? vm.activeSurah.warshCount : vm.activeSurah.hafsCount;
    final saved = vm.readingPositionFor(vm.activeSurah.surahNumber)?.verseNumber;
    final bms = vm.bookmarksForSurah(vm.activeSurah.surahNumber);
    final chosen = await showGoToAyahSheet(
      context: context,
      palette: p,
      surahNameAr: vm.activeSurah.nameAr,
      maxVerse: maxVerse,
      savedVerse: saved,
      surahBookmarks: bms,
    );
    if (chosen != null && mounted) {
      _jumpToVerse(chosen);
    }
  }

  @override
  void dispose() {
    _treeScrollController.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent e) {
    _activePointers[e.pointer] = e.position;
    if (_activePointers.length == 2) {
      final pts = _activePointers.values.toList();
      _pinchStartDistance = (pts[0] - pts[1]).distance;
      _pinchStartZoom = _zoomFactor;
    }
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (!_activePointers.containsKey(e.pointer)) return;
    _activePointers[e.pointer] = e.position;
    if (_activePointers.length == 2 && _pinchStartDistance != null && _pinchStartDistance! > 16) {
      final pts = _activePointers.values.toList();
      final dist = (pts[0] - pts[1]).distance;
      final next = (_pinchStartZoom * (dist / _pinchStartDistance!)).clamp(0.72, 1.55);
      if ((next - _zoomFactor).abs() > 0.015) {
        setState(() => _zoomFactor = next);
      }
    }
  }

  void _onPointerUpOrCancel(PointerEvent e) {
    _activePointers.remove(e.pointer);
    if (_activePointers.length < 2) {
      _pinchStartDistance = null;
    }
  }

  void _openDisplaySheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.lg)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('إعدادات العرض', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
              const SizedBox(height: 14),
              Text('حجم الخط القرآني', style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w700)),
              const SizedBox(height: AtlasSpacing.xs),
              Row(
                children: [
                  for (final entry in [(0.86, 'صغير'), (1.0, 'وسط'), (1.16, 'كبير')])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Center(child: Text(entry.$2)),
                          selected: (vm.fontScale - entry.$1).abs() < 0.05,
                          selectedColor: p.brandPrimary,
                          labelStyle: TextStyle(
                            color: (vm.fontScale - entry.$1).abs() < 0.05 ? p.brandPrimaryText : p.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) {
                            vm.setFontScale(entry.$1);
                            Navigator.pop(ctx);
                          },
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AtlasSpacing.md),
              Text('مستوى الأيقونات والبساطة', style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w700)),
              const SizedBox(height: AtlasSpacing.xs),
              Wrap(
                spacing: AtlasSpacing.xs,
                children: [
                  for (final entry in [
                    (ComplexityLevel.simple, 'مبسّط (مع أسماء الأيقونات)'),
                    (ComplexityLevel.standard, 'قياسي'),
                    (ComplexityLevel.advanced, 'متقدم (بدون أيقونات)'),
                  ])
                    ChoiceChip(
                      label: Text(entry.$2),
                      selected: vm.complexity == entry.$1,
                      selectedColor: p.brandPrimary,
                      labelStyle: TextStyle(
                        color: vm.complexity == entry.$1 ? p.brandPrimaryText : p.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) {
                        vm.setComplexity(entry.$1);
                        Navigator.pop(ctx);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final audioRes = vm.audioResolution;
    if (_lastSurahSeen != vm.activeSurah.surahNumber) {
      _lastSurahSeen = vm.activeSurah.surahNumber;
      _resumeBannerDismissed = false;
      _highlightedVerse = null;
    }
    final savedPos = vm.readingPositionFor(vm.activeSurah.surahNumber);
    final showResumeBanner = !_resumeBannerDismissed && savedPos != null && savedPos.verseNumber > 1;
    return Stack(
      children: [
        Column(
          children: [
            // Clean 2-Zone Editorial Header (~94px max — zero cramped icons!)
            Container(
              decoration: BoxDecoration(
                color: p.bgSurface,
                border: Border(bottom: BorderSide(color: p.borderSubtle, width: 0.8)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: vm.closeMap,
                        icon: Icon(Icons.arrow_back, color: p.brandPrimary),
                        visualDensity: VisualDensity.compact,
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                vm.activeSurah.nameAr,
                                overflow: TextOverflow.ellipsis,
                                style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: p.bgElevated,
                                borderRadius: AtlasRadii.pillBorder,
                                border: Border.all(color: p.brandAccent.withValues(alpha: 0.55)),
                              ),
                              child: Text(
                                '${vm.riwaya.shortLabelAr} ${formatNum(vm.isWarsh ? vm.activeSurah.warshCount : vm.activeSurah.hafsCount)}',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: p.brandAccent),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          if (vm.playingVerse != null) {
                            showImmersiveQuranPlayer(context: context, vm: vm, palette: p);
                          } else {
                            vm.playSurah();
                          }
                        },
                        tooltip: 'المشغّل الصوتي',
                        icon: Icon(
                          vm.playingVerse != null && !vm.isAudioPaused
                              ? Icons.graphic_eq_rounded
                              : Icons.play_circle_filled_rounded,
                          color: p.brandPrimary,
                          size: 25,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        onPressed: _openGoToAyah,
                        tooltip: 'انتقال إلى آية',
                        icon: Icon(Icons.numbers_rounded, color: p.brandPrimary, size: 22),
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        onPressed: _openDisplaySheet,
                        tooltip: 'إعدادات العرض',
                        icon: Icon(Icons.tune_rounded, color: p.brandPrimary, size: 21),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
                      children: [
                        _toolPill(
                          icon: switch (vm.viewMode) {
                            MapViewMode.tree => Icons.account_tree_rounded,
                            MapViewMode.overview => Icons.view_agenda_outlined,
                            MapViewMode.linear => Icons.menu_book_rounded,
                          },
                          label: switch (vm.viewMode) {
                            MapViewMode.tree => 'شجرة ▾',
                            MapViewMode.overview => 'مخطط ▾',
                            MapViewMode.linear => 'متسلسل ▾',
                          },
                          onTap: () {
                            final next = switch (vm.viewMode) {
                              MapViewMode.tree => MapViewMode.overview,
                              MapViewMode.overview => MapViewMode.linear,
                              MapViewMode.linear => MapViewMode.tree,
                            };
                            vm.setViewMode(next);
                          },
                        ),
                        const SizedBox(width: 6),
                        _toolPill(
                          icon: Icons.format_list_bulleted_rounded,
                          label: 'فهرس المقاطع (${formatNum(vm.activeSurah.branches.length)})',
                          onTap: () async {
                            final chosen = await showSurahSectionsSheet(
                              context: context,
                              spec: vm.activeSurah,
                              isWarsh: vm.isWarsh,
                              palette: p,
                              branchProgress: vm.activeSurahBranchProgress,
                            );
                            if (chosen != null && mounted) {
                              setState(() {
                                _jumpBranchId = chosen;
                                _jumpVerseNumber = null;
                                _jumpNonce++;
                              });
                            }
                          },
                        ),
                        if (vm.viewMode == MapViewMode.tree) ...[
                          const SizedBox(width: 6),
                          _toolPill(
                            icon: _showStoryIcons ? Icons.auto_awesome_rounded : Icons.auto_awesome_outlined,
                            label: 'رموز القصة',
                            active: _showStoryIcons,
                            onTap: () => setState(() => _showStoryIcons = !_showStoryIcons),
                          ),
                          const SizedBox(width: 6),
                          _toolPill(
                            icon: _memorizeMode ? Icons.visibility_off_rounded : Icons.visibility_off_outlined,
                            label: 'وضع الحفظ',
                            active: _memorizeMode,
                            onTap: () {
                              setState(() => _memorizeMode = !_memorizeMode);
                              if (!_memorizeMode) vm.setHideMode(TreeHideMode.full);
                            },
                          ),
                          const SizedBox(width: 6),
                          _toolPill(
                            icon: Icons.palette_outlined,
                            label: _categoryFilter != null ? _categoryFilter!.labelAr : 'دليل الألوان',
                            active: _categoryFilter != null,
                            onTap: () => showColorLegendSheet(context: context, palette: p),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (showResumeBanner)
              Container(
                margin: const EdgeInsets.fromLTRB(12, 6, 12, 2),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: p.swatch(ThematicColorKey.deepGold).fill,
                  borderRadius: AtlasRadii.mdBorder,
                  border: Border.all(color: p.brandAccent.withValues(alpha: 0.55)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.history_rounded, size: 17, color: p.brandAccent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'توقفت عند الآية ${formatNum(savedPos.verseNumber)}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.swatch(ThematicColorKey.deepGold).text),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: () => _jumpToVerse(savedPos.verseNumber),
                      child: Text('استأنف', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.brandPrimary)),
                    ),
                    InkWell(
                      onTap: () => setState(() => _resumeBannerDismissed = true),
                      child: Icon(Icons.close, size: 16, color: p.textMuted),
                    ),
                  ],
                ),
              ),

            if (!audioRes.available)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: p.swatch(ThematicColorKey.amberOchre).fill,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.swatch(ThematicColorKey.amberOchre).stroke),
                ),
                child: Text(
                  audioRes.reasonAr,
                  style: TextStyle(fontSize: 11, color: p.swatch(ThematicColorKey.amberOchre).text),
                ),
              ),

            Expanded(
              child: vm.loadingVerses
                  ? const Center(child: CircularProgressIndicator())
                  : vm.loadError != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AtlasSpacing.xl),
                            child: Text(vm.loadError!, textAlign: TextAlign.center, style: TextStyle(color: p.error)),
                          ),
                        )
                      : vm.viewMode == MapViewMode.tree
                          ? Listener(
                              onPointerDown: _onPointerDown,
                              onPointerMove: _onPointerMove,
                              onPointerUp: _onPointerUpOrCancel,
                              onPointerCancel: _onPointerUpOrCancel,
                              child: SurahMindMapTree(
                                spec: vm.activeSurah,
                                verses: vm.verses,
                                isWarsh: vm.isWarsh,
                                riwaya: vm.riwaya,
                                palette: p,
                                complexity: vm.complexity,
                                hideMode: vm.hideMode,
                                fontScale: (vm.fontScale * _zoomFactor).clamp(0.7, 1.85),
                                playingVerse: vm.playingVerse,
                                isAudioPaused: vm.isAudioPaused,
                                revealedVerses: vm.revealedVerses,
                                revealedClozeWords: vm.revealedClozeWords,
                                branchProgress: vm.activeSurahBranchProgress,
                                focusBranchId: vm.focusBranchId,
                                jumpBranchId: _jumpBranchId,
                                jumpVerseNumber: _jumpVerseNumber,
                                highlightedVerse: _highlightedVerse,
                                jumpNonce: _jumpNonce,
                                scrollController: _treeScrollController,
                                activeCategoryFilter: _categoryFilter,
                                memorizeMode: _memorizeMode,
                                showStoryIcons: _showStoryIcons,
                                padding: EdgeInsets.fromLTRB(10, 8, 10, _memorizeMode ? 96 : 28),
                                onVisibleVerseChanged: (vNum, bId) => vm.recordReadingPosition(
                                  surahNumber: vm.activeSurah.surahNumber,
                                  verseNumber: vNum,
                                  branchId: bId,
                                ),
                                onPlayVerse: vm.playVerse,
                                onPlayBranch: vm.playBranch,
                                onPeekVerse: vm.peekVerse,
                                onRevealClozeWord: vm.revealClozeWord,
                                onInspectVerse: (verse, sw) => showVerseStudySheet(
                                  context: context,
                                  spec: vm.activeSurah,
                                  verse: verse,
                                  isWarsh: vm.isWarsh,
                                  riwaya: vm.riwaya,
                                  palette: p,
                                  swatch: sw,
                                  isPlaying: vm.playingVerse == verse.verseNumber,
                                  initialTafsir: vm.defaultTafsir,
                                  isHiddenInTree: vm.hideMode != TreeHideMode.full &&
                                      !vm.revealedVerses.contains(verse.verseNumber),
                                  isBookmarked: vm.isBookmarked(vm.activeSurah.surahNumber, verse.verseNumber),
                                  onToggleBookmark: () => vm.toggleBookmark(
                                    surahNumber: vm.activeSurah.surahNumber,
                                    verseNumber: verse.verseNumber,
                                  ),
                                  onPlayToggle: () => vm.playVerse(verse.verseNumber),
                                  onRevealOrFocus: () => vm.peekVerse(verse.verseNumber),
                                ),
                                onStartGuidedBranch: (branchIdx) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => GuidedBranchSessionScreen(
                                        vm: vm,
                                        palette: p,
                                        branchIndex: branchIdx,
                                      ),
                                    ),
                                  );
                                },
                                onRateBranch: vm.rateBranchRecall,
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                              itemCount: vm.activeSurah.branches.length,
                              itemBuilder: (context, i) {
                                final b = vm.activeSurah.branches[i];
                                final sw = p.swatch(b.colorKey);
                                final r = vm.isWarsh ? b.warshRange : b.hafsRange;
                                if (vm.viewMode == MapViewMode.overview) {
                                  return Container(
                                    margin: const EdgeInsets.symmetric(vertical: 5),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      gradient: sw.softGradient,
                                      borderRadius: AtlasRadii.mdBorder,
                                      border: Border.all(color: sw.stroke, width: 1.5),
                                    ),
                                    child: Row(
                                      children: [
                                        AyahVisualCue(
                                          kind: b.headerCue,
                                          color: sw.stroke,
                                          backgroundColor: p.bgSurface,
                                          size: 36,
                                        ),
                                        const SizedBox(width: AtlasSpacing.sm),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      '${formatNum(i + 1)}. ${b.titleAr}',
                                                      style: AtlasTypography.body(sw.text, size: 14.5, weight: FontWeight.w700),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Directionality(
                                                    textDirection: TextDirection.ltr,
                                                    child: Text(
                                                      '(${formatNum(r.$1)}–${formatNum(r.$2)})',
                                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: sw.stroke),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 3),
                                              Text(b.hintAr, style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500)),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }

                                final list = vm.verses
                                    .where((v) => v.verseNumber >= r.$1 && v.verseNumber <= r.$2)
                                    .toList();
                                // Build exact per-ayah slot lookup so EVERY ayah displays its own 3D scene icon!
                                final slotByVerse = <int, TreeVerseSlot>{};
                                for (final blk in b.blocks) {
                                  switch (blk) {
                                    case SingleBlock(:final slot):
                                      slotByVerse[slot.resolvedNumber(vm.isWarsh)] = slot;
                                    case ForkRowBlock(:final slots):
                                      for (final s in slots) {
                                        slotByVerse[s.resolvedNumber(vm.isWarsh)] = s;
                                      }
                                    case ContrastColumnsBlock():
                                      break;
                                  }
                                }
                                AyahCueKind? fallbackCueForLinear(int vNum) {
                                  if (vm.activeSurah.surahNumber == 78) {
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
                                      _ => b.headerCue,
                                    };
                                  }
                                  return b.headerCue;
                                }
                                return Container(
                                  margin: const EdgeInsets.symmetric(vertical: 6),
                                  decoration: BoxDecoration(
                                    color: p.bgSurface,
                                    borderRadius: AtlasRadii.mdBorder,
                                    border: Border.all(color: p.borderSubtle),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: AtlasRadii.mdBorder,
                                    child: IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Container(width: 4, color: sw.stroke),
                                          Expanded(
                                            child: Padding(
                                              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                                children: [
                                                  Row(
                                                    children: [
                                                      AyahVisualCue(
                                                        kind: b.headerCue,
                                                        color: sw.stroke,
                                                        backgroundColor: sw.fill,
                                                        stickerMode: true,
                                                        size: 32,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Flexible(
                                                        child: Text(
                                                          b.titleAr,
                                                          style: AtlasTypography.caption(sw.text, weight: FontWeight.w800).copyWith(fontSize: 14),
                                                          overflow: TextOverflow.ellipsis,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Directionality(
                                                        textDirection: TextDirection.ltr,
                                                        child: Text(
                                                          '(${formatNum(r.$1)}–${formatNum(r.$2)})',
                                                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: sw.stroke),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: AtlasSpacing.xs),
                                                  for (var vi = 0; vi < list.length; vi++) ...[
                                                    if (vi > 0)
                                                      Divider(height: 12, thickness: 0.7, color: p.borderSubtle),
                                                    Builder(
                                                      builder: (_) {
                                                        final v = list[vi];
                                                        final slot = slotByVerse[v.verseNumber];
                                                        final cue = slot?.cueKind ?? fallbackCueForLinear(v.verseNumber)!;
                                                        final cueLabel = slot?.cueLabelAr;
                                                        final isPlaying = vm.playingVerse == v.verseNumber;
                                                        return InkWell(
                                                          borderRadius: BorderRadius.circular(10),
                                                          onTap: () => vm.playVerse(v.verseNumber),
                                                          onLongPress: () => showVerseStudySheet(
                                                            context: context,
                                                            spec: vm.activeSurah,
                                                            verse: v,
                                                            isWarsh: vm.isWarsh,
                                                            riwaya: vm.riwaya,
                                                            palette: p,
                                                            swatch: sw,
                                                            isPlaying: isPlaying,
                                                            initialTafsir: vm.defaultTafsir,
                                                            isHiddenInTree: false,
                                                            isBookmarked: vm.isBookmarked(vm.activeSurah.surahNumber, v.verseNumber),
                                                            onToggleBookmark: () => vm.toggleBookmark(
                                                              surahNumber: vm.activeSurah.surahNumber,
                                                              verseNumber: v.verseNumber,
                                                            ),
                                                            onPlayToggle: () => vm.playVerse(v.verseNumber),
                                                            onRevealOrFocus: () {},
                                                          ),
                                                          child: AnimatedContainer(
                                                            duration: AtlasMotion.fast,
                                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                                                            decoration: BoxDecoration(
                                                              color: isPlaying ? p.swatch(ThematicColorKey.slateTeal).fill : Colors.transparent,
                                                              borderRadius: BorderRadius.circular(10),
                                                            ),
                                                            child: Row(
                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                              textDirection: TextDirection.rtl,
                                                              children: [
                                                                if (vm.complexity != ComplexityLevel.advanced) ...[
                                                                  Padding(
                                                                    padding: const EdgeInsets.only(top: 4),
                                                                    child: Tooltip(
                                                                      message: cueLabel ?? '',
                                                                      child: AyahVisualCue(
                                                                        kind: cue,
                                                                        color: sw.stroke,
                                                                        backgroundColor: p.bgSurface,
                                                                        stickerMode: true,
                                                                        size: 38,
                                                                        caption: vm.complexity == ComplexityLevel.simple ? cueLabel : null,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  const SizedBox(width: 10),
                                                                ],
                                                                Expanded(
                                                                  child: Text(
                                                                    '${stripTrailingMarkerForDisplay(v.textUthmani)} ﴿${formatNum(v.verseNumber)}﴾',
                                                                    textAlign: TextAlign.right,
                                                                    textDirection: TextDirection.rtl,
                                                                    style: AtlasTypography.quranLinear(
                                                                      isWarsh: vm.isWarsh,
                                                                      riwaya: vm.riwaya,
                                                                      color: p.textPrimary,
                                                                      size: 20.5 * vm.fontScale,
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),

        if (_memorizeMode && vm.viewMode == MapViewMode.tree)
          Positioned(
            bottom: 12,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.bgSurface,
                borderRadius: AtlasRadii.lgBorder,
                border: Border.all(color: p.brandAccent.withValues(alpha: 0.55)),
                boxShadow: AtlasShadows.elevated(p.isDark),
              ),
              child: Row(
                children: [
                  _hideBtn(TreeHideMode.full, 'ظاهر'),
                  _hideBtn(TreeHideMode.firstWords, 'أول كلمة'),
                  _hideBtn(TreeHideMode.cloze, 'فراغات'),
                  _hideBtn(TreeHideMode.hidden, 'مخفي'),
                ],
              ),
            ),
          ),
        if ((_zoomFactor - 1.0).abs() > 0.04 && vm.viewMode == MapViewMode.tree)
          Positioned(
            bottom: 14,
            left: 14,
            child: FloatingActionButton.extended(
              heroTag: 'resetZoom',
              backgroundColor: p.brandPrimary,
              foregroundColor: p.brandPrimaryText,
              onPressed: () => setState(() => _zoomFactor = 1.0),
              icon: const Icon(Icons.fit_screen, size: 18),
              label: Text('إعادة ضبط (${formatNum((_zoomFactor * 100).round())}%)', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ),
      ],
    );
  }

  Widget _toolPill({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
  }) =>
      InkWell(
        borderRadius: AtlasRadii.pillBorder,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
          decoration: BoxDecoration(
            color: active ? p.brandPrimary : p.bgElevated,
            borderRadius: AtlasRadii.pillBorder,
            border: Border.all(color: active ? p.brandPrimary : p.borderSubtle),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: active ? p.brandPrimaryText : p.brandPrimary),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: active ? p.brandPrimaryText : p.textPrimary,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _hideBtn(TreeHideMode mode, String label) {
    final active = vm.hideMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => vm.setHideMode(mode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: active ? p.bgSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: active && !p.isDark
                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? p.brandPrimary : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
