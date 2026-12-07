import 'package:flutter/material.dart';

import '../models/plant.dart';
import 'dates.dart';
import 'seasons.dart';

enum Mood {
  happy('Happy', 'Freshly watered and feeling great!', Color(0xFF2E9E5B)),
  content('Content', 'All good here. Talk soon!', Color(0xFF5BA56B)),
  thirstySoon('Thirsty soon', 'I\'ll need a drink tomorrow.', Color(0xFFD6A21E)),
  thirsty('Thirsty', 'Could I have some water, please?', Color(0xFFE07A2E)),
  wilting('Wilting', 'Help! I really need water.', Color(0xFFD64545));

  const Mood(this.label, this.message, this.color);
  final String label;
  final String message;
  final Color color;

  bool get needsWater => this == thirsty || this == wilting;

  /// 0 = perky, 1 = fully drooped. Drives the leaf animation.
  double get droop => switch (this) {
        Mood.happy => 0,
        Mood.content => 0.08,
        Mood.thirstySoon => 0.25,
        Mood.thirsty => 0.5,
        Mood.wilting => 0.75,
      };
}

class PlantStatus {
  const PlantStatus({required this.mood, required this.daysUntilDue, required this.dueDate});

  final Mood mood;

  /// Negative when overdue.
  final int daysUntilDue;
  final DateTime dueDate;

  bool get isDue => daysUntilDue <= 0;
  int get daysLate => daysUntilDue < 0 ? -daysUntilDue : 0;

  /// Very short label for compact places like shelves.
  String get shortLine {
    if (daysUntilDue == 0) return 'Today';
    if (daysUntilDue == 1) return 'Tomorrow';
    if (daysUntilDue > 1) return 'In $daysUntilDue days';
    return daysLate == 1 ? '1 day late' : '$daysLate days late';
  }

  /// Short line for cards: "Water today", "In 3 days", "2 days late".
  String get line {
    if (daysUntilDue == 0) return 'Water today';
    if (daysUntilDue == 1) return 'Water tomorrow';
    if (daysUntilDue > 1) return 'Water in $daysUntilDue days';
    return daysLate == 1 ? '1 day late' : '$daysLate days late';
  }
}

/// Works out how a plant feels on [on] (defaults to today).
PlantStatus statusOf(Plant p, {DateTime? on}) {
  final today = dateOnly(on ?? DateTime.now());
  final due = p.dueDate;
  final until = daysBetween(today, due);

  Mood mood;
  if (daysBetween(p.lastWatered, today) == 0) {
    mood = Mood.happy;
  } else if (until < 0) {
    // Overdue: thirsty at first, wilting once it's well past due.
    final grace = (p.currentInterval / 2).ceil().clamp(1, 7);
    mood = -until > grace ? Mood.wilting : Mood.thirsty;
  } else if (until == 0) {
    mood = Mood.thirsty;
  } else if (until == 1) {
    mood = Mood.thirstySoon;
  } else if (until >= p.currentInterval / 2) {
    mood = Mood.happy;
  } else {
    mood = Mood.content;
  }
  return PlantStatus(mood: mood, daysUntilDue: until, dueDate: due);
}

/// Overall garden mood: the share of plants that don't need water (0..1).
double gardenHappiness(List<Plant> plants, {DateTime? on}) {
  if (plants.isEmpty) return 1;
  final ok = plants.where((p) => !statusOf(p, on: on).mood.needsWater).length;
  return ok / plants.length;
}

/// Days in a row (ending today) on which no plant was overdue.
/// Every plant's history starts with the "last watered" date entered when it
/// was added, so a plant only counts from that day on.
int careStreak(List<Plant> plants, {DateTime? now}) {
  if (plants.isEmpty) return 0;
  final today = dateOnly(now ?? DateTime.now());
  var streak = 0;
  for (var back = 0; back < 365; back++) {
    final day = addDays(today, -back);
    var counted = false;
    var allFine = true;
    for (final p in plants) {
      DateTime? last;
      for (final w in p.waterings) {
        if (daysBetween(w.at, day) >= 0 && (last == null || w.at.isAfter(last))) last = w.at;
      }
      if (last == null) continue; // plant wasn't in the garden yet
      counted = true;
      if (daysBetween(addDays(dateOnly(last), effectiveInterval(p.intervalDays, on: day)), day) > 0) {
        allFine = false;
        break;
      }
    }
    if (!counted || !allFine) break;
    streak++;
  }
  return streak;
}

/// Share of waterings (0..1) done on or before the due date.
double onTimeRate(Iterable<Plant> plants) {
  var total = 0, onTime = 0;
  for (final p in plants) {
    // Skip each plant's first record: it's the date entered when adding it.
    for (final w in p.waterings.skip(1)) {
      total++;
      if (!w.late) onTime++;
    }
  }
  return total == 0 ? 1 : onTime / total;
}
