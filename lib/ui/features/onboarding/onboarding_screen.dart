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

/// Handcrafted, warm, Arabic-first Landing & Quick Setup page.
/// Introduces the AyahAtlas method clearly, lets learners preview Light/Dark,
/// choose their verified KFGQPC riwaya + display level, and start immediately
/// as a zero-friction offline guest.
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
                padding: const EdgeInsets.fromLTRB(AtlasSpacing.md, AtlasSpacing.sm, AtlasSpacing.md, AtlasSpacing.lg),
                children: [
                  // Hero brand canvas card
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: p.bgSurface,
                      borderRadius: AtlasRadii.xlBorder,
                      border: Border.all(color: p.brandAccent.withValues(alpha: 0.35), width: 1.2),
                      boxShadow: AtlasShadows.soft(p.isDark),
                    ),
                    child: AtlasGeometricHeaderBg(
                      palette: p,
                      opacity: p.isDark ? 0.05 : 0.065,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                        child: Column(
                          children: [
                            // Quiet top bar: privacy badge + Light/Dark switch
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: p.swatch(ThematicColorKey.deepGold).fill,
                                    borderRadius: AtlasRadii.pillBorder,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.offline_pin_outlined, size: 13, color: p.brandAccent),
                                      const SizedBox(width: 4),
                                      Text(
                                        'دون إنترنت',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: p.swatch(ThematicColorKey.deepGold).text,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                InkWell(
                                  borderRadius: AtlasRadii.pillBorder,
                                  onTap: vm.toggleTheme,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: p.bgElevated,
                                      borderRadius: AtlasRadii.pillBorder,
                                      border: Border.all(color: p.borderSubtle),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          p.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                                          size: 14,
                                          color: p.brandPrimary,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          p.isDark ? 'نهاري' : 'ليلي',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: p.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Builder(builder: (_) {
                              final (logoFill, logoAccent, logoTrunk) =
                                  ayahAtlasLogoColors(isDark: p.isDark);
                              return AyahAtlasEmblem(
                                primaryColor: logoFill,
                                accentColor: logoAccent,
                                trunkColor: logoTrunk,
                                size: 74,
                                showAmbientRing: true,
                              );
                            }),
                            const SizedBox(height: 10),
                            Text(
                              'مَثاني',
                              style: AtlasTypography.displayTitle(p.textPrimary).copyWith(fontSize: 30),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '«كِتَٰبٗا مُّتَشَٰبِهٗا مَّثَانِيَ» — افهم بناء السورة واحفظها بثبات',
                              textAlign: TextAlign.center,
                              style: AtlasTypography.body(p.textSecondary, size: 13.5, weight: FontWeight.w500),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _statPill('${formatNum(114)} سورة'),
                                _statPill('${formatNum(3)} روايات'),
                                _statPill('${formatNum(72)} رمزًا بصريًا'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: AtlasSpacing.md),
                  MiniTreePreview(palette: p),

                  const SizedBox(height: AtlasSpacing.md),
                  // 3 handcrafted feature pillars
                  Row(
                    children: [
                      Expanded(
                        child: _pillarCard(
                          icon: Icons.account_tree_outlined,
                          title: 'خرائط حية',
                          sub: 'عناوين ومحاور ونداءات',
                          colorKey: ThematicColorKey.slateTeal,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _pillarCard(
                          icon: Icons.graphic_eq_rounded,
                          title: '${formatNum(43)} قارئًا',
                          sub: 'تلاوة وتفسير متزامن',
                          colorKey: ThematicColorKey.deepGold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _pillarCard(
                          icon: Icons.auto_awesome_outlined,
                          title: 'مراجعة ذكية',
                          sub: 'مراجعة ذكية واختبارات',
                          colorKey: ThematicColorKey.emeraldEarth,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AtlasSpacing.lg),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Row(
                      children: [
                        Text('اختر الرواية المعتمدة', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 15)),
                        const Spacer(),
                        Text('خط مجمع الملك فهد', style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  const SizedBox(height: AtlasSpacing.xs),
                  _editionTile(
                    kHafsEditionId,
                    'حفص عن عاصم',
                    'العد الكوفي • ${formatNum(6236)} آية',
                    'الكوفي',
                  ),
                  const SizedBox(height: AtlasSpacing.xs),
                  _editionTile(
                    kWarshEditionId,
                    'ورش عن نافع',
                    'العد المدني الأخير • ${formatNum(6214)} آية',
                    'المدني الأخير',
                  ),
                  const SizedBox(height: AtlasSpacing.xs),
                  _editionTile(
                    kQalunEditionId,
                    'قالون عن نافع',
                    'العد المدني الأخير • ${formatNum(6214)} آية',
                    'المدني الأخير',
                  ),

                  const SizedBox(height: AtlasSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Text(
                      'مستوى العرض (النص القرآني ثابت للجميع)',
                      style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 14),
                    ),
                  ),
                  const SizedBox(height: AtlasSpacing.xs),
                  Row(
                    children: [
                      Expanded(child: _complexityCard(ComplexityLevel.simple, 'مبسّط', 'أطفال ومبتدئين')),
                      const SizedBox(width: 8),
                      Expanded(child: _complexityCard(ComplexityLevel.standard, 'قياسي', 'توازن ووضوح')),
                      const SizedBox(width: 8),
                      Expanded(child: _complexityCard(ComplexityLevel.advanced, 'متقدم', 'للحفّاظ')),
                    ],
                  ),
                ],
              ),
            ),
            // Pinned zero-friction Guest CTA
            Container(
              padding: const EdgeInsets.fromLTRB(AtlasSpacing.md, AtlasSpacing.sm, AtlasSpacing.md, AtlasSpacing.md),
              decoration: BoxDecoration(
                color: p.bgSurface,
                border: Border(top: BorderSide(color: p.borderSubtle, width: 0.9)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: p.isDark ? 0.28 : 0.06),
                    blurRadius: 14,
                    offset: const Offset(0, -4),
                  ),
                ],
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
                      'ابدأ رحلة الحفظ الآن',
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'دون حساب • دون إعلانات • دون تتبع',
                    textAlign: TextAlign.center,
                    style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
      decoration: BoxDecoration(
        color: p.bgElevated,
        borderRadius: AtlasRadii.pillBorder,
        border: Border.all(color: p.borderSubtle),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.textSecondary),
      ),
    );
  }

  Widget _pillarCard({
    required IconData icon,
    required String title,
    required String sub,
    required ThematicColorKey colorKey,
  }) {
    final sw = p.swatch(colorKey);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
      decoration: BoxDecoration(
        color: p.bgSurface,
        borderRadius: AtlasRadii.mdBorder,
        border: Border.all(color: p.borderSubtle),
      ),
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: sw.fill,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: sw.stroke),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: p.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w500, color: p.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _editionTile(String id, String title, String sub, String badge) {
    final active = vm.activeEditionId == id;
    final sw = p.swatch(ThematicColorKey.deepGold);
    return AtlasSurfaceCard(
      palette: p,
      borderRadius: AtlasRadii.md,
      gradient: active ? sw.softGradient : null,
      color: active ? null : p.bgSurface,
      borderColor: active ? p.brandPrimary : p.borderSubtle,
      borderWidth: active ? 1.8 : 1.1,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => vm.setEdition(id),
      child: Row(
        children: [
          Icon(
            active ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            color: active ? p.brandPrimary : p.textMuted,
            size: 22,
          ),
          const SizedBox(width: AtlasSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AtlasTypography.cardTitle(p.textPrimary),
                      ),
                    ),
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

  Widget _complexityCard(ComplexityLevel lvl, String title, String sub) {
    final active = vm.complexity == lvl;
    return InkWell(
      borderRadius: AtlasRadii.mdBorder,
      onTap: () => vm.setComplexity(lvl),
      child: AnimatedContainer(
        duration: AtlasMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        decoration: BoxDecoration(
          color: active ? p.brandPrimary : p.bgSurface,
          borderRadius: AtlasRadii.mdBorder,
          border: Border.all(color: active ? p.brandPrimary : p.borderSubtle, width: active ? 1.5 : 1.0),
        ),
        child: Column(
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: active ? p.brandPrimaryText : p.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w500,
                color: active ? p.brandPrimaryText.withValues(alpha: 0.85) : p.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
