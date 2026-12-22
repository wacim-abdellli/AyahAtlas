import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_rosette.dart';
import '../app_shell/view_models/app_view_model.dart';

const List<String> _kBmMonthsAr = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

String _formatBmDate(DateTime dt) =>
    '${formatNum(dt.day)} ${_kBmMonthsAr[(dt.month - 1).clamp(0, 11)]}';

/// Polished «حفظي» screen with:
/// - Clean segmented switch (`تقدّم الحفظ` | `الإشارات المرجعية`)
/// - Surah-grouped memorization progress with spectrum bar & completion stats
/// - Upgraded Bookmarks UX with search filter, Surah grouping, exact saved date,
///   1-tap jump to the exact ayah, and undoable removal.
class MemorizationScreen extends StatefulWidget {
  const MemorizationScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  State<MemorizationScreen> createState() => _MemorizationScreenState();
}

class _MemorizationScreenState extends State<MemorizationScreen> {
  int _section = 0; // 0 = Progress, 1 = Bookmarks
  String _bmQuery = '';

  AppViewModel get vm => widget.vm;
  AtlasPalette get p => widget.p;

  String _surahName(int surahNumber) =>
      vm.surahCatalog
          .where((e) => e.surahNumber == surahNumber)
          .map((e) => e.nameAr)
          .firstOrNull ??
      'سورة ${formatNum(surahNumber)}';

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
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('حفظي', style: AtlasTypography.screenTitle(p.textPrimary)),
                        Text(
                          vm.riwaya.fullLabelAr,
                          style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  if (vm.dueBranches.isNotEmpty)
                    InkWell(
                      borderRadius: AtlasRadii.pillBorder,
                      onTap: () => vm.setTab(3),
                      child: AtlasPillBadge(
                        label: '${formatNum(vm.dueBranches.length)} للمراجعة',
                        backgroundColor: p.swatch(ThematicColorKey.deepGold).fill,
                        textColor: p.brandPrimary,
                        fontSize: 10.5,
                      ),
                    ),
                ],
              ),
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
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _section = idx);
        },
        child: AnimatedContainer(
          duration: AtlasMotion.fast,
          padding: const EdgeInsets.symmetric(vertical: 9),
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
            'افتح أي سورة وقيّم فروعها من استوديو الحفظ، وسيُحفظ تقدّمك وموعد مراجعتك تلقائيًا دون إنترنت.',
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

    // Group progress cleanly by Surah
    final grouped = <int, List<SectionProgress>>{};
    for (final it in items) {
      grouped.putIfAbsent(it.surahNumber, () => []).add(it);
    }
    final surahOrder = grouped.keys.toList()..sort();

    return ListView(
      key: const ValueKey('prog-list'),
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
      children: [
        // Editorial Mastery Spectrum Bar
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
                  Text('ملخّص الإتقان', style: AtlasTypography.sectionHeading(p.textPrimary)),
                  const Spacer(),
                  AtlasPillBadge(
                    label: 'الدقة ${formatNum(avgAcc)}%',
                    backgroundColor: p.bgElevated,
                    textColor: p.brandPrimary,
                    fontSize: 10.5,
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

        // Surah-grouped cards
        for (final sNum in surahOrder) ...[
          Builder(builder: (_) {
            final rows = grouped[sNum]!;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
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
                      Icon(Icons.menu_book_rounded, size: 17, color: p.brandAccent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _surahName(sNum),
                          style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 14.5),
                        ),
                      ),
                      Text(
                        '${formatNum(rows.length)} فروع',
                        style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Divider(height: 1, color: p.borderSubtle),
                  for (var i = 0; i < rows.length; i++) ...[
                    _progressRow(rows[i]),
                    if (i < rows.length - 1) Divider(height: 1, color: p.borderSubtle),
                  ],
                ],
              ),
            );
          }),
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
    final shortTitle = item.titleAr.contains('•')
        ? item.titleAr.split('•').last.trim()
        : item.titleAr;
    return InkWell(
      onTap: () => vm.openSurahByNumber(item.surahNumber, focusBranch: item.branchId),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 36,
              decoration: BoxDecoration(color: sw.stroke, borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(shortTitle, style: AtlasTypography.body(p.textPrimary, size: 13.5, weight: FontWeight.w700)),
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
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: p.swatch(ThematicColorKey.deepGold).fill,
              shape: BoxShape.circle,
              border: Border.all(color: p.brandAccent.withValues(alpha: 0.4)),
            ),
            child: Icon(Icons.bookmark_border_rounded, size: 34, color: p.brandAccent),
          ),
          const SizedBox(height: 16),
          Text(
            'لا توجد إشارات مرجعية بعد',
            textAlign: TextAlign.center,
            style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17),
          ),
          const SizedBox(height: 6),
          Text(
            'اضغط مطولًا على أي آية أو افتح بطاقة التفسير لحفظ إشارة مرجعية — وسيظهر رمز الحفظ بجانبها مباشرةً في الشجرة.',
            textAlign: TextAlign.center,
            style: AtlasTypography.body(p.textSecondary, size: 13),
          ),
        ],
      );
    }

    final q = _bmQuery.trim();
    final filtered = q.isEmpty
        ? bookmarks
        : bookmarks.where((bm) {
            final name = _surahName(bm.surahNumber);
            final lbl = bm.labelAr ?? '';
            return name.contains(q) || lbl.contains(q) || bm.verseNumber.toString() == q;
          }).toList();

    final grouped = <int, List<BookmarkEntry>>{};
    for (final bm in filtered) {
      grouped.putIfAbsent(bm.surahNumber, () => []).add(bm);
    }
    final order = grouped.keys.toList()..sort();

    return ListView(
      key: const ValueKey('bm-list'),
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
      children: [
        if (bookmarks.length >= 3) ...[
          TextField(
            onChanged: (v) => setState(() => _bmQuery = v),
            decoration: InputDecoration(
              hintText: 'ابحث باسم السورة أو رقم الآية أو الملاحظة...',
              prefixIcon: const Icon(Icons.search_rounded, size: 19),
              isDense: true,
              filled: true,
              fillColor: p.bgSurface,
              border: OutlineInputBorder(
                borderRadius: AtlasRadii.mdBorder,
                borderSide: BorderSide(color: p.borderSubtle),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AtlasRadii.mdBorder,
                borderSide: BorderSide(color: p.borderSubtle),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (order.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Text(
              'لا توجد إشارة مرجعية مطابقة لبحثك.',
              textAlign: TextAlign.center,
              style: AtlasTypography.body(p.textMuted, size: 13),
            ),
          )
        else
          for (final sNum in order)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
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
                      Icon(Icons.bookmark_rounded, size: 17, color: p.brandAccent),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          _surahName(sNum),
                          style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 14.5),
                        ),
                      ),
                      AtlasPillBadge(
                        label: '${formatNum(grouped[sNum]!.length)} آيات',
                        backgroundColor: p.bgElevated,
                        textColor: p.textSecondary,
                        fontSize: 10,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Divider(height: 1, color: p.borderSubtle),
                  for (var i = 0; i < grouped[sNum]!.length; i++) ...[
                    _bookmarkRow(grouped[sNum]![i]),
                    if (i < grouped[sNum]!.length - 1) Divider(height: 1, color: p.borderSubtle),
                  ],
                ],
              ),
            ),
      ],
    );
  }

  Widget _bookmarkRow(BookmarkEntry bm) {
    return InkWell(
      onTap: () => vm.openSurahByNumber(bm.surahNumber, focusVerse: bm.verseNumber),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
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
                    'آية ${formatNum(bm.verseNumber)}',
                    style: AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w700),
                  ),
                  if (bm.labelAr != null && bm.labelAr!.isNotEmpty)
                    Text(
                      bm.labelAr!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500),
                    ),
                  Text(
                    'أُضيفت في ${_formatBmDate(bm.createdAt)}',
                    style: TextStyle(fontSize: 10.5, color: p.textMuted),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'الانتقال إلى الآية',
              onPressed: () => vm.openSurahByNumber(bm.surahNumber, focusVerse: bm.verseNumber),
              icon: Icon(Icons.chevron_right_rounded, color: p.brandAccent, size: 22),
            ),
            IconButton(
              tooltip: 'حذف الإشارة',
              onPressed: () {
                HapticFeedback.selectionClick();
                vm.removeBookmark(bm.id);
                ScaffoldMessenger.of(context)
                  ..clearSnackBars()
                  ..showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(seconds: 2),
                      content: Text('تم حذف إشارة الآية ${formatNum(bm.verseNumber)}.'),
                    ),
                  );
              },
              icon: Icon(Icons.delete_outline_rounded, size: 19, color: p.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
