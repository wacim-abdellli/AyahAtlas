import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/quran_models.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';

/// Dedicated, verifiable Sources & Licenses sheet so learners can inspect
/// and copy every canonical Quran, font, audio, tafsir, and dataset attribution
/// used inside Mathani (مَثاني).
Future<void> showSourcesAndLicensesSheet({
  required BuildContext context,
  required AtlasPalette p,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.xl)),
    ),
    builder: (ctx) => _SourcesAndLicensesSheet(p: p),
  );
}

class _SourcesAndLicensesSheet extends StatelessWidget {
  const _SourcesAndLicensesSheet({required this.p});
  final AtlasPalette p;

  void _copy(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('تم نسخ رابط $label للتحقق'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.86,
          minChildSize: 0.55,
          maxChildSize: 0.94,
          builder: (ctx, scrollController) => Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.borderStrong,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 14, 12),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.brandAccent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.verified_user_outlined, color: p.brandAccent, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'المصادر والتراخيص',
                            style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17.5),
                          ),
                          Text(
                            'جميع المراجع الرسمية للتحقق والمطابقة',
                            style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: Icon(Icons.close_rounded, color: p.textMuted),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: p.borderSubtle),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                  children: [
                    // Privacy & Integrity Assurance Banner
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.swatch(ThematicColorKey.deepGold).fill,
                        borderRadius: AtlasRadii.lgBorder,
                        border: Border.all(
                          color: p.brandAccent.withValues(alpha: p.isDark ? 0.35 : 0.45),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.shield_outlined, color: p.brandAccent, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'التزامنا بالأمانة العلمية: تُحفظ نصوص المصحف والخطوط محليًا دون أي تعديل أو توليد آلي، '
                              'ولا يُستبدل نص رواية برواية أخرى أبدًا. التطبيق خالٍ تمامًا من الإعلانات أو التتبع.',
                              style: AtlasTypography.body(p.textPrimary, size: 12.5, weight: FontWeight.w600)
                                  .copyWith(height: 1.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    _sectionHeader('النصوص والخطوط القرآنية الرسمية'),
                    _sourceCard(
                      ctx,
                      icon: Icons.menu_book_rounded,
                      title: 'مجمع الملك فهد لطباعة المصحف الشريف (KFGQPC)',
                      badge: 'معتمد رسميًا',
                      description:
                          'المصدر الأساسي لجميع النصوص العثمانية والخطوط الرسمية دون أي تعديل:\n'
                          '• حفص عن عاصم (العد الكوفي): 6,236 آية • خط hafs.18.ttf\n'
                          '• ورش عن نافع (العد المدني الثاني): 6,214 آية • خط warsh.10.ttf\n'
                          '• قالون عن نافع (العد المدني الثاني): 6,214 آية • خط qaloon.10.ttf',
                      url: 'https://qurancomplex.gov.sa/',
                      copyLabel: 'مجمع الملك فهد',
                    ),
                    const SizedBox(height: 10),
                    _sourceCard(
                      ctx,
                      icon: Icons.fact_check_outlined,
                      title: 'مشروع تنزيل (Tanzil Project)',
                      badge: 'CC BY 3.0',
                      description:
                          'مرجع تحقق ثانوي ومطابقة إضافية لعدد الآيات ونصوص رواية حفص عن عاصم، مع الحفاظ التام على سلامة الرسم والترقيم.',
                      url: 'https://tanzil.net/',
                      copyLabel: 'مشروع تنزيل',
                    ),
                    const SizedBox(height: 18),

                    _sectionHeader('التلاوات الصوتية وتوقيت الآيات'),
                    _sourceCard(
                      ctx,
                      icon: Icons.headphones_rounded,
                      title: 'MP3Quran — التلاوات ومزامنة الآيات',
                      badge: '73 قارئًا موثقًا',
                      description:
                          'تُبث وتحمّل التلاوات الكاملة للسور ومواعيد بدء ونهاية كل آية (بما في ذلك البسملة) من واجهة MP3Quran الرسمية:\n'
                          '• حفص: 47 قارئًا • ورش: 14 قارئًا • قالون: 12 قارئًا\n'
                          '• لا يوجد أي استبدال صامت بين الروايات عند عدم توفر قارئ.',
                      url: 'https://mp3quran.net/',
                      copyLabel: 'MP3Quran',
                    ),
                    const SizedBox(height: 10),
                    _sourceCard(
                      ctx,
                      icon: Icons.schedule_rounded,
                      title: 'واجهة توقيت الآيات (Ayat Timing API)',
                      badge: 'API v3',
                      description:
                          'تُستخدم لمزامنة رقم الآية مع الصوت لحظيًا وتُحفظ محليًا للعمل بدون إنترنت بعد التحميل.',
                      url: 'https://mp3quran.net/api/v3/ayat_timing',
                      copyLabel: 'واجهة التوقيت',
                    ),
                    const SizedBox(height: 18),

                    _sectionHeader('التفاسير المعتمدة (8 مصادر)'),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.bgElevated.withValues(alpha: p.isDark ? 0.55 : 0.65),
                        borderRadius: AtlasRadii.lgBorder,
                        border: Border.all(color: p.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < TafsirSource.values.length; i++) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(top: 6),
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: p.brandAccent,
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: RichText(
                                    text: TextSpan(
                                      style: AtlasTypography.body(p.textSecondary, size: 12.5)
                                          .copyWith(fontFamily: 'IBMPlexSansArabic'),
                                      children: [
                                        TextSpan(
                                          text: '${TafsirSource.values[i].labelAr}: ',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                        TextSpan(text: TafsirSource.values[i].sourceAr),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (i < TafsirSource.values.length - 1) const SizedBox(height: 7),
                          ],
                          const SizedBox(height: 10),
                          Divider(height: 1, color: p.borderSubtle),
                          const SizedBox(height: 8),
                          Text(
                            'تُحفظ التفاسير محليًا عند فتحها، وتُوائَم آليًا عبر 59 سورة مختلفة العد بين حفص (الكوفي) وورش/قالون (المدني الثاني).',
                            style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500)
                                .copyWith(height: 1.45),
                          ),
                          const SizedBox(height: 8),
                          _urlRow(ctx, 'https://github.com/spa5k/tafsir_api', 'مستودع التفاسير'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    _sectionHeader('المتشابهات اللفظية'),
                    _sourceCard(
                      ctx,
                      icon: Icons.compare_arrows_rounded,
                      title: 'بيانات المتشابهات (Qari Idrees Al Asim)',
                      badge: 'CC0 1.0',
                      description:
                          'مجموعة بيانات المتشابهات اللفظية لرواية حفص عن عاصم (العد الكوفي). '
                          'تُعرض لحفص فقط حتى لا يحدث أي انزياح في أرقام الآيات مع ورش أو قالون.',
                      url: 'https://github.com/Waqar144/Quran_Mutashabihat_Data',
                      copyLabel: 'بيانات المتشابهات',
                    ),
                    const SizedBox(height: 18),

                    _sectionHeader('الخطوط والمكتبات المفتوحة المصدر'),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.bgElevated.withValues(alpha: p.isDark ? 0.55 : 0.65),
                        borderRadius: AtlasRadii.lgBorder,
                        border: Border.all(color: p.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '• خط الواجهة العربية: IBM Plex Sans Arabic (رخصة SIL OFL 1.1).\n'
                            '• جدولة المراجعة المتباعدة: خوارزمية حديثة للتنبؤ بموعد التذكر قبل النسيان محليًا على الجهاز.\n'
                            '• الإشعارات والتخزين المحلي: تعمل بالكامل دون إرسال بياناتك لأي خادم.',
                            style: AtlasTypography.body(p.textSecondary, size: 12.5)
                                .copyWith(height: 1.6),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: p.brandPrimary,
                                side: BorderSide(color: p.borderStrong),
                                padding: const EdgeInsets.symmetric(vertical: 11),
                                shape: RoundedRectangleBorder(borderRadius: AtlasRadii.mdBorder),
                              ),
                              onPressed: () {
                                showLicensePage(
                                  context: ctx,
                                  applicationName: 'مَثاني (Mathani)',
                                  applicationVersion: '0.1.0',
                                  applicationLegalese:
                                      'النصوص والخطوط القرآنية الرسمية من مجمع الملك فهد لطباعة المصحف الشريف (KFGQPC) دون أي تعديل.',
                                );
                              },
                              icon: const Icon(Icons.description_outlined, size: 18),
                              label: const Text(
                                'عرض تراخيص المكتبات البرمجية الكاملة',
                                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) => Padding(
        padding: const EdgeInsets.only(right: 4, bottom: 8),
        child: Text(title, style: AtlasTypography.sectionHeading(p.textMuted)),
      );

  Widget _sourceCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String badge,
    required String description,
    required String url,
    required String copyLabel,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.bgElevated.withValues(alpha: p.isDark ? 0.55 : 0.65),
        borderRadius: AtlasRadii.lgBorder,
        border: Border.all(color: p.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: p.brandPrimary),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: AtlasTypography.body(p.textPrimary, size: 13.5, weight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
            decoration: BoxDecoration(
              color: p.brandAccent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              badge,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: p.brandAccent),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: AtlasTypography.body(p.textSecondary, size: 12.2).copyWith(height: 1.55),
          ),
          const SizedBox(height: 9),
          _urlRow(context, url, copyLabel),
        ],
      ),
    );
  }

  Widget _urlRow(BuildContext context, String url, String copyLabel) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _copy(context, copyLabel, url),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: p.bgSurface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.borderSubtle),
        ),
        child: Row(
          children: [
            Icon(Icons.link_rounded, size: 15, color: p.brandPrimary),
            const SizedBox(width: 7),
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.2,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.copy_rounded, size: 14, color: p.textMuted),
          ],
        ),
      ),
    );
  }
}
