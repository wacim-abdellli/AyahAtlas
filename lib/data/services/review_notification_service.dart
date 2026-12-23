import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/models/quran_models.dart';
import '../../domain/use_cases/fsrs_and_recall.dart';

/// Offline-first OS-level scheduled notification service for Quran revision (`المراجعة`)
/// and daily sacred-knowledge (`العلم الشرعي`) motivation.
///
/// Mathani selects optimal calm daily windows automatically (no manual time picker):
/// - Morning Ilm & start motivation: `07:15` (fresh mind after Fajr/morning)
/// - Per-Surah due review reminders: `19:30` staggered `15 min` apart (calm post-Maghrib window)
/// - Gentle evening start nudge (when learner hasn't started yet): `20:30`
///
/// Uses Android AlarmManager (`zonedSchedule`) + `BOOT_COMPLETED` receiver so learners
/// receive real phone reminders EVEN WHEN THE APP IS COMPLETELY CLOSED or after a reboot.
/// Per-Surah reminders carry the Surah name + a real canonical short Quran verse loaded
/// strictly from `quran_canonical_v3.db` (CD-01).
class ReviewNotificationService {
  ReviewNotificationService._();
  static final ReviewNotificationService instance = ReviewNotificationService._();

  // Curated optimal quiet windows chosen automatically by Mathani.
  static const int optimalMorningIlmHour = 7;
  static const int optimalMorningIlmMinute = 15;
  static const int optimalReviewHour = 19;
  static const int optimalReviewMinute = 30;
  static const int optimalStartNudgeHour = 20;
  static const int optimalStartNudgeMinute = 30;

  static const String _welcomeChannelId = 'mathani_welcome_low';
  static const String _welcomeChannelName = 'إشعارات الترحيب الهادئة';
  static const String _welcomeChannelDesc = 'رسالة ترحيب هادئة بلا صوت عند أول دخول';
  static const int _welcomeNotificationId = 900;

  static const MethodChannel _mediaSessionChannel =
      MethodChannel('app.ayahatlas.ayah_atlas/media_session');
  static const String mediaActionPrev = 'media_prev';
  static const String mediaActionToggle = 'media_toggle';
  static const String mediaActionNext = 'media_next';
  static const String mediaActionStop = 'media_stop';
  bool _mediaChannelBound = false;

  /// Callback invoked when the user taps Previous / Play-Pause / Next / Close
  /// directly on the OS Control Center, Lock Screen, Notification Shade, or headset.
  void Function(String actionId)? onMediaAction;

  void _bindMediaChannelIfNeeded() {
    if (_mediaChannelBound || !_isSupportedPlatform) return;
    _mediaChannelBound = true;
    _mediaSessionChannel.setMethodCallHandler((call) async {
      if (call.method == 'onMediaAction') {
        final actionId = call.arguments as String?;
        if (actionId != null) {
          onMediaAction?.call(actionId);
        }
      }
    });
  }

  static const String _channelId = 'ayah_atlas_murajaa';
  static const String _channelName = 'تذكيرات المراجعة والعلم اليومي';
  static const String _channelDesc = 'تنبيهات تلقائية في أفضل الأوقات لمراجعة السور والتحفيز على طلب العلم';
  static const int _ilmMorningBaseId = 1100;
  static const int _eveningStartNudgeId = 1200;
  static const int _dueDateBaseId = 2000;
  static const int _maxScheduledNotifications = 14;
  static const int _ilmForecastDays = 7;

