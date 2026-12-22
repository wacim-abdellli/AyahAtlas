import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/quran_models.dart';
import '../../../domain/use_cases/fsrs_and_recall.dart';
import '../../core/design_system/atlas_components.dart';
import '../../core/design_system/atlas_tokens.dart';
import '../../core/design_system/atlas_typography.dart';
import '../../core/theme.dart';
import '../app_shell/view_models/app_view_model.dart';

const List<String> _kMonthsAr = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

const List<String> _kWeekdaysAr = [
  'الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
];

String _formatFullDateAr(DateTime dt) {
  final wd = _kWeekdaysAr[(dt.weekday - 1).clamp(0, 6)];
  final mo = _kMonthsAr[(dt.month - 1).clamp(0, 11)];
  return '$wd ${formatNum(dt.day)} $mo ${formatNum(dt.year)}';
}

String _formatShortDateAr(DateTime dt) {
  final mo = _kMonthsAr[(dt.month - 1).clamp(0, 11)];
  return '${formatNum(dt.day)} $mo';
}

/// Real, calm Revision (`المراجعة`) screen featuring:
/// - Exact calendar due dates (`اليوم`, `غدًا`, weekday + day + month + year)
/// - Real OS-level background phone notification card (works when app is closed)
/// - 7-day calendar forecast ribbon
/// - Clean grouped queues: Due Now, This Week, Later
class RevisionScreen extends StatelessWidget {
  const RevisionScreen({super.key, required this.vm, required this.p});
  final AppViewModel vm;
  final AtlasPalette p;

