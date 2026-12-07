import 'package:intl/intl.dart';

/// Calendar-day helpers. All "days between" maths uses UTC dates so that
/// daylight-saving changes never shift a result by one.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

int daysBetween(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}

DateTime addDays(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);

String shortDate(DateTime d) => DateFormat('d MMM').format(d);
String longDate(DateTime d) => DateFormat('EEE, d MMM yyyy').format(d);

/// "today", "yesterday", "3 days ago", "in 2 days"...
String relativeDay(DateTime d, {DateTime? now}) {
  final n = daysBetween(now ?? DateTime.now(), d);
  if (n == 0) return 'today';
  if (n == -1) return 'yesterday';
  if (n == 1) return 'tomorrow';
  if (n < 0) return '${-n} days ago';
  return 'in $n days';
}

String everyText(int days) {
  if (days == 1) return 'Every day';
  if (days == 7) return 'Every week';
  if (days == 14) return 'Every 2 weeks';
  if (days == 30) return 'Every month';
  return 'Every $days days';
}
