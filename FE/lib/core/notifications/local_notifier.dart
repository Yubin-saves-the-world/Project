import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

enum NotificationChannel { reminder, rest }

abstract class LocalNotifier {
  Future<bool> requestPermission();
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    NotificationChannel channel = NotificationChannel.reminder,
  });
  Future<void> cancel(int id);
}

class NoopNotifier implements LocalNotifier {
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    NotificationChannel channel = NotificationChannel.reminder,
  }) async {}
  @override
  Future<void> cancel(int id) async {}
}

class PluginNotifier implements LocalNotifier {
  PluginNotifier._(this._plugin);
  final FlutterLocalNotificationsPlugin _plugin;

  static Future<LocalNotifier> create() async {
    try {
      tz_data.initializeTimeZones();
      try {
        final zone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(zone.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Asia/Seoul'));
      }
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      return PluginNotifier._(plugin);
    } catch (e) {
      debugPrint('notifications unavailable: $e');
      return NoopNotifier();
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true) ??
          false;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    }
    return false;
  }

  NotificationDetails _details(NotificationChannel channel) =>
      switch (channel) {
        NotificationChannel.reminder => const NotificationDetails(
          android: AndroidNotificationDetails(
            'movid_reminders',
            '운동 알림',
            channelDescription: '운동하는 날과 연속 기록을 알려 드려요.',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        NotificationChannel.rest => const NotificationDetails(
          android: AndroidNotificationDetails(
            'movid_rest',
            '휴식 타이머',
            channelDescription: '세트 사이 휴식이 끝나면 알려 드려요.',
            importance: Importance.max,
            priority: Priority.max,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      };

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
    NotificationChannel channel = NotificationChannel.reminder,
  }) async {
    if (!at.isAfter(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: _details(channel),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: title,
      body: body,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);
}
