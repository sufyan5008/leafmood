import '../models/plant.dart';
import 'dates.dart';
import 'seasons.dart';

class VacationPlan {
  const VacationPlan({required this.plant, required this.waterDates});
  final Plant plant;

  /// Days someone needs to water this plant while you're away (empty = fine).
  final List<DateTime> waterDates;

  bool get needsHelp => waterDates.isNotEmpty;
}

/// Assumes everything is watered on the day you leave, then works out which
/// plants come due before you're back.
List<VacationPlan> planVacation(List<Plant> plants, DateTime leave, DateTime back) {
  final out = <VacationPlan>[];
  for (final p in plants) {
    final dates = <DateTime>[];
    var last = dateOnly(leave);
    while (true) {
      final next = addDays(last, effectiveInterval(p.intervalDays, on: last));
      if (daysBetween(next, back) <= 0) break; // due on/after return day: you'll do it
      dates.add(next);
      last = next;
    }
    out.add(VacationPlan(plant: p, waterDates: dates));
  }
  out.sort((a, b) => b.waterDates.length.compareTo(a.waterDates.length));
  return out;
}

/// Friendly plain-text care sheet to send to a plant-sitter.
String sitterSheet(List<VacationPlan> plans, DateTime leave, DateTime back) {
  final b = StringBuffer()
    ..writeln('Plant care while I\'m away 🌿')
    ..writeln('${longDate(leave)} – ${longDate(back)}')
    ..writeln();
  final help = plans.where((p) => p.needsHelp).toList();
  final fine = plans.where((p) => !p.needsHelp).toList();
  if (help.isEmpty) {
    b.writeln('Good news: every plant should be fine until I\'m back. Thank you!');
  } else {
    b.writeln('Please water:');
    for (final plan in help) {
      final p = plan.plant;
      b.writeln('• ${p.name} (${p.room}): ${plan.waterDates.map(shortDate).join(', ')}');
      if (p.notes.trim().isNotEmpty) b.writeln('   Note: ${p.notes.trim()}');
    }
    if (fine.isNotEmpty) {
      b
        ..writeln()
        ..writeln('No water needed: ${fine.map((p) => p.plant.name).join(', ')}');
    }
    b
      ..writeln()
      ..writeln('Tip: check the soil first. If it still feels damp, wait a day.')
      ..writeln('Thank you so much!');
  }
  b.write('\nMade with Leafmood');
  return b.toString();
}
