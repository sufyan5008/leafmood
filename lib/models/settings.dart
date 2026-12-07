import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../core/seasons.dart';

class AppSettings {
  const AppSettings({
    this.remindersOn = false,
    this.reminderHour = 9,
    this.reminderMinute = 0,
    this.themeMode = ThemeMode.system,
    this.hemisphere = Hemisphere.off,
    this.awayFrom,
    this.awayTo,
  });

  final bool remindersOn;
  final int reminderHour;
  final int reminderMinute;
  final ThemeMode themeMode;
  final Hemisphere hemisphere;

  /// Vacation: reminders pause on these days (inclusive).
  final DateTime? awayFrom;
  final DateTime? awayTo;

  TimeOfDay get reminderTime => TimeOfDay(hour: reminderHour, minute: reminderMinute);

  bool get hasVacation => awayFrom != null && awayTo != null && daysBetween(DateTime.now(), awayTo!) >= 0;

  bool isAway(DateTime day) =>
      awayFrom != null && awayTo != null && daysBetween(awayFrom!, day) >= 0 && daysBetween(day, awayTo!) >= 0;

  AppSettings copyWith({
    bool? remindersOn,
    TimeOfDay? reminderTime,
    ThemeMode? themeMode,
    Hemisphere? hemisphere,
    DateTime? awayFrom,
    DateTime? awayTo,
    bool clearAway = false,
  }) =>
      AppSettings(
        remindersOn: remindersOn ?? this.remindersOn,
        reminderHour: reminderTime?.hour ?? reminderHour,
        reminderMinute: reminderTime?.minute ?? reminderMinute,
        themeMode: themeMode ?? this.themeMode,
        hemisphere: hemisphere ?? this.hemisphere,
        awayFrom: clearAway ? null : (awayFrom ?? this.awayFrom),
        awayTo: clearAway ? null : (awayTo ?? this.awayTo),
      );

  Map<String, dynamic> toJson() => {
        'remindersOn': remindersOn,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'themeMode': themeMode.name,
        'hemisphere': hemisphere.name,
        'awayFrom': awayFrom?.toIso8601String(),
        'awayTo': awayTo?.toIso8601String(),
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        remindersOn: j['remindersOn'] as bool? ?? false,
        reminderHour: (j['reminderHour'] as num?)?.toInt() ?? 9,
        reminderMinute: (j['reminderMinute'] as num?)?.toInt() ?? 0,
        themeMode: ThemeMode.values.firstWhere((m) => m.name == j['themeMode'], orElse: () => ThemeMode.system),
        hemisphere: Hemisphere.values.firstWhere((h) => h.name == j['hemisphere'], orElse: () => Hemisphere.off),
        awayFrom: j['awayFrom'] == null ? null : DateTime.tryParse(j['awayFrom'] as String),
        awayTo: j['awayTo'] == null ? null : DateTime.tryParse(j['awayTo'] as String),
      );
}
