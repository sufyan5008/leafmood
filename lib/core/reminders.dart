import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/plant.dart';
import 'dates.dart';
import 'voices.dart';

/// Schedules one gentle summary reminder per day (at the user's chosen time)
/// listing the plants that need water. Uses inexact scheduling, so no
/// exact-alarm permission is needed.
class Reminders {
  Reminders._();
  static final Reminders instance = Reminders._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const int _daysAhead = 14;
  static const _channel = AndroidNotificationDetails(
    'watering',
    'Watering reminders',
    channelDescription: 'A daily reminder when your plants need water',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
    icon: 'ic_stat_leaf',
  );

  Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }
      await _plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('ic_stat_leaf')),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Reminders unavailable: $e');
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Asks for the notification permission (Android 13+). Returns true if granted.
  Future<bool> requestPermission() async {
    await init();
    final granted = await _android?.requestNotificationsPermission();
    return granted ?? true;
  }

  Future<bool> permissionGranted() async {
    await init();
    return await _android?.areNotificationsEnabled() ?? false;
  }

  /// Rebuilds all scheduled reminders from scratch.
  Future<void> reschedule({
    required bool enabled,
    required TimeOfDay time,
    required List<Plant> plants,
    bool Function(DateTime day)? isAway,
  }) async {
    await init();
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      if (!enabled) return;
      final now = tz.TZDateTime.now(tz.local);
      for (var d = 0; d < _daysAhead; d++) {
        final day = addDays(DateTime.now(), d);
        final when = tz.TZDateTime(tz.local, day.year, day.month, day.day, time.hour, time.minute);
        if (!when.isAfter(now)) continue;
        if (isAway?.call(day) ?? false) continue; // vacation: paused
        final due = plants.where((p) => p.remind && daysBetween(p.dueDate, day) >= 0).toList();
        if (due.isEmpty) continue;
        await _plugin.zonedSchedule(
          id: d,
          scheduledDate: when,
          title: _title(due),
          body: _body(due, day),
          notificationDetails: const NotificationDetails(android: _channel),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      debugPrint('Could not schedule reminders: $e');
    }
  }

  String _title(List<Plant> due) =>
      due.length == 1 ? due.first.name : '${due.length} plants are thirsty';

  /// Written in the first plant's own voice.
  String _body(List<Plant> due, DateTime day) {
    final voice = reminderLine(due.first, day);
    if (due.length == 1) return voice;
    final others = due.length - 1;
    return '${due.first.name}: "$voice" (+$others more)';
  }
}
