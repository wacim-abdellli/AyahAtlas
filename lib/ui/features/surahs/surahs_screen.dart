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
import 'linear_reader_screen.dart';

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

  void _openCatalogSurah(SurahCatalogEntry entry, {int? focusVerse}) {
    final tree = vm.treeForSurah(entry.surahNumber);
    if (tree != null) {
      String? branchId;
      if (focusVerse != null) {
        for (final b in tree.branches) {
          final r = vm.isWarsh ? b.warshRange : b.hafsRange;
          if (focusVerse >= r.$1 && focusVerse <= r.$2) {
            branchId = b.branchId;
            break;
          }
        }
      }
      vm.openSurah(tree, focusBranch: branchId);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LinearSurahReaderScreen(
            vm: vm,
            palette: p,
            entry: entry,
            initialFocusVerse: focusVerse,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = vm.searchQuery.trim().isNotEmpty;
    final catalog = vm.filteredCatalogSurahs;
    final branches = vm.matchingBranches;
    final sqlHits = vm.remoteSearchVerses;
    final fallbackHits = vm.matchingVerses;

    return ListView(
      padding: const EdgeInsets.all(AtlasSpacing.md),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('المصحف والبحث', style: AtlasTypography.screenTitle(p.textPrimary)),
            AtlasPillBadge(
              label: '${toArabicDigits(vm.surahCatalog.isEmpty ? vm.surahTrees.length : vm.surahCatalog.length)} سورة',
              backgroundColor: p.bgElevated,
              textColor: p.brandPrimary,
              borderColor: p.borderSubtle,
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _controller,
          onChanged: vm.setSearchQuery,
          textDirection: TextDirection.rtl,
          decoration: InputDecoration(
            hintText: 'ابحث في كل القرآن بلا تشكيل (اسم سورة، موضوع، أو آية)...',
            hintStyle: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500).copyWith(fontSize: 12.5),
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
        const SizedBox(height: 10),
        // Calm Filter Strip: All / Tree Ready / Juz 30 ('Amma) / Juz 29 (Tabarak)
        SizedBox(
          height: 32,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _filterPill(
                'الكل (${toArabicDigits(vm.surahCatalog.isEmpty ? vm.surahTrees.length : vm.surahCatalog.length)})',
                !vm.treeOnlyFilter && vm.selectedJuzFilter == null,
                () {
                  vm.setTreeOnlyFilter(false);
                  vm.setJuzFilter(null);
                },
              ),
              const SizedBox(width: 6),
              _filterPill(
                'خرائط شجرية',
                vm.treeOnlyFilter,
                () {
                  vm.setTreeOnlyFilter(!vm.treeOnlyFilter);
                  if (!vm.treeOnlyFilter) vm.setJuzFilter(null);
                },
              ),
              const SizedBox(width: 6),
              _filterPill(
                'جزء عمّ (٣٠)',
                vm.selectedJuzFilter == 30,
                () {
                  vm.setTreeOnlyFilter(false);
                  vm.setJuzFilter(vm.selectedJuzFilter == 30 ? null : 30);
                },
              ),
              const SizedBox(width: 6),
              _filterPill(
                'جزء تبارك (٢٩)',
                vm.selectedJuzFilter == 29,
                () {
                  vm.setTreeOnlyFilter(false);
                  vm.setJuzFilter(vm.selectedJuzFilter == 29 ? null : 29);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Matching Thematic Branches (tree Surahs)
        if (hasQuery && branches.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: AtlasSpacing.xs),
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
          const SizedBox(height: 8),
        ],

        // Full-Quran Offline SQLite Verse Search Results
        if (hasQuery && vm.searchQuery.trim().length >= 2 && (sqlHits.isNotEmpty || fallbackHits.isNotEmpty)) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: AtlasSpacing.xs),
            child: Text(
              'آيات مطابقة (${vm.isWarsh ? 'ورش' : 'حفص'} • ${toArabicDigits(sqlHits.isNotEmpty ? sqlHits.length : fallbackHits.length)})',
              style: AtlasTypography.sectionHeading(p.textMuted),
            ),
          ),
          if (sqlHits.isNotEmpty)
            for (final v in sqlHits)
              Builder(
                builder: (context) {
                  final entry = vm.surahCatalog.firstWhere(
                    (e) => e.surahNumber == v.surahNumber,
                    orElse: () => SurahCatalogEntry(
                      surahNumber: v.surahNumber,
                      nameAr: 'سورة ${toArabicDigits(v.surahNumber)}',
                      nameEn: '',
                      revelationPlace: 'makki',
                      hafsCount: 0,
                      warshCount: 0,
                      juzStart: 1,
                      pageStart: 1,
                    ),
                  );
                  return _verseHitCard(entry, v);
                },
              )
          else
            for (final hit in fallbackHits)
              _verseHitCard(
                SurahCatalogEntry(
                  surahNumber: hit.surah.surahNumber,
                  nameAr: hit.surah.nameAr,
                  nameEn: '',
                  revelationPlace: 'makki',
                  hafsCount: hit.surah.hafsCount,
                  warshCount: hit.surah.warshCount,
                  juzStart: 30,
                  pageStart: 582,
                ),
                hit.verse,
              ),
          const SizedBox(height: 10),
        ],

        // Two-Tier 114-Surah Catalog List
        if (!hasQuery || catalog.isNotEmpty) ...[
          if (hasQuery)
            Padding(
              padding: const EdgeInsets.only(bottom: AtlasSpacing.xs),
              child: Text('السور (${toArabicDigits(catalog.length)})', style: AtlasTypography.sectionHeading(p.textMuted)),
            ),
          for (final entry in catalog)
            Builder(
              builder: (context) {
                final tree = vm.treeForSurah(entry.surahNumber);
                final isTree = tree != null;
                final done = isTree ? vm.completedBranchCount(tree) : 0;
                final total = isTree ? tree.branches.length : 0;
                final frac = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
                final vCount = entry.verseCount(vm.isWarsh);

                return AtlasSurfaceCard(
                  palette: p,
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  borderRadius: AtlasRadii.md,
                  borderColor: isTree ? p.brandPrimary.withValues(alpha: 0.45) : p.borderSubtle,
                  onTap: () => _openCatalogSurah(entry),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isTree ? p.swatch(ThematicColorKey.slateTeal).fill : p.swatch(ThematicColorKey.deepGold).fill,
                          borderRadius: AtlasRadii.smBorder,
                          border: Border.all(color: isTree ? p.brandPrimary : p.brandAccent.withValues(alpha: 0.7)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          toArabicDigits(entry.surahNumber),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            color: isTree ? p.brandPrimary : p.brandAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(entry.nameAr, style: AtlasTypography.cardTitle(p.textPrimary), overflow: TextOverflow.ellipsis),
                                ),
                                const SizedBox(width: 6),
                                AtlasPillBadge(
                                  label: !isTree
                                      ? 'مصحف وتلاوة'
                                      : (tree.isDraftStructural ? 'مخطط هيكلي' : 'خريطة شجرية'),
                                  backgroundColor: isTree
                                      ? (tree.isDraftStructural
                                          ? p.swatch(ThematicColorKey.amberOchre).fill
                                          : p.swatch(ThematicColorKey.slateTeal).fill)
                                      : p.bgElevated,
                                  textColor: isTree
                                      ? (tree.isDraftStructural
                                          ? p.swatch(ThematicColorKey.amberOchre).text
                                          : p.brandPrimary)
                                      : p.textMuted,
                                  fontSize: 9.5,
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${entry.isMadani ? 'مدنية' : 'مكية'} • ${toArabicDigits(vCount)} آية • جزء ${toArabicDigits(entry.juzStart)}'
                              '${isTree ? ' • ${toArabicDigits(done)}/${toArabicDigits(total)} فروع' : ''}',
                              style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500),
                            ),
                            if (isTree) ...[
                              const SizedBox(height: 5),
                              ClipRRect(
                                borderRadius: AtlasRadii.pillBorder,
                                child: LinearProgressIndicator(
                                  value: frac,
                                  minHeight: 4,
                                  backgroundColor: p.bgElevated,
                                  valueColor: AlwaysStoppedAnimation<Color>(p.brandPrimary),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        isTree ? Icons.account_tree_rounded : Icons.menu_book_outlined,
                        color: isTree ? p.brandPrimary : p.textMuted,
                        size: 20,
                      ),
                    ],
                  ),
                );
              },
            ),
        ],

        if (hasQuery && catalog.isEmpty && branches.isEmpty && sqlHits.isEmpty && fallbackHits.isEmpty)
          AtlasSurfaceCard(
            palette: p,
            padding: const EdgeInsets.all(18),
            borderRadius: AtlasRadii.md,
            child: Text(
              'لا توجد نتائج مطابقة لهذا البحث.',
              textAlign: TextAlign.center,
              style: AtlasTypography.body(p.textMuted),
            ),
          ),
      ],
    );
  }

  Widget _filterPill(String label, bool active, VoidCallback onTap) {
    return InkWell(
      borderRadius: AtlasRadii.pillBorder,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: active ? p.brandPrimary : p.bgSurface,
          borderRadius: AtlasRadii.pillBorder,
          border: Border.all(color: active ? p.brandPrimary : p.borderSubtle),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? p.brandPrimaryText : p.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _verseHitCard(SurahCatalogEntry entry, CanonicalVerse v) {
    return AtlasSurfaceCard(
      palette: p,
      margin: const EdgeInsets.only(bottom: AtlasSpacing.xs),
      padding: const EdgeInsets.all(AtlasSpacing.sm),
      borderRadius: AtlasRadii.sm,
      onTap: () => _openCatalogSurah(entry, focusVerse: v.verseNumber),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AyahRosette(
                label: toArabicDigits(v.verseNumber),
                strokeColor: p.brandAccent,
                fillColor: p.bgCanvas,
                textColor: p.brandAccent,
                size: 24,
              ),
              const SizedBox(width: AtlasSpacing.xs),
              Expanded(
                child: Text(
                  entry.nameAr,
                  style: AtlasTypography.caption(p.brandPrimary, weight: FontWeight.w700),
                ),
              ),
              AtlasPillBadge(
                label: vm.hasTreeMap(entry.surahNumber) ? 'شجرة' : 'مصحف',
                backgroundColor: p.bgElevated,
                textColor: p.textMuted,
                fontSize: 9.5,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            stripTrailingMarkerForDisplay(v.textUthmani),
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
    );
  }
}
