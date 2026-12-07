import 'package:flutter/material.dart';

import '../core/reminders.dart';
import '../core/seasons.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'info_screens.dart';
import 'vacation_screen.dart';

const String kAppVersion = '1.0.0';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _toggleReminders(BuildContext context, bool on) async {
    final state = AppScope.read(context);
    if (on) {
      final granted = await Reminders.instance.requestPermission();
      if (!granted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Notifications are blocked. Allow them for Leafmood in your phone settings.'),
          ));
        }
        return;
      }
    }
    await state.updateSettings(state.settings.copyWith(remindersOn: on));
  }

  Future<void> _pickTime(BuildContext context) async {
    final state = AppScope.read(context);
    final t = await showTimePicker(context: context, initialTime: state.settings.reminderTime, helpText: 'Daily reminder time');
    if (t != null) await state.updateSettings(state.settings.copyWith(reminderTime: t));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.settings;
    final t = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
        children: [
          const SectionTitle('Reminders'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Watering reminders'),
                  subtitle: const Text('One gentle note on days your plants need water'),
                  value: s.remindersOn,
                  onChanged: (v) => _toggleReminders(context, v),
                ),
                ListTile(
                  enabled: s.remindersOn,
                  leading: const Icon(Icons.schedule_rounded),
                  title: const Text('Reminder time'),
                  trailing: Text(s.reminderTime.format(context),
                      style: t.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                  onTap: s.remindersOn ? () => _pickTime(context) : null,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Text(
              'Reminders may arrive a few minutes after the chosen time; Android groups them to save battery.',
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 16),
          const SectionTitle('Smart schedule'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.wb_twilight_rounded),
                  title: const Text('Seasonal watering'),
                  subtitle: Text(
                    s.hemisphere == Hemisphere.off
                        ? 'Off'
                        : '${s.hemisphere.label} · now ${seasonOf(DateTime.now(), s.hemisphere).label.toLowerCase()}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    final h = await showModalBottomSheet<Hemisphere>(
                      context: context,
                      showDragHandle: true,
                      builder: (ctx) => SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                              child: Text('Seasonal watering',
                                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                              child: Text(
                                'Plants drink more in summer and less in winter. Leafmood shortens schedules by about '
                                '20% in summer and lengthens them by about 30% in winter. Choose your half of the world; '
                                'no location access is needed.',
                                style: Theme.of(ctx).textTheme.bodyMedium,
                              ),
                            ),
                            for (final o in Hemisphere.values)
                              ListTile(
                                title: Text(o.label),
                                trailing: o == s.hemisphere
                                    ? Icon(Icons.check_circle_rounded, color: Theme.of(ctx).colorScheme.primary)
                                    : null,
                                onTap: () => Navigator.pop(ctx, o),
                              ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    );
                    if (h != null) await state.updateSettings(s.copyWith(hemisphere: h));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.luggage_rounded),
                  title: const Text('Vacation mode'),
                  subtitle: Text(s.hasVacation ? 'On' : 'Plan for a trip and share a care sheet'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VacationScreen())),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Text(
              'Leafmood also learns from how you water. If a plant keeps needing water sooner or later than planned, '
              'its page will suggest a better schedule.',
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 16),
          const SectionTitle('Appearance'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto_outlined), label: Text('System')),
                  ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_outlined), label: Text('Light')),
                  ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_outlined), label: Text('Dark')),
                ],
                selected: {s.themeMode},
                onSelectionChanged: (m) => state.updateSettings(s.copyWith(themeMode: m.first)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SectionTitle('About'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.sentiment_satisfied_alt_rounded),
                  title: const Text('How Leafmood works'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HowMoodsWorkScreen())),
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy policy'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyScreen())),
                ),
                // Required: the open-source licences of bundled code must be shown.
                ListTile(
                  leading: const Icon(Icons.gavel_rounded),
                  title: const Text('Open-source licences'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showLicensePage(context: context, applicationName: 'Leafmood', applicationVersion: kAppVersion),
                ),
                const ListTile(leading: Icon(Icons.info_outline_rounded), title: Text('Version'), trailing: Text(kAppVersion)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionTitle('Your data'),
          Card(
            child: ListTile(
              leading: Icon(Icons.delete_forever_outlined, color: t.colorScheme.error),
              title: Text('Delete all data', style: TextStyle(color: t.colorScheme.error, fontWeight: FontWeight.w600)),
              subtitle: const Text('Removes every plant, its history and your settings'),
              onTap: () async {
                final ok = await confirm(
                  context,
                  title: 'Delete all data?',
                  message: 'All plants, watering history and settings will be erased from this device. This cannot be undone.',
                  action: 'Delete everything',
                );
                if (ok && context.mounted) {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  await state.deleteAllData();
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
