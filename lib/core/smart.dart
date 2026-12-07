import '../models/plant.dart';
import 'dates.dart';

/// A suggested change to a plant's watering interval, learned from how the
/// user actually waters it.
class ScheduleTip {
  const ScheduleTip({required this.suggested, required this.reason});
  final int suggested;
  final String reason;
}

/// Looks at recent waterings that weren't late (late ones mean the plant was
/// forgotten, not that it needed less water) plus "soil still damp" snoozes.
ScheduleTip? scheduleTip(Plant p) {
  final dates = p.waterings.map((w) => w.at).toList();
  if (dates.length < 4) return null;

  // Gaps between consecutive waterings, newest last.
  final gaps = <int>[];
  for (var i = 1; i < dates.length; i++) {
    if (p.waterings[i].late) continue;
    final g = daysBetween(dates[i - 1], dates[i]);
    if (g > 0) gaps.add(g);
  }
  if (gaps.length < 3) return null;
  final recent = gaps.sublist(gaps.length - 3);
  final avg = recent.reduce((a, b) => a + b) / recent.length;
  final suggested = avg.round().clamp(1, 90);
  final threshold = (p.intervalDays * 0.2).clamp(1.0, 7.0);

  if ((suggested - p.intervalDays).abs() < threshold) return null;
  if (suggested == p.dismissedSuggestion) return null;

  final longer = suggested > p.intervalDays;
  if (longer && p.snoozeCount == 0 && avg < p.intervalDays + threshold * 1.5) return null;
  return ScheduleTip(
    suggested: suggested,
    reason: longer
        ? 'The soil has often still been damp, and you\'ve been watering about every $suggested days.'
        : 'You\'ve been watering about every $suggested days, earlier than planned.',
  );
}
