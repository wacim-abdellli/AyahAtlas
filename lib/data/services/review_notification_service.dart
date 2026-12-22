import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/models/quran_models.dart';
import '../../domain/use_cases/fsrs_and_recall.dart';

/// Offline-first OS-level scheduled notification service for Quran revision (`المراجعة`).
/// Uses Android AlarmManager (`zonedSchedule`) + `BOOT_COMPLETED` receiver so learners
/// receive real phone reminders on exact review calendar dates EVEN WHEN THE APP IS
/// COMPLETELY CLOSED or after a device reboot.
class ReviewNotificationService {
  ReviewNotificationService._();
  static final ReviewNotificationService instance = ReviewNotificationService._();

  static const String _channelId = 'ayah_atlas_murajaa';
  static const String _channelName = 'تذكير المراجعة اليومية';
  static const String _channelDesc = 'تنبيهات ذكية لمواعيد مراجعة السور والفروع المحفوظة';
  static const int _dailyReminderId = 1001;
  static const int _dueDateBaseId = 2000;
  static const int _maxScheduledDays = 14;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  bool get _isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> initialize() async {
    if (_initialized || !_isSupportedPlatform) return;
    try {
      tz_data.initializeTimeZones();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
        ),
      );
      _initialized = true;
    } catch (_) {
      // Fail gracefully on unsupported test/headless environments.
    }
  }

  Future<bool> requestPermission() async {
    if (!_isSupportedPlatform) return false;
    await initialize();
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        final granted = await android.requestNotificationsPermission();
        return granted ?? false;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        final granted = await ios.requestPermissions(alert: true, badge: true, sound: true);
        return granted ?? false;
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  Future<void> showTestNotification() async {
    if (!_isSupportedPlatform) return;
    await initialize();
    await _plugin.show(
      id: 9999,
      title: 'أطلس الآيات • تذكير المراجعة',
      body: 'التنبيهات تعمل بنجاح! ستصلك تذكيرات مراجعة حفظك في موعدها حتى عند إغلاق التطبيق.',
      notificationDetails: _details(),
    );
  }

  /// Syncs OS-level alarms with the learner's real FSRS schedule dates.
  Future<void> syncSchedules({
    required List<FsrsCardState> allCards,
    required bool enabled,
    required int hour,
    required int minute,
    required DateTime now,
  }) async {
    if (!_isSupportedPlatform) return;
    await initialize();
    try {
      await _plugin.cancelAll();
      if (!enabled) return;

      final local = tz.local;
      final todayStart = DateTime(now.year, now.month, now.day);

      // Group cards by calendar due date (due today or overdue collapse into today/tomorrow).
      final countsByDate = <DateTime, int>{};
      final titlesByDate = <DateTime, List<String>>{};
      for (final card in allCards) {
        final rawDue = DateTime(card.dueAt.year, card.dueAt.month, card.dueAt.day);
        final key = rawDue.isBefore(todayStart) ? todayStart : rawDue;
        countsByDate[key] = (countsByDate[key] ?? 0) + 1;
        titlesByDate.putIfAbsent(key, () => []).add(card.titleAr);
      }

      var scheduledAny = false;
      final sortedDates = countsByDate.keys.toList()..sort();
      var slot = 0;
      for (final day in sortedDates) {
        if (slot >= _maxScheduledDays) break;
        var fireAt = tz.TZDateTime(local, day.year, day.month, day.day, hour, minute);
        if (!fireAt.isAfter(tz.TZDateTime.now(local))) {
          // If today's reminder time already passed, schedule for tomorrow at chosen time.
          final tomorrow = todayStart.add(const Duration(days: 1));
          if (day.isAtSameMomentAs(todayStart)) {
            fireAt = tz.TZDateTime(
              local,
              tomorrow.year,
              tomorrow.month,
              tomorrow.day,
              hour,
              minute,
            );
          } else {
            continue;
          }
        }
        final count = countsByDate[day]!;
        final sample = titlesByDate[day]!.take(2).join('، ');
        final body = count == 1
            ? 'حان موعد مراجعة: $sample'
            : 'لديك ${formatNum(count)} فروع مستحقة للمراجعة اليوم (منها: $sample)';

        await _plugin.zonedSchedule(
          id: _dueDateBaseId + slot,
          title: 'موعد المراجعة • أطلس الآيات',
          body: body,
          scheduledDate: fireAt,
          notificationDetails: _details(),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
        scheduledAny = true;
        slot++;
      }

      // Always keep a gentle daily fallback alarm if user enabled reminders but has no future dates yet.
      if (!scheduledAny) {
        var nextDaily = tz.TZDateTime(local, now.year, now.month, now.day, hour, minute);
        if (!nextDaily.isAfter(tz.TZDateTime.now(local))) {
          nextDaily = nextDaily.add(const Duration(days: 1));
        }
        await _plugin.zonedSchedule(
          id: _dailyReminderId,
          title: 'ورد المراجعة اليومي • أطلس الآيات',
          body: 'بضع دقائق هادئة لتثبيت حفظك وربط آياته في قلبك.',
          scheduledDate: nextDaily,
          notificationDetails: _details(),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
    } catch (_) {
      // Never crash app startup or rating flow if OS alarm service denies scheduling.
    }
  }

  NotificationDetails _details() => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );
}
