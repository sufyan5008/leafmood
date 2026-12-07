import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../core/dates.dart';
import '../core/mood.dart';
import '../core/theme.dart';
import '../core/vacation.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/plant_art.dart';

class VacationScreen extends StatefulWidget {
  const VacationScreen({super.key});

  @override
  State<VacationScreen> createState() => _VacationScreenState();
}

class _VacationScreenState extends State<VacationScreen> {
  DateTimeRange? _range;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.read(context).settings;
    if (_range == null && s.hasVacation) _range = DateTimeRange(start: s.awayFrom!, end: s.awayTo!);
  }

  Future<void> _pick() async {
    final now = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: dateOnly(now),
      lastDate: addDays(now, 365),
      initialDateRange: _range ?? DateTimeRange(start: addDays(now, 1), end: addDays(now, 8)),
      helpText: 'When are you away?',
      saveText: 'Done',
    );
    if (r != null) setState(() => _range = r);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = Theme.of(context);
    final r = _range;
    final plans = r == null ? <VacationPlan>[] : planVacation(state.plants, r.start, r.end);
    final help = plans.where((p) => p.needsHelp).toList();
    final fine = plans.where((p) => !p.needsHelp).toList();
    final active = state.settings.hasVacation;
    final days = r == null ? 0 : daysBetween(r.start, r.end);

    return Scaffold(
      appBar: AppBar(title: const Text('Vacation mode')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(gradient: brandGradient, borderRadius: BorderRadius.circular(24)),
            child: Row(
              children: [
                const Icon(Icons.luggage_rounded, color: Colors.white, size: 40),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Going away? See which plants will be fine and which need a plant-sitter.',
                    style: t.textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700, height: 1.3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const Icon(Icons.date_range_rounded),
              title: Text(r == null ? 'Choose your travel dates' : '${shortDate(r.start)} – ${shortDate(r.end)}'),
              subtitle: r == null ? null : Text(days == 1 ? '1 day away' : '$days days away'),
              trailing: const Icon(Icons.edit_calendar_rounded),
              onTap: _pick,
            ),
          ),
          if (state.plants.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Add some plants first to plan for your trip.', textAlign: TextAlign.center),
            ),
          if (r != null && state.plants.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
              child: Text(
                'This assumes you water everything on the day you leave.',
                style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
              ),
            ),
            const SizedBox(height: 14),
            if (help.isNotEmpty) ...[
              SectionTitle('Need a plant-sitter · ${help.length}'),
              Card(
                child: Column(
                  children: [
                    for (final plan in help)
                      ListTile(
                        leading: PlantAvatar.of(plan.plant, mood: Mood.thirsty, size: 46, showDrop: false),
                        title: Text(plan.plant.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('Water on ${plan.waterDates.map(shortDate).join(', ')}'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (fine.isNotEmpty) ...[
              SectionTitle('Fine on their own · ${fine.length}'),
              Card(
                child: Column(
                  children: [
                    for (final plan in fine)
                      ListTile(
                        leading: PlantAvatar.of(plan.plant, mood: Mood.happy, size: 46, showDrop: false),
                        title: Text(plan.plant.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(plan.plant.room),
                        trailing: const Icon(Icons.check_circle_rounded, color: AppColors.brand),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            OutlinedButton.icon(
              onPressed: () => SharePlus.instance.share(ShareParams(
                text: sitterSheet(plans, r.start, r.end),
                subject: 'Plant care while I\'m away',
              )),
              icon: const Icon(Icons.share_rounded),
              label: const Text('Send care sheet to a plant-sitter'),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () async {
                await state.startVacation(r.start, r.end);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Vacation mode on. Reminders are paused while you\'re away.'),
                ));
                Navigator.pop(context);
              },
              icon: const Icon(Icons.notifications_paused_rounded),
              label: Text(active ? 'Update vacation dates' : 'Pause reminders while away'),
            ),
          ],
          if (active) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () async {
                await state.endVacation();
                if (context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.home_rounded),
              label: const Text('I\'m back: end vacation mode'),
            ),
          ],
        ],
      ),
    );
  }
}
