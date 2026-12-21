import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../../core/widgets/ayah_visual_cue.dart';
import '../app_shell/view_models/app_view_model.dart';

class SurahsScreen extends StatefulWidget {
  const SurahsScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  State<SurahsScreen> createState() => _SurahsScreenState();
}

class _SurahsScreenState extends State<SurahsScreen> {
  late final TextEditingController _controller = TextEditingController(text: widget.vm.searchQuery);

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = vm.searchQuery.trim().isNotEmpty;
    final surahs = vm.matchingSurahs;
    final branches = vm.matchingBranches;
    final verseHits = vm.matchingVerses;

    return ListView(
      padding: const EdgeInsets.all(AtlasSpacing.md),
      children: [
        Text('السور والبحث', style: AtlasTypography.screenTitle(p.textPrimary)),
        const SizedBox(height: 10),
        TextField(
          controller: _controller,
          onChanged: vm.setSearchQuery,
          textDirection: TextDirection.rtl,
          decoration: InputDecoration(
            hintText: 'ابحث باسم سورة، موضوع، أو لفظ من آية (بلا تشكيل)...',
            hintStyle: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500).copyWith(fontSize: 13),
            prefixIcon: Icon(Icons.search_rounded, color: p.brandPrimary),
            suffixIcon: hasQuery
                ? IconButton(
                    icon: Icon(Icons.close, color: p.textMuted),
                    onPressed: () {
                      _controller.clear();
                      vm.setSearchQuery('');
                    },
                  )
                : null,
            filled: true,
            fillColor: p.bgSurface,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: AtlasRadii.mdBorder,
              borderSide: BorderSide(color: p.borderSubtle),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AtlasRadii.mdBorder,
              borderSide: BorderSide(color: p.borderSubtle),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AtlasRadii.mdBorder,
              borderSide: BorderSide(color: p.brandPrimary, width: 1.6),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (!hasQuery || surahs.isNotEmpty) ...[
          if (hasQuery)
            Padding(
              padding: const EdgeInsets.only(bottom: AtlasSpacing.xs),
              child: Text('السور (${toArabicDigits(surahs.length)})', style: AtlasTypography.sectionHeading(p.textMuted)),
            ),
          for (final su in surahs) ...[
            Builder(
              builder: (context) {
                final done = vm.completedBranchCount(su);
                final total = su.branches.length;
                final frac = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
                return AtlasSurfaceCard(
                  palette: p,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(AtlasSpacing.md),
                  borderRadius: AtlasRadii.md,
                  onTap: () => vm.openSurah(su),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: p.swatch(ThematicColorKey.deepGold).fill,
                          borderRadius: AtlasRadii.smBorder,
                          border: Border.all(color: p.brandAccent),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          toArabicDigits(su.surahNumber),
                          style: TextStyle(fontWeight: FontWeight.w800, color: p.brandAccent),
                        ),
                      ),
                      const SizedBox(width: AtlasSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(su.nameAr, style: AtlasTypography.cardTitle(p.textPrimary)),
                            Text(
                              '${su.subtitleAr} • ${toArabicDigits(done)}/${toArabicDigits(total)} فروع',
                              style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500),
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: AtlasRadii.pillBorder,
                              child: LinearProgressIndicator(
                                value: frac,
                                minHeight: 5,
                                backgroundColor: p.bgElevated,
                                valueColor: AlwaysStoppedAnimation<Color>(p.brandPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Icon(Icons.account_tree_outlined, color: p.brandPrimary),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
        if (hasQuery && branches.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: AtlasSpacing.xs),
            child: Text(
              'فروع موضوعية مطابقة (${toArabicDigits(branches.length)})',
              style: AtlasTypography.sectionHeading(p.textMuted),
            ),
          ),
          for (final hit in branches)
            AtlasSurfaceCard(
              palette: p,
              margin: const EdgeInsets.only(bottom: AtlasSpacing.xs),
              padding: const EdgeInsets.all(AtlasSpacing.sm),
              borderRadius: AtlasRadii.sm,
              borderColor: p.swatch(hit.branch.colorKey).stroke.withValues(alpha: 0.45),
              onTap: () => vm.openSurah(hit.surah, focusBranch: hit.branch.branchId),
              child: Row(
                children: [
                  AyahVisualCue(
                    kind: hit.branch.headerCue,
                    color: p.swatch(hit.branch.colorKey).stroke,
                    backgroundColor: p.bgCanvas,
                    size: 30,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${hit.surah.nameAr} • ${hit.branch.titleAr}',
                          style: AtlasTypography.body(p.textPrimary, size: 13.5, weight: FontWeight.w700),
                        ),
                        Text(
                          hit.branch.hintAr,
                          style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (hasQuery && verseHits.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: AtlasSpacing.xs),
            child: Text(
              'آيات مطابقة (${vm.isWarsh ? 'ورش' : 'حفص'} • ${toArabicDigits(verseHits.length)})',
              style: AtlasTypography.sectionHeading(p.textMuted),
            ),
          ),
          for (final hit in verseHits)
            AtlasSurfaceCard(
              palette: p,
              margin: const EdgeInsets.only(bottom: AtlasSpacing.xs),
              padding: const EdgeInsets.all(AtlasSpacing.sm),
              borderRadius: AtlasRadii.sm,
              onTap: () => vm.openSurah(hit.surah, focusBranch: hit.branch.branchId),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      AyahRosette(
                        label: toArabicDigits(hit.verse.verseNumber),
                        strokeColor: p.brandAccent,
                        fillColor: p.bgCanvas,
                        textColor: p.brandAccent,
                        size: 24,
                      ),
                      const SizedBox(width: AtlasSpacing.xs),
                      Expanded(
                        child: Text(
                          '${hit.surah.nameAr} • ${hit.branch.titleAr}',
                          style: AtlasTypography.caption(p.brandPrimary, weight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    stripTrailingMarkerForDisplay(hit.verse.textUthmani),
                    textAlign: TextAlign.right,
                    style: AtlasTypography.quranVerse(
                      isWarsh: vm.isWarsh,
                      color: p.textPrimary,
                      size: 18,
                      height: 1.85,
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (hasQuery && surahs.isEmpty && branches.isEmpty && verseHits.isEmpty)
          AtlasSurfaceCard(
            palette: p,
            padding: const EdgeInsets.all(18),
            borderRadius: AtlasRadii.md,
            child: Text(
              'لا توجد نتائج مطابقة داخل السور المحمّلة حاليًا.',
              textAlign: TextAlign.center,
              style: AtlasTypography.body(p.textMuted),
            ),
          ),
      ],
    );
  }
}
