import 'package:flutter_test/flutter_test.dart';
import 'package:leafmood/core/dates.dart';
import 'package:leafmood/core/mood.dart';
import 'package:leafmood/core/seasons.dart';
import 'package:leafmood/core/smart.dart';
import 'package:leafmood/core/vacation.dart';
import 'package:leafmood/core/voices.dart';
import 'package:leafmood/models/plant.dart';

final today = DateTime(2026, 6, 15, 10);
DateTime ago(int d) => addDays(today, -d).add(const Duration(hours: 9));

Plant mk({int interval = 7, List<Watering>? history, int snoozes = 0, Personality pe = Personality.cheerful, String notes = ''}) {
  final h = history ?? [Watering(ago(0))];
  return Plant(
    id: 'p1',
    name: 'Fern',
    style: PlantStyle.leafy,
    potColor: 0,
    room: 'Kitchen',
    intervalDays: interval,
    lastWatered: h.last.at,
    createdAt: h.first.at,
    waterings: h,
    snoozeCount: snoozes,
    personality: pe,
    notes: notes,
  );
}

void main() {
  tearDown(() => currentHemisphere = Hemisphere.off);

  group('growth & accessories', () {
    test('care points and stages', () {
      expect(mk().carePoints, 0);
      expect(mk().stage, PlantStage.sprout);
      final h = [Watering(ago(30)), for (var i = 0; i < 3; i++) Watering(ago(20 - i))];
      expect(mk(history: h).carePoints, 6);
      expect(mk(history: h).stage, PlantStage.young);
      final late = [Watering(ago(30)), Watering(ago(20), late: true), Watering(ago(10), late: true)];
      expect(mk(history: late).carePoints, 2);
      final lots = [Watering(ago(90)), for (var i = 0; i < 18; i++) Watering(ago(80 - i))];
      expect(mk(history: lots).stage, PlantStage.blooming);
    });

    test('accessories unlock by points', () {
      final h = [Watering(ago(30)), for (var i = 0; i < 5; i++) Watering(ago(20 - i))]; // 10 pts
      expect(mk(history: h).unlocked, [Accessory.none, Accessory.bow, Accessory.sunglasses]);
    });
  });

  group('personalities', () {
    test('every personality has lines for every mood', () {
      for (final pe in Personality.values) {
        final v = kVoices[pe]!;
        for (final m in Mood.values) {
          expect(v.moods[m], isNotEmpty, reason: '$pe $m');
        }
        expect(v.thanks, isNotEmpty);
        expect(v.reminder, isNotEmpty);
      }
    });

    test('mood line is stable for a day and matches personality', () {
      final p = mk(pe: Personality.grumpy);
      final a = moodLine(p, Mood.thirsty, on: today);
      expect(moodLine(p, Mood.thirsty, on: today), a);
      expect(kVoices[Personality.grumpy]!.moods[Mood.thirsty], contains(a));
    });
  });

  group('seasons', () {
    test('season by hemisphere', () {
      expect(seasonOf(DateTime(2026, 7, 1), Hemisphere.north), Season.summer);
      expect(seasonOf(DateTime(2026, 7, 1), Hemisphere.south), Season.winter);
      expect(seasonOf(DateTime(2026, 1, 1), Hemisphere.north), Season.winter);
      expect(seasonOf(DateTime(2026, 4, 1), Hemisphere.south), Season.autumn);
    });

    test('interval adjusts', () {
      expect(effectiveInterval(10, on: DateTime(2026, 7, 1), hemisphere: Hemisphere.north), 8);
      expect(effectiveInterval(10, on: DateTime(2026, 1, 1), hemisphere: Hemisphere.north), 13);
      expect(effectiveInterval(10, on: DateTime(2026, 4, 1), hemisphere: Hemisphere.north), 10);
      expect(effectiveInterval(10, on: DateTime(2026, 1, 1), hemisphere: Hemisphere.off), 10);
      expect(effectiveInterval(1, on: DateTime(2026, 7, 1), hemisphere: Hemisphere.north), 1);
    });
  });

  group('smart schedule', () {
    test('no tip without enough history', () {
      expect(scheduleTip(mk(history: [Watering(ago(14)), Watering(ago(7))])), isNull);
    });

    test('suggests a longer interval after snoozes', () {
      // Weekly plant actually watered every 9 days, soil often damp.
      final h = [Watering(ago(36)), Watering(ago(27)), Watering(ago(18)), Watering(ago(9))];
      final tip = scheduleTip(mk(history: h, snoozes: 2));
      expect(tip?.suggested, 9);
    });

    test('suggests a shorter interval when watered early', () {
      final h = [Watering(ago(20)), Watering(ago(15)), Watering(ago(10)), Watering(ago(5))];
      expect(scheduleTip(mk(history: h))?.suggested, 5);
    });

    test('ignores late (forgotten) waterings and dismissed values', () {
      final late = [Watering(ago(40)), Watering(ago(30), late: true), Watering(ago(20), late: true), Watering(ago(10), late: true)];
      expect(scheduleTip(mk(history: late)), isNull);
      final h = [Watering(ago(20)), Watering(ago(15)), Watering(ago(10)), Watering(ago(5))];
      final dismissed = mk(history: h).copyWith(dismissedSuggestion: 5);
      expect(scheduleTip(dismissed), isNull);
    });

    test('no tip when close to the plan', () {
      final h = [Watering(ago(21)), Watering(ago(14)), Watering(ago(7)), Watering(ago(0))];
      expect(scheduleTip(mk(history: h)), isNull);
    });
  });

  group('vacation', () {
    test('plans who needs water', () {
      final leave = DateTime(2026, 7, 1), back = DateTime(2026, 7, 11); // 10 days
      final weekly = mk(interval: 7);
      final daily = mk(interval: 3).copyWith(name: 'Basil');
      final cactus = mk(interval: 14).copyWith(name: 'Spike');
      final plans = planVacation([weekly, daily, cactus], leave, back);
      final byName = {for (final p in plans) p.plant.name: p};
      expect(byName['Fern']!.waterDates, [DateTime(2026, 7, 8)]);
      expect(byName['Basil']!.waterDates, [DateTime(2026, 7, 4), DateTime(2026, 7, 7), DateTime(2026, 7, 10)]);
      expect(byName['Spike']!.needsHelp, isFalse);
      final sheet = sitterSheet(plans, leave, back);
      expect(sheet, contains('Basil (Kitchen): 4 Jul, 7 Jul, 10 Jul'));
      expect(sheet, contains('No water needed: Spike'));
    });

    test('due on return day does not need a sitter', () {
      final plans = planVacation([mk(interval: 7)], DateTime(2026, 7, 1), DateTime(2026, 7, 8));
      expect(plans.single.needsHelp, isFalse);
    });
  });
}
