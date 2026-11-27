import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Handles local OS reminder scheduling (Android + Windows fallback) safely.
class LocalNotificationService {
  LocalNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> initialize({
    DidReceiveNotificationResponseCallback? onNotificationTap,
  }) async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const windowsSettings = WindowsInitializationSettings(
        appName: 'CampusLife',
        appUserModelId: 'ir.sharif.mp.campuslife',
        guid: 'b81b2df8-6cfb-40ae-8d32-18f053c01949',
      );
      const settings = InitializationSettings(
        android: androidSettings,
        windows: windowsSettings,
      );
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: onNotificationTap,
      );

      if (defaultTargetPlatform == TargetPlatform.android) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
      }
      _initialized = true;
    } catch (_) {
      // Safe fallback in headless tests or unsupported runtimes
      _initialized = false;
    }
  }

  Future<void> scheduleReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    String? payload,
  }) async {
    if (!_initialized || kIsWeb) return;
    final now = DateTime.now();
    if (!scheduledAt.isAfter(now)) return;
    try {
      final tzDate = tz.TZDateTime.from(scheduledAt, tz.local);
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'campus_life_reminders',
          'Academic Reminders',
          channelDescription:
              'Notifications for assignments, exams, project milestones, and campus events',
          importance: Importance.high,
          priority: Priority.high,
        ),
        windows: WindowsNotificationDetails(),
      );
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: tzDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
        payload: payload,
      );
    } catch (_) {}
  }

  Future<void> cancelReminder(int id) async {
    if (!_initialized || kIsWeb) return;
    try {
      await _plugin.cancel(id: id);
    } catch (_) {}
  }

  Future<void> showInstant({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_initialized || kIsWeb) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'campus_life_reminders',
          'Academic Reminders',
          channelDescription:
              'Notifications for assignments, exams, project milestones, and campus events',
          importance: Importance.high,
          priority: Priority.high,
        ),
        windows: WindowsNotificationDetails(),
      );
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (_) {}
  }
}
