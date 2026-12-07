import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/dates.dart';
import '../core/mood.dart';
import '../core/reminders.dart';
import '../core/seasons.dart';
import '../models/plant.dart';
import '../models/settings.dart';

/// All app data, stored only on this device.
class AppState extends ChangeNotifier {
  AppState._(this._prefs, this._reminders);

  static const _kPlants = 'plants_v1';
  static const _kSettings = 'settings_v1';
  static const _kOnboarded = 'onboarded_v1';
  static const int maxHistory = 400;

  final SharedPreferences _prefs;
  final Reminders? _reminders;

  List<Plant> _plants = [];
  AppSettings _settings = const AppSettings();
  bool _onboarded = false;

  List<Plant> get plants => List.unmodifiable(_plants);
  AppSettings get settings => _settings;
  bool get onboarded => _onboarded;

  Plant? plantById(String id) {
    for (final p in _plants) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// [reminders] is null in tests.
  static Future<AppState> load({Reminders? reminders}) async {
    final prefs = await SharedPreferences.getInstance();
    final s = AppState._(prefs, reminders);
    s._onboarded = prefs.getBool(_kOnboarded) ?? false;
    try {
      final raw = prefs.getString(_kSettings);
      if (raw != null) s._settings = AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {}
    currentHemisphere = s._settings.hemisphere;
    try {
      final raw = prefs.getString(_kPlants);
      if (raw != null) {
        s._plants = (jsonDecode(raw) as List).map((e) => Plant.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return s;
  }

  static String newId() => '${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(1 << 20)}';

  Future<void> _save() async {
    await _prefs.setString(_kPlants, jsonEncode(_plants.map((p) => p.toJson()).toList()));
    notifyListeners();
    await syncReminders();
  }

  Future<void> syncReminders() async {
    await _reminders?.reschedule(
      enabled: _settings.remindersOn,
      time: _settings.reminderTime,
      plants: _plants,
      isAway: _settings.isAway,
    );
  }

  Future<void> completeOnboarding() async {
    _onboarded = true;
    await _prefs.setBool(_kOnboarded, true);
    notifyListeners();
  }

  // ---- Plants ----
  Future<void> addPlant(Plant p) async {
    // The "last watered" date entered in the form starts the history.
    _plants.add(p.copyWith(waterings: [Watering(p.lastWatered)]));
    await _save();
  }

  Future<void> updatePlant(Plant p) async {
    final i = _plants.indexWhere((e) => e.id == p.id);
    if (i < 0) return;
    // A new interval starts learning from scratch.
    if (_plants[i].intervalDays != p.intervalDays) p = p.copyWith(snoozeCount: 0);
    _plants[i] = p;
    await _save();
  }

  /// Accept a smart-schedule suggestion.
  Future<void> applyTip(String id, int days) async {
    final p = plantById(id);
    if (p == null) return;
    await updatePlant(p.copyWith(intervalDays: days, snoozeCount: 0));
  }

  /// Keep the current interval and stop suggesting [days].
  Future<void> dismissTip(String id, int days) async {
    final p = plantById(id);
    if (p == null) return;
    await updatePlant(p.copyWith(dismissedSuggestion: days, snoozeCount: 0));
  }

  Future<void> setAccessory(String id, Accessory a) async {
    final p = plantById(id);
    if (p == null || !p.unlocked.contains(a)) return;
    await updatePlant(p.copyWith(accessory: a));
  }

  Future<void> deletePlant(String id) async {
    _plants.removeWhere((p) => p.id == id);
    await _save();
  }

  Future<void> restorePlant(Plant p, int index) async {
    _plants.insert(index.clamp(0, _plants.length), p);
    await _save();
  }

  /// Records a watering now. Returns the previous version for undo.
  Future<Plant?> water(String id) async {
    final i = _plants.indexWhere((e) => e.id == id);
    if (i < 0) return null;
    final before = _plants[i];
    final now = DateTime.now();
    final late = statusOf(before, on: now).daysUntilDue < 0;
    var history = [...before.waterings, Watering(now, late: late)];
    if (history.length > maxHistory) history = history.sublist(history.length - maxHistory);
    _plants[i] = before.copyWith(lastWatered: now, clearSnooze: true, waterings: history);
    await _save();
    return before;
  }

  /// Waters every plant that needs it. Returns the previous versions for undo.
  Future<List<Plant>> waterAllDue() async {
    final due = _plants.where((p) => statusOf(p).isDue).map((p) => p.id).toList();
    final before = <Plant>[];
    for (final id in due) {
      final p = await water(id);
      if (p != null) before.add(p);
    }
    return before;
  }

  /// Undo helper: puts back earlier versions of plants.
  Future<void> revert(List<Plant> previous) async {
    for (final old in previous) {
      final i = _plants.indexWhere((e) => e.id == old.id);
      if (i >= 0) _plants[i] = old;
    }
    await _save();
  }

  /// "Soil still damp": push the reminder to tomorrow.
  Future<void> snooze(String id) async {
    final p = plantById(id);
    if (p == null) return;
    await updatePlant(p.copyWith(snoozeUntil: addDays(DateTime.now(), 1), snoozeCount: p.snoozeCount + 1));
  }

  // ---- Settings ----
  Future<void> updateSettings(AppSettings s) async {
    _settings = s;
    currentHemisphere = s.hemisphere;
    await _prefs.setString(_kSettings, jsonEncode(s.toJson()));
    notifyListeners();
    await syncReminders();
  }

  Future<void> startVacation(DateTime from, DateTime to) =>
      updateSettings(_settings.copyWith(awayFrom: dateOnly(from), awayTo: dateOnly(to)));

  Future<void> endVacation() => updateSettings(_settings.copyWith(clearAway: true));

  Future<void> deleteAllData() async {
    await _prefs.clear();
    _plants = [];
    _settings = const AppSettings();
    currentHemisphere = Hemisphere.off;
    _onboarded = false;
    notifyListeners();
    await syncReminders();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