  /// Rotating sacred-knowledge (`العلم الشرعي`) and gentle start motivation messages.
  /// Intentionally contains truthful wisdom with zero fabricated verses or unverified attributions.
  static const List<(String, String)> _ilmMotivations = [
    (
      'خيرُ ما تُنفق فيه الأوقات • مَثاني',
      'العلم الشرعي نورٌ للقلب وبصيرةٌ في الطريق؛ ابدأ اليوم ببضع آيات هادئة تُثبّت بها حفظك.',
    ),
    (
      'ابدأ بخطوة صغيرة • مَثاني',
      'القليل الدائم في كتاب الله أبقى في الصدر من الكثير المنقطع؛ افتح خريطة سورة واحدة اليوم.',
    ),
    (
      'فضلُ الفهم والتدبّر • مَثاني',
      'حفظُ الآيات مع فهم بنائها ومعانيها يجمع لك بين بركة العلم الشرعي ورسوخ الذاكرة.',
    ),
    (
      'صباحٌ مع القرآن • مَثاني',
      'اجعل لكتاب الله نصيبًا من أول يومك، فتلاوةٌ متدبِّرة تفتح لك باب الفهم وتطمئن بها نفسك.',
    ),
    (
      'طريقُ العلم ميسّر • مَثاني',
      'كل آية تتعلمها اليوم لبنةٌ تبقى معك بإذن الله؛ خصّص دقائق قليلة للاستماع والتأمل.',
    ),
    (
      'المداومةُ سرُّ الثبات • مَثاني',
      'لا تنتظر وقت الفراغ الطويل لتطلب العلم الشرعي؛ خمس دقائق مركّزة الآن تصنع فرقًا كبيرًا.',
    ),
    (
      'رفقةٌ ترفعك • مَثاني',
      'تعلّم القرآن وعلومه أشرف ما تشتغل به الهمم؛ ابدأ رحلتك أو راجع ما حفظته بطمأنينة.',
    ),
  ];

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
        onDidReceiveNotificationResponse: (resp) {
          final actionId = resp.actionId;
          if (actionId != null && actionId.startsWith('media_')) {
            onMediaAction?.call(actionId);
          }
        },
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
        body: '$ayahPart' 'رحلة هادئة في رحاب العلم الشرعي وفهم بناء السور.',
        notificationDetails: _lowWelcomeDetails(),
      );
    } catch (_) {
      // Ignore silently if the user has not granted notification permission yet.
    }
  }

  Future<void> showTestNotification({
    String? surahNameAr,
    String? shortAyah,
    bool hasStarted = true,
  }) async {
    if (!_isSupportedPlatform) return;
    await initialize();
    final String title;
    final String body;
    if (hasStarted && surahNameAr != null) {
      title = 'موعد مراجعة $surahNameAr • مَثاني';
      body = (shortAyah != null && shortAyah.trim().isNotEmpty)
          ? '«${shortAyah.trim()}»\nالتنبيهات تعمل بنجاح! سيذكّرك مَثاني في أفضل الأوقات تلقائيًا.'
          : 'التنبيهات تعمل بنجاح! سيذكّرك مَثاني بمراجعة كل سورة في أفضل الأوقات تلقائيًا.';
    } else {
      final sample = _ilmMotivations.first;
      title = sample.$1;
      body = '${sample.$2}\n(ستصلك رسائل العلم والتشجيع والمراجعة في أفضل الأوقات تلقائيًا.)';
    }
    await _plugin.show(
      id: 9999,
      title: title,
      body: body,
      notificationDetails: _details(),
    );
  }

  /// Syncs OS-level alarms automatically using Mathani's optimal quiet schedule:
  /// 1. Morning sacred-knowledge & start motivation (`07:15`) for the next 7 days —
  ///    even if the learner hasn't started memorizing yet!
  /// 2. Per-Surah due review reminders (`19:30`, staggered `15 min`) carrying the
  ///    Surah name + a real canonical short verse loaded via [shortAyahLookup].
  /// 3. Gentle evening start nudge (`20:30`) when there are no review cards scheduled yet.
  Future<void> syncSchedules({
    required List<FsrsCardState> allCards,
    required bool enabled,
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
      final nowTz = tz.TZDateTime.now(local);
      final todayStart = DateTime(now.year, now.month, now.day);

      // 1. Morning Ilm (sacred knowledge) & start motivation for the next 7 days.
      for (var d = 0; d < _ilmForecastDays; d++) {
        final day = todayStart.add(Duration(days: d));
        final fireAt = tz.TZDateTime(
          local,
          day.year,
          day.month,
          day.day,
          optimalMorningIlmHour,
          optimalMorningIlmMinute,
        );
        if (!fireAt.isAfter(nowTz)) continue;
        final msg = _ilmMotivations[(day.day + d) % _ilmMotivations.length];
        await _plugin.zonedSchedule(
          id: _ilmMorningBaseId + d,
          title: msg.$1,
          body: msg.$2,
          scheduledDate: fireAt,
          notificationDetails: _details(),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }

      // 2. Group due cards by (calendarDate, surahNumber) for evening review window.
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
      var scheduledAnyReview = false;
      var slot = 0;

      for (final (day, surahNum) in sortedKeys) {
        if (slot >= _maxScheduledNotifications) break;
        final cards = byDaySurah[(day, surahNum)]!;
        final staggerMinutes = (perDayOffset[day] ?? 0) * 15;
        perDayOffset[day] = (perDayOffset[day] ?? 0) + 1;

        var fireAt = tz.TZDateTime(
          local,
          day.year,
          day.month,
          day.day,
          optimalReviewHour,
          optimalReviewMinute,
        ).add(Duration(minutes: staggerMinutes));

        if (!fireAt.isAfter(nowTz)) {
          if (day.isAtSameMomentAs(todayStart)) {
            final tomorrow = todayStart.add(const Duration(days: 1));
            fireAt = tz.TZDateTime(
              local,
              tomorrow.year,
              tomorrow.month,
              tomorrow.day,
              optimalReviewHour,
              optimalReviewMinute,
            ).add(Duration(minutes: staggerMinutes));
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
        scheduledAnyReview = true;
        slot++;
      }

      // 3. Gentle daily evening nudge when learner hasn't started memorizing yet
      // or has no due review alarms scheduled.
      if (!scheduledAnyReview) {
        var nextEvening = tz.TZDateTime(
          local,
          now.year,
          now.month,
          now.day,
          optimalStartNudgeHour,
          optimalStartNudgeMinute,
        );
        if (!nextEvening.isAfter(nowTz)) {
          nextEvening = nextEvening.add(const Duration(days: 1));
        }
        await _plugin.zonedSchedule(
          id: _eveningStartNudgeId,
          title: 'لحظة هدوء مع كتاب الله • مَثاني',
          body: 'لم تبدأ وردك بعد؟ اختر سورة قصيرة اليوم؛ فخطوة صغيرة في طلب العلم الشرعي تفتح لك بركة كبيرة.',
          scheduledDate: nextEvening,
          notificationDetails: _details(),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
    } catch (_) {
      // Never crash app startup or rating flow if OS alarm service denies scheduling.
    }
  }

  /// Shows or updates the REAL native Android `MediaSessionCompat` player card
  /// across the Control Center (replacing "Not Playing"), Lock Screen, and
  /// Notification Shade with Prev / Play-Pause / Next / Close controls.
  Future<void> showMediaNotification({
    required String surahNameAr,
    required int verseNumber,
    required String reciterNameAr,
    required bool isPaused,
    String riwayaLabel = '',
    int positionMs = 0,
    int durationMs = 0,
  }) async {
    if (!_isSupportedPlatform) return;
    _bindMediaChannelIfNeeded();
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _mediaSessionChannel.invokeMethod('update', {
          'title': '$surahNameAr • آية ${formatNum(verseNumber)}',
          'subtitle': '$reciterNameAr • مَثاني',
          'riwaya': riwayaLabel,
          'isPaused': isPaused,
          'positionMs': positionMs,
          'durationMs': durationMs,
        });
      } catch (_) {
        // Fail gracefully in headless/test environments.
      }
    }
  }

  Future<void> cancelMediaNotification() async {
    if (!_isSupportedPlatform) return;
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _mediaSessionChannel.invokeMethod('stop');
      } catch (_) {}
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
