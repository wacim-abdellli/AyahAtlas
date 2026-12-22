import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../app_shell/view_models/app_view_model.dart';

/// Redesigned «حفظي» screen with clean segmented switch (`تقدّم الحفظ` | `الإشارات المرجعية`),
/// proportional mastery spectrum bar, and Surah-grouped progress rows.
class MemorizationScreen extends StatefulWidget {
  const MemorizationScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  State<MemorizationScreen> createState() => _MemorizationScreenState();
}

class _MemorizationScreenState extends State<MemorizationScreen> {
  int _section = 0; // 0 = Progress, 1 = Bookmarks

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  @override
  Widget build(BuildContext context) {
    final items = vm.activeEditionProgressList;
    final bookmarks = vm.activeEditionBookmarks;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('حفظي', style: AtlasTypography.screenTitle(p.textPrimary)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: p.bgElevated,
                  borderRadius: AtlasRadii.smBorder,
                  border: Border.all(color: p.borderSubtle),
                ),
                child: Row(
                  children: [
                    _segTab(0, 'تقدّم الحفظ (${formatNum(items.length)})'),
                    _segTab(1, 'الإشارات المرجعية (${formatNum(bookmarks.length)})'),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: AtlasMotion.fast,
            child: _section == 0 ? _buildProgressList(items) : _buildBookmarksList(bookmarks),
          ),
        ),
      ],
    );
  }

  Widget _segTab(int idx, String label) {
    final active = _section == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _section = idx),
        child: AnimatedContainer(
          duration: AtlasMotion.fast,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? p.bgSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: active && !p.isDark
                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 1))]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active ? p.brandPrimary : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressList(List<SectionProgress> items) {
    final retained = items.where((i) => i.status == MasteryStatus.stronglyRetained).length;
    final revised = items
        .where((i) => i.status == MasteryStatus.recentlyRevised || i.status == MasteryStatus.memorizedSelfAssessed)
        .length;
    final learning = items
        .where((i) => i.status == MasteryStatus.currentlyLearning || i.status == MasteryStatus.needsRevision)
        .length;
    final avgAcc = items.isEmpty
        ? 0
        : ((items.fold<double>(0, (s, e) => s + e.objectiveAccuracyAvg) / items.length) * 100).round();

    final sage = p.swatch(ThematicColorKey.sageGarden).stroke;
    final sea = p.swatch(ThematicColorKey.emeraldEarth).stroke;
    final ochre = p.swatch(ThematicColorKey.amberOchre).stroke;

    if (items.isEmpty) {
      return ListView(
        key: const ValueKey('empty-prog'),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 24),
          Icon(Icons.auto_stories_outlined, size: 46, color: p.brandAccent.withValues(alpha: 0.7)),
          const SizedBox(height: 14),
          Text(
            'رحلة حفظك تبدأ بخطوة هادئة',
            textAlign: TextAlign.center,
            style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17),
          ),
          const SizedBox(height: 6),
          Text(
            'افتح أي سورة وقيّم فروعها أسفل فقاعات الآيات، وسيُحفظ تقدّمك وموعد مراجعتك تلقائيًا دون إنترنت.',
            textAlign: TextAlign.center,
            style: AtlasTypography.body(p.textSecondary, size: 13),
          ),
          const SizedBox(height: 18),
          Center(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: p.brandPrimary,
                foregroundColor: p.brandPrimaryText,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
              ),
              onPressed: () => vm.openSurahByNumber(78),
              icon: const Icon(Icons.account_tree_rounded, size: 18),
              label: const Text('ابدأ بسورة النبأ', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      );
    }

    return ListView(
      key: const ValueKey('prog-list'),
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
      children: [
        // Editorial Mastery Spectrum Bar (replaces cramped 3-box KPI strip)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: AtlasRadii.lgBorder,
            border: Border.all(color: p.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('طيف الإتقان', style: AtlasTypography.sectionHeading(p.textPrimary)),
                  const Spacer(),
                  Text(
                    'الدقة ${formatNum(avgAcc)}%',
                    style: AtlasTypography.caption(p.brandPrimary, weight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: AtlasRadii.pillBorder,
                child: SizedBox(
                  height: 10,
                  child: Row(
                    children: [
                      if (retained > 0) Expanded(flex: retained, child: Container(color: sage)),
                      if (revised > 0) Expanded(flex: revised, child: Container(color: sea)),
                      if (learning > 0) Expanded(flex: learning, child: Container(color: ochre)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  _legendDot('راسخ', retained, sage),
                  _legendDot('مُراجَع', revised, sea),
                  _legendDot('قيد الحفظ', learning, ochre),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < items.length; i++) ...[
          _progressRow(items[i]),
          if (i < items.length - 1) Divider(height: 1, color: p.borderSubtle),
        ],
      ],
    );
  }

  Widget _legendDot(String label, int count, Color color) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(
            '$label: ${formatNum(count)}',
            style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w600),
          ),
        ],
      );

  Widget _progressRow(SectionProgress item) {
    final colorKey = switch (item.status) {
      MasteryStatus.stronglyRetained => ThematicColorKey.sageGarden,
      MasteryStatus.recentlyRevised => ThematicColorKey.emeraldEarth,
      MasteryStatus.memorizedSelfAssessed => ThematicColorKey.slateTeal,
      MasteryStatus.needsRevision => ThematicColorKey.terracotta,
      _ => ThematicColorKey.amberOchre,
    };
    final sw = p.swatch(colorKey);
    return InkWell(
      onTap: () => vm.openSurahByNumber(item.surahNumber, focusBranch: item.branchId),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 40,
              decoration: BoxDecoration(color: sw.stroke, borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.titleAr, style: AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    'المحاولات: ${formatNum(item.attempts)} • الدقة ${formatNum((item.objectiveAccuracyAvg * 100).round())}%',
                    style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            AtlasPillBadge(
              label: masteryLabelAr(item.status),
              backgroundColor: sw.fill,
              textColor: sw.text,
              fontSize: 10,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookmarksList(List<BookmarkEntry> bookmarks) {
    if (bookmarks.isEmpty) {
      return ListView(
        key: const ValueKey('empty-bm'),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 28),
          Icon(Icons.bookmark_border_rounded, size: 46, color: p.brandAccent.withValues(alpha: 0.7)),
          const SizedBox(height: 14),
          Text(
            'لا توجد إشارات مرجعية بعد',
            textAlign: TextAlign.center,
            style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17),
          ),
          const SizedBox(height: 6),
          Text(
            'اضغط مطولًا على أي آية أو افتح بطاقة الآية لحفظ إشارة مرجعية والعودة إليها بضغطة واحدة.',
            textAlign: TextAlign.center,
            style: AtlasTypography.body(p.textSecondary, size: 13),
          ),
        ],
      );
    }

    return ListView.separated(
      key: const ValueKey('bm-list'),
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
      itemCount: bookmarks.length,
      separatorBuilder: (_, _) => Divider(height: 1, color: p.borderSubtle),
      itemBuilder: (_, idx) {
        final bm = bookmarks[idx];
        final name = vm.surahCatalog
                .where((e) => e.surahNumber == bm.surahNumber)
                .map((e) => e.nameAr)
                .firstOrNull ??
            'سورة ${formatNum(bm.surahNumber)}';
        return InkWell(
          onTap: () => vm.openSurahByNumber(bm.surahNumber, focusVerse: bm.verseNumber),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                AyahRosette(
                  label: formatNum(bm.verseNumber),
                  strokeColor: p.brandAccent,
                  fillColor: p.swatch(ThematicColorKey.deepGold).fill,
                  textColor: p.brandAccent,
                  size: 36,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$name • آية ${formatNum(bm.verseNumber)}',
                        style: AtlasTypography.body(p.textPrimary, size: 14.5, weight: FontWeight.w700),
                      ),
                      if (bm.labelAr != null && bm.labelAr!.isNotEmpty)
                        Text(bm.labelAr!, style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'حذف الإشارة',
                  onPressed: () => vm.removeBookmark(bm.id),
                  icon: Icon(Icons.delete_outline_rounded, size: 19, color: p.textMuted),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
