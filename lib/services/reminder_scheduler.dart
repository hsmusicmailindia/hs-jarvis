import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

abstract class ReminderScheduler {
  Future<void> initialize(ValueChanged<String?> onTap);

  Future<bool> requestPermission();

  Future<void> scheduleWeekly({
    required List<int> weekdays,
    required int hour,
    required int minute,
    required String title,
    required String body,
    required bool sound,
  });

  Future<void> cancelPracticeReminders();

  Future<void> showTest({
    required String title,
    required String body,
    required bool sound,
  });

  Future<int> pendingCount();
}

class LocalReminderScheduler implements ReminderScheduler {
  LocalReminderScheduler({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _firstReminderId = 3701;
  static const _lastReminderId = 3707;
  static const _testReminderId = 3799;
  static const _soundChannelId = 'hs_music_practice_reminders';
  static const _silentChannelId = 'hs_music_practice_reminders_silent';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  Future<void> initialize(ValueChanged<String?> onTap) async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
    }

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
      iOS: IOSInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
      macOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    try {
      await _plugin.initialize(
        settings: initializationSettings,
        onDidReceiveNotificationResponse: (response) => onTap(response.payload),
      );
    } catch (_) {
      // The in-app notification centre stays available on unsupported targets.
    }
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    try {
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          return await _plugin
                  .resolvePlatformSpecificImplementation<
                    AndroidFlutterLocalNotificationsPlugin
                  >()
                  ?.requestNotificationsPermission() ??
              true;
        case TargetPlatform.iOS:
          return await _plugin
                  .resolvePlatformSpecificImplementation<
                    IOSFlutterLocalNotificationsPlugin
                  >()
                  ?.requestPermissions(alert: true, badge: true, sound: true) ??
              false;
        case TargetPlatform.macOS:
          return await _plugin
                  .resolvePlatformSpecificImplementation<
                    MacOSFlutterLocalNotificationsPlugin
                  >()
                  ?.requestPermissions(alert: true, badge: true, sound: true) ??
              false;
        case TargetPlatform.linux:
        case TargetPlatform.windows:
        case TargetPlatform.fuchsia:
          return false;
      }
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> scheduleWeekly({
    required List<int> weekdays,
    required int hour,
    required int minute,
    required String title,
    required String body,
    required bool sound,
  }) async {
    await cancelPracticeReminders();
    final details = _notificationDetails(sound);
    for (final weekday in weekdays.toSet()) {
      if (weekday < DateTime.monday || weekday > DateTime.sunday) continue;
      await _plugin.zonedSchedule(
        id: _firstReminderId + weekday - 1,
        title: title,
        body: body,
        scheduledDate: _nextWeekday(weekday, hour, minute),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: 'learning_plan',
      );
    }
  }

  @override
  Future<void> cancelPracticeReminders() async {
    for (var id = _firstReminderId; id <= _lastReminderId; id++) {
      await _plugin.cancel(id: id);
    }
  }

  @override
  Future<void> showTest({
    required String title,
    required String body,
    required bool sound,
  }) async {
    await _plugin.show(
      id: _testReminderId,
      title: title,
      body: body,
      notificationDetails: _notificationDetails(sound),
      payload: 'learning_plan',
    );
  }

  @override
  Future<int> pendingCount() async {
    try {
      final requests = await _plugin.pendingNotificationRequests();
      return requests
          .where(
            (request) =>
                request.id >= _firstReminderId && request.id <= _lastReminderId,
          )
          .length;
    } catch (_) {
      return 0;
    }
  }

  NotificationDetails _notificationDetails(bool sound) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        sound ? _soundChannelId : _silentChannelId,
        sound ? 'Practice reminders' : 'Silent practice reminders',
        channelDescription: 'Personal HS MUSIC AI practice reminders',
        icon: 'ic_notification',
        importance: Importance.high,
        priority: Priority.high,
        playSound: sound,
        enableVibration: sound,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: sound,
      ),
      macOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: sound,
      ),
    );
  }

  tz.TZDateTime _nextWeekday(int weekday, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
