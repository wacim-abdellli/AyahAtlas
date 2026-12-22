import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../../core/widgets/ayah_visual_cue.dart';
import '../../core/widgets/surah_info_sheet.dart';
import '../app_shell/view_models/app_view_model.dart';
import 'linear_reader_screen.dart';

/// Editorial, virtualized 114-Surah Mushaf & Search screen with Juz 1–30 picker,
/// revelation/bookmark filters, and hairline manuscript list rhythm.
class SurahsScreen extends StatefulWidget {
  const SurahsScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  State<SurahsScreen> createState() => _SurahsScreenState();
}

class _SurahsScreenState extends State<SurahsScreen> {
  late final TextEditingController _controller = TextEditingController(text: widget.vm.searchQuery);
  String? _revelationFilter; // null, 'makki', 'madani'
  bool _bookmarkedOnly = false;

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openCatalogSurah(SurahCatalogEntry entry, {int? focusVerse, String? focusBranch}) async {
    if (vm.hasTreeMap(entry.surahNumber)) {
      final opened = await vm.openSurahByNumber(entry.surahNumber, focusVerse: focusVerse, focusBranch: focusBranch);
      if (opened) return;
    }
    if (!mounted) return;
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

  void _openJuzPicker() {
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('اختر الجزء', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
                  const Spacer(),
                  if (vm.selectedJuzFilter != null)
                    TextButton(
                      onPressed: () {
                        vm.setJuzFilter(null);
                        Navigator.pop(ctx);
                      },
                      child: Text('إلغاء التصفية', style: TextStyle(color: p.brandPrimary, fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.25,
                  ),
                  itemCount: 30,
                  itemBuilder: (_, idx) {
                    final juz = idx + 1;
                    final selected = vm.selectedJuzFilter == juz;
                    return InkWell(
                      borderRadius: AtlasRadii.smBorder,
                      onTap: () {
                        vm.setTreeOnlyFilter(false);
                        vm.setJuzFilter(selected ? null : juz);
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: selected ? p.brandPrimary : p.bgElevated,
                          borderRadius: AtlasRadii.smBorder,
                          border: Border.all(color: selected ? p.brandPrimary : p.borderSubtle),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          formatNum(juz),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: selected ? p.brandPrimaryText : p.textPrimary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = vm.searchQuery.trim().isNotEmpty;
    final bookmarkedSurahs = {for (final b in vm.activeEditionBookmarks) b.surahNumber};
    final catalog = vm.filteredCatalogSurahs.where((e) {
      if (_revelationFilter != null && e.revelationPlace != _revelationFilter) return false;
      if (_bookmarkedOnly && !bookmarkedSurahs.contains(e.surahNumber)) return false;
      return true;
    }).toList();
    final branches = vm.matchingBranches;
    final sqlHits = vm.remoteSearchVerses;
    final fallbackHits = vm.matchingVerses;
    final totalSurahs = vm.surahCatalog.isEmpty ? vm.surahTrees.length : vm.surahCatalog.length;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('السور', style: AtlasTypography.screenTitle(p.textPrimary)),
                    ),
                    AtlasPillBadge(
                      label: '${formatNum(totalSurahs)} سورة',
                      backgroundColor: p.bgElevated,
                      textColor: p.brandPrimary,
                      borderColor: p.borderSubtle,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _controller,
                  onChanged: vm.setSearchQuery,
                  textDirection: TextDirection.rtl,
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم سورة، موضوع، أو آية بلا تشكيل...',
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
                      borderSide: BorderSide(color: p.brandPrimary, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _filterPill(
                        'الكل',
                        !vm.treeOnlyFilter &&
                            vm.selectedJuzFilter == null &&
                            _revelationFilter == null &&
                            !_bookmarkedOnly,
                        () {
                          vm.setTreeOnlyFilter(false);
                          vm.setJuzFilter(null);
                          setState(() {
                            _revelationFilter = null;
                            _bookmarkedOnly = false;
                          });
                        },
                      ),
                      const SizedBox(width: 6),
                      _filterPill(
                        'خرائط شجرية',
                        vm.treeOnlyFilter,
                        () => vm.setTreeOnlyFilter(!vm.treeOnlyFilter),
                      ),
                      const SizedBox(width: 6),
                      _filterPill(
                        vm.selectedJuzFilter != null ? 'جزء ${formatNum(vm.selectedJuzFilter!)}' : 'الجزء ▾',
                        vm.selectedJuzFilter != null,
                        _openJuzPicker,
                      ),
                      const SizedBox(width: 6),
                      _filterPill(
                        'مكية',
                        _revelationFilter == 'makki',
                        () => setState(() => _revelationFilter = _revelationFilter == 'makki' ? null : 'makki'),
                      ),
                      const SizedBox(width: 6),
                      _filterPill(
                        'مدنية',
                        _revelationFilter == 'madani',
                        () => setState(() => _revelationFilter = _revelationFilter == 'madani' ? null : 'madani'),
                      ),
                      if (bookmarkedSurahs.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        _filterPill(
                          'إشاراتي (${formatNum(bookmarkedSurahs.length)})',
                          _bookmarkedOnly,
                          () => setState(() => _bookmarkedOnly = !_bookmarkedOnly),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Matching thematic branches (search)
        if (hasQuery && branches.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
            sliver: SliverList.builder(
              itemCount: branches.length + 1,
              itemBuilder: (_, idx) {
                if (idx == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'فروع موضوعية مطابقة (${formatNum(branches.length)})',
                      style: AtlasTypography.sectionHeading(p.textMuted),
                    ),
                  );
                }
                final hit = branches[idx - 1];
                return InkWell(
                  onTap: () => vm.openSurah(hit.surah, focusBranch: hit.branch.branchId),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      children: [
                        AyahVisualCue(
                          kind: hit.branch.headerCue,
                          color: p.swatch(hit.branch.colorKey).stroke,
                          backgroundColor: p.bgElevated,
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
                );
              },
            ),
          ),

        // Full-Quran SQLite verse hits (search)
        if (hasQuery && vm.searchQuery.trim().length >= 2 && (sqlHits.isNotEmpty || fallbackHits.isNotEmpty))
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
            sliver: SliverList.builder(
              itemCount: (sqlHits.isNotEmpty ? sqlHits.length : fallbackHits.length) + 1,
              itemBuilder: (_, idx) {
                if (idx == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'آيات مطابقة (${formatNum(sqlHits.isNotEmpty ? sqlHits.length : fallbackHits.length)})',
                      style: AtlasTypography.sectionHeading(p.textMuted),
                    ),
                  );
                }
                if (sqlHits.isNotEmpty) {
                  final v = sqlHits[idx - 1];
                  final entry = vm.surahCatalog.firstWhere(
                    (e) => e.surahNumber == v.surahNumber,
                    orElse: () => SurahCatalogEntry(
                      surahNumber: v.surahNumber,
                      nameAr: 'سورة ${formatNum(v.surahNumber)}',
                      nameEn: '',
                      revelationPlace: 'makki',
                      hafsCount: 0,
                      warshCount: 0,
                      juzStart: 1,
                      pageStart: 1,
                    ),
                  );
                  return _verseHitRow(entry, v);
                }
                final hit = fallbackHits[idx - 1];
                return _verseHitRow(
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
                );
              },
            ),
          ),

        // Virtualized 114-Surah Editorial List (single hairline separation, zero heavy boxes!)
        if (catalog.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
            sliver: SliverList.builder(
              itemCount: catalog.length,
              itemBuilder: (_, idx) {
                final entry = catalog[idx];
                final isTree = vm.hasTreeMap(entry.surahNumber);
                final cachedTree = vm.treeForSurah(entry.surahNumber);
                final done = cachedTree != null ? vm.completedBranchCount(cachedTree) : 0;
                final total = cachedTree != null ? cachedTree.branches.length : 0;
                final frac = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
                final vCount = entry.verseCount(vm.isWarsh);
                final hasBm = bookmarkedSurahs.contains(entry.surahNumber);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () => _openCatalogSurah(entry),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            AyahRosette(
                              label: formatNum(entry.surahNumber),
                              strokeColor: isTree ? p.brandPrimary : p.brandAccent.withValues(alpha: 0.7),
                              fillColor: isTree ? p.bgElevated : p.bgSurface,
                              textColor: isTree ? p.brandPrimary : p.textSecondary,
                              size: 38,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          entry.nameAr,
                                          style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 15.5),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (hasBm) ...[
                                        const SizedBox(width: 6),
                                        Icon(Icons.bookmark_rounded, size: 14, color: p.brandAccent),
                                      ],
                                      if (isTree && cachedTree?.isDraftStructural == true) ...[
                                        const SizedBox(width: 6),
                                        AtlasPillBadge(
                                          label: 'هيكلي',
                                          backgroundColor: p.swatch(ThematicColorKey.amberOchre).fill,
                                          textColor: p.swatch(ThematicColorKey.amberOchre).text,
                                          fontSize: 9,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${entry.isMadani ? 'مدنية' : 'مكية'} • ${formatNum(vCount)} آية • جزء ${formatNum(entry.juzStart)}'
                                    '${done > 0 ? ' • ${formatNum(done)}/${formatNum(total)} فروع' : ''}',
                                    style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                                  ),
                                  if (frac > 0) ...[
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: AtlasRadii.pillBorder,
                                      child: LinearProgressIndicator(
                                        value: frac,
                                        minHeight: 3,
                                        backgroundColor: p.bgElevated,
                                        valueColor: AlwaysStoppedAnimation<Color>(p.brandPrimary),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                              tooltip: 'بطاقة السورة والمحاور',
                              icon: Icon(Icons.info_outline_rounded, size: 19, color: p.textMuted),
                              onPressed: () async {
                                final spec = cachedTree ?? await vm.ensureTreeLoaded(entry.surahNumber);
                                if (!context.mounted) return;
                                final branchId = await showSurahInfoSheet(
                                  context: context,
                                  entry: entry,
                                  treeSpec: spec,
                                  riwaya: vm.riwaya,
                                  palette: p,
                                );
                                if (branchId != null && context.mounted) {
                                  _openCatalogSurah(entry, focusBranch: branchId);
                                }
                              },
                            ),
                            const SizedBox(width: 2),
                            Builder(builder: (_) {
                              final key = AppViewModel.packKey(
                                'mp3quran-${vm.activeReciter.readId}',
                                entry.surahNumber,
                              );
                              final isDown = vm.isSurahDownloaded(entry.surahNumber);
                              final isDl = vm.downloadingPackKey == key;
                              if (isDl) {
                                return IconButton(
                                  tooltip: 'إيقاف التحميل',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: vm.cancelAudioDownload,
                                  icon: SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          value: vm.downloadTotal > 0
                                              ? (vm.downloadDone / vm.downloadTotal).clamp(0.0, 1.0)
                                              : null,
                                          color: p.error,
                                          backgroundColor: p.bgElevated,
                                        ),
                                        Icon(Icons.stop_rounded, size: 12, color: p.error),
                                      ],
                                    ),
                                  ),
                                );
                              }
                              return IconButton(
                                tooltip: isDown ? 'محمّلة بدون إنترنت' : 'تحميل التلاوة بدون إنترنت',
                                visualDensity: VisualDensity.compact,
                                iconSize: 19,
                                color: isDown ? p.success : p.textMuted,
                                icon: Icon(
                                  isDown
                                      ? Icons.offline_pin_rounded
                                      : Icons.download_for_offline_outlined,
                                ),
                                onPressed: (isDown || vm.downloadingPackKey != null)
                                    ? null
                                    : () => vm.downloadSurahByNumber(
                                          entry.surahNumber,
                                          nameAr: entry.nameAr,
                                        ),
                              );
                            }),
                            const SizedBox(width: 2),
                            Icon(
                              isTree ? Icons.account_tree_rounded : Icons.menu_book_outlined,
                              color: isTree ? p.brandPrimary.withValues(alpha: 0.78) : p.textMuted,
                              size: 19,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (idx < catalog.length - 1)
                      Divider(height: 1, indent: 52, color: p.borderSubtle),
                  ],
                );
              },
            ),
          )
        else if (hasQuery && branches.isEmpty && sqlHits.isEmpty && fallbackHits.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Text(
                'لا توجد نتائج مطابقة لهذا البحث.',
                style: AtlasTypography.body(p.textMuted),
              ),
            ),
          ),
      ],
    );
  }

  Widget _filterPill(String label, bool active, VoidCallback onTap) {
    return InkWell(
      borderRadius: AtlasRadii.pillBorder,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AtlasMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
        decoration: BoxDecoration(
          color: active ? p.brandPrimary : p.bgSurface,
          borderRadius: AtlasRadii.pillBorder,
          border: Border.all(color: active ? p.brandPrimary : p.borderSubtle),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? p.brandPrimaryText : p.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _verseHitRow(SurahCatalogEntry entry, CanonicalVerse v) {
    return InkWell(
      onTap: () => _openCatalogSurah(entry, focusVerse: v.verseNumber),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.bgSurface,
          borderRadius: AtlasRadii.mdBorder,
          border: Border.all(color: p.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AyahRosette(
                  label: formatNum(v.verseNumber),
                  strokeColor: p.brandAccent,
                  fillColor: p.bgCanvas,
                  textColor: p.brandAccent,
                  size: 24,
                ),
                const SizedBox(width: 8),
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
                riwaya: vm.riwaya,
                color: p.textPrimary,
                size: 18,
                height: 1.85,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
