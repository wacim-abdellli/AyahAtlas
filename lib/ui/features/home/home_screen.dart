import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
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

    return ListView(
      padding: const EdgeInsets.all(AtlasSpacing.md),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('أطلس الآيات', style: AtlasTypography.screenTitle(p.textPrimary)),
            AtlasPillBadge(
              label: vm.isWarsh ? 'ورش • المدني الأخير' : 'حفص • الكوفي',
              backgroundColor: p.bgElevated,
              textColor: p.brandPrimary,
              borderColor: p.borderSubtle,
              fontSize: 11.5,
            ),
          ],
        ),
        const SizedBox(height: AtlasSpacing.md),
        AtlasSurfaceCard(
          palette: p,
          padding: const EdgeInsets.all(18),
          borderRadius: AtlasRadii.lg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ابدأ بشجرة السورة', style: AtlasTypography.caption(p.textMuted)),
              const SizedBox(height: 6),
              Text(vm.activeSurah.nameAr, style: AtlasTypography.screenTitle(p.brandPrimary)),
              const SizedBox(height: 4),
              Text(
                '${toArabicDigits(vm.isWarsh ? vm.activeSurah.warshCount : vm.activeSurah.hafsCount)} آية • نسخة تجريبية موثقة المصادر',
                style: AtlasTypography.body(p.textSecondary, size: 13),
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
                  onPressed: () => vm.openSurah(vm.activeSurah),
                  icon: const Icon(Icons.account_tree),
                  label: const Text('افتح شجرة السورة الكاملة', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AtlasSurfaceCard(
          palette: p,
          gradient: emSwatch.softGradient,
          borderColor: emSwatch.stroke,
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
        Text('السور المتاحة حاليًا', style: AtlasTypography.sectionHeading(p.textMuted)),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < vm.surahTrees.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: Builder(
                  builder: (context) {
                    final su = vm.surahTrees[i];
                    final done = vm.completedBranchCount(su);
                    final total = su.branches.length;
                    final frac = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
                    return AtlasSurfaceCard(
                      palette: p,
                      padding: const EdgeInsets.all(14),
                      borderRadius: AtlasRadii.md,
                      onTap: () => vm.openSurah(su),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(su.nameAr, style: AtlasTypography.cardTitle(p.textPrimary)),
                          const SizedBox(height: 4),
                          Text(
                            '${toArabicDigits(vm.isWarsh ? su.warshCount : su.hafsCount)} آية • ${toArabicDigits(done)}/${toArabicDigits(total)} فروع',
                            style: AtlasTypography.caption(p.textMuted),
                          ),
                          const SizedBox(height: AtlasSpacing.xs),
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
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