  void _showFsrsInfo(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AtlasRadii.lg)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('كيف تعمل المراجعة الذكية؟', style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 17)),
              const SizedBox(height: 10),
              Text(
                'يُجدول التطبيق موعد مراجعة كل فرع قبل نسيانه بقليل بناءً على دقة استرجاعك وتقييمك الصادق. '
                'تعمل تذكيرات الهاتف عبر نظام الجهاز نفسه فتصلك في موعدها الدقيق حتى لو أغلقت التطبيق تمامًا.',
                style: AtlasTypography.body(p.textSecondary, size: 13.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final due = vm.dueBranches;
    final upcoming = vm.upcomingBranches;
    final thisWeek = upcoming.where((c) => vm.daysUntilDue(c) <= 7).toList();
    final later = upcoming.where((c) => vm.daysUntilDue(c) > 7).toList();

    final forecast = List<int>.filled(7, 0);
    for (final c in thisWeek) {
      final d = vm.daysUntilDue(c);
      if (d >= 1 && d <= 7) forecast[d - 1]++;
    }
    final maxForecast = forecast.fold<int>(1, math.max);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      children: [
        // Header with exact today's date
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('المراجعة', style: AtlasTypography.screenTitle(p.textPrimary)),
                  Text(
                    _formatFullDateAr(now),
                    style: AtlasTypography.caption(p.brandAccent, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => _showFsrsInfo(context),
              tooltip: 'كيف تعمل المراجعة؟',
              icon: Icon(Icons.help_outline_rounded, color: p.brandAccent),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // OS-Level Phone Reminder Card (fires even when app is closed!)
        _buildReminderCard(context),
        const SizedBox(height: 14),

        // 7-day calendar forecast ribbon with REAL dates
        Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          decoration: BoxDecoration(
            color: p.bgSurface,
            borderRadius: AtlasRadii.lgBorder,
            border: Border.all(color: p.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('جدول الأيام السبعة القادمة', style: AtlasTypography.sectionHeading(p.textPrimary)),
                  const Spacer(),
                  AtlasPillBadge(
                    label: 'اليوم: ${formatNum(due.length)}',
                    backgroundColor: p.swatch(ThematicColorKey.deepGold).fill,
                    textColor: p.brandPrimary,
                    fontSize: 10.5,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var d = 0; d < 7; d++)
                    Builder(builder: (_) {
                      final dayDate = DateTime(now.year, now.month, now.day).add(Duration(days: d + 1));
                      final cnt = forecast[d];
                      return Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              cnt > 0 ? formatNum(cnt) : '·',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: cnt > 0 ? p.textPrimary : p.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedContainer(
                              duration: AtlasMotion.fast,
                              width: 18,
                              height: cnt > 0 ? (12 + (cnt / maxForecast) * 28) : 6,
                              decoration: BoxDecoration(
                                color: cnt > 0 ? p.brandAccent : p.bgElevated,
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              formatNum(dayDate.day),
                              style: TextStyle(
                                fontSize: 10.5,
                                color: cnt > 0 ? p.textPrimary : p.textMuted,
                                fontWeight: cnt > 0 ? FontWeight.w800 : FontWeight.w600,
                              ),
                            ),
                            Text(
                              _kWeekdaysAr[(dayDate.weekday - 1).clamp(0, 6)].substring(0, 3),
                              style: TextStyle(fontSize: 8.8, color: p.textMuted),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Due Now Section
        Row(
          children: [
            Text(
              'مستحق اليوم (${formatNum(due.length)})',
              style: AtlasTypography.sectionHeading(p.brandPrimary),
            ),
            const Spacer(),
            if (due.isNotEmpty)
              TextButton.icon(
                onPressed: () => vm.startDueBranchReview(due.first),
                icon: const Icon(Icons.play_arrow_rounded, size: 17),
                label: const Text('ابدأ الآن', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (due.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: AtlasRadii.mdBorder,
              border: Border.all(color: p.borderSubtle),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_outline_rounded, color: p.success, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'أنجزت مراجعات اليوم بالكامل. ستصلك إشعارات هاتفك تلقائيًا فور حلول الموعد القادم.',
                    style: AtlasTypography.body(p.textSecondary, size: 13),
                  ),
                ),
              ],
            ),
          )
        else
          for (final entry in _groupBySurah(due))
            _surahDueGroupCard(entry.key, entry.value, now),

        const SizedBox(height: 22),

        // This Week Section
        Text(
          'خلال الأيام القادمة (${formatNum(thisWeek.length)})',
          style: AtlasTypography.sectionHeading(p.textPrimary),
        ),
        const SizedBox(height: 8),
        if (thisWeek.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'لا توجد مراجعات مجدولة خلال الأيام السبعة القادمة.',
              style: AtlasTypography.body(p.textMuted, size: 13),
            ),
          )
        else
          for (final entry in _groupBySurah(thisWeek))
            _surahUpcomingGroupCard(entry.key, entry.value),

        if (later.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'مراجعات لاحقة (${formatNum(later.length)})',
            style: AtlasTypography.sectionHeading(p.textMuted),
          ),
          const SizedBox(height: 8),
          for (final entry in _groupBySurah(later))
            _surahUpcomingGroupCard(entry.key, entry.value),
        ],
      ],
    );
  }

  Widget _buildReminderCard(BuildContext context) {
    final enabled = vm.reviewRemindersEnabled;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: p.bgSurface,
        borderRadius: AtlasRadii.lgBorder,
        border: Border.all(
          color: enabled ? p.brandAccent.withValues(alpha: 0.55) : p.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: (enabled ? p.brandAccent : p.textMuted).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  enabled ? Icons.notifications_active_rounded : Icons.notifications_off_outlined,
                  color: enabled ? p.brandAccent : p.textMuted,
                  size: 19,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'التذكيرات الذكية التلقائية',
                      style: AtlasTypography.body(p.textPrimary, size: 13.5, weight: FontWeight.w800),
                    ),
                    Text(
                      enabled
                          ? 'يختار مَثاني أفضل الأوقات تلقائيًا للمراجعة والتحفيز على طلب العلم'
                          : 'فعّلها لتصلك رسائل العلم الشرعي ومواعيد المراجعة تلقائيًا',
                      style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: enabled,
                activeThumbColor: p.brandPrimary,
                onChanged: (val) async {
                  final ok = await vm.setReviewRemindersEnabled(val);
                  if (!context.mounted) return;
                  if (val && !ok) {
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('يرجى السماح بإشعارات التطبيق من إعدادات الهاتف لتصلك التذكيرات.'),
                        ),
                      );
                  }
                },
              ),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: p.bgElevated.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: p.borderSubtle),
              ),
              child: Row(
                children: [
                  Icon(Icons.wb_twilight_rounded, size: 15, color: p.brandAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'الصباح: تحفيز على طلب العلم • المساء: مراجعة السور المستحقة بهدوء',
                      style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w600)
                          .copyWith(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await vm.sendTestReviewNotification();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(
                      const SnackBar(content: Text('أُرسل إشعار تجريبي إلى هاتفك.')),
                    );
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  side: BorderSide(color: p.borderSubtle),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                ),
                icon: Icon(Icons.send_rounded, size: 15, color: p.brandAccent),
                label: Text(
                  'تجربة التنبيه',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.textSecondary),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Groups review cards by Surah number, preserving earliest-due order
  /// across both Surahs and the parts inside each Surah.
  List<MapEntry<int, List<FsrsCardState>>> _groupBySurah(List<FsrsCardState> items) {
    final map = <int, List<FsrsCardState>>{};
    for (final sc in items) {
      map.putIfAbsent(sc.surahNumber, () => []).add(sc);
    }
    final entries = map.entries.toList();
    for (final e in entries) {
      e.value.sort((a, b) => a.dueAt.compareTo(b.dueAt));
    }
    entries.sort((a, b) {
      final dc = a.value.first.dueAt.compareTo(b.value.first.dueAt);
      return dc != 0 ? dc : a.key.compareTo(b.key);
    });
    return entries;
  }

  /// Strips the redundant `"<Surah Name> • "` prefix when shown inside a Surah group.
  String _partTitleOnly(FsrsCardState sc) {
    final idx = sc.titleAr.indexOf('•');
    if (idx >= 0 && idx + 1 < sc.titleAr.length) {
      return sc.titleAr.substring(idx + 1).trim();
    }
    return sc.titleAr;
  }

  Widget _surahDueGroupCard(int surahNumber, List<FsrsCardState> parts, DateTime now) {
    final sw = p.swatch(ThematicColorKey.emeraldEarth);
    final surahName = vm.surahNameForNumber(surahNumber);
    final todayStart = DateTime(now.year, now.month, now.day);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: p.bgSurface,
        borderRadius: AtlasRadii.lgBorder,
        border: Border.all(color: sw.stroke.withValues(alpha: 0.55), width: 1.15),
        boxShadow: AtlasShadows.soft(p.isDark),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Surah Group Header
          Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
            decoration: BoxDecoration(gradient: sw.softGradient),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sw.stroke.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    formatNum(surahNumber),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: sw.stroke),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        surahName,
                        style: AtlasTypography.cardTitle(p.textPrimary).copyWith(fontSize: 15),
                      ),
                      Text(
                        parts.length == 1
                            ? 'مقطع واحد مستحق اليوم'
                            : '${formatNum(parts.length)} مقاطع مستحقة اليوم',
                        style: AtlasTypography.caption(sw.stroke, weight: FontWeight.w700)
                            .copyWith(fontSize: 10.5),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: p.brandPrimary,
                  ),
                  onPressed: () => vm.openSurahByNumber(surahNumber),
                  child: const Text('فتح السورة', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: p.borderSubtle),
          // Completed / due parts inside this Surah
          for (var i = 0; i < parts.length; i++) ...[
            Builder(builder: (_) {
              final sc = parts[i];
              final isOverdue = sc.dueAt.isBefore(todayStart);
              return InkWell(
                onTap: () => vm.startDueBranchReview(sc),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
                  child: Row(
                    children: [
                      Icon(Icons.subdirectory_arrow_left_rounded, size: 17, color: sw.stroke),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _partTitleOnly(sc),
                              style: AtlasTypography.body(p.textPrimary, size: 13.5, weight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${isOverdue ? 'متأخر منذ' : 'موعده'} ${_formatShortDateAr(sc.dueAt)} • ${formatNum(sc.reps)} مراجعات • ثبات ${formatNum(sc.stability)} يوم',
                              style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w500)
                                  .copyWith(fontSize: 10.8),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () => vm.startDueBranchReview(sc),
                        style: FilledButton.styleFrom(
                          backgroundColor: p.brandPrimary,
                          foregroundColor: p.brandPrimaryText,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        ),
                        child: const Text('مراجعة', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
              );
            }),
            if (i < parts.length - 1) Divider(height: 1, indent: 38, color: p.borderSubtle),
          ],
        ],
      ),
    );
  }

  Widget _surahUpcomingGroupCard(int surahNumber, List<FsrsCardState> parts) {
    final surahName = vm.surahNameForNumber(surahNumber);
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: p.bgSurface,
        borderRadius: AtlasRadii.lgBorder,
        border: Border.all(color: p.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Surah Group Header
          InkWell(
            onTap: () => vm.openSurahByNumber(surahNumber),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              color: p.bgElevated.withValues(alpha: 0.55),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.brandAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      formatNum(surahNumber),
                      style: TextStyle(fontSize: 11.2, fontWeight: FontWeight.w800, color: p.brandAccent),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      surahName,
                      style: AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w800),
                    ),
                  ),
                  AtlasPillBadge(
                    label: parts.length == 1
                        ? 'مقطع واحد'
                        : '${formatNum(parts.length)} مقاطع',
                    backgroundColor: p.bgSurface,
                    textColor: p.textSecondary,
                    fontSize: 10,
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: p.borderSubtle),
          // Parts under this Surah
          for (var i = 0; i < parts.length; i++) ...[
            Builder(builder: (_) {
              final sc = parts[i];
              final days = vm.daysUntilDue(sc);
              final exactDate = _formatFullDateAr(sc.dueAt);
              final badgeLabel = days <= 1 ? 'غدًا' : 'بعد ${formatNum(days)} يوم';
              return InkWell(
                onTap: () => vm.startDueBranchReview(sc),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
                  child: Row(
                    children: [
                      Icon(Icons.event_rounded, size: 17, color: p.brandAccent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _partTitleOnly(sc),
                              style: AtlasTypography.body(p.textPrimary, size: 13.5, weight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              exactDate,
                              style: AtlasTypography.caption(p.textMuted, weight: FontWeight.w500)
                                  .copyWith(fontSize: 10.8),
                            ),
                          ],
                        ),
                      ),
                      AtlasPillBadge(
                        label: badgeLabel,
                        backgroundColor: p.bgElevated,
                        textColor: p.textSecondary,
                        fontSize: 10.2,
                      ),
                    ],
                  ),
                ),
              );
            }),
            if (i < parts.length - 1) Divider(height: 1, indent: 40, color: p.borderSubtle),
          ],
        ],
      ),
    );
  }
}
