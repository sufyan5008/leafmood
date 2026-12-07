import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../core/mood.dart';
import '../core/theme.dart';
import '../models/plant.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/plant_art.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final plants = state.plants;
    final t = Theme.of(context);
    final now = DateTime.now();

    final happiness = gardenHappiness(plants);
    final streak = careStreak(plants);
    final onTime = onTimeRate(plants);
    final thisMonth = plants
        .expand((p) => p.waterings.skip(1))
        .where((w) => w.at.year == now.year && w.at.month == now.month)
        .length;

    // Per-plant on-time ranking
    final ranked = [...plants]..sort((a, b) => onTimeRate([b]).compareTo(onTimeRate([a])));

    // Waterings per day for the last 7 days
    final week = List.generate(7, (i) {
      final day = addDays(now, i - 6);
      final n = plants.expand((p) => p.waterings.skip(1)).where((w) => daysBetween(w.at, day) == 0).length;
      return (day, n);
    });
    final maxDay = week.map((e) => e.$2).fold<int>(1, (a, b) => b > a ? b : a);

    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: plants.isEmpty
          ? const Center(
              child: EmptyState(
                art: PlantAvatar(style: PlantStyle.succulent, potColor: Color(0xFFE9B949), mood: Mood.content, size: 140),
                title: 'Nothing to show yet',
                message: 'Add a plant and water it a few times to see your care stats here.',
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(gradient: brandGradient, borderRadius: BorderRadius.circular(24)),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 92,
                        height: 92,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 92,
                              height: 92,
                              child: CircularProgressIndicator(
                                value: happiness,
                                strokeWidth: 9,
                                strokeCap: StrokeCap.round,
                                backgroundColor: Colors.white.withValues(alpha: 0.22),
                                valueColor: const AlwaysStoppedAnimation(Colors.white),
                              ),
                            ),
                            Text('${(happiness * 100).round()}%',
                                style: t.textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Garden happiness', style: t.textTheme.labelLarge?.copyWith(color: Colors.white70)),
                            const SizedBox(height: 4),
                            Text(
                              happiness >= 1
                                  ? 'Every plant is happy right now.'
                                  : 'Some plants are waiting for water.',
                              style: t.textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: StatTile(
                        icon: Icons.local_fire_department_rounded,
                        label: 'Care streak',
                        value: streak == 1 ? '1 day' : '$streak days',
                        color: AppColors.sun,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatTile(
                        icon: Icons.verified_rounded,
                        label: 'On time',
                        value: '${(onTime * 100).round()}%',
                        color: AppColors.brand,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatTile(
                        icon: Icons.water_drop_rounded,
                        label: 'This month',
                        value: '$thisMonth',
                        color: AppColors.water,
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
                  child: Text(
                    'Care streak counts the days in a row when no plant was overdue.',
                    style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                  ),
                ),
                const SizedBox(height: 18),
                const SectionTitle('Waterings this week'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                    child: SizedBox(
                      height: 140,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final (day, n) in week)
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text('$n', style: t.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 4),
                                  Container(
                                    height: 90 * (n / maxDay) + 4,
                                    margin: const EdgeInsets.symmetric(horizontal: 7),
                                    decoration: BoxDecoration(
                                      color: daysBetween(day, now) == 0 ? AppColors.water : AppColors.water.withValues(alpha: 0.35),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day.weekday - 1],
                                    style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const SectionTitle('Best cared for'),
                Card(
                  child: Column(
                    children: [
                      for (final p in ranked.take(8))
                        ListTile(
                          leading: PlantAvatar.of(p, mood: statusOf(p).mood, size: 46, showDrop: false),
                          title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${p.waterings.length - 1} waterings since added'),
                          trailing: Text(
                            p.waterings.length <= 1 ? '–' : '${(onTimeRate([p]) * 100).round()}% on time',
                            style: t.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
