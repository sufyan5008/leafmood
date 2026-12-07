/// Seasonal watering: plants generally need water more often in summer and
/// less often in winter. The user picks a hemisphere once (no location access).
enum Hemisphere {
  off('Off'),
  north('Northern hemisphere'),
  south('Southern hemisphere');

  const Hemisphere(this.label);
  final String label;
}

enum Season {
  spring('Spring', 1.0),
  summer('Summer', 0.8),
  autumn('Autumn', 1.0),
  winter('Winter', 1.3);

  const Season(this.label, this.factor);
  final String label;

  /// Multiplier applied to a plant's watering interval.
  final double factor;
}

/// Set by AppState from the user's settings.
Hemisphere currentHemisphere = Hemisphere.off;

Season seasonOf(DateTime d, Hemisphere h) {
  final m = h == Hemisphere.south ? ((d.month + 5) % 12) + 1 : d.month; // shift 6 months
  if (m >= 3 && m <= 5) return Season.spring;
  if (m >= 6 && m <= 8) return Season.summer;
  if (m >= 9 && m <= 11) return Season.autumn;
  return Season.winter;
}

/// The interval actually used today, after seasonal adjustment.
int effectiveInterval(int days, {DateTime? on, Hemisphere? hemisphere}) {
  final h = hemisphere ?? currentHemisphere;
  if (h == Hemisphere.off) return days;
  final f = seasonOf(on ?? DateTime.now(), h).factor;
  return (days * f).round().clamp(1, 120);
}
