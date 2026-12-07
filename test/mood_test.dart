import 'package:flutter_test/flutter_test.dart';
import 'package:leafmood/core/dates.dart';
import 'package:leafmood/core/mood.dart';
import 'package:leafmood/models/plant.dart';

Plant plant({int interval = 7, required DateTime last, DateTime? created, List<Watering>? history, DateTime? snooze}) {
  return Plant(
    id: 'p',
    name: 'Fern',
    style: PlantStyle.leafy,
    potColor: 0,
    room: 'Kitchen',
    intervalDays: interval,
    lastWatered: last,
    createdAt: created ?? last,
    snoozeUntil: snooze,
    waterings: history ?? [Watering(last)],
  );
}

void main() {
  final today = DateTime(2026, 6, 15, 10);
  DateTime ago(int d) => addDays(today, -d).add(const Duration(hours: 9));

  group('mood', () {
    test('watered today is happy', () {
      expect(statusOf(plant(last: today), on: today).mood, Mood.happy);
    });
    test('weekly plant through the week', () {
      expect(statusOf(plant(last: ago(2)), on: today).mood, Mood.happy); // 5 days left
      expect(statusOf(plant(last: ago(4)), on: today).mood, Mood.content); // 3 days left
      expect(statusOf(plant(last: ago(6)), on: today).mood, Mood.thirstySoon); // due tomorrow
      expect(statusOf(plant(last: ago(7)), on: today).mood, Mood.thirsty); // due today
      expect(statusOf(plant(last: ago(9)), on: today).mood, Mood.thirsty); // 2 late (grace 4)
      expect(statusOf(plant(last: ago(12)), on: today).mood, Mood.wilting); // 5 late
    });
    test('status line', () {
      expect(statusOf(plant(last: ago(7)), on: today).line, 'Water today');
      expect(statusOf(plant(last: ago(6)), on: today).line, 'Water tomorrow');
      expect(statusOf(plant(last: ago(4)), on: today).line, 'Water in 3 days');
      expect(statusOf(plant(last: ago(8)), on: today).line, '1 day late');
      expect(statusOf(plant(last: ago(10)), on: today).line, '3 days late');
    });
    test('snooze pushes the due date', () {
      final p = plant(last: ago(7), snooze: addDays(today, 1));
      final st = statusOf(p, on: today);
      expect(st.daysUntilDue, 1);
      expect(st.mood, Mood.thirstySoon);
    });
    test('daily plant', () {
      expect(statusOf(plant(interval: 1, last: ago(1)), on: today).mood, Mood.thirsty);
      expect(statusOf(plant(interval: 1, last: ago(3)), on: today).mood, Mood.wilting);
    });
  });

  group('garden stats', () {
    test('happiness', () {
      final ps = [plant(last: today), plant(last: ago(9))];
      expect(gardenHappiness(ps, on: today), 0.5);
      expect(gardenHappiness([], on: today), 1);
    });

    test('care streak counts days with nothing overdue', () {
      // Added 10 days ago, watered every 3 days on schedule.
      final h = [Watering(ago(10)), Watering(ago(7)), Watering(ago(4)), Watering(ago(1))];
      final p = plant(interval: 3, last: ago(1), created: ago(10), history: h);
      expect(careStreak([p], now: today), 11);
    });

    test('care streak breaks on an overdue day', () {
      // Watered 10 and 2 days ago with a 3-day interval: overdue days 6..3 ago.
      final h = [Watering(ago(10)), Watering(ago(2))];
      final p = plant(interval: 3, last: ago(2), created: ago(10), history: h);
      expect(careStreak([p], now: today), 3); // today, 1 and 2 days ago
    });

    test('on-time rate ignores the initial entry', () {
      final h = [Watering(ago(10)), Watering(ago(7)), Watering(ago(1), late: true)];
      expect(onTimeRate([plant(last: ago(1), history: h)]), 0.5);
      expect(onTimeRate([plant(last: today)]), 1);
    });
  });

  test('plant json round trip', () {
    final p = plant(last: ago(3), snooze: today);
    final q = Plant.fromJson(p.toJson());
    expect(q.name, p.name);
    expect(q.intervalDays, 7);
    expect(daysBetween(q.lastWatered, p.lastWatered), 0);
    expect(q.snoozeUntil, isNotNull);
    expect(q.waterings.length, 1);
  });
}
