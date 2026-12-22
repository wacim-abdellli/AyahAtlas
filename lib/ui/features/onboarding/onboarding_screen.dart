import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/ayah_atlas_emblem.dart';
import '../../core/widgets/mini_tree_preview.dart';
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
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AtlasSpacing.lg, AtlasSpacing.md, AtlasSpacing.lg, AtlasSpacing.md),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AyahAtlasEmblem(
                        primaryColor: p.brandPrimary,
                        accentColor: p.brandAccent,
                        size: 52,
                      ),
                      const SizedBox(width: AtlasSpacing.sm),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('أطلس الآيات', style: AtlasTypography.displayTitle(p.textPrimary).copyWith(fontSize: 24)),
                          Text(
                            'احفظ السورة كشجرة بصرية حيّة',
                            style: AtlasTypography.caption(p.brandPrimary, weight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AtlasSpacing.md),
                  MiniTreePreview(palette: p),
                  const SizedBox(height: AtlasSpacing.lg),
                  Text('اختر الرواية المعتمدة', style: AtlasTypography.sectionHeading(p.textMuted)),
                  const SizedBox(height: AtlasSpacing.xs),
                  _editionTile(
                    kHafsEditionId,
                    'حفص عن عاصم',
                    'العد الكوفي • ${formatNum(46)} آية في النازعات • ${formatNum(40)} في النبأ',
                    'الكوفي',
                  ),
                  const SizedBox(height: AtlasSpacing.xs),
                  _editionTile(
                    kWarshEditionId,
                    'ورش عن نافع',
                    'العد المدني الأخير • ${formatNum(45)} آية في النازعات • ${formatNum(40)} في النبأ',
                    'المدني الأخير',
                  ),
                  const SizedBox(height: AtlasSpacing.xs),
                  _editionTile(
                    kQalunEditionId,
                    'قالون عن نافع',
                    'العد المدني الأخير • ${formatNum(45)} آية في النازعات • ${formatNum(40)} في النبأ',
                    'المدني الأخير',
                  ),
                  const SizedBox(height: AtlasSpacing.md),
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
                ],
              ),
            ),
            // Pinned zero-friction Guest CTA above safe-area bottom (no empty bottom void!)
            Container(
              padding: const EdgeInsets.fromLTRB(AtlasSpacing.lg, AtlasSpacing.sm, AtlasSpacing.lg, AtlasSpacing.md),
              decoration: BoxDecoration(
                color: p.bgSurface,
                border: Border(top: BorderSide(color: p.borderSubtle, width: 0.9)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: p.brandPrimary,
                      foregroundColor: p.brandPrimaryText,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                    ),
                    onPressed: vm.finishOnboarding,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 19),
                    label: const Text(
                      'ابدأ كضيف الآن (بدون حساب)',
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'خالٍ من الإعلانات والتتبع • يعمل دون إنترنت',
                    textAlign: TextAlign.center,
                    style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _editionTile(String id, String title, String sub, String badge) {
    final active = vm.activeEditionId == id;
    final sw = p.swatch(ThematicColorKey.slateTeal);
    return AtlasSurfaceCard(
      palette: p,
      borderRadius: AtlasRadii.md,
      gradient: active ? sw.softGradient : null,
      color: active ? null : p.bgSurface,
      borderColor: active ? p.brandPrimary : p.borderSubtle,
      borderWidth: active ? 1.9 : 1.1,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => vm.setEdition(id),
      child: Row(
        children: [
          Icon(active ? Icons.radio_button_checked : Icons.radio_button_off, color: p.brandPrimary),
          const SizedBox(width: AtlasSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(title, style: AtlasTypography.cardTitle(p.textPrimary)),
                    const SizedBox(width: 6),
                    AtlasPillBadge(
                      label: badge,
                      backgroundColor: active ? p.brandPrimary.withValues(alpha: 0.14) : p.bgElevated,
                      textColor: active ? p.brandPrimary : p.textMuted,
                      fontSize: 9.5,
                    ),
                  ],
                ),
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
