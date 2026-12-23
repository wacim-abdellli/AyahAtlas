import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_visual_cue.dart';
import '../../core/widgets/go_to_ayah_sheet.dart';
import '../../core/widgets/icon_style_picker_sheet.dart';
import '../../core/widgets/surah_mind_map_tree.dart';
import '../../core/widgets/verse_study_sheet.dart';
import '../../core/widgets/wide_branch_canvas.dart';
import '../app_shell/view_models/app_view_model.dart';
import '../memorization/guided_branch_sheet.dart';
import '../memorization/surah_mastery_exam_screen.dart';
import '../recite/recite_sheet.dart';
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
  bool _isScrolledDown = false;
  bool _memorizeMode = false;
  AyahCategory? _categoryFilter;
  int _lastSurahSeen = -1;

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  void _jumpToVerse(int verseNum, {MapViewMode? switchToMode}) {
    String? branchId;
    for (final b in vm.activeSurah.branches) {
      final r = vm.isWarsh ? b.warshRange : b.hafsRange;
      if (verseNum >= r.$1 && verseNum <= r.$2) {
        branchId = b.branchId;
        break;
      }
    }
    if (switchToMode != null && vm.viewMode != switchToMode) {
      vm.setViewMode(switchToMode);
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
    // Clear the subtle highlight ring smoothly after 3 seconds.
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && _highlightedVerse == verseNum) {
        setState(() => _highlightedVerse = null);
      }
    });
  }

  void _openModePickerSheet() {
    final modes = [
      (MapViewMode.tree, Icons.account_tree_rounded, 'شجرة تفاعلية', 'آيات متفرعة مع مقابلات وروابط المعاني'),
      (MapViewMode.canvas, Icons.hub_outlined, 'لوحة شجرية', 'عرض واسع للمقطع مع تكبير أو تمرير مباشر'),
      (MapViewMode.overview, Icons.table_rows_rounded, 'جدول المقاطع', 'فهرس تفصيلي مع التقدّم والانتقال السريع'),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.lg)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('اختر طريقة العرض', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
              const SizedBox(height: 10),
              for (final (mode, icon, title, sub) in modes) ...[
                Material(
                  color: vm.viewMode == mode ? p.brandPrimary.withValues(alpha: 0.10) : Colors.transparent,
                  borderRadius: AtlasRadii.mdBorder,
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: AtlasRadii.mdBorder,
                      side: BorderSide(
                        color: vm.viewMode == mode ? p.brandPrimary : p.borderSubtle,
                        width: vm.viewMode == mode ? 1.4 : 0.8,
                      ),
                    ),
                    leading: Icon(icon, color: p.brandPrimary, size: 22),
                    title: Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: p.textPrimary, fontSize: 14.5)),
                    subtitle: Text(sub, style: TextStyle(fontSize: 11.5, color: p.textSecondary)),
                    trailing: vm.viewMode == mode
                        ? Icon(Icons.check_circle_rounded, color: p.brandPrimary, size: 20)
                        : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      vm.setViewMode(mode);
                    },
                  ),
                ),
                const SizedBox(height: 7),
              ],
            ],
          ),
        ),
      ),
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
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.lg)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('إعدادات العرض والألوان', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.style_rounded, color: p.brandPrimary),
                  title: Text('نمط رموز الآيات', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textPrimary)),
                  subtitle: Text(
                    '${vm.iconStyle.labelAr} • ${vm.iconStyle.subtitleAr}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: p.textMuted),
                  ),
                  trailing: Icon(Icons.chevron_left_rounded, color: p.textMuted),
                  onTap: () {
                    Navigator.pop(ctx);
                    showIconStylePickerSheet(context: context, vm: vm, palette: p);
                  },
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: p.brandPrimary,
                  title: Text('وضع الحفظ والإخفاء', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textPrimary)),
                  subtitle: Text('شريط إظهار أول كلمة، فراغات، أو إخفاء كامل', style: TextStyle(fontSize: 11.5, color: p.textMuted)),
                  value: _memorizeMode,
                  onChanged: (v) {
                    setState(() => _memorizeMode = v);
                    if (!v) vm.setHideMode(TreeHideMode.full);
                    setSheetState(() {});
                  },
                ),
                const Divider(height: 18),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.palette_outlined, color: p.brandPrimary),
                  title: Text('دليل الألوان والمحاور', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textPrimary)),
                  subtitle: Text('معاني ألوان النداء، الكون، الجنة، الإنذار، والقصص', style: TextStyle(fontSize: 11.5, color: p.textMuted)),
                  trailing: Icon(Icons.chevron_left_rounded, color: p.textMuted),
                  onTap: () {
                    Navigator.pop(ctx);
                    showColorLegendSheet(context: context, palette: p);
                  },
                ),
                const SizedBox(height: 10),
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
                              setSheetState(() {});
                            },
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AtlasSpacing.md),
                Text('حجم الرموز والبساطة', style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w700)),
                const SizedBox(height: AtlasSpacing.xs),
                Wrap(
                  spacing: AtlasSpacing.xs,
                  children: [
                    for (final entry in [
                      (ComplexityLevel.simple, 'مبسّط'),
                      (ComplexityLevel.standard, 'قياسي'),
                      (ComplexityLevel.advanced, 'مدمج'),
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
                          setSheetState(() {});
                        },
                      ),
                  ],
                ),
              ],
            ),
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
      _isScrolledDown = false;
      _highlightedVerse = null;
    }
    final savedPos = vm.readingPositionFor(vm.activeSurah.surahNumber);
    final showResumeBanner = !_resumeBannerDismissed &&
        !_isScrolledDown &&
        savedPos != null &&
        savedPos.verseNumber > 1;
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
                        onPressed: vm.activeSurah.surahNumber > 1
                            ? () => vm.openSurahByNumber(vm.activeSurah.surahNumber - 1)
                            : null,
                        tooltip: vm.activeSurah.surahNumber > 1
                            ? 'السابقة: ${vm.surahNameForNumber(vm.activeSurah.surahNumber - 1)}'
                            : 'بداية المصحف',
                        // RTL: chevron_left_rounded visually points RIGHT (>) = previous
                        icon: Icon(
                          Icons.chevron_left_rounded,
                          color: vm.activeSurah.surahNumber > 1 ? p.brandPrimary : p.textMuted.withValues(alpha: 0.35),
                          size: 23,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        onPressed: vm.activeSurah.surahNumber < 114
                            ? () => vm.openSurahByNumber(vm.activeSurah.surahNumber + 1)
                            : null,
                        tooltip: vm.activeSurah.surahNumber < 114
                            ? 'التالية: ${vm.surahNameForNumber(vm.activeSurah.surahNumber + 1)}'
                            : 'نهاية المصحف',
                        // RTL: chevron_right_rounded visually points LEFT (<) = next
                        icon: Icon(
                          Icons.chevron_right_rounded,
                          color: vm.activeSurah.surahNumber < 114 ? p.brandAccent : p.textMuted.withValues(alpha: 0.35),
                          size: 23,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        onPressed: _openGoToAyah,
                        tooltip: 'بحث أو انتقال إلى آية',
                        icon: Icon(Icons.search_rounded, color: p.brandPrimary, size: 22),
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        onPressed: _openDisplaySheet,
                        tooltip: 'إعدادات العرض والألوان',
                        icon: Icon(Icons.tune_rounded, color: p.brandPrimary, size: 20),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 7),
                    child: Row(
                      children: [
                        _toolPill(
                          icon: switch (vm.viewMode) {
                            MapViewMode.canvas => Icons.hub_outlined,
                            MapViewMode.overview => Icons.table_rows_rounded,
                            _ => Icons.account_tree_rounded,
                          },
                          label: switch (vm.viewMode) {
                            MapViewMode.canvas => 'لوحة ▾',
                            MapViewMode.overview => 'جدول ▾',
                            _ => 'شجرة ▾',
                          },
                          active: true,
                          onTap: _openModePickerSheet,
                        ),
                        const SizedBox(width: 6),
                        _toolPill(
                          icon: Icons.format_list_bulleted_rounded,
                          label: 'فهرس (${formatNum(vm.activeSurah.branches.length)})',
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
                        const Spacer(),
                        _toolPill(
                          icon: Icons.mic_rounded,
                          label: 'تسميع',
                          onTap: () => showReciteSheet(
                            context: context,
                            vm: vm,
                            palette: p,
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (vm.viewMode == MapViewMode.tree || vm.viewMode == MapViewMode.canvas) ...[
                          _iconToggleChip(
                            icon: vm.iconStyle == AyahIconStyle.off
                                ? Icons.style_outlined
                                : Icons.style_rounded,
                            tooltip: 'نمط رموز الآيات (${vm.iconStyle.labelAr})',
                            active: vm.iconStyle != AyahIconStyle.off,
                            onTap: () => showIconStylePickerSheet(context: context, vm: vm, palette: p),
                          ),
                          const SizedBox(width: 6),
                          _iconToggleChip(
                            icon: _memorizeMode ? Icons.visibility_off_rounded : Icons.visibility_off_outlined,
                            tooltip: 'وضع الحفظ',
                            active: _memorizeMode,
                            onTap: () {
                              setState(() => _memorizeMode = !_memorizeMode);
                              if (!_memorizeMode) vm.setHideMode(TreeHideMode.full);
                            },
                          ),
                        ] else
                          _iconToggleChip(
                            icon: Icons.palette_outlined,
                            tooltip: 'دليل الألوان',
                            active: false,
                            onTap: () => showColorLegendSheet(context: context, palette: p),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            AnimatedSize(
              duration: AtlasMotion.fast,
              curve: Curves.easeOutCubic,
              child: showResumeBanner
                  ? Container(
                      margin: const EdgeInsets.fromLTRB(12, 4, 12, 2),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: p.swatch(ThematicColorKey.deepGold).fill,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.brandAccent.withValues(alpha: 0.55)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.history_rounded, size: 15, color: p.brandAccent),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'توقفت عند الآية ${formatNum(savedPos.verseNumber)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: p.swatch(ThematicColorKey.deepGold).text,
                              ),
                            ),
                          ),
                          Material(
                            color: p.brandPrimary,
                            borderRadius: BorderRadius.circular(999),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => _jumpToVerse(
                                savedPos.verseNumber,
                                switchToMode: vm.viewMode == MapViewMode.overview ? MapViewMode.tree : null,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                                child: Text(
                                  'استأنف',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: p.brandPrimaryText,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => setState(() => _resumeBannerDismissed = true),
                            child: Padding(
                              padding: const EdgeInsets.all(3),
                              child: Icon(Icons.close, size: 15, color: p.textMuted),
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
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
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.metrics.axis == Axis.vertical) {
                    final scrolled = n.metrics.pixels > 90;
                    if (scrolled != _isScrolledDown) {
                      setState(() => _isScrolledDown = scrolled);
                    }
                  }
                  return false;
                },
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: child,
                  ),
                  child: KeyedSubtree(
                    key: ValueKey('mode-${vm.loadingVerses ? "load" : vm.viewMode.name}'),
                    child: vm.loadingVerses
                  ? const Center(child: CircularProgressIndicator())
                  : vm.loadError != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AtlasSpacing.xl),
                            child: Text(vm.loadError!, textAlign: TextAlign.center, style: TextStyle(color: p.error)),
                          ),
                        )
                      : vm.viewMode == MapViewMode.canvas
                          ? WideBranchCanvas(
                              spec: vm.activeSurah,
                              verses: vm.verses,
                              palette: p,
                              isWarsh: vm.isWarsh,
                              riwaya: vm.riwaya,
                              hideMode: vm.hideMode,
                              fontScale: vm.fontScale,
                              playingVerse: vm.playingVerse,
                              highlightedVerse: _highlightedVerse,
                              revealedVerses: vm.revealedVerses,
                              showStoryIcons: vm.iconStyle != AyahIconStyle.off,
                              initialBranchId: _jumpBranchId ?? vm.focusBranchId,
                              onBranchChanged: (branch) {
                                final r = vm.isWarsh ? branch.warshRange : branch.hafsRange;
                                vm.recordReadingPosition(
                                  surahNumber: vm.activeSurah.surahNumber,
                                  verseNumber: r.$1,
                                  branchId: branch.branchId,
                                );
                              },
                              onPlayVerse: vm.playVerse,
                              onPlayBranch: vm.playBranch,
                              onPeekVerse: vm.peekVerse,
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
                                allVerses: vm.verses,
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
                                activeWordListenable: vm.activeWordNotifier,
                                activeWordSyncListenable: vm.activeWordSyncNotifier,
                                revealedVerses: vm.revealedVerses,
                                revealedClozeWords: vm.revealedClozeWords,
                                branchProgress: vm.activeSurahBranchProgress,
                                bookmarkedVerses: vm.activeEditionBookmarks
                                    .where((b) => b.surahNumber == vm.activeSurah.surahNumber)
                                    .map((b) => b.verseNumber)
                                    .toSet(),
                                focusBranchId: vm.focusBranchId,
                                jumpBranchId: _jumpBranchId,
                                jumpVerseNumber: _jumpVerseNumber,
                                highlightedVerse: _highlightedVerse,
                                jumpNonce: _jumpNonce,
                                scrollController: _treeScrollController,
                                activeCategoryFilter: _categoryFilter,
                                memorizeMode: _memorizeMode,
                                showStoryIcons: vm.iconStyle != AyahIconStyle.off,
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
                                  allVerses: vm.verses,
                                ),
                                onStartSurahExam: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => SurahMasteryExamScreen(
                                      vm: vm,
                                      palette: p,
                                      spec: vm.activeSurah,
                                    ),
                                  ),
                                ),
                                onPreviousSurah: vm.activeSurah.surahNumber > 1
                                    ? () => vm.openSurahByNumber(vm.activeSurah.surahNumber - 1)
                                    : null,
                                onNextSurah: vm.activeSurah.surahNumber < 114
                                    ? () => vm.openSurahByNumber(vm.activeSurah.surahNumber + 1)
                                    : null,
                                previousSurahName: vm.activeSurah.surahNumber > 1
                                    ? vm.surahNameForNumber(vm.activeSurah.surahNumber - 1)
                                    : null,
                                nextSurahName: vm.activeSurah.surahNumber < 114
                                    ? vm.surahNameForNumber(vm.activeSurah.surahNumber + 1)
                                    : null,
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
                          : _buildInteractiveOverviewTable(),
                  ),
                ),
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

  Widget _buildInteractiveOverviewTable() {
    final branches = vm.activeSurah.branches;
    final progressMap = vm.activeSurahBranchProgress;
    final doneCount = progressMap.values
        .where((pr) =>
            pr.status == MasteryStatus.memorizedSelfAssessed ||
            pr.status == MasteryStatus.recentlyRevised ||
            pr.status == MasteryStatus.stronglyRetained)
        .length;
    final frac = branches.isEmpty ? 0.0 : (doneCount / branches.length).clamp(0.0, 1.0);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 28),
      itemCount: branches.length + 1,
      itemBuilder: (context, idx) {
        if (idx == 0) {
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: AtlasRadii.mdBorder,
              border: Border.all(color: p.brandAccent.withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.table_rows_rounded, size: 16, color: p.brandPrimary),
                    const SizedBox(width: 6),
                    Text(
                      'جدول محاور السورة (${formatNum(branches.length)})',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                    ),
                    const Spacer(),
                    Text(
                      '${formatNum(doneCount)} / ${formatNum(branches.length)} مكتمل',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.brandPrimary),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: frac,
                    minHeight: 6,
                    backgroundColor: p.bgElevated,
                    color: p.brandPrimary,
                  ),
                ),
              ],
            ),
          );
        }

        final i = idx - 1;
        final b = branches[i];
        final sw = p.swatch(b.category?.colorKey ?? b.colorKey);
        final r = vm.isWarsh ? b.warshRange : b.hafsRange;
        final prog = progressMap[b.branchId];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Material(
            color: p.bgSurface,
            borderRadius: AtlasRadii.mdBorder,
            child: InkWell(
              borderRadius: AtlasRadii.mdBorder,
              onTap: () => _jumpToVerse(r.$1, switchToMode: MapViewMode.tree),
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 11, 12, 11),
                decoration: BoxDecoration(
                  borderRadius: AtlasRadii.mdBorder,
                  border: Border.all(color: sw.stroke.withValues(alpha: 0.45), width: 1.2),
                ),
                child: Row(
                  children: [
                    AyahVisualCue(
                      kind: b.headerCue,
                      color: sw.stroke,
                      backgroundColor: sw.fill,
                      stickerMode: true,
                      size: 38,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${formatNum(i + 1)}. ${b.titleAr}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: p.textPrimary),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  '${formatNum(r.$1)}–${formatNum(r.$2)}',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: sw.stroke),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            b.hintAr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                          ),
                          if (prog != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              '${masteryLabelAr(prog.status)} • ${formatNum((prog.objectiveAccuracyAvg * 100).round())}%',
                              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: sw.stroke),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'استماع للمقطع',
                      onPressed: () => vm.playBranch(b),
                      icon: Icon(Icons.play_circle_outline_rounded, color: p.brandPrimary, size: 22),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'فتح في اللوحة',
                      onPressed: () => _jumpToVerse(r.$1, switchToMode: MapViewMode.canvas),
                      icon: Icon(Icons.hub_outlined, color: sw.stroke, size: 20),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _iconToggleChip({
    required IconData icon,
    required String tooltip,
    required bool active,
    required VoidCallback onTap,
  }) =>
      Tooltip(
        message: tooltip,
        child: InkWell(
          borderRadius: AtlasRadii.pillBorder,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: active ? p.brandPrimary : p.bgElevated,
              borderRadius: AtlasRadii.pillBorder,
              border: Border.all(color: active ? p.brandPrimary : p.borderSubtle),
            ),
            child: Icon(icon, size: 16, color: active ? p.brandPrimaryText : p.brandPrimary),
          ),
        ),
      );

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
