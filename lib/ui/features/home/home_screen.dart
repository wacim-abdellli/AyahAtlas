import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_atlas_emblem.dart';
import '../../core/widgets/ayah_visual_cue.dart';
import '../app_shell/view_models/app_view_model.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  Widget build(BuildContext context) {
    final due = vm.dueBranches;
    final upcoming = vm.upcomingBranches;
    final emSwatch = p.swatch(ThematicColorKey.emeraldEarth);
    final lastSu = vm.lastSurah;
    final lastBr = vm.lastBranch ?? lastSu.branches.first;
    final lastFrac = vm.surahProgressFraction(lastSu);
    final lastDone = vm.completedBranchCount(lastSu);

    return ListView(
      padding: const EdgeInsets.all(AtlasSpacing.md),
      children: [
        // Serene Top Bar: Emblem + Greeting + Quick Riwaya Switcher + Theme Toggle
        Row(
          children: [
            AyahAtlasEmblem(primaryColor: p.brandPrimary, accentColor: p.brandAccent, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('أطلس الآيات', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 16.5)),
                  Text('أهلاً بك في رحلة الحفظ', style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500)),
                ],
              ),
            ),
            InkWell(
              borderRadius: AtlasRadii.pillBorder,
              onTap: () => vm.setEdition(vm.isWarsh ? kHafsEditionId : kWarshEditionId),
              child: AtlasPillBadge(
                label: vm.isWarsh ? 'ورش' : 'حفص',
                icon: Icons.swap_horiz_rounded,
                backgroundColor: p.bgElevated,
                textColor: p.brandPrimary,
                borderColor: p.borderStrong,
                fontSize: 11.5,
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: vm.toggleTheme,
              tooltip: vm.isDark ? 'المظهر الفاتح' : 'المظهر الداكن',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                vm.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                color: p.brandAccent,
                size: 21,
              ),
            ),
          ],
        ),
        const SizedBox(height: AtlasSpacing.md),

        // Hero "Continue Where You Left Off" Card with subtle geometric lattice + animated progress ring
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: AtlasRadii.xlBorder,
            border: Border.all(color: p.borderStrong.withValues(alpha: 0.7), width: 1.2),
            boxShadow: AtlasShadows.elevated(p.isDark, tint: p.brandPrimary),
          ),
          child: AtlasGeometricHeaderBg(
            palette: p,
            opacity: p.isDark ? 0.05 : 0.06,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AtlasPillBadge(
                              label: 'أكمل رحلتك',
                              backgroundColor: p.swatch(ThematicColorKey.deepGold).fill,
                              textColor: p.brandAccent,
                              borderColor: p.brandAccent.withValues(alpha: 0.45),
                              fontSize: 10.5,
                            ),
                            const SizedBox(height: 8),
                            Text(lastSu.nameAr, style: AtlasTypography.screenTitle(p.brandPrimary)),
                            const SizedBox(height: 2),
                            Text(
                              'آخر فرع: ${lastBr.titleAr}',
                              style: AtlasTypography.body(p.textSecondary, size: 13),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AtlasSpacing.sm),
                      AtlasProgressRing(
                        progress: lastFrac,
                        activeColor: p.brandPrimary,
                        trackColor: p.bgElevated,
                        size: 58,
                        strokeWidth: 5,
                        child: Text(
                          '${toArabicDigits(lastDone)}/${toArabicDigits(lastSu.branches.length)}',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.brandPrimary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.brandPrimary,
                        foregroundColor: p.brandPrimaryText,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                      ),
                      onPressed: vm.continueLastBranch,
                      icon: const Icon(Icons.account_tree_rounded, size: 19),
                      label: const Text('أكمل من حيث توقفت', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Upgraded "مراجعة اليوم الهادئة" Card
        AtlasSurfaceCard(
          palette: p,
          gradient: emSwatch.softGradient,
          borderColor: emSwatch.stroke.withValues(alpha: 0.75),
          borderRadius: AtlasRadii.lg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('مراجعة اليوم الهادئة', style: AtlasTypography.cardTitle(emSwatch.text)),
                  AtlasPillBadge(
                    label: due.isNotEmpty ? '${toArabicDigits(due.length)} مستحق' : 'مُنجز اليوم',
                    backgroundColor: emSwatch.stroke.withValues(alpha: 0.14),
                    textColor: emSwatch.text,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (due.isNotEmpty) ...[
                Text(
                  'الفرع التالي: ${due.first.titleAr}',
                  style: AtlasTypography.body(p.textPrimary, size: 13, weight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  'يُفتح في وضع الإخفاء لتثبيت الحفظ بالاسترجاع النشط • بلا ضغط أو استعجال',
                  style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500),
                ),
                const SizedBox(height: AtlasSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: emSwatch.stroke,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: AtlasRadii.smBorder),
                    ),
                    onPressed: () => vm.startDueBranchReview(due.first),
                    icon: const Icon(Icons.visibility_off_outlined, size: 18),
                    label: const Text('ابدأ المراجعة', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ] else
                Text(
                  upcoming.isNotEmpty
                      ? 'أحسنت! لا فروع مستحقة الآن • المراجعة القادمة بعد ${toArabicDigits(vm.daysUntilDue(upcoming.first))} يوم.'
                      : 'افتح أي فرع من شجرة السورة وقيّم حفظك لبدء جدول المراجعة (FSRS).',
                  style: AtlasTypography.body(p.textSecondary, size: 12.5),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Section 1: Ready Mind-Map Surahs with Circular Mastery Rings + Cue Artwork
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('خرائط شجرية جاهزة', style: AtlasTypography.sectionHeading(p.textMuted)),
            AtlasPillBadge(
              label: '${toArabicDigits(vm.surahTrees.length)} سور',
              backgroundColor: p.bgElevated,
              textColor: p.textSecondary,
              fontSize: 10,
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 122,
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
              return SizedBox(
                width: 148,
                child: AtlasSurfaceCard(
                  palette: p,
                  padding: const EdgeInsets.all(14),
                  borderRadius: AtlasRadii.lg,
                  onTap: () => vm.openSurah(su),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          AyahVisualCue(
                            kind: su.branches.first.headerCue,
                            color: firstSw.stroke,
                            backgroundColor: firstSw.fill,
                            size: 32,
                          ),
                          AtlasProgressRing(
                            progress: frac,
                            activeColor: firstSw.stroke,
                            trackColor: p.bgElevated,
                            size: 36,
                            strokeWidth: 3.5,
                            child: Text(
                              toArabicDigits(done),
                              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                            ),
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
                      const SizedBox(height: 2),
                      Text(
                        '${toArabicDigits(vm.isWarsh ? su.warshCount : su.hafsCount)} آية • ${toArabicDigits(total)} فروع',
                        style: AtlasTypography.caption(p.textMuted),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),

        // Entry Card to Browse & Search Surahs (ready for 114-Surah catalog in M5)
        AtlasSurfaceCard(
          palette: p,
          color: p.bgElevated,
          borderRadius: AtlasRadii.md,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: () => vm.setTab(1),
          child: Row(
            children: [
              Icon(Icons.menu_book_rounded, color: p.brandAccent),
              const SizedBox(width: AtlasSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('تصفح المصحف الكامل (١١٤ سورة)', style: AtlasTypography.body(p.textPrimary, size: 13.5, weight: FontWeight.w700)),
                    Text(
                      'بحث فوري بلا تشكيل في جميع الآيات (حفص وورش)',
                      style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left_rounded, color: p.textMuted),
            ],
          ),
        ),
      ],
    );
  }
}
