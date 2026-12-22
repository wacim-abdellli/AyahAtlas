import 'package:flutter/material.dart';

import '../../../data/services/tafsir_service.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/icon_style_picker_sheet.dart';
import '../../core/widgets/parental_gate_dialog.dart';
import '../../core/widgets/quran_motif_icon.dart';
import '../../core/widgets/reciter_picker_sheet.dart';
import '../app_shell/view_models/app_view_model.dart';

/// Grouped, calm editorial Settings screen with live font preview, numeral toggle,
/// compact offline pack manager, and parental privacy gate.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  Widget build(BuildContext context) {
    final downloadedOrFeatured = <int>{
      78,
      79,
      1,
      vm.activeSurah.surahNumber,
      ...vm.audioPacks.entries
          .where((e) => e.value.cachedCount > 0)
          .map((e) => e.value.surahNumber),
    };
    final packSurahs = vm.surahTrees.where((s) => downloadedOrFeatured.contains(s.surahNumber)).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
      children: [
        Text('المزيد', style: AtlasTypography.screenTitle(p.textPrimary)),
        Text(
          'تخصيص القراءة والرواية والخصوصية',
          style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
        ),
        const SizedBox(height: 20),

        // Group 1: Reading & Mushaf
        _groupLabel('القراءة والمصحف'),
        _groupBox([
          _rowTile(
            icon: Icons.swap_horiz_rounded,
            title: 'الرواية',
            subtitle: '${vm.riwaya.fullLabelAr} (${vm.riwaya.countingSystemAr})',
            trailing: Text(
              'اختيار',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.brandPrimary),
            ),
            onTap: () => _openRiwayaSheet(context),
          ),
          _divider(),
          _rowTile(
            icon: Icons.menu_book_outlined,
            title: 'التفسير الافتراضي',
            subtitle: '${vm.defaultTafsir.labelAr} • ${vm.defaultTafsir.sourceAr}',
            trailing: Text(
              'اختيار',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.brandPrimary),
            ),
            onTap: () => _openTafsirSheet(context),
          ),
          _divider(),
          _rowTile(
            icon: Icons.auto_awesome_rounded,
            title: 'نمط رموز الآيات',
            subtitle: vm.iconStyle.labelAr,
            trailing: vm.iconStyle == AyahIconStyle.off
                ? Text('إيقاف', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.textMuted))
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final m in const [AyahCueKind.mountains, AyahCueKind.nightMoon, AyahCueKind.sunLamp])
                        Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: QuranMotifIcon(
                            kind: m,
                            size: 22,
                            isDark: p.isDark,
                            stickerMode: true,
                            style: vm.iconStyle,
                          ),
                        ),
                    ],
                  ),
            onTap: () => showIconStylePickerSheet(context: context, vm: vm, palette: p),
          ),
          _divider(),
          _rowTile(
            icon: Icons.record_voice_over_outlined,
            title: 'القارئ (${vm.riwaya.shortLabelAr})',
            subtitle: vm.activeReciter.nameAr,
            trailing: Text(
              'تغيير',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.brandPrimary),
            ),
            onTap: () => _openReciterSheet(context),
          ),
          _divider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.pin_outlined, color: p.brandPrimary, size: 21),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('نظام الأرقام', style: AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w700)),
                      Text(
                        'لا يمسّ نص المصحف العثماني',
                        style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                _numChip('123', vm.numeralStyle == NumeralStyle.western, () => vm.setNumeralStyle(NumeralStyle.western)),
                const SizedBox(width: 6),
                _numChip('١٢٣', vm.numeralStyle == NumeralStyle.eastern, () => vm.setNumeralStyle(NumeralStyle.eastern)),
              ],
            ),
          ),
          _divider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.format_size_rounded, color: p.brandPrimary, size: 21),
                    const SizedBox(width: 12),
                    Text('حجم الخط القرآني', style: AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final entry in [(0.86, 'صغير'), (1.0, 'وسط'), (1.16, 'كبير')])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: ChoiceChip(
                            label: Center(child: Text(entry.$2)),
                            selected: (vm.fontScale - entry.$1).abs() < 0.05,
                            selectedColor: p.brandPrimary,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              color: (vm.fontScale - entry.$1).abs() < 0.05 ? p.brandPrimaryText : p.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                            onSelected: (_) => vm.setFontScale(entry.$1),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          _divider(),
          _rowTile(
            icon: vm.isDark ? Icons.nightlight_round : Icons.wb_sunny_outlined,
            title: 'المظهر',
            subtitle: vm.isDark ? 'داكن • ليل الأرز الدافئ' : 'فاتح • رقّ القيروان',
            trailing: Switch(
              value: vm.isDark,
              activeTrackColor: p.brandPrimary,
              onChanged: (_) => vm.toggleTheme(),
            ),
            onTap: vm.toggleTheme,
          ),
        ]),
        const SizedBox(height: 20),

        // Group 2: Offline Audio Packs (compact curated list)
        _groupLabel('التلاوة بدون إنترنت'),
        _groupBox([
          for (var i = 0; i < packSurahs.length; i++) ...[
            _packRow(packSurahs[i]),
            if (i < packSurahs.length - 1) _divider(),
          ],
        ]),
        const SizedBox(height: 20),

        // Group 3: Privacy & Safety
        _groupLabel('الخصوصية والأمان'),
        _groupBox([
          _rowTile(
            icon: vm.parentalUnlocked ? Icons.lock_open_rounded : Icons.shield_outlined,
            title: 'بوابة ولي الأمر',
            subtitle: vm.parentalUnlocked
                ? 'مفتوحة الآن — اضغط لإعادة القفل'
                : 'سؤال حسابي لحماية الإعدادات والبيانات',
            onTap: () async {
              if (vm.parentalUnlocked) {
                vm.toggleParentalLock();
                return;
              }
              final passed = await showParentalGateDialog(context: context, palette: p);
              if (passed) vm.toggleParentalLock();
            },
          ),
          _divider(),
          _rowTile(
            icon: Icons.restart_alt_rounded,
            iconColor: p.error,
            title: 'إعادة ضبط التقدم المحلي',
            subtitle: 'يمسح سجل الحفظ والإشارات ومواعيد المراجعة فقط',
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
                      'سيتم حذف بيانات التقدم المحلي ومواعيد المراجعة والإشارات نهائيًا من هذا الجهاز.',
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
        ]),
        const SizedBox(height: 20),

        // Group 4: Sources & Transparency
        _groupLabel('المصادر والتراخيص'),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.bgElevated.withValues(alpha: 0.65),
            borderRadius: AtlasRadii.lgBorder,
            border: Border.all(color: p.borderSubtle),
          ),
          child: Text(
            '• النصوص والخطوط الرسمية: مجمع الملك فهد لطباعة المصحف الشريف (KFGQPC) — دون أي تعديل.\n'
            '• التحقق الثانوي لحفص: مشروع تنزيل (CC BY 3.0).\n'
            '• خالٍ تمامًا من الإعلانات أو التتبع.',
            style: AtlasTypography.body(p.textSecondary, size: 12.5),
          ),
        ),
      ],
    );
  }

  void _openRiwayaSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.lg)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('اختر الرواية المعتمدة', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
              const SizedBox(height: 10),
              for (final r in QuranRiwaya.values)
                ListTile(
                  shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                  tileColor: vm.riwaya == r ? p.swatch(ThematicColorKey.deepGold).fill : null,
                  leading: Icon(
                    vm.riwaya == r ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: p.brandPrimary,
                  ),
                  title: Text(r.fullLabelAr, style: AtlasTypography.body(p.textPrimary, weight: FontWeight.w700)),
                  subtitle: Text(
                    '${r.countingSystemAr} • ${formatNum(r == QuranRiwaya.hafs ? 6236 : 6214)} آية',
                    style: AtlasTypography.caption(p.textMuted),
                  ),
                  onTap: () {
                    vm.setRiwaya(r);
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openReciterSheet(BuildContext context) {
    showReciterPickerSheet(context: context, vm: vm, palette: p);
  }

  void _openTafsirSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.lg)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.78,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('مصدر التفسير الافتراضي', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
                  const SizedBox(height: 4),
                  Text(
                    'مواءم تلقائيًا عبر جميع الروايات (حفص • ورش • قالون)',
                    style: AtlasTypography.caption(p.textMuted),
                  ),
                  const SizedBox(height: 10),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final s in TafsirSource.values)
                            ListTile(
                              shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                              tileColor: vm.defaultTafsir == s ? p.swatch(ThematicColorKey.deepGold).fill : null,
                              leading: Icon(
                                vm.defaultTafsir == s ? Icons.radio_button_checked : Icons.radio_button_off,
                                color: p.brandPrimary,
                              ),
                              title: Text(s.labelAr, style: AtlasTypography.body(p.textPrimary, weight: FontWeight.w700)),
                              subtitle: Text(s.sourceAr, style: AtlasTypography.caption(p.textMuted)),
                              onTap: () {
                                vm.setDefaultTafsir(s);
                                Navigator.pop(ctx);
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(),
                  TextButton.icon(
                    onPressed: () async {
                      await TafsirService().clearCache();
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    icon: Icon(Icons.cleaning_services_outlined, size: 17, color: p.textMuted),
                    label: Text('مسح ذاكرة التفسير المحلية', style: TextStyle(color: p.textMuted, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _groupLabel(String text) => Padding(
        padding: const EdgeInsets.only(right: 4, bottom: 8),
        child: Text(text, style: AtlasTypography.sectionHeading(p.textMuted)),
      );

  Widget _groupBox(List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: p.bgSurface,
          borderRadius: AtlasRadii.lgBorder,
          border: Border.all(color: p.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      );

  Widget _divider() => Divider(height: 1, indent: 48, color: p.borderSubtle);

  Widget _numChip(String label, bool active, VoidCallback onTap) => InkWell(
        borderRadius: AtlasRadii.smBorder,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: active ? p.brandPrimary : p.bgElevated,
            borderRadius: AtlasRadii.smBorder,
            border: Border.all(color: active ? p.brandPrimary : p.borderSubtle),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: active ? p.brandPrimaryText : p.textSecondary,
            ),
          ),
        ),
      );

  Widget _rowTile({
    required IconData icon,
    Color? iconColor,
    required String title,
    required String subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) =>
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Icon(icon, color: iconColor ?? p.brandPrimary, size: 21),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w700)),
                    Text(subtitle, style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500)),
                  ],
                ),
              ),
              if (trailing != null) trailing else Icon(Icons.chevron_right_rounded, color: p.textMuted, size: 20),
            ],
          ),
        ),
      );

  Widget _packRow(SurahTreeSpec su) {
    final res = vm.audioResolutionFor(su.surahNumber);
    final total = vm.isWarsh ? su.warshCount : su.hafsCount;
    final key = res.edition != null ? AppViewModel.packKey(res.edition!.audioEditionId, su.surahNumber) : '';
    final pack = res.edition != null ? vm.audioPacks[key] : null;
    final isDownloading = res.edition != null && vm.downloadingPackKey == key;
    final mb = pack != null ? (pack.bytes / (1024 * 1024)).toStringAsFixed(1) : '0.0';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                !res.available
                    ? Icons.lock_clock_outlined
                    : (pack?.isComplete == true ? Icons.offline_pin_rounded : Icons.cloud_download_outlined),
                color: !res.available ? p.warning : p.brandPrimary,
                size: 21,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      su.nameAr,
                      style: AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w700),
                    ),
                    Text(
                      !res.available
                          ? res.reasonAr
                          : isDownloading
                              ? 'جارٍ التحميل ${formatNum(vm.downloadDone)}/${formatNum(vm.downloadTotal)}...'
                              : (pack?.isComplete == true
                                  ? 'محمّل بالكامل (${formatNum(mb)} م.ب)'
                                  : '${res.edition!.reciterNameAr} • ${formatNum(pack?.cachedCount ?? 0)}/${formatNum(total)}'),
                      style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              if (res.available && !isDownloading)
                pack?.isComplete == true
                    ? IconButton(
                        tooltip: 'حذف الملفات الصوتية',
                        onPressed: () => vm.deleteSurahAudio(su),
                        icon: Icon(Icons.delete_outline_rounded, color: p.error, size: 20),
                      )
                    : TextButton(
                        onPressed: vm.downloadingPackKey == null ? () => vm.downloadSurahAudio(su) : null,
                        child: Text('تحميل', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.brandPrimary)),
                      ),
              if (isDownloading)
                TextButton(
                  onPressed: vm.cancelAudioDownload,
                  child: Text('إيقاف', style: TextStyle(fontSize: 12, color: p.error, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          if (isDownloading && vm.downloadTotal > 0) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: AtlasRadii.pillBorder,
              child: LinearProgressIndicator(
                value: vm.downloadDone / vm.downloadTotal,
                minHeight: 4,
                backgroundColor: p.bgElevated,
                valueColor: AlwaysStoppedAnimation<Color>(p.brandPrimary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
