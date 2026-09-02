import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/models.dart';

/// Daily local summons. The player picks the hour; the copy stays Olympian.
class DawnHerald {
  DawnHerald._();

  static final DawnHerald instance = DawnHerald._();

  static const int notificationId = 2718;
  static const String channelId = 'olympus_dawn_bell';

  /// Records whether a bell is actually pending, so [silence] can skip the
  /// plugin entirely when there is nothing to cancel.
  static const String _armedKey = 'olympus::dawn/armed';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> awaken() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final TimezoneInfo info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (error, stack) {
      _log(() => 'Timezone fallback: $error\n$stack');
      tz.setLocalLocation(tz.UTC);
    }

    const AndroidInitializationSettings android = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const DarwinInitializationSettings darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: darwin),
    );
    _ready = true;
  }

  Future<void> bind(AppSettings settings) async {
    await awaken();
    await sync(settings);
  }

  /// Cancels the local dawn bell when the session is routed to the aether
  /// (gray) path, where remote push owns the notification tray.
  ///
  /// Returns without touching the plugin when no bell was scheduled, which is
  /// the whole point: local notifications belong to the sanctum, and this must
  /// not be the call that first spins the plugin up for a WebView session.
  Future<void> silence() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_armedKey) != true) return;
      await awaken();
      await _plugin.cancel(id: notificationId);
      await prefs.setBool(_armedKey, false);
    } catch (error, stack) {
      _log(() => 'Could not silence the dawn bell: $error\n$stack');
    }
  }

  Future<bool> requestPermission() async {
    if (Platform.isIOS) {
      final bool? granted = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return granted ?? false;
    }
    if (Platform.isAndroid) {
      final bool? granted = await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      return granted ?? true;
    }
    return true;
  }

  Future<void> sync(AppSettings settings) async {
    if (!_ready) await awaken();
    await _plugin.cancel(id: notificationId);
    await _setArmed(false);
    if (!settings.dawnReminder) return;

    final tz.TZDateTime when = _nextInstance(settings.dawnMinutes);
    await _plugin.zonedSchedule(
      id: notificationId,
      title: 'A summons from Olympus',
      body: _lineFor(when),
      scheduledDate: when,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'Dawn summons',
          channelDescription: 'Daily reminder to charge the mountain.',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    await _setArmed(true);
  }

  Future<void> _setArmed(bool value) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_armedKey, value);
    } catch (error, stack) {
      _log(() => 'Could not record the dawn bell state: $error\n$stack');
    }
  }

  tz.TZDateTime _nextInstance(int minutesOfDay) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    final int hour = minutesOfDay ~/ 60;
    final int minute = minutesOfDay % 60;
    tz.TZDateTime scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  static String _lineFor(tz.TZDateTime when) {
    const List<String> lines = <String>[
      'Zeus posted today’s trials. One small charge keeps Olympus rising.',
      'The mountain is still in cloud. A single trial would lift it.',
      'Delphi has a card waiting. The oracle will not hold it past sunset.',
      'Your streak is a rope. Tie today’s knot before the day ends.',
      'Nike is counting the week. Five active days earn the laurel.',
      'Even the gods rest, but a short trial still feeds the storm.',
      'Close the week with one more offering. Olympus remembers Sundays too.',
    ];
    return lines[when.weekday - 1];
  }

  static void _log(String Function() build) {
    assert(() { debugPrint(build()); return true; }());
  }
}
