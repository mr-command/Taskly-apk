import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Thin wrapper around flutter_local_notifications that owns the taskly
/// channel, permission prompts and timezone setup. Every call is defensive:
/// reminders are a convenience, never a reason for a task action to fail.
class NotificationService {
  NotificationService();

  static const channelId = 'taskly_reminders';
  static const channelName = 'Task reminders';
  static const channelDescription = 'Gentle nudges for your scheduled tasks';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;

  bool get isReady => _ready;

  Future<void> init({ValueChanged<String?>? onSelect}) async {
    if (kIsWeb) return;

    try {
      tz_data.initializeTimeZones();
      try {
        final timezone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(timezone.identifier));
      } catch (error) {
        debugPrint('Taskly: falling back to default timezone ($error)');
      }

      final darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      await _plugin.initialize(
        settings: InitializationSettings(
          android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: darwinSettings,
          macOS: darwinSettings,
          linux: const LinuxInitializationSettings(
            defaultActionName: 'Open Taskly',
          ),
          windows: const WindowsInitializationSettings(
            appName: 'Taskly',
            appUserModelId: 'com.nexar.taskly',
            guid: '8b9c5be9-0c2b-4f6e-9b57-2f2f3f5c7a41',
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          onSelect?.call(response.payload);
        },
      );

      final android = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        await android.createNotificationChannel(
          const AndroidNotificationChannel(
            channelId,
            channelName,
            description: channelDescription,
            importance: Importance.high,
          ),
        );
        await android.requestNotificationsPermission();
      }

      final ios = _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      await ios?.requestPermissions(alert: true, badge: true, sound: true);

      final macos = _plugin
          .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin>();
      await macos?.requestPermissions(alert: true, badge: true, sound: true);

      _ready = true;
    } catch (error, stack) {
      debugPrint('Taskly: notifications unavailable ($error)\n$stack');
    }
  }

  Future<void> scheduleTaskReminder({
    required int taskId,
    required String title,
    required DateTime when,
  }) async {
    if (kIsWeb || !_ready) return;

    try {
      final scheduled = tz.TZDateTime.from(when, tz.local);
      if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) {
        await cancelTaskReminder(taskId);
        return;
      }

      await _plugin.cancel(id: taskId);
      await _zonedSchedule(
        id: taskId,
        title: title,
        scheduled: scheduled,
        mode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } on Exception catch (error) {
      debugPrint('Taskly: exact reminder failed, retrying inexact ($error)');
      try {
        final scheduled = tz.TZDateTime.from(when, tz.local);
        await _zonedSchedule(
          id: taskId,
          title: title,
          scheduled: scheduled,
          mode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } catch (error) {
        debugPrint('Taskly: could not schedule reminder ($error)');
      }
    }
  }

  Future<void> _zonedSchedule({
    required int id,
    required String title,
    required tz.TZDateTime scheduled,
    required AndroidScheduleMode mode,
  }) {
    return _plugin.zonedSchedule(
      id: id,
      title: title,
      body: 'Your reminder is due. Take a moment and check it off.',
      scheduledDate: scheduled,
      notificationDetails: NotificationDetails(
        android: const AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDescription,
          importance: Importance.max,
          priority: Priority.high,
          color: Color(0xFF6C5CE7),
          styleInformation: BigTextStyleInformation(''),
          ticker: 'Task reminder',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentSound: true,
        ),
        macOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentSound: true,
        ),
        linux: const LinuxNotificationDetails(),
      ),
      androidScheduleMode: mode,
      payload: '$id',
    );
  }

  Future<void> cancelTaskReminder(int taskId) async {
    if (kIsWeb) return;
    try {
      await _plugin.cancel(id: taskId);
    } catch (error) {
      debugPrint('Taskly: could not cancel reminder ($error)');
    }
  }

  Future<void> cancelAllReminders() async {
    if (kIsWeb) return;
    try {
      await _plugin.cancelAll();
      await _plugin.cancelAllPendingNotifications();
    } catch (error) {
      debugPrint('Taskly: could not cancel reminders ($error)');
    }
  }
}

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);
