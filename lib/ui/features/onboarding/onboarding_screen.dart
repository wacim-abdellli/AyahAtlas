import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../app_shell/view_models/app_view_model.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: p.bgCanvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AtlasSpacing.lg),
          children: [
            const SizedBox(height: AtlasSpacing.lg),
            Center(
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: p.brandPrimary,
                  borderRadius: AtlasRadii.lgBorder,
                  boxShadow: AtlasShadows.elevated(p.isDark, tint: p.brandPrimary),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'أ',
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: AtlasSpacing.sm),
            Text('أطلس الآيات', textAlign: TextAlign.center, style: AtlasTypography.displayTitle(p.textPrimary)),
            const SizedBox(height: AtlasSpacing.xxs),
            Text(
              'اقرأ السورة كاملة في هيئة شجرة بصرية، واحفظها بالربط والفهم',
              textAlign: TextAlign.center,
              style: AtlasTypography.body(p.textSecondary, size: 14.5),
            ),
            const SizedBox(height: AtlasSpacing.xl),
            Text('اختر الرواية المعتمدة', style: AtlasTypography.sectionHeading(p.textMuted)),
            const SizedBox(height: AtlasSpacing.xs),
            _editionTile(kHafsEditionId, 'حفص عن عاصم', 'العد الكوفي • ٤٦ آية في سورة النازعات • ٤٠ في النبأ'),
            const SizedBox(height: AtlasSpacing.xs),
            _editionTile(kWarshEditionId, 'ورش عن نافع', 'العد المدني الأخير • ٤٥ آية في سورة النازعات • ٤٠ في النبأ'),
            const SizedBox(height: AtlasSpacing.lg),
            Text('مستوى العرض (النص القرآني ثابت للجميع)', style: AtlasTypography.sectionHeading(p.textMuted)),
            const SizedBox(height: AtlasSpacing.xs),
            Wrap(
              spacing: AtlasSpacing.xs,
              runSpacing: AtlasSpacing.xs,
              children: [
                _complexityChip(ComplexityLevel.simple, 'مبسّط (أطفال ومبتدئين)'),
                _complexityChip(ComplexityLevel.standard, 'قياسي'),
                _complexityChip(ComplexityLevel.advanced, 'متقدم (حفّاظ)'),
              ],
            ),
            const SizedBox(height: AtlasSpacing.xl),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.brandPrimary,
                foregroundColor: p.brandPrimaryText,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
              ),
              onPressed: vm.finishOnboarding,
              child: const Text('ابدأ كضيف الآن (بدون حساب)', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _editionTile(String id, String title, String sub) {
    final active = vm.activeEditionId == id;
    final sw = p.swatch(ThematicColorKey.emeraldEarth);
    return AtlasSurfaceCard(
      palette: p,
      borderRadius: AtlasRadii.md,
      color: active ? sw.fill : p.bgSurface,
      borderColor: active ? p.brandPrimary : p.borderSubtle,
      borderWidth: active ? 2 : 1.1,
      padding: const EdgeInsets.all(14),
      onTap: () => vm.setEdition(id),
      child: Row(
        children: [
          Icon(active ? Icons.radio_button_checked : Icons.radio_button_off, color: p.brandPrimary),
          const SizedBox(width: AtlasSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AtlasTypography.cardTitle(p.textPrimary)),
                const SizedBox(height: 2),
                Text(sub, style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _complexityChip(ComplexityLevel lvl, String label) {
    final active = vm.complexity == lvl;
    return ChoiceChip(
      label: Text(label),
      selected: active,
      onSelected: (_) => vm.setComplexity(lvl),
      selectedColor: p.brandPrimary,
      labelStyle: TextStyle(color: active ? p.brandPrimaryText : p.textPrimary, fontWeight: FontWeight.w600),
    );
  }
}
