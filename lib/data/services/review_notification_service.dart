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
///
/// Includes:
/// - A quiet, low-priority welcome notification on first app entry (no sound/buzz,
///   never forces a system permission dialog).
/// - Per-Surah scheduled reminders featuring the Surah name + a real canonical
///   short Quran verse loaded strictly from `quran_canonical_v3.db` (CD-01).
class ReviewNotificationService {
  ReviewNotificationService._();
  static final ReviewNotificationService instance = ReviewNotificationService._();

  static const String _welcomeChannelId = 'mathani_welcome_low';
  static const String _welcomeChannelName = 'إشعارات الترحيب الهادئة';
  static const String _welcomeChannelDesc = 'رسالة ترحيب هادئة بلا صوت عند أول دخول';
  static const int _welcomeNotificationId = 900;

  static const String _channelId = 'ayah_atlas_murajaa';
  static const String _channelName = 'تذكير المراجعة اليومية';
  static const String _channelDesc = 'تنبيهات ذكية لمواعيد مراجعة السور والفروع المحفوظة';
  static const int _dailyReminderId = 1001;
  static const int _dueDateBaseId = 2000;
  static const int _maxScheduledNotifications = 14;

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

  /// Sends a gentle, silent, low-priority welcome notification once on first app entry.
  /// Does NOT trigger a forced OS permission dialog on Android 13+.
  Future<void> showWelcomeLowNotification({String? motivationalAyah}) async {
    if (!_isSupportedPlatform) return;
    await initialize();
    try {
      final ayahPart = (motivationalAyah != null && motivationalAyah.trim().isNotEmpty)
          ? '«${motivationalAyah.trim()}»\n'
          : '';
      await _plugin.show(
        id: _welcomeNotificationId,
        title: 'مرحبًا بك في مَثاني',
        body: '$ayahPart' 'رحلة هادئة لفهم بناء السور وتثبيت حفظك.',
        notificationDetails: _lowWelcomeDetails(),
      );
    } catch (_) {
      // Ignore silently if the user has not granted notification permission yet.
    }
  }

  Future<void> showTestNotification({String? surahNameAr, String? shortAyah}) async {
    if (!_isSupportedPlatform) return;
    await initialize();
    final title = surahNameAr != null
        ? 'موعد مراجعة $surahNameAr • مَثاني'
        : 'مَثاني • تذكير المراجعة';
    final body = (shortAyah != null && shortAyah.trim().isNotEmpty)
        ? '«${shortAyah.trim()}»\nالتنبيهات تعمل بنجاح! ستصلك تذكيرات مراجعة كل سورة في موعدها.'
        : 'التنبيهات تعمل بنجاح! ستصلك تذكيرات مراجعة حفظك في موعدها حتى عند إغلاق التطبيق.';
    await _plugin.show(
      id: 9999,
      title: title,
      body: body,
      notificationDetails: _details(),
    );
  }

  /// Syncs OS-level per-Surah alarms with the learner's real FSRS schedule dates.
  /// Each due Surah receives its own calm reminder carrying the Surah name and
  /// a real canonical short verse (loaded via [shortAyahLookup] from SQLite).
  Future<void> syncSchedules({
    required List<FsrsCardState> allCards,
    required bool enabled,
    required int hour,
    required int minute,
    required DateTime now,
    String Function(int surahNumber)? surahNameLookup,
    Future<String?> Function(int surahNumber)? shortAyahLookup,
  }) async {
    if (!_isSupportedPlatform) return;
    await initialize();
    try {
      await _plugin.cancelAll();
      if (!enabled) return;

      final local = tz.local;
      final todayStart = DateTime(now.year, now.month, now.day);

      // Group due cards by (calendarDate, surahNumber) so each Surah gets its own reminder.
      final byDaySurah = <(DateTime, int), List<FsrsCardState>>{};
      for (final card in allCards) {
        final rawDue = DateTime(card.dueAt.year, card.dueAt.month, card.dueAt.day);
        final keyDay = rawDue.isBefore(todayStart) ? todayStart : rawDue;
        byDaySurah.putIfAbsent((keyDay, card.surahNumber), () => []).add(card);
      }

      final sortedKeys = byDaySurah.keys.toList()
        ..sort((a, b) {
          final dc = a.$1.compareTo(b.$1);
          return dc != 0 ? dc : a.$2.compareTo(b.$2);
        });

      final perDayOffset = <DateTime, int>{};
      var scheduledAny = false;
      var slot = 0;

      for (final (day, surahNum) in sortedKeys) {
        if (slot >= _maxScheduledNotifications) break;
        final cards = byDaySurah[(day, surahNum)]!;
        final staggerMinutes = (perDayOffset[day] ?? 0) * 15;
        perDayOffset[day] = (perDayOffset[day] ?? 0) + 1;

        var fireAt = tz.TZDateTime(local, day.year, day.month, day.day, hour, minute)
            .add(Duration(minutes: staggerMinutes));
        if (!fireAt.isAfter(tz.TZDateTime.now(local))) {
          if (day.isAtSameMomentAs(todayStart)) {
            final tomorrow = todayStart.add(const Duration(days: 1));
            fireAt = tz.TZDateTime(local, tomorrow.year, tomorrow.month, tomorrow.day, hour, minute)
                .add(Duration(minutes: staggerMinutes));
          } else {
            continue;
          }
        }

        final surahName = surahNameLookup?.call(surahNum) ?? 'سورة ${formatNum(surahNum)}';
        final ayahSnippet = shortAyahLookup != null ? await shortAyahLookup(surahNum) : null;
        final countLabel = cards.length == 1
            ? 'فرع واحد مستحق اليوم (${cards.first.titleAr})'
            : '${formatNum(cards.length)} فروع مستحقة للمراجعة اليوم';
        final body = (ayahSnippet != null && ayahSnippet.trim().isNotEmpty)
            ? '«${ayahSnippet.trim()}»\n$countLabel'
            : '$countLabel — دقائق هادئة لتثبيتها في قلبك.';

        await _plugin.zonedSchedule(
          id: _dueDateBaseId + slot,
          title: 'موعد مراجعة $surahName • مَثاني',
          body: body,
          scheduledDate: fireAt,
          notificationDetails: _details(),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
        scheduledAny = true;
        slot++;
      }

      // Gentle daily fallback reminder if user enabled notifications but has no due dates yet.
      if (!scheduledAny) {
        var nextDaily = tz.TZDateTime(local, now.year, now.month, now.day, hour, minute);
        if (!nextDaily.isAfter(tz.TZDateTime.now(local))) {
          nextDaily = nextDaily.add(const Duration(days: 1));
        }
        await _plugin.zonedSchedule(
          id: _dailyReminderId,
          title: 'ورد المراجعة اليومي • مَثاني',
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

  NotificationDetails _lowWelcomeDetails() => const NotificationDetails(
        android: AndroidNotificationDetails(
          _welcomeChannelId,
          _welcomeChannelName,
          channelDescription: _welcomeChannelDesc,
          importance: Importance.low,
          priority: Priority.low,
          playSound: false,
          enableVibration: false,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: false,
          presentSound: false,
        ),
      );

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
