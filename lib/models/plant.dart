import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../core/seasons.dart';

enum PlantStyle {
  leafy('Leafy'),
  snake('Snake plant'),
  cactus('Cactus'),
  succulent('Succulent'),
  flower('Flowering'),
  trailing('Trailing');

  const PlantStyle(this.label);
  final String label;
}

/// How the plant talks in speech bubbles and reminders.
enum Personality {
  cheerful('Cheerful', Icons.wb_sunny_rounded),
  dramatic('Drama queen', Icons.theater_comedy_rounded),
  grumpy('Grumpy', Icons.sentiment_dissatisfied_rounded),
  poet('Poet', Icons.auto_stories_rounded),
  shy('Shy', Icons.face_retouching_natural_rounded),
  chill('Chill', Icons.waves_rounded);

  const Personality(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Cosmetic items a plant earns through regular care (never sold).
enum Accessory {
  none('None', 0),
  bow('Bow', 4),
  sunglasses('Sunglasses', 10),
  scarf('Scarf', 18),
  mustache('Mustache', 26),
  star('Gold star', 36);

  const Accessory(this.label, this.points);
  final String label;

  /// Care points needed to unlock.
  final int points;
}

/// Visual size of the plant, earned through care.
enum PlantStage {
  sprout('Sprout', 0, 0.62),
  young('Young plant', 6, 0.8),
  grown('Grown', 16, 1.0),
  blooming('Blooming', 36, 1.0);

  const PlantStage(this.label, this.points, this.scale);
  final String label;
  final int points;
  final double scale;

  static PlantStage forPoints(int p) {
    var s = PlantStage.sprout;
    for (final st in PlantStage.values) {
      if (p >= st.points) s = st;
    }
    return s;
  }

  PlantStage? get next => index + 1 < PlantStage.values.length ? PlantStage.values[index + 1] : null;
}

/// Pot colours the user can pick from.
const List<Color> kPotColors = [
  Color(0xFFD9825B), // terracotta
  Color(0xFFF2EFE9), // cream
  Color(0xFF6C8EAD), // blue
  Color(0xFFE9B949), // mustard
  Color(0xFFB76E99), // plum
  Color(0xFF4A5560), // charcoal
  Color(0xFF7FB77E), // sage
  Color(0xFFE57373), // coral
];

const List<String> kRooms = ['Living room', 'Bedroom', 'Kitchen', 'Bathroom', 'Balcony', 'Office', 'Garden'];

class Watering {
  const Watering(this.at, {this.late = false});
  final DateTime at;

  /// True if the plant was already past its due date when watered.
  final bool late;

  Map<String, dynamic> toJson() => {'at': at.toIso8601String(), 'late': late};
  factory Watering.fromJson(Map<String, dynamic> j) =>
      Watering(DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now(), late: j['late'] as bool? ?? false);
}

class Plant {
  const Plant({
    required this.id,
    required this.name,
    required this.style,
    required this.potColor,
    required this.room,
    required this.intervalDays,
    required this.lastWatered,
    required this.createdAt,
    this.notes = '',
    this.remind = true,
    this.snoozeUntil,
    this.waterings = const [],
    this.personality = Personality.cheerful,
    this.accessory = Accessory.none,
    this.snoozeCount = 0,
    this.dismissedSuggestion,
  });

  final String id;
  final String name;
  final PlantStyle style;
  final int potColor; // index into kPotColors
  final String room;
  final int intervalDays;
  final DateTime lastWatered;
  final DateTime createdAt;
  final String notes;
  final bool remind;

  /// "Soil still damp": the plant isn't due before this date.
  final DateTime? snoozeUntil;
  final List<Watering> waterings;
  final Personality personality;
  final Accessory accessory;

  /// Snoozes since the watering interval was last changed (used for learning).
  final int snoozeCount;

  /// A suggested interval the user chose to keep ignoring.
  final int? dismissedSuggestion;

  Color get color => kPotColors[potColor.clamp(0, kPotColors.length - 1)];

  /// Points earned by caring: 2 per on-time watering, 1 if a bit late.
  /// The first record (the date entered when adding) doesn't count.
  int get carePoints => waterings.skip(1).fold(0, (sum, w) => sum + (w.late ? 1 : 2));

  PlantStage get stage => PlantStage.forPoints(carePoints);

  List<Accessory> get unlocked => Accessory.values.where((a) => carePoints >= a.points).toList();

  /// Interval used right now, after any seasonal adjustment.
  int get currentInterval => effectiveInterval(intervalDays);

  /// Calendar date the plant next needs water.
  DateTime get dueDate {
    final base = addDays(dateOnly(lastWatered), currentInterval);
    final s = snoozeUntil;
    if (s != null && dateOnly(s).isAfter(base)) return dateOnly(s);
    return base;
  }

  Plant copyWith({
    String? name,
    PlantStyle? style,
    int? potColor,
    String? room,
    int? intervalDays,
    DateTime? lastWatered,
    String? notes,
    bool? remind,
    DateTime? snoozeUntil,
    bool clearSnooze = false,
    List<Watering>? waterings,
    Personality? personality,
    Accessory? accessory,
    int? snoozeCount,
    int? dismissedSuggestion,
  }) {
    return Plant(
      id: id,
      name: name ?? this.name,
      style: style ?? this.style,
      potColor: potColor ?? this.potColor,
      room: room ?? this.room,
      intervalDays: intervalDays ?? this.intervalDays,
      lastWatered: lastWatered ?? this.lastWatered,
      createdAt: createdAt,
      notes: notes ?? this.notes,
      remind: remind ?? this.remind,
      snoozeUntil: clearSnooze ? null : (snoozeUntil ?? this.snoozeUntil),
      waterings: waterings ?? this.waterings,
      personality: personality ?? this.personality,
      accessory: accessory ?? this.accessory,
      snoozeCount: snoozeCount ?? this.snoozeCount,
      dismissedSuggestion: dismissedSuggestion ?? this.dismissedSuggestion,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'style': style.name,
        'potColor': potColor,
        'room': room,
        'intervalDays': intervalDays,
        'lastWatered': lastWatered.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'notes': notes,
        'remind': remind,
        'snoozeUntil': snoozeUntil?.toIso8601String(),
        'waterings': waterings.map((w) => w.toJson()).toList(),
        'personality': personality.name,
        'accessory': accessory.name,
        'snoozeCount': snoozeCount,
        'dismissedSuggestion': dismissedSuggestion,
      };

  factory Plant.fromJson(Map<String, dynamic> j) {
    DateTime d(String k) => DateTime.tryParse(j[k] as String? ?? '') ?? DateTime.now();
    T pick<T extends Enum>(List<T> values, String key, T fallback) =>
        values.firstWhere((v) => v.name == j[key], orElse: () => fallback);
    return Plant(
      id: j['id'] as String,
      name: j['name'] as String? ?? 'Plant',
      style: pick(PlantStyle.values, 'style', PlantStyle.leafy),
      potColor: (j['potColor'] as num?)?.toInt() ?? 0,
      room: j['room'] as String? ?? kRooms.first,
      intervalDays: ((j['intervalDays'] as num?)?.toInt() ?? 7).clamp(1, 90),
      lastWatered: d('lastWatered'),
      createdAt: d('createdAt'),
      notes: j['notes'] as String? ?? '',
      remind: j['remind'] as bool? ?? true,
      snoozeUntil: j['snoozeUntil'] == null ? null : DateTime.tryParse(j['snoozeUntil'] as String),
      waterings: ((j['waterings'] as List?) ?? []).map((e) => Watering.fromJson(e as Map<String, dynamic>)).toList(),
      personality: pick(Personality.values, 'personality', Personality.cheerful),
      accessory: pick(Accessory.values, 'accessory', Accessory.none),
      snoozeCount: (j['snoozeCount'] as num?)?.toInt() ?? 0,
      dismissedSuggestion: (j['dismissedSuggestion'] as num?)?.toInt(),
    );
  }
}
