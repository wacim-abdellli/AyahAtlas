import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_atlas_emblem.dart';
import '../../core/widgets/ayah_visual_cue.dart';
import '../../core/widgets/immersive_quran_player.dart';
import '../app_shell/view_models/app_view_model.dart';
import '../quizzes/quiz_center_screen.dart';
import '../quizzes/thematic_atlas_screen.dart';

/// Upgraded V3 Kairouan Editorial Home Screen with 6 balanced sections:
/// Masthead, Hero Resume Folio, 2×2 Quick Hub (Quizzes, Player, Review, Nida' Atlas),
/// Memorization Paths, Bookmarks & Ready Surahs Shelf, and Full Mushaf Entry.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  void _openRiwayaSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.lg)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('اختر الرواية', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
              const SizedBox(height: 10),
              for (final r in QuranRiwaya.values)
                ListTile(
                  shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                  tileColor: vm.riwaya == r ? p.swatch(ThematicColorKey.deepGold).fill : null,
                  leading: Icon(
                    vm.riwaya == r ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: p.brandPrimary,
                  ),
                  title: Text(r.fullLabelAr, style: AtlasTypography.body(p.textPrimary, weight: FontWeight.w700)),
                  subtitle: Text(
                    '${r.countingSystemAr} • ${formatNum(r == QuranRiwaya.hafs ? 6236 : 6214)} آية',
                    style: AtlasTypography.caption(p.textMuted),
                  ),
                  onTap: () {
                    vm.setRiwaya(r);
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final due = vm.dueBranches;
    final lastSu = vm.lastSurah;
    final lastBr = vm.lastBranch ?? lastSu.branches.first;
    final lastFrac = vm.surahProgressFraction(lastSu);
    final lastDone = vm.completedBranchCount(lastSu);
    final savedPos = vm.readingPositionFor(lastSu.surahNumber);
    final bookmarks = vm.activeEditionBookmarks;
    final goldSw = p.swatch(ThematicColorKey.deepGold);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        // 1. Minimalist Editorial Masthead
        Row(
          children: [
            AyahAtlasEmblem(primaryColor: p.brandPrimary, accentColor: p.brandAccent, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('أطلس الآيات', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 18)),
                  Text(
                    'وردك اليومي في رحاب المعنى والبناء',
                    style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            InkWell(
              borderRadius: AtlasRadii.pillBorder,
              onTap: () => _openRiwayaSheet(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: p.bgElevated,
                  borderRadius: AtlasRadii.pillBorder,
                  border: Border.all(color: p.borderStrong.withValues(alpha: 0.7)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      vm.riwaya.shortLabelAr,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: p.brandPrimary),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.swap_horiz_rounded, size: 15, color: p.brandPrimary),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: vm.toggleTheme,
              tooltip: vm.isDark ? 'المظهر الفاتح' : 'المظهر الداكن',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                vm.isDark ? Icons.wb_sunny_outlined : Icons.nightlight_outlined,
                color: p.brandAccent,
                size: 21,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // 2. Hero Manuscript Folio
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: AtlasRadii.xlBorder,
            border: Border.all(color: p.borderStrong.withValues(alpha: 0.75), width: 1.1),
            boxShadow: AtlasShadows.elevated(p.isDark, tint: p.brandPrimary),
          ),
          child: AtlasGeometricHeaderBg(
            palette: p,
            opacity: p.isDark ? 0.04 : 0.05,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 3,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        p.brandAccent.withValues(alpha: 0.15),
                        p.brandAccent,
                        p.brandAccent.withValues(alpha: 0.15),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  savedPos != null && savedPos.verseNumber > 1
                                      ? 'أكمل القراءة • توقفت عند الآية ${formatNum(savedPos.verseNumber)}'
                                      : 'أكمل رحلتك القرآنية',
                                  style: AtlasTypography.caption(p.brandAccent, weight: FontWeight.w800),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  lastSu.nameAr,
                                  style: AtlasTypography.displayTitle(p.textPrimary).copyWith(fontSize: 25),
                                ),
                                Text(
                                  lastBr.titleAr,
                                  style: AtlasTypography.body(p.textSecondary, size: 13),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          AtlasProgressRing(
                            progress: lastFrac,
                            activeColor: p.brandPrimary,
                            trackColor: p.bgElevated,
                            size: 60,
                            strokeWidth: 4.8,
                            child: Text(
                              '${formatNum(lastDone)}/${formatNum(lastSu.branches.length)}',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.brandPrimary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: p.brandPrimary,
                                foregroundColor: p.brandPrimaryText,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                              ),
                              onPressed: vm.continueLastBranch,
                              icon: const Icon(Icons.account_tree_rounded, size: 18),
                              label: Text(
                                savedPos != null && savedPos.verseNumber > 1
                                    ? 'استأنف من الآية ${formatNum(savedPos.verseNumber)}'
                                    : 'افتح خريطة السورة',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: p.textPrimary,
                              side: BorderSide(color: p.borderStrong),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                            ),
                            onPressed: () => vm.openSurah(lastSu, mode: MapViewMode.linear),
                            child: const Text('قراءة', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 3. Tactile 2×2 Quick Hub Grid (Quizzes, Player, Review, Thematic Nida' Atlas)
        Row(
          children: [
            Expanded(
              child: _hubCard(
                icon: Icons.quiz_outlined,
                title: 'الاختبارات والتثبيت',
                subtitle: vm.quizResults.isEmpty
                    ? '${formatNum(6)} أوضاع تفاعلية'
                    : '${formatNum(vm.quizResults.length)} اختبار محفوظ',
                colorKey: ThematicColorKey.emeraldEarth,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => QuizCenterScreen(vm: vm, p: p)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _hubCard(
                icon: Icons.graphic_eq_rounded,
                title: 'مشغّل التلاوة',
                subtitle: '${vm.activeReciter.nameAr.split(' ').first} • ${formatNum(vm.availableReciters.length)} قارئ',
                colorKey: ThematicColorKey.indigo,
                onTap: () {
                  if (vm.playingVerse == null) vm.playSurah();
                  showImmersiveQuranPlayer(context: context, vm: vm, palette: p);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _hubCard(
                icon: Icons.psychology_alt_outlined,
                title: 'مراجعة اليوم',
                subtitle: due.isNotEmpty ? '${formatNum(due.length)} فرع مستحق الآن' : 'مُنجز اليوم ✓',
                colorKey: ThematicColorKey.sageGarden,
                onTap: () => due.isNotEmpty ? vm.startDueBranchReview(due.first) : vm.setTab(3),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _hubCard(
                icon: Icons.campaign_outlined,
                title: 'أطلس النداءات',
                subtitle: 'يا بني آدم، المؤمنين، الخلق...',
                colorKey: ThematicColorKey.deepGold,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => ThematicAtlasScreen(vm: vm, p: p)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // 4. Structured Memorization Paths («مسارات الحفظ»)
        Text('مسارات الحفظ المقترحة', style: AtlasTypography.sectionHeading(p.textMuted)),
        const SizedBox(height: 10),
        SizedBox(
          height: 94,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _pathTile('جزء عمّ', '${formatNum(37)} سورة • بداية ميسّرة', ThematicColorKey.amberOchre, () {
                vm.setTreeOnlyFilter(false);
                vm.setJuzFilter(30);
                vm.setTab(1);
              }),
              const SizedBox(width: 10),
              _pathTile('جزء تبارك', '${formatNum(11)} سورة • توازن وتأمل', ThematicColorKey.slateTeal, () {
                vm.setTreeOnlyFilter(false);
                vm.setJuzFilter(29);
                vm.setTab(1);
              }),
              const SizedBox(width: 10),
              _pathTile('الأعراف', 'نداءات بني آدم (${formatNum(4)})', ThematicColorKey.deepGold, () {
                vm.openSurahByNumber(7);
              }),
              const SizedBox(width: 10),
              _pathTile('البقرة والكهف', 'مع التقسيم الدلالي للآيات', ThematicColorKey.emeraldEarth, () {
                vm.openSurahByNumber(2);
              }),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 5. Bookmarks Quick Row (when saved)
        if (bookmarks.isNotEmpty) ...[
          Row(
            children: [
              Text('إشاراتك المرجعية', style: AtlasTypography.sectionHeading(p.textMuted)),
              const Spacer(),
              TextButton(
                style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                onPressed: () => vm.setTab(2),
                child: Text(
                  'الكل (${formatNum(bookmarks.length)})',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.brandPrimary),
                ),
              ),
            ],
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: bookmarks.take(8).length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final bm = bookmarks[idx];
                final entryName = vm.surahCatalog
                        .where((e) => e.surahNumber == bm.surahNumber)
                        .map((e) => e.nameAr)
                        .firstOrNull ??
                    'سورة ${formatNum(bm.surahNumber)}';
                return ActionChip(
                  avatar: Icon(Icons.bookmark_rounded, size: 15, color: p.brandAccent),
                  label: Text(
                    '$entryName • ${formatNum(bm.verseNumber)}',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.textPrimary),
                  ),
                  backgroundColor: goldSw.fill,
                  side: BorderSide(color: p.brandAccent.withValues(alpha: 0.45)),
                  onPressed: () => vm.openSurahByNumber(bm.surahNumber, focusVerse: bm.verseNumber),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
        ],

        // 6. Ready Mind-Map Surahs Shelf
        Row(
          children: [
            Text('خرائط السور', style: AtlasTypography.sectionHeading(p.textMuted)),
            const Spacer(),
            Text(
              '${formatNum(vm.availableTreeSurahs.isNotEmpty ? vm.availableTreeSurahs.length : vm.surahTrees.length)} سورة',
              style: AtlasTypography.caption(p.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 128,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: vm.surahTrees.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final su = vm.surahTrees[i];
              final done = vm.completedBranchCount(su);
              final total = su.branches.length;
              final frac = vm.surahProgressFraction(su);
              final firstSw = p.swatch(su.branches.first.colorKey);
              final vCount = vm.isWarsh ? su.warshCount : su.hafsCount;
              return InkWell(
                borderRadius: AtlasRadii.lgBorder,
                onTap: () => vm.openSurah(su),
                child: Container(
                  width: 150,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.bgSurface,
                    borderRadius: AtlasRadii.lgBorder,
                    border: Border.all(color: p.borderSubtle),
                    boxShadow: AtlasShadows.soft(p.isDark),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AyahVisualCue(
                            kind: su.branches.first.headerCue,
                            color: firstSw.stroke,
                            backgroundColor: firstSw.fill,
                            size: 30,
                          ),
                          const Spacer(),
                          Text(
                            '${formatNum(done)}/${formatNum(total)}',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: firstSw.stroke),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        su.nameAr,
                        style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 14.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text('${formatNum(vCount)} آية', style: AtlasTypography.caption(p.textMuted)),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: AtlasRadii.pillBorder,
                        child: LinearProgressIndicator(
                          value: frac,
                          minHeight: 3.5,
                          backgroundColor: p.bgElevated,
                          valueColor: AlwaysStoppedAnimation<Color>(firstSw.stroke),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 18),

        // 7. Full 114-Surah Mushaf Entry
        InkWell(
          borderRadius: AtlasRadii.mdBorder,
          onTap: () => vm.setTab(1),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: p.bgElevated.withValues(alpha: 0.7),
              borderRadius: AtlasRadii.mdBorder,
              border: Border.all(color: p.borderSubtle),
            ),
            child: Row(
              children: [
                Icon(Icons.menu_book_rounded, color: p.brandAccent, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تصفح المصحف الكامل (${formatNum(114)} سورة)',
                        style: AtlasTypography.body(p.textPrimary, size: 13.5, weight: FontWeight.w700),
                      ),
                      Text(
                        'بحث فوري بلا تشكيل في جميع الآيات والنداءات',
                        style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: p.textMuted),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _hubCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required ThematicColorKey colorKey,
    required VoidCallback onTap,
  }) {
    final sw = p.swatch(colorKey);
    return InkWell(
      borderRadius: AtlasRadii.lgBorder,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: sw.softGradient,
          borderRadius: AtlasRadii.lgBorder,
          border: Border.all(color: sw.stroke.withValues(alpha: 0.42)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: sw.stroke, size: 23),
            const SizedBox(height: 10),
            Text(title, style: AtlasTypography.cardTitle(sw.text).copyWith(fontSize: 13.5), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(subtitle, style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500).copyWith(fontSize: 10.5), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }

  Widget _pathTile(String title, String sub, ThematicColorKey key, VoidCallback onTap) {
    final sw = p.swatch(key);
    return InkWell(
      borderRadius: AtlasRadii.mdBorder,
      onTap: onTap,
      child: Container(
        width: 158,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: p.bgSurface,
          borderRadius: AtlasRadii.mdBorder,
          border: Border.all(color: sw.stroke.withValues(alpha: 0.48)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(title, style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 14)),
            const SizedBox(height: 3),
            Text(sub, style: AtlasTypography.caption(sw.text, weight: FontWeight.w600).copyWith(fontSize: 10.5), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
