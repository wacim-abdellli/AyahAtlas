import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_visual_cue.dart';
import '../../core/widgets/surah_mind_map_tree.dart';
import '../../core/widgets/verse_study_sheet.dart';
import '../app_shell/view_models/app_view_model.dart';
import '../memorization/guided_branch_sheet.dart';

class TreeStudyScreen extends StatefulWidget {
  const TreeStudyScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  State<TreeStudyScreen> createState() => _TreeStudyScreenState();
}

class _TreeStudyScreenState extends State<TreeStudyScreen> {
  final TransformationController _txController = TransformationController();
  bool _isZoomed = false;
  String? _jumpBranchId;
  int _jumpNonce = 0;

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  @override
  void initState() {
    super.initState();
    _txController.addListener(() {
      final zoomed = _txController.value.getMaxScaleOnAxis() > 1.03 ||
          _txController.value.getMaxScaleOnAxis() < 0.97;
      if (zoomed != _isZoomed && mounted) {
        setState(() => _isZoomed = zoomed);
      }
    });
  }

  @override
  void dispose() {
    _txController.dispose();
    super.dispose();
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
    return Stack(
      children: [
        Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: p.bgSurface,
                border: Border(bottom: BorderSide(color: p.borderSubtle, width: 0.8)),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: vm.closeMap,
                    icon: Icon(Icons.arrow_forward, color: p.brandPrimary),
                    visualDensity: VisualDensity.compact,
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        Text(vm.activeSurah.nameAr, style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 16.5)),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: p.bgElevated,
                            borderRadius: AtlasRadii.pillBorder,
                            border: Border.all(color: p.brandAccent.withValues(alpha: 0.65)),
                          ),
                          child: Text(
                            vm.isWarsh
                                ? 'ورش ${toArabicDigits(vm.activeSurah.warshCount)}'
                                : 'حفص ${toArabicDigits(vm.activeSurah.hafsCount)}',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: p.brandAccent),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      if (vm.playingVerse != null) {
                        vm.togglePlayPause();
                      } else {
                        vm.playSurah();
                      }
                    },
                    tooltip: vm.playingVerse != null && !vm.isAudioPaused ? 'إيقاف مؤقت' : 'تشغيل السورة',
                    icon: Icon(
                      vm.playingVerse != null && !vm.isAudioPaused
                          ? Icons.pause_circle_filled_rounded
                          : Icons.play_circle_filled_rounded,
                      color: p.brandPrimary,
                      size: 26,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  PopupMenuButton<MapViewMode>(
                    initialValue: vm.viewMode,
                    onSelected: vm.setViewMode,
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: MapViewMode.tree, child: Text('شجرة السورة')),
                      PopupMenuItem(value: MapViewMode.overview, child: Text('المخطط العام')),
                      PopupMenuItem(value: MapViewMode.linear, child: Text('عرض متسلسل')),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: p.swatch(ThematicColorKey.emeraldEarth).fill,
                        borderRadius: AtlasRadii.pillBorder,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            switch (vm.viewMode) {
                              MapViewMode.tree => 'شجرة',
                              MapViewMode.overview => 'مخطط',
                              MapViewMode.linear => 'متسلسل',
                            },
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.brandPrimary),
                          ),
                          Icon(Icons.arrow_drop_down, size: 16, color: p.brandPrimary),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _openDisplaySheet,
                    tooltip: 'إعدادات العرض',
                    icon: Text('Aa', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.brandPrimary)),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),

            if (vm.viewMode == MapViewMode.tree) ...[
              Container(
                margin: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: p.bgElevated, borderRadius: AtlasRadii.smBorder),
                child: Row(
                  children: [
                    _hideBtn(TreeHideMode.full, 'ظاهر'),
                    _hideBtn(TreeHideMode.firstWords, 'أول كلمة'),
                    _hideBtn(TreeHideMode.cloze, 'فراغات'),
                    _hideBtn(TreeHideMode.hidden, 'مخفي'),
                  ],
                ),
              ),
              // Floating Branch Quick-Jump Rail (١ • ٢ • ٣ • ...)
              SizedBox(
                height: 30,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: vm.activeSurah.branches.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, idx) {
                    final b = vm.activeSurah.branches[idx];
                    final sw = p.swatch(b.colorKey);
                    final isActivePlaying = vm.playingVerse != null &&
                        vm.playingVerse! >= (vm.isWarsh ? b.warshRange.$1 : b.hafsRange.$1) &&
                        vm.playingVerse! <= (vm.isWarsh ? b.warshRange.$2 : b.hafsRange.$2);
                    return InkWell(
                      borderRadius: AtlasRadii.pillBorder,
                      onTap: () => setState(() {
                        _jumpBranchId = b.branchId;
                        _jumpNonce++;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: isActivePlaying ? sw.stroke : sw.fill,
                          borderRadius: AtlasRadii.pillBorder,
                          border: Border.all(color: sw.stroke.withValues(alpha: 0.65)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${toArabicDigits(idx + 1)}. ${b.titleAr.split(' ').first}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: isActivePlaying ? Colors.white : sw.text,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 2),
            ],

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
                          ? InteractiveViewer(
                              transformationController: _txController,
                              minScale: 0.55,
                              maxScale: 2.2,
                              panEnabled: true,
                              scaleEnabled: true,
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(10, 8, 10, 28),
                                child: SurahMindMapTree(
                                  spec: vm.activeSurah,
                                  verses: vm.verses,
                                  isWarsh: vm.isWarsh,
                                  palette: p,
                                  complexity: vm.complexity,
                                  hideMode: vm.hideMode,
                                  fontScale: vm.fontScale,
                                  playingVerse: vm.playingVerse,
                                  isAudioPaused: vm.isAudioPaused,
                                  revealedVerses: vm.revealedVerses,
                                  revealedClozeWords: vm.revealedClozeWords,
                                  branchProgress: vm.activeSurahBranchProgress,
                                  focusBranchId: vm.focusBranchId,
                                  jumpBranchId: _jumpBranchId,
                                  jumpNonce: _jumpNonce,
                                  onPlayVerse: vm.playVerse,
                                  onPlayBranch: vm.playBranch,
                                  onPeekVerse: vm.peekVerse,
                                  onRevealClozeWord: vm.revealClozeWord,
                                  onInspectVerse: (verse, sw) => showVerseStudySheet(
                                    context: context,
                                    spec: vm.activeSurah,
                                    verse: verse,
                                    isWarsh: vm.isWarsh,
                                    palette: p,
                                    swatch: sw,
                                    isPlaying: vm.playingVerse == verse.verseNumber,
                                    isHiddenInTree: vm.hideMode != TreeHideMode.full &&
                                        !vm.revealedVerses.contains(verse.verseNumber),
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
                              ),
                            )
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                              children: vm.viewMode == MapViewMode.overview
                                  ? [
                                      for (var i = 0; i < vm.activeSurah.branches.length; i++)
                                        Builder(builder: (context) {
                                          final b = vm.activeSurah.branches[i];
                                          final sw = p.swatch(b.colorKey);
                                          final r = vm.isWarsh ? b.warshRange : b.hafsRange;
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
                                                              '${toArabicDigits(i + 1)}. ${b.titleAr}',
                                                              style: AtlasTypography.body(sw.text, size: 14.5, weight: FontWeight.w700),
                                                            ),
                                                          ),
                                                          const SizedBox(width: 6),
                                                          Directionality(
                                                            textDirection: TextDirection.ltr,
                                                            child: Text(
                                                              '(${toArabicDigits(r.$1)}–${toArabicDigits(r.$2)})',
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
                                        }),
                                    ]
                                  : [
                                      for (final b in vm.activeSurah.branches)
                                        Builder(builder: (context) {
                                          final sw = p.swatch(b.colorKey);
                                          final r = vm.isWarsh ? b.warshRange : b.hafsRange;
                                          final list = vm.verses
                                              .where((v) => v.verseNumber >= r.$1 && v.verseNumber <= r.$2)
                                              .toList();
                                          return Container(
                                            margin: const EdgeInsets.symmetric(vertical: 6),
                                            padding: const EdgeInsets.all(14),
                                            decoration: BoxDecoration(
                                              color: p.bgSurface,
                                              borderRadius: AtlasRadii.mdBorder,
                                              border: Border(
                                                right: BorderSide(color: sw.stroke, width: 4),
                                                top: BorderSide(color: p.borderSubtle),
                                                left: BorderSide(color: p.borderSubtle),
                                                bottom: BorderSide(color: p.borderSubtle),
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.stretch,
                                              children: [
                                                Row(
                                                  children: [
                                                    Text(b.titleAr, style: AtlasTypography.caption(sw.text, weight: FontWeight.w700).copyWith(fontSize: 13)),
                                                    const SizedBox(width: 6),
                                                    Directionality(
                                                      textDirection: TextDirection.ltr,
                                                      child: Text(
                                                        '(${toArabicDigits(r.$1)}–${toArabicDigits(r.$2)})',
                                                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: sw.stroke),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: AtlasSpacing.xs),
                                                Text(
                                                  list.map((v) => '${stripTrailingMarkerForDisplay(v.textUthmani)} ﴿${toArabicDigits(v.verseNumber)}﴾').join(' '),
                                                  textAlign: TextAlign.right,
                                                  style: AtlasTypography.quranLinear(
                                                    isWarsh: vm.isWarsh,
                                                    color: p.textPrimary,
                                                    size: 21 * vm.fontScale,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }),
                                    ],
                            ),
            ),
          ],
        ),

        if (_isZoomed && vm.viewMode == MapViewMode.tree)
          Positioned(
            bottom: 14,
            left: 14,
            child: FloatingActionButton.extended(
              heroTag: 'resetZoom',
              backgroundColor: p.brandPrimary,
              foregroundColor: p.brandPrimaryText,
              onPressed: () => _txController.value = Matrix4.identity(),
              icon: const Icon(Icons.fit_screen, size: 18),
              label: const Text('إعادة ضبط', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ),
      ],
    );
  }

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
