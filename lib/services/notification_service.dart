import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/models.dart';

/// Local reminders only. Nothing is scheduled server-side, so the whole
/// feature keeps working in airplane mode.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const int _morningId = 1001;
  static const int _eveningId = 1002;
  static const int _habitIdBase = 2000;
  static const int _taskIdBase = 5000;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;
  bool _supported = false;

  bool get isSupported => _supported;

  Future<void> init() async {
    if (_ready) return;
    _supported = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    if (!_supported) {
      _ready = true;
      return;
    }

    try {
      tzdata.initializeTimeZones();
      final TimezoneInfo info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (error) {
      debugPrint('Timezone lookup failed, falling back to UTC: $error');
    }

    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );

      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              _channelId,
              'Olympus reminders',
              description: 'Daily trials, habits and planner reminders.',
              importance: Importance.defaultImportance,
            ),
          );
    } catch (error) {
      debugPrint('Notification init failed: $error');
      _supported = false;
    }
    _ready = true;
  }

  static const String _channelId = 'cloudspire_reminders';

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      'Olympus reminders',
      channelDescription: 'Daily trials, habits and planner reminders.',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<bool> requestPermission() async {
    await init();
    if (!_supported) return false;
    try {
      if (Platform.isAndroid) {
        final bool? granted = await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
        return granted ?? false;
      }
      final bool? granted = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return granted ?? false;
    } catch (error) {
      debugPrint('Notification permission request failed: $error');
      return false;
    }
  }

  Future<void> cancelAll() async {
    await init();
    if (!_supported) return;
    try {
      await _plugin.cancelAll();
    } catch (error) {
      debugPrint('Cancelling notifications failed: $error');
    }
  }

  /// Rebuilds the full reminder schedule from the current state.
  Future<void> sync({
    required AppSettings settings,
    required List<Habit> habits,
    required List<PlanTask> tasks,
  }) async {
    await init();
    if (!_supported) return;
    await cancelAll();
    if (!settings.notificationsEnabled) return;

    if (settings.morningReminder) {
      await _daily(
        id: _morningId,
        minutes: settings.morningMinutes,
        title: 'Zeus has set your trials',
        body: 'Today\'s challenges are waiting on Olympus.',
      );
    }
    if (settings.eveningReminder) {
      await _daily(
        id: _eveningId,
        minutes: settings.eveningMinutes,
        title: 'Close the day well',
        body: 'Finish a trial before midnight to keep your streak alive.',
      );
    }

    for (int i = 0; i < habits.length; i++) {
      final Habit habit = habits[i];
      final int? minutes = habit.reminderMinutes;
      if (minutes == null) continue;
      await _daily(
        id: _habitIdBase + i,
        minutes: minutes,
        title: 'Habit: ${habit.title}',
        body: 'A small act, repeated, rebuilds a temple.',
      );
    }

    final DateTime now = DateTime.now();
    int taskIndex = 0;
    for (final PlanTask task in tasks) {
      if (!task.reminder || task.done || task.minutesOfDay == null) continue;
      final List<String> parts = task.date.split('-');
      if (parts.length != 3) continue;
      final DateTime when = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
        task.minutesOfDay! ~/ 60,
        task.minutesOfDay! % 60,
      );
      if (!when.isAfter(now)) continue;
      await _once(
        id: _taskIdBase + taskIndex++,
        when: when,
        title: 'Planner: ${task.title}',
        body: 'Scheduled for now.',
      );
      if (taskIndex > 30) break;
    }
  }

  Future<void> _daily({
    required int id,
    required int minutes,
    required String title,
    required String body,
  }) async {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime when = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      minutes ~/ 60,
      minutes % 60,
    );
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
    await _schedule(
      id: id,
      when: when,
      title: title,
      body: body,
      repeatDaily: true,
    );
  }

  Future<void> _once({
    required int id,
    required DateTime when,
    required String title,
    required String body,
  }) async {
    await _schedule(
      id: id,
      when: tz.TZDateTime.from(when, tz.local),
      title: title,
      body: body,
      repeatDaily: false,
    );
  }

  Future<void> _schedule({
    required int id,
    required tz.TZDateTime when,
    required String title,
    required String body,
    required bool repeatDaily,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: when,
        notificationDetails: _details,
        // Inexact keeps the app free of the SCHEDULE_EXACT_ALARM permission,
        // which reviewers flag when it is not strictly necessary.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: repeatDaily ? DateTimeComponents.time : null,
      );
    } catch (error) {
      debugPrint('Scheduling notification $id failed: $error');
    }
  }
}
