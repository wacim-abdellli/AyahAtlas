import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../design_system/atlas_tokens.dart';
import '../design_system/atlas_typography.dart';
import '../theme.dart';

/// Clean bottom sheet allowing instant jump to any ayah `1..maxVerse`,
/// plus quick shortcuts to saved reading position, quarters, and Surah bookmarks.
Future<int?> showGoToAyahSheet({
  required BuildContext context,
  required AtlasPalette palette,
  required String surahNameAr,
  required int maxVerse,
  int? savedVerse,
  List<BookmarkEntry> surahBookmarks = const [],
}) {
  final controller = TextEditingController();
  String? errorText;

  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.lg)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        void submit() {
          final raw = controller.text.trim();
          final parsed = int.tryParse(raw);
          if (parsed == null || parsed < 1 || parsed > maxVerse) {
            setState(() {
              errorText = 'أدخل رقم آية صحيح بين ${formatNum(1)} و ${formatNum(maxVerse)}';
            });
            return;
          }
          Navigator.pop(ctx, parsed);
        }

        final quarters = <int>{
          1,
          if (maxVerse >= 12) (maxVerse * 0.25).round().clamp(2, maxVerse - 1),
          if (maxVerse >= 6) (maxVerse * 0.5).round().clamp(2, maxVerse - 1),
          if (maxVerse >= 12) (maxVerse * 0.75).round().clamp(2, maxVerse - 1),
          maxVerse,
        }.toList()
          ..sort();

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.borderSubtle,
                      borderRadius: AtlasRadii.pillBorder,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'انتقال إلى آية • $surahNameAr',
                  style: AtlasTypography.cardTitle(palette.textPrimary).copyWith(fontSize: 16.5),
                ),
                const SizedBox(height: 4),
                Text(
                  'عدد الآيات في هذه الرواية: ${formatNum(maxVerse)}',
                  style: AtlasTypography.caption(palette.textMuted, weight: FontWeight.w500),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                        onSubmitted: (_) => submit(),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: palette.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: '${formatNum(1)} – ${formatNum(maxVerse)}',
                          hintStyle: TextStyle(color: palette.textMuted, fontWeight: FontWeight.w500),
                          errorText: errorText,
                          filled: true,
                          fillColor: palette.bgElevated,
                          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                          border: OutlineInputBorder(
                            borderRadius: AtlasRadii.mdBorder,
                            borderSide: BorderSide(color: palette.borderSubtle),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: AtlasRadii.mdBorder,
                            borderSide: BorderSide(color: palette.borderSubtle),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: AtlasRadii.mdBorder,
                            borderSide: BorderSide(color: palette.brandPrimary, width: 1.6),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.brandPrimary,
                        foregroundColor: palette.brandPrimaryText,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                      ),
                      onPressed: submit,
                      child: const Text('انتقال', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                if (savedVerse != null && savedVerse > 1) ...[
                  const SizedBox(height: 12),
                  ActionChip(
                    avatar: Icon(Icons.history_rounded, size: 17, color: palette.brandPrimary),
                    label: Text(
                      'موضعك الأخير: آية ${formatNum(savedVerse)}',
                      style: TextStyle(color: palette.brandPrimary, fontWeight: FontWeight.w700),
                    ),
                    backgroundColor: palette.swatch(ThematicColorKey.deepGold).fill,
                    side: BorderSide(color: palette.brandAccent.withValues(alpha: 0.5)),
                    onPressed: () => Navigator.pop(ctx, savedVerse),
                  ),
                ],
                if (surahBookmarks.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text('إشارات مرجعية في السورة', style: AtlasTypography.caption(palette.textMuted, weight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final bm in surahBookmarks)
                        ActionChip(
                          avatar: Icon(Icons.bookmark_rounded, size: 15, color: palette.brandAccent),
                          label: Text(
                            bm.labelAr != null && bm.labelAr!.isNotEmpty
                                ? 'آية ${formatNum(bm.verseNumber)} • ${bm.labelAr}'
                                : 'آية ${formatNum(bm.verseNumber)}',
                            style: TextStyle(color: palette.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                          backgroundColor: palette.bgElevated,
                          onPressed: () => Navigator.pop(ctx, bm.verseNumber),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Text('مواضع سريعة', style: AtlasTypography.caption(palette.textMuted, weight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final v in quarters)
                      ActionChip(
                        label: Text(
                          'آية ${formatNum(v)}',
                          style: TextStyle(color: palette.textSecondary, fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                        backgroundColor: palette.bgElevated,
                        side: BorderSide(color: palette.borderSubtle),
                        onPressed: () => Navigator.pop(ctx, v),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
