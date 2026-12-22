import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

String _formatTimeAr(int hour, int minute) {
  final h = hour.toString().padLeft(2, '0');
  final m = minute.toString().padLeft(2, '0');
  return '$h:$m';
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

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: vm.reminderHour, minute: vm.reminderMinute),
      helpText: 'اختر وقت التذكير اليومي',
      cancelText: 'إلغاء',
      confirmText: 'حفظ',
    );
    if (picked != null) {
      HapticFeedback.selectionClick();
      await vm.setReminderTime(picked.hour, picked.minute);
    }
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
          for (final sc in due) _scheduleCard(sc, now),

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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: AtlasRadii.lgBorder,
              border: Border.all(color: p.borderSubtle),
            ),
            child: Column(
              children: [
                for (var i = 0; i < thisWeek.length; i++) ...[
                  _upcomingRow(thisWeek[i]),
                  if (i < thisWeek.length - 1) Divider(height: 1, color: p.borderSubtle),
                ],
              ],
            ),
          ),

        if (later.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'مراجعات لاحقة (${formatNum(later.length)})',
            style: AtlasTypography.sectionHeading(p.textMuted),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: p.bgSurface,
              borderRadius: AtlasRadii.lgBorder,
              border: Border.all(color: p.borderSubtle),
            ),
            child: Column(
              children: [
                for (var i = 0; i < later.length; i++) ...[
                  _upcomingRow(later[i]),
                  if (i < later.length - 1) Divider(height: 1, color: p.borderSubtle),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildReminderCard(BuildContext context) {
    final enabled = vm.reviewRemindersEnabled;
    final timeStr = _formatTimeAr(vm.reminderHour, vm.reminderMinute);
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
                      'تذكيرات الهاتف التلقائية',
                      style: AtlasTypography.body(p.textPrimary, size: 13.5, weight: FontWeight.w800),
                    ),
                    Text(
                      enabled
                          ? 'مفعّلة يوميًا الساعة $timeStr حتى عند إغلاق التطبيق'
                          : 'أوقف التذكيرات التلقائية مؤقتًا',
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
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickTime(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      side: BorderSide(color: p.borderStrong),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                    ),
                    icon: Icon(Icons.access_time_rounded, size: 16, color: p.brandPrimary),
                    label: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        timeStr,
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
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
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    side: BorderSide(color: p.borderSubtle),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                  ),
                  icon: Icon(Icons.send_rounded, size: 15, color: p.brandAccent),
                  label: Text(
                    'تجربة التنبيه',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _scheduleCard(FsrsCardState sc, DateTime now) {
    final sw = p.swatch(ThematicColorKey.emeraldEarth);
    final isOverdue = sc.dueAt.isBefore(DateTime(now.year, now.month, now.day));
    return AtlasSurfaceCard(
      palette: p,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      borderRadius: AtlasRadii.md,
      gradient: sw.softGradient,
      borderColor: sw.stroke.withValues(alpha: 0.6),
      onTap: () => vm.startDueBranchReview(sc),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: sw.stroke.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(Icons.visibility_off_outlined, color: sw.stroke, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sc.titleAr, style: AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  '${isOverdue ? 'متأخر منذ' : 'موعده'} ${_formatShortDateAr(sc.dueAt)} • ${formatNum(sc.reps)} مراجعات • ثبات ${formatNum(sc.stability)} يوم',
                  style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w600),
                ),
              ],
            ),
          ),
          FilledButton(
            onPressed: () => vm.startDueBranchReview(sc),
            style: FilledButton.styleFrom(
              backgroundColor: p.brandPrimary,
              foregroundColor: p.brandPrimaryText,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
            child: const Text('مراجعة', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Widget _upcomingRow(FsrsCardState sc) {
    final days = vm.daysUntilDue(sc);
    final exactDate = _formatFullDateAr(sc.dueAt);
    final badgeLabel = days <= 1 ? 'غدًا' : 'بعد ${formatNum(days)} يوم';
    return InkWell(
      onTap: () => vm.startDueBranchReview(sc),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(Icons.event_rounded, size: 19, color: p.brandAccent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sc.titleAr, style: AtlasTypography.body(p.textPrimary, size: 14, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    exactDate,
                    style: AtlasTypography.caption(p.textSecondary, weight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            AtlasPillBadge(
              label: badgeLabel,
              backgroundColor: p.bgElevated,
              textColor: p.textSecondary,
              fontSize: 10.5,
            ),
          ],
        ),
      ),
    );
  }
}
