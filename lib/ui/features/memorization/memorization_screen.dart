import 'package:flutter/material.dart';

import '../../../data/surah_trees.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../app_shell/view_models/app_view_model.dart';

class MemorizationScreen extends StatelessWidget {
  const MemorizationScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  Widget build(BuildContext context) {
    final items = vm.activeEditionProgressList;
    final retained = items.where((i) => i.status == MasteryStatus.stronglyRetained).length;
    final learning = items
        .where((i) => i.status == MasteryStatus.currentlyLearning || i.status == MasteryStatus.needsRevision)
        .length;
    final avgAcc = items.isEmpty
        ? 0
        : ((items.fold<double>(0, (s, e) => s + e.objectiveAccuracyAvg) / items.length) * 100).round();

    return ListView(
      padding: const EdgeInsets.all(AtlasSpacing.md),
      children: [
        Text('حفظي', style: AtlasTypography.screenTitle(p.textPrimary)),
        const SizedBox(height: 6),
        Text(
          'محفوظ محليًا في SQLite • يفرّق النظام بين التقييم الذاتي والرسوخ بالأداء المتكرر.',
          style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500).copyWith(fontSize: 12.5),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _statPill('راسخ', toArabicDigits(retained), ThematicColorKey.sageGarden),
            const SizedBox(width: AtlasSpacing.xs),
            _statPill('قيد الحفظ', toArabicDigits(learning), ThematicColorKey.amberOchre),
            const SizedBox(width: AtlasSpacing.xs),
            _statPill('الدقة', '${toArabicDigits(avgAcc)}%', ThematicColorKey.emeraldEarth),
          ],
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          AtlasSurfaceCard(
            palette: p,
            padding: const EdgeInsets.all(18),
            borderRadius: AtlasRadii.md,
            child: Text(
              'لم تسجل فروعًا بعد لهذه الرواية. افتح شجرة سورة النبأ أو النازعات وقيّم كل فرع أسفل فقاعاته.',
              style: AtlasTypography.body(p.textMuted),
            ),
          )
        else
          for (final item in items)
            Builder(
              builder: (context) {
                final colorKey = switch (item.status) {
                  MasteryStatus.stronglyRetained => ThematicColorKey.sageGarden,
                  MasteryStatus.recentlyRevised => ThematicColorKey.emeraldEarth,
                  MasteryStatus.memorizedSelfAssessed => ThematicColorKey.slateTeal,
                  MasteryStatus.needsRevision => ThematicColorKey.terracotta,
                  _ => ThematicColorKey.amberOchre,
                };
                final sw = p.swatch(colorKey);
                final surah = vm.surahTrees.firstWhere(
                  (s) => s.surahNumber == item.surahNumber,
                  orElse: () => kSurah78Tree,
                );
                return AtlasSurfaceCard(
                  palette: p,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  borderRadius: AtlasRadii.md,
                  borderColor: sw.stroke.withValues(alpha: 0.45),
                  onTap: () => vm.openSurah(surah, focusBranch: item.branchId),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(item.titleAr, style: AtlasTypography.body(p.textPrimary, size: 14.5, weight: FontWeight.w700)),
                          ),
                          AtlasPillBadge(
                            label: masteryLabelAr(item.status),
                            backgroundColor: sw.fill,
                            textColor: sw.text,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'المحاولات: ${toArabicDigits(item.attempts)} • الدقة الموضوعية: ${toArabicDigits((item.objectiveAccuracyAvg * 100).round())}%',
                        style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500),
                      ),
                    ],
                  ),
                );
              },
            ),
      ],
    );
  }

  Widget _statPill(String label, String value, ThematicColorKey key) {
    final sw = p.swatch(key);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          gradient: sw.softGradient,
          borderRadius: AtlasRadii.smBorder,
          border: Border.all(color: sw.stroke.withValues(alpha: 0.45)),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: sw.text)),
            const SizedBox(height: 2),
            Text(label, style: AtlasTypography.caption(p.textSecondary)),
          ],
        ),
      ),
    );
  }
}
