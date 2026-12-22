import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../app_shell/view_models/app_view_model.dart';

/// Serene FSRS Revision screen with priority due queue, 7-day forecast bars,
/// and concise explainer sheet.
class RevisionScreen extends StatelessWidget {
  const RevisionScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  void _showFsrsInfo(BuildContext context) {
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
              Text('كيف تعمل المراجعة الذكية (FSRS)؟', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
              const SizedBox(height: 10),
              Text(
                'يقترح التطبيق موعد مراجعة كل فرع قبل نسيانه بقليل اعتمادًا على ثبات حفظك وتقييمك الصادق بعد كل جلسة. '
                'عند الضغط على فرع مستحق، يُفتح مباشرةً في وضع الإخفاء لتثبيته بالاسترجاع النشط بلا توتر.',
                style: AtlasTypography.body(p.textSecondary, size: 13.5),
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
    final upcoming = vm.upcomingBranches;
    final forecast = List<int>.filled(7, 0);
    for (final c in upcoming) {
      final d = vm.daysUntilDue(c);
      if (d >= 1 && d <= 7) forecast[d - 1]++;
    }
    final maxForecast = forecast.fold<int>(1, math.max);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('المراجعة', style: AtlasTypography.screenTitle(p.textPrimary)),
                  Text(
                    'استرجاع هادئ متباعد قبل النسيان',
                    style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => _showFsrsInfo(context),
              tooltip: 'كيف تعمل المراجعة؟',
              icon: Icon(Icons.help_outline_rounded, color: p.brandAccent),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 7-day lightweight forecast ribbon
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: AtlasRadii.lgBorder,
            border: Border.all(color: p.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('أفق الأيام القادمة', style: AtlasTypography.sectionHeading(p.textPrimary)),
                  const Spacer(),
                  Text(
                    'اليوم: ${formatNum(due.length)}',
                    style: AtlasTypography.caption(p.brandPrimary, weight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var d = 0; d < 7; d++)
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            forecast[d] > 0 ? formatNum(forecast[d]) : '·',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: p.textSecondary),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 16,
                            height: forecast[d] > 0 ? (10 + (forecast[d] / maxForecast) * 28) : 6,
                            decoration: BoxDecoration(
                              color: forecast[d] > 0 ? p.brandAccent : p.bgElevated,
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '+${formatNum(d + 1)}',
                            style: TextStyle(fontSize: 10, color: p.textMuted, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        Text(
          'مستحق الآن (${formatNum(due.length)})',
          style: AtlasTypography.sectionHeading(p.brandPrimary),
        ),
        const SizedBox(height: 10),
        if (due.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.bgElevated.withValues(alpha: 0.65),
              borderRadius: AtlasRadii.mdBorder,
              border: Border.all(color: p.borderSubtle),
            ),
            child: Row(
              children: [
                Icon(Icons.spa_outlined, color: p.success, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'أحسنت! لا فروع مستحقة للمراجعة الآن. وقت مناسب لتثبيت سورة جديدة بهدوء.',
                    style: AtlasTypography.body(p.textSecondary, size: 13),
                  ),
                ),
              ],
            ),
          )
        else
          for (final sc in due) _scheduleCard(sc, isDue: true),

        const SizedBox(height: 22),
        Text(
          'المراجعات القادمة (${formatNum(upcoming.length)})',
          style: AtlasTypography.sectionHeading(p.textMuted),
        ),
        const SizedBox(height: 8),
        if (upcoming.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'بعد تقييم الفروع، ستظهر مواعيدها المتباعدة هنا.',
              style: AtlasTypography.body(p.textMuted, size: 13),
            ),
          )
        else
          for (var i = 0; i < upcoming.length; i++) ...[
            _upcomingRow(upcoming[i]),
            if (i < upcoming.length - 1) Divider(height: 1, color: p.borderSubtle),
          ],
      ],
    );
  }

  Widget _scheduleCard(FsrsCardState sc, {required bool isDue}) {
    final sw = p.swatch(ThematicColorKey.emeraldEarth);
    return AtlasSurfaceCard(
      palette: p,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      borderRadius: AtlasRadii.md,
      gradient: isDue ? sw.softGradient : null,
      borderColor: sw.stroke.withValues(alpha: 0.55),
      onTap: () => vm.startDueBranchReview(sc),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: sw.stroke.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(Icons.visibility_off_outlined, color: sw.stroke, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sc.titleAr, style: AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  'التكرارات: ${formatNum(sc.reps)} • الثبات: ${formatNum(sc.stability)} يوم',
                  style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500),
                ),
              ],
            ),
          ),
          Text(
            'ابدأ',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: sw.text),
          ),
        ],
      ),
    );
  }

  Widget _upcomingRow(FsrsCardState sc) {
    final days = vm.daysUntilDue(sc);
    return InkWell(
      onTap: () => vm.startDueBranchReview(sc),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(Icons.schedule_rounded, size: 19, color: p.textMuted),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sc.titleAr, style: AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w600)),
                  Text(
                    'التكرارات: ${formatNum(sc.reps)} • الثبات: ${formatNum(sc.stability)} يوم',
                    style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            AtlasPillBadge(
              label: 'بعد ${formatNum(days)} يوم',
              backgroundColor: p.bgElevated,
              textColor: p.textSecondary,
              fontSize: 10.5,
            ),
          ],
        ),
      ),
    );
  }
}
