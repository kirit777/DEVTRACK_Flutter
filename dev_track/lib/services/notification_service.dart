import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/features/calendar/domain/entities/calendar_event_entity.dart';

class NotificationService {
  NotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    this.enablePlatformCalls = true,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final bool enablePlatformCalls;
  bool _initialized = false;

  static const String _channelId = 'devtrack_reminders';
  static const String _channelName = 'DevTrack Reminders';
  static const String _channelDescription =
      'Local reminders for upcoming tasks, milestones, and project deadlines';

  Future<void> initialize() async {
    if (_initialized || !enablePlatformCalls) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );
      await _plugin.initialize(initSettings);
      _initialized = true;
    } catch (error) {
      debugPrint('NotificationService initialize skipped: $error');
    }
  }

  Future<bool> requestPermissions() async {
    if (!enablePlatformCalls) return true;
    await initialize();
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        final granted = await androidImpl.requestNotificationsPermission();
        return granted ?? true;
      }

      final iosImpl = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (iosImpl != null) {
        final granted = await iosImpl.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }

      final macImpl = _plugin.resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin>();
      if (macImpl != null) {
        final granted = await macImpl.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
      return true;
    } catch (error) {
      debugPrint('NotificationService permission check skipped: $error');
      return false;
    }
  }

  Future<void> syncDueReminders({
    required bool enabled,
    required List<CalendarEventEntity> events,
  }) async {
    if (!enablePlatformCalls) return;
    await initialize();
    if (!_initialized) return;

    try {
      await _plugin.cancelAll();
      if (!enabled) return;

      final now = DateTime.now();
      final tomorrowEnd = DateTime(now.year, now.month, now.day)
          .add(const Duration(days: 2));

      final dueSoon = events.where((e) {
        if (e.isCompleted || e.kind == CalendarEventKind.developerLog) {
          return false;
        }
        return e.date.isBefore(tomorrowEnd);
      }).take(5).toList();

      if (dueSoon.isEmpty) return;

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
      );

      for (int i = 0; i < dueSoon.length; i++) {
        final item = dueSoon[i];
        await _plugin.show(
          1000 + i,
          '${item.kind.label}: ${item.title}',
          'Project: ${item.projectName}',
          details,
        );
      }
    } catch (error) {
      debugPrint('NotificationService sync skipped: $error');
    }
  }

  Future<void> cancelAll() async {
    if (!enablePlatformCalls || !_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (error) {
      debugPrint('NotificationService cancelAll skipped: $error');
    }
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});
