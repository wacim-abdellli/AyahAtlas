import 'package:flutter/material.dart';

import '../../../data/services/recitation_model_service.dart';
import '../../../data/services/tafsir_service.dart';
import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../../core/widgets/icon_style_picker_sheet.dart';
import '../../core/widgets/offline_downloads_sheet.dart';
import '../../core/widgets/quran_motif_icon.dart';
import '../../core/widgets/reciter_picker_sheet.dart';
import '../app_shell/view_models/app_view_model.dart';
import 'sources_licenses_sheet.dart';

/// Grouped, calm editorial Settings screen with live font preview, numeral toggle,
/// compact offline pack manager, and parental privacy gate.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  @override
  Widget build(BuildContext context) {
    final downCount = vm.downloadedSurahCount;
    final downMb = (vm.downloadedTotalBytes / (1024 * 1024)).toStringAsFixed(1);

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
            icon: Icons.style_rounded,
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

        // Group 2: Offline Audio Manager (ALL 114 Surahs)
        _groupLabel('التلاوة بدون إنترنت'),
        _groupBox([
          _rowTile(
            icon: downCount > 0 ? Icons.offline_pin_rounded : Icons.cloud_download_outlined,
            iconColor: downCount > 0 ? p.success : p.brandPrimary,
            title: 'مدير تحميل السور (114 سورة)',
            subtitle: downCount > 0
                ? 'محمّل: ${formatNum(downCount)} من ${formatNum(114)} • ${formatNum(downMb)} م.ب (${vm.activeReciter.nameAr})'
                : 'حمّل أي سورة للاستماع بدون إنترنت (${vm.activeReciter.nameAr})',
            trailing: Text(
              'إدارة',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.brandPrimary),
            ),
            onTap: () => showOfflineDownloadsSheet(context: context, vm: vm, palette: p),
          ),
          Divider(height: 1, indent: 56, color: p.borderSubtle),
          _ReciteModelSettingsRow(p: p),
        ]),
        const SizedBox(height: 20),

        // Group 3: Data & Reset
        _groupLabel('البيانات'),
        _groupBox([
          _rowTile(
            icon: Icons.restart_alt_rounded,
            iconColor: p.error,
            title: 'إعادة ضبط التقدم المحلي',
            subtitle: 'يمسح سجل الحفظ والإشارات ومواعيد المراجعة فقط',
            onTap: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => Directionality(
                  textDirection: TextDirection.rtl,
                  child: AlertDialog(
                    backgroundColor: p.bgSurface,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    title: Text('إعادة ضبط التقدم؟', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
                    content: Text(
                      'سيتم حذف بيانات التقدم المحلي ومواعيد المراجعة والإشارات المرجعية نهائيًا من هذا الجهاز.',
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

        // Group 4: Sources & Licenses (dedicated verifiable sheet)
        _groupLabel('المصادر والتراخيص'),
        _groupBox([
          _rowTile(
            icon: Icons.verified_user_outlined,
            title: 'المصادر والتراخيص الرسمية',
            subtitle: 'تحقّق من مراجع المصحف والخطوط والتلاوات والتفاسير',
            trailing: Text(
              'عرض',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: p.brandPrimary),
            ),
            onTap: () => showSourcesAndLicensesSheet(context: context, p: p),
          ),
        ]),
        const SizedBox(height: 20),

        // Group 5: Origin of the name «مثاني» (exact canonical KFGQPC Hafs 39:23)
        _MathaniOriginCard(p: p),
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
}

/// Illuminated manuscript plaque displaying the exact canonical KFGQPC Hafs
/// text of Az-Zumar 39:23 (CD-01), broken into three balanced rhythmic lines.
class _MathaniOriginCard extends StatelessWidget {
  const _MathaniOriginCard({required this.p});
  final AtlasPalette p;

  static const _line1Prefix =
      '﴿ٱللَّهُ نَزَّلَ أَحۡسَنَ ٱلۡحَدِيثِ كِتَٰبٗا مُّتَشَٰبِهٗا ';
  static const _line1Highlight = 'مَّثَانِيَ';
  static const _line2 =
      'تَقۡشَعِرُّ مِنۡهُ جُلُودُ ٱلَّذِينَ يَخۡشَوۡنَ رَبَّهُمۡ';
  static const _line3 =
      'ثُمَّ تَلِينُ جُلُودُهُمۡ وَقُلُوبُهُمۡ إِلَىٰ ذِكۡرِ ٱللَّهِۚ﴾';

  @override
  Widget build(BuildContext context) {
    final isDark = p.isDark;
    final outerBorder = isDark
        ? p.brandAccent.withValues(alpha: 0.38)
        : p.brandAccent.withValues(alpha: 0.52);
    final innerBorder = isDark
        ? p.brandAccent.withValues(alpha: 0.16)
        : p.brandAccent.withValues(alpha: 0.24);
    final gradientColors = isDark
        ? const [Color(0xFF1E170F), Color(0xFF14100C), Color(0xFF1A140D)]
        : const [Color(0xFFFDF8EC), Color(0xFFF6EBD5), Color(0xFFF0E2C5)];
    final verseColor = isDark ? const Color(0xFFF9F3E6) : const Color(0xFF231A12);
    final labelColor = isDark ? p.brandAccent : const Color(0xFF8C621C);
    final pillBg = isDark
        ? const Color(0xFF261D12).withValues(alpha: 0.85)
        : const Color(0xFFEBDAB8).withValues(alpha: 0.65);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: gradientColors,
        ),
        border: Border.all(color: outerBorder, width: 1.15),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF8E6B32))
                .withValues(alpha: isDark ? 0.38 : 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Soft ambient antique-gold glow behind the verse
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(21),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.05),
                    radius: 0.95,
                    colors: [
                      p.brandAccent.withValues(alpha: isDark ? 0.10 : 0.14),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Inner manuscript hairline frame
          Padding(
            padding: const EdgeInsets.all(5.5),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: innerBorder, width: 0.9),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top ornamental header rule
                  Row(
                    children: [
                      Expanded(child: _ornamentLine(isDark, fadeStart: true)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          'سُمِّي التطبيق تيمنًا بقوله تعالى',
                          style: AtlasTypography.caption(
                            labelColor,
                            weight: FontWeight.w800,
                          ).copyWith(fontSize: 11.5, letterSpacing: 0.1),
                        ),
                      ),
                      Expanded(child: _ornamentLine(isDark, fadeStart: false)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Three balanced rhythmic lines of canonical KFGQPC Hafs 39:23
                  // with «مَّثَانِيَ» subtly illuminated in antique gold.
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontFamily: 'KFGQPCHafs',
                            fontSize: 20.5,
                            height: 1.95,
                            color: verseColor,
                          ),
                          children: [
                            const TextSpan(text: _line1Prefix),
                            TextSpan(
                              text: _line1Highlight,
                              style: TextStyle(
                                color: labelColor,
                                fontSize: 23.0,
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                      ),
                    ),
                  ),
                  for (final line in const [_line2, _line3])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          line,
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: 'KFGQPCHafs',
                            fontSize: 20.5,
                            height: 1.95,
                            color: verseColor,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  // Subtle bottom divider dot
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(width: 36, child: _ornamentLine(isDark, fadeStart: true)),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: labelColor.withValues(alpha: 0.72),
                        ),
                      ),
                      SizedBox(width: 36, child: _ornamentLine(isDark, fadeStart: false)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Reference pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: pillBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: p.brandAccent.withValues(alpha: isDark ? 0.22 : 0.30),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      'سورة الزمر • الآية 23 • حفص عن عاصم',
                      style: AtlasTypography.caption(
                        isDark ? p.textSecondary : const Color(0xFF6B532B),
                        weight: FontWeight.w700,
                      ).copyWith(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ornamentLine(bool isDark, {required bool fadeStart}) {
    final c = p.brandAccent.withValues(alpha: isDark ? 0.45 : 0.55);
    return Container(
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: fadeStart ? [Colors.transparent, c] : [c, Colors.transparent],
        ),
      ),
    );
  }
}

class _ReciteModelSettingsRow extends StatefulWidget {
  const _ReciteModelSettingsRow({required this.p});
  final AtlasPalette p;

  @override
  State<_ReciteModelSettingsRow> createState() => _ReciteModelSettingsRowState();
}

class _ReciteModelSettingsRowState extends State<_ReciteModelSettingsRow> {
  final RecitationModelService _service = RecitationModelService();
  bool _loading = true;
  bool _ready = false;
  bool _downloading = false;
  double _progress = 0.0;

  AtlasPalette get p => widget.p;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final ready = await _service.isDownloaded();
    if (!mounted) return;
    setState(() {
      _ready = ready;
      _loading = false;
    });
  }

  Future<void> _download() async {
    setState(() {
      _downloading = true;
      _progress = 0.0;
    });
    try {
      final res = await _service.downloadModel(
        onProgress: (prog, _, _) {
          if (mounted) setState(() => _progress = prog);
        },
      );
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _ready = res != null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _downloading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّر تحميل نموذج التسميع. تحقّق من الاتصال بالإنترنت.')),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: p.bgSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('حذف نموذج التسميع؟', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
          content: Text(
            'سيتم تحرير 34.4 ميجابايت من مساحة الجهاز. يمكنك إعادة تحميله لاحقًا في أي وقت.',
            style: AtlasTypography.body(p.textSecondary, size: 13),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: TextStyle(color: p.textMuted))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _service.deleteModel();
    await _refresh();
  }

  @override
  void dispose() {
    _service.cancelDownload();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final iconColor = _ready ? p.success : p.brandPrimary;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: p.isDark ? 0.16 : 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(_ready ? Icons.mic_rounded : Icons.mic_none_rounded, size: 18, color: iconColor),
      ),
      title: Text(
        'نموذج التسميع الذكي (34.4 م.ب)',
        style: AtlasTypography.body(p.textPrimary, size: 13.5, weight: FontWeight.w700),
      ),
      subtitle: _downloading
          ? Padding(
              padding: const EdgeInsets.only(top: 6),
              child: ClipRRect(
                borderRadius: AtlasRadii.pillBorder,
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 5,
                  backgroundColor: p.bgElevated,
                  valueColor: AlwaysStoppedAnimation(p.brandAccent),
                ),
              ),
            )
          : Text(
              _loading
                  ? 'جارٍ التحقّق...'
                  : (_ready
                      ? 'محمّل وجاهز بدون إنترنت • لا يغادر صوتك جهازك'
                      : 'غير محمّل • يُحمّل مرّة واحدة للتسميع بدون إنترنت'),
              style: AtlasTypography.caption(p.textMuted),
            ),
      trailing: _downloading
          ? TextButton(
              onPressed: () => _service.cancelDownload(),
              child: const Text('إلغاء', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            )
          : Text(
              _ready ? 'حذف' : 'تحميل',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: _ready ? p.error : p.brandPrimary,
              ),
            ),
      onTap: (_loading || _downloading) ? null : (_ready ? _confirmDelete : _download),
    );
  }
}
