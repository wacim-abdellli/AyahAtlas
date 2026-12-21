import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../app_shell/view_models/app_view_model.dart';

class RevisionScreen extends StatelessWidget {
  const RevisionScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  Widget build(BuildContext context) {
    final due = vm.dueBranches;
    final upcoming = vm.upcomingBranches;
    return ListView(
      padding: const EdgeInsets.all(AtlasSpacing.md),
      children: [
        Text('المراجعة (FSRS)', style: AtlasTypography.screenTitle(p.textPrimary)),
        const SizedBox(height: 6),
        Text(
          'اضغط أي فرع مستحق لفتحه مباشرةً في وضع الإخفاء والاسترجاع النشط.',
          style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500).copyWith(fontSize: 12.5),
        ),
        const SizedBox(height: AtlasSpacing.md),
        Text('مستحق الآن (${toArabicDigits(due.length)})', style: AtlasTypography.sectionHeading(p.brandPrimary)),
        const SizedBox(height: AtlasSpacing.xs),
        if (due.isEmpty)
          AtlasSurfaceCard(
            palette: p,
            borderRadius: AtlasRadii.md,
            child: Text('لا توجد فروع مستحقة للمراجعة الآن. عمل متزن وهادئ!', style: AtlasTypography.body(p.textMuted, size: 13)),
          )
        else
          for (final sc in due) _scheduleCard(sc, isDue: true),
        const SizedBox(height: 18),
        Text('مراجعات قادمة (${toArabicDigits(upcoming.length)})', style: AtlasTypography.sectionHeading(p.textMuted)),
        const SizedBox(height: AtlasSpacing.xs),
        if (upcoming.isEmpty)
          AtlasSurfaceCard(
            palette: p,
            borderRadius: AtlasRadii.md,
            child: Text('بعد تقييم الفروع، ستظهر مواعيد مراجعتها القادمة هنا.', style: AtlasTypography.body(p.textMuted, size: 13)),
          )
        else
          for (final sc in upcoming) _scheduleCard(sc, isDue: false),
      ],
    );
  }

  Widget _scheduleCard(FsrsCardState sc, {required bool isDue}) {
    final sw = p.swatch(isDue ? ThematicColorKey.emeraldEarth : ThematicColorKey.slateTeal);
    final days = vm.daysUntilDue(sc);
    return AtlasSurfaceCard(
      palette: p,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      borderRadius: AtlasRadii.md,
      gradient: isDue ? sw.softGradient : null,
      borderColor: isDue ? sw.stroke : p.borderSubtle,
      onTap: () => vm.startDueBranchReview(sc),
      child: Row(
        children: [
          Icon(
            isDue ? Icons.visibility_off_outlined : Icons.schedule_rounded,
            color: isDue ? sw.stroke : p.textMuted,
          ),
          const SizedBox(width: AtlasSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sc.titleAr, style: AtlasTypography.body(p.textPrimary, size: 14.5, weight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  isDue
                      ? 'مستحق الآن • التكرارات: ${toArabicDigits(sc.reps)} • الثبات: ${sc.stability} يوم'
                      : 'بعد ${toArabicDigits(days)} يوم • التكرارات: ${toArabicDigits(sc.reps)} • الثبات: ${sc.stability} يوم',
                  style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500),
                ),
              ],
            ),
          ),
          if (isDue) Text('ابدأ', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: sw.text)),
        ],
      ),
    );
  }
}
