import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../features/app_shell/view_models/app_view_model.dart';
import 'quran_motif_icon.dart';

/// Live-preview bottom sheet letting users switch between all 4 Quranic ayah
/// icon styles (`نقش نحاسي`, `ثلاثي الأبعاد`, `مخطوطة ملوّنة`, `بدون رموز`)
/// with real-time miniature previews of `mountains`, `nightMoon`, `sunLamp`, and `rainCloud`.
Future<void> showIconStylePickerSheet({
  required BuildContext context,
  required AppViewModel vm,
  required AtlasPalette palette,
}) {
  final previewMotifs = const [
    AyahCueKind.mountains,
    AyahCueKind.nightMoon,
    AyahCueKind.sunLamp,
    AyahCueKind.rainCloud,
  ];

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.lg)),
    ),
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: palette.brandPrimary, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'نمط رموز الآيات',
                    style: AtlasTypography.cardTitle(palette.textPrimary).copyWith(fontSize: 17),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'اختر الشكل الذي يريح عينك أثناء القراءة والحفظ — يتغيّر فورًا في كل السور',
                style: AtlasTypography.caption(palette.textMuted),
              ),
              const SizedBox(height: 14),
              for (final style in AyahIconStyle.values) ...[
                Builder(
                  builder: (_) {
                    final selected = vm.iconStyle == style;
                    return Material(
                      color: selected
                          ? palette.brandPrimary.withValues(alpha: palette.isDark ? 0.22 : 0.08)
                          : palette.bgElevated.withValues(alpha: 0.45),
                      borderRadius: AtlasRadii.mdBorder,
                      child: InkWell(
                        borderRadius: AtlasRadii.mdBorder,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          vm.setIconStyle(style);
                          Navigator.pop(ctx);
                        },
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
                          decoration: BoxDecoration(
                            borderRadius: AtlasRadii.mdBorder,
                            border: Border.all(
                              color: selected ? palette.brandPrimary : palette.borderSubtle,
                              width: selected ? 1.5 : 0.9,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          style.labelAr,
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w800,
                                            color: palette.textPrimary,
                                          ),
                                        ),
                                        if (selected) ...[
                                          const SizedBox(width: 6),
                                          Icon(Icons.check_circle_rounded, size: 17, color: palette.brandPrimary),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      style.subtitleAr,
                                      style: TextStyle(fontSize: 11, color: palette.textSecondary, height: 1.3),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              // Live miniature visual preview of this exact icon style!
                              if (style == AyahIconStyle.off)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: palette.bgSurface,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: palette.borderSubtle),
                                  ),
                                  child: Icon(Icons.visibility_off_outlined, size: 20, color: palette.textMuted),
                                )
                              else
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (final m in previewMotifs)
                                      Padding(
                                        padding: const EdgeInsets.only(right: 3),
                                        child: QuranMotifIcon(
                                          kind: m,
                                          size: 26,
                                          isDark: palette.isDark,
                                          stickerMode: true,
                                          style: style,
                                        ),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
