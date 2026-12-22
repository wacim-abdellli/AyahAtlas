import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_visual_cue.dart';

/// Clean Surah Table-of-Contents sheet showing FULL real Arabic section titles,
/// semantic color badge, ayah range, and mastery dot — replacing cramped 1-word chips.
Future<String?> showSurahSectionsSheet({
  required BuildContext context,
  required SurahTreeSpec spec,
  required bool isWarsh,
  required AtlasPalette palette,
  required Map<String, SectionProgress> branchProgress,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.xl)),
    ),
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (ctx, ctrl) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: palette.borderSubtle, borderRadius: AtlasRadii.pillBorder),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'فهرس مقاطع ${spec.nameAr}',
                    style: AtlasTypography.cardTitle(palette.textPrimary).copyWith(fontSize: 17.5),
                  ),
                  Text(
                    '${formatNum(spec.branches.length)} مقاطع موضوعية • اضغط للانتقال المباشر',
                    style: AtlasTypography.caption(palette.textMuted),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: palette.borderSubtle),
            Expanded(
              child: ListView.separated(
                controller: ctrl,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                itemCount: spec.branches.length,
                separatorBuilder: (_, _) => Divider(height: 1, indent: 52, color: palette.borderSubtle),
                itemBuilder: (_, idx) {
                  final b = spec.branches[idx];
                  final sw = palette.swatch(b.category?.colorKey ?? b.colorKey);
                  final r = isWarsh ? b.warshRange : b.hafsRange;
                  final prog = branchProgress[b.branchId];
                  return ListTile(
                    shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                    leading: AyahVisualCue(
                      kind: b.headerCue,
                      color: sw.stroke,
                      backgroundColor: sw.fill,
                      size: 36,
                    ),
                    title: Text(
                      '${formatNum(idx + 1)}. ${b.titleAr}',
                      style: AtlasTypography.body(palette.textPrimary, size: 14.5, weight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      b.hintAr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AtlasTypography.caption(palette.textMuted, weight: FontWeight.w500),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AtlasPillBadge(
                          label: formatRangeAr(r.$1, r.$2),
                          backgroundColor: sw.fill,
                          textColor: sw.text,
                          fontSize: 10.5,
                        ),
                        if (prog != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            '${formatNum((prog.objectiveAccuracyAvg * 100).round())}%',
                            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: sw.stroke),
                          ),
                        ],
                      ],
                    ),
                    onTap: () => Navigator.pop(ctx, b.branchId),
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

/// Interactive Semantic Color & Icon Legend explaining the 8 universal Quranic categories.
Future<void> showColorLegendSheet({
  required BuildContext context,
  required AtlasPalette palette,
}) {
  final descriptions = {
    AyahCategory.nidaCall: 'نداءات مباشرة للمؤمنين والناس وبني آدم وأهل الكتاب والرسل',
    AyahCategory.tawhidCreation: 'آيات الله في الكون: السماء والأرض والجبال والمطر والنبات',
    AyahCategory.paradiseMercy: 'الجنة والنعيم والرحمة والمغفرة وجزاء المتقين',
    AyahCategory.warningHell: 'الإنذار وعذاب النار وعاقبة المكذبين والطغاة',
    AyahCategory.contrastPair: 'مقابلات وموازنات: الجنة ⇄ النار، المؤمن ⇄ الكافر',
    AyahCategory.prophetsStory: 'قصص الأنبياء والمرسلين والأمم السابقة والعبر',
    AyahCategory.legislationEthics: 'الأحكام والعبادات والأخلاق والمعاملات والأسرة',
    AyahCategory.hereafterUnseen: 'أهوال القيامة والبعث والغيب والوحي والأدعية',
  };

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: palette.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.xl)),
    ),
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: palette.borderSubtle, borderRadius: AtlasRadii.pillBorder),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'دليل الألوان والدلالات',
                style: AtlasTypography.cardTitle(palette.textPrimary).copyWith(fontSize: 17.5),
              ),
              const SizedBox(height: 4),
              Text(
                'كل لون ورمز في الخريطة الشجرية يحمل معنى موحّدًا في جميع السور',
                style: AtlasTypography.caption(palette.textMuted),
              ),
              const SizedBox(height: 14),
              for (final cat in AyahCategory.values) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 16,
                        height: 36,
                        decoration: BoxDecoration(
                          color: palette.swatch(cat.colorKey).stroke,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cat.labelAr,
                              style: AtlasTypography.body(palette.textPrimary, size: 13.5, weight: FontWeight.w800),
                            ),
                            Text(
                              descriptions[cat]!,
                              style: AtlasTypography.caption(palette.textSecondary, weight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
