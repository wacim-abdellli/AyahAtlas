import 'package:flutter/material.dart';

import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/parental_gate_dialog.dart';
import '../app_shell/view_models/app_view_model.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AtlasSpacing.md),
      children: [
        Text('الإعدادات والمصادر', style: AtlasTypography.screenTitle(p.textPrimary)),
        const SizedBox(height: 14),
        _cardTap(
          title: 'الرواية: ${vm.isWarsh ? 'ورش عن نافع (المدني الأخير)' : 'حفص عن عاصم (الكوفي)'}',
          sub: vm.audioResolution.available ? 'تلاوة مطابقة ومعتمدة' : vm.audioResolution.reasonAr,
          icon: Icons.swap_horiz,
          onTap: () => vm.setEdition(vm.isWarsh ? kHafsEditionId : kWarshEditionId),
        ),
        _cardTap(
          title: 'المظهر: ${vm.isDark ? 'داكن (ليلي هادئ)' : 'فاتح (ورق دافئ)'}',
          sub: 'اضغط للتبديل الفوري',
          icon: vm.isDark ? Icons.dark_mode : Icons.light_mode,
          onTap: vm.toggleTheme,
        ),
        _cardTap(
          title: 'بوابة ولي الأمر (حماية الأطفال)',
          sub: vm.parentalUnlocked
              ? 'مفتوحة الآن — اضغط لإعادة القفل'
              : 'مغلقة بسؤال حسابي لحماية الإعدادات والبيانات (COPPA / GDPR-K)',
          icon: vm.parentalUnlocked ? Icons.lock_open : Icons.lock_outline,
          onTap: () async {
            if (vm.parentalUnlocked) {
              vm.toggleParentalLock();
              return;
            }
            final passed = await showParentalGateDialog(context: context, palette: p);
            if (passed) vm.toggleParentalLock();
          },
        ),
        _cardTap(
          title: 'إعادة ضبط التقدم المحلي',
          sub: 'يمسح سجل الحفظ وجدول المراجعة المحلي مع الإبقاء على الرواية والمظهر.',
          icon: Icons.restart_alt_rounded,
          onTap: () async {
            if (!vm.parentalUnlocked) {
              final passed = await showParentalGateDialog(context: context, palette: p);
              if (!passed) return;
              vm.toggleParentalLock();
            }
            if (!context.mounted) return;
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (ctx) => Directionality(
                textDirection: TextDirection.rtl,
                child: AlertDialog(
                  backgroundColor: p.bgSurface,
                  title: Text('إعادة ضبط التقدم؟', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
                  content: Text(
                    'سيتم حذف بيانات التقدم المحلي ومواعيد مراجعة الفروع نهائيًا من هذا الجهاز.',
                    style: AtlasTypography.body(p.textSecondary, size: 13),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text('إلغاء', style: TextStyle(color: p.textMuted)),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.error,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('مسح التقدم'),
                    ),
                  ],
                ),
              ),
            );
            if (confirmed == true) {
              await vm.resetAllProgress();
            }
          },
        ),
        const SizedBox(height: AtlasSpacing.md),
        Text('التحميلات الصوتية (بدون إنترنت)', style: AtlasTypography.sectionHeading(p.textMuted)),
        const SizedBox(height: AtlasSpacing.xs),
        for (final su in vm.surahTrees)
          Builder(
            builder: (context) {
              final res = vm.audioResolutionFor(su.surahNumber);
              final total = vm.isWarsh ? su.warshCount : su.hafsCount;
              final key = res.edition != null ? AppViewModel.packKey(res.edition!.audioEditionId, su.surahNumber) : '';
              final pack = res.edition != null ? vm.audioPacks[key] : null;
              final isDownloading = res.edition != null && vm.downloadingPackKey == key;
              final mb = pack != null ? (pack.bytes / (1024 * 1024)).toStringAsFixed(1) : '0.0';

              return AtlasSurfaceCard(
                palette: p,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                borderRadius: AtlasRadii.md,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          !res.available
                              ? Icons.lock_clock_outlined
                              : (pack?.isComplete == true ? Icons.offline_pin_rounded : Icons.cloud_download_outlined),
                          color: !res.available ? p.warning : p.brandPrimary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${su.nameAr} (${vm.isWarsh ? 'ورش' : 'حفص'})',
                                style: AtlasTypography.body(p.textPrimary, size: 14.5, weight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                !res.available
                                    ? res.reasonAr
                                    : isDownloading
                                        ? 'جارٍ التحميل ${toArabicDigits(vm.downloadDone)}/${toArabicDigits(vm.downloadTotal)}...'
                                        : (pack?.isComplete == true
                                            ? 'محمّل بالكامل (${toArabicDigits(pack!.cachedCount)}/${toArabicDigits(total)} آية • $mb م.ب)'
                                            : '${res.edition!.reciterNameAr} • ${toArabicDigits(pack?.cachedCount ?? 0)}/${toArabicDigits(total)} محفوظ'),
                                style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                        if (res.available && !isDownloading)
                          pack?.isComplete == true
                              ? IconButton(
                                  tooltip: 'حذف الملفات الصوتية',
                                  onPressed: () => vm.deleteSurahAudio(su),
                                  icon: Icon(Icons.delete_outline, color: p.error),
                                )
                              : FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: p.brandPrimary,
                                    foregroundColor: p.brandPrimaryText,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  onPressed: vm.downloadingPackKey == null ? () => vm.downloadSurahAudio(su) : null,
                                  child: const Text('تحميل', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                ),
                        if (isDownloading)
                          TextButton(
                            onPressed: vm.cancelAudioDownload,
                            child: Text('إيقاف', style: TextStyle(fontSize: 12, color: p.error, fontWeight: FontWeight.w700)),
                          ),
                      ],
                    ),
                    if (isDownloading && vm.downloadTotal > 0) ...[
                      const SizedBox(height: AtlasSpacing.xs),
                      ClipRRect(
                        borderRadius: AtlasRadii.pillBorder,
                        child: LinearProgressIndicator(
                          value: vm.downloadDone / vm.downloadTotal,
                          minHeight: 5,
                          backgroundColor: p.bgElevated,
                          valueColor: AlwaysStoppedAnimation<Color>(p.brandPrimary),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        const SizedBox(height: 6),
        AtlasSurfaceCard(
          palette: p,
          color: p.bgElevated,
          borderRadius: AtlasRadii.md,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('المصادر والتراخيص', style: AtlasTypography.body(p.textPrimary, size: 14.5, weight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(
                '• النصوص والخطوط الرسمية: مجمع الملك فهد لطباعة المصحف الشريف (KFGQPC) — دون أي تعديل.\n• التحقق الثانوي لحفص: مشروع تنزيل (CC BY 3.0).\n• خالٍ تمامًا من الإعلانات أو أدوات التتبع.',
                style: AtlasTypography.body(p.textSecondary, size: 12.5),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cardTap({required String title, required String sub, required IconData icon, required VoidCallback onTap}) {
    return AtlasSurfaceCard(
      palette: p,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      borderRadius: AtlasRadii.md,
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: p.brandPrimary),
          const SizedBox(width: AtlasSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AtlasTypography.body(p.textPrimary, size: 14.5, weight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(sub, style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
