import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_service.dart';

/// Shows reminders as Android notifications with `flutter_local_notifications`.
///
/// Every call is wrapped in try/catch: notifications are helpful, but a
/// problem with them must never stop UniTask from opening or working.
class NotificationService implements ReminderService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;

  /// The plugin needs a number as the notification id, the app uses text ids.
  /// The mask keeps the number positive.
  static int notificationId(String taskId) => taskId.hashCode & 0x7fffffff;

  @override
  Future<void> initialize() async {
    try {
      tz.initializeTimeZones();
      await _configureLocalTimeZone();

      // Flutter creates this launcher icon by default, so it always exists.
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(const InitializationSettings(android: android));
      _ready = true;
    } catch (error, stackTrace) {
      _ready = false;
      debugPrint('Notification initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _configureLocalTimeZone() async {
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
      return;
    } catch (error) {
      debugPrint('Timezone detection failed: $error');
    }
    // Fallback: pick any zone whose current offset equals the phone's offset,
    // so reminders do not drift by several hours.
    final offset = DateTime.now().timeZoneOffset;
    for (final location in tz.timeZoneDatabase.locations.values) {
      if (tz.TZDateTime.now(location).timeZoneOffset == offset) {
        tz.setLocalLocation(location);
        return;
      }
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_ready || !Platform.isAndroid) return true;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? true;
    } catch (error) {
      debugPrint('Notification permission request failed: $error');
      return true;
    }
  }

  @override
  Future<void> schedule({
    required String id,
    required String title,
    required String body,
    required DateTime fireAt,
  }) async {
    if (!_ready) return;
    const androidDetails = AndroidNotificationDetails(
      'task_deadlines',
      'Task deadlines',
      channelDescription: 'Reminders before task deadlines',
      importance: Importance.high,
      priority: Priority.high,
    );
    try {
      await _plugin.zonedSchedule(
        notificationId(id),
        title,
        body,
        tz.TZDateTime.from(fireAt, tz.local),
        const NotificationDetails(android: androidDetails),
        // "Inexact" may fire a few minutes late but needs no special
        // permission, which is right for a study reminder.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (error) {
      debugPrint('Could not schedule the reminder for $id: $error');
    }
  }

  @override
  Future<void> cancel(String id) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(notificationId(id));
    } catch (error) {
      debugPrint('Could not cancel the reminder for $id: $error');
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (error) {
      debugPrint('Could not cancel reminders: $error');
    }
  }
}
