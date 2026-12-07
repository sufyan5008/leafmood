import 'package:flutter/material.dart';

import '../core/mood.dart';
import '../models/plant.dart';
import '../widgets/plant_art.dart';

/// Keep in sync with docs/privacy-policy.html.
const String kPrivacyUpdated = '28 November 2026';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _Doc(
      title: 'Privacy policy',
      intro: 'Last updated $kPrivacyUpdated',
      sections: [
        ('Summary', 'Leafmood does not collect, share or sell any personal data. Everything you enter stays on your device.'),
        (
          'Data stored on your device',
          'Your plants (names, plant type, pot colour, room, watering schedule, notes) and their watering history, '
              'plus your app settings, are stored only in the app\'s private storage on your phone. They are never uploaded.'
        ),
        (
          'No internet, accounts, ads or tracking',
          'The app does not request internet access, does not require an account, contains no advertising, and uses '
              'no analytics, crash reporting or tracking tools.'
        ),
        (
          'Notifications',
          'If you turn on reminders, the app asks for permission to show notifications. Reminders are scheduled on '
              'your device only. The app also restores your reminders after the phone restarts. You can turn reminders '
              'off at any time in Settings.'
        ),
        (
          'Sharing',
          'If you tap "Send care sheet" in vacation mode, Android\'s share menu opens with a text list of your '
              'plants and watering dates. Nothing is sent unless you choose an app and send it yourself.'
        ),
        (
          'Deleting your data',
          'Use Settings → Delete all data to erase everything, or uninstall the app. Android backup may keep a copy '
              'in your own Google account if you have device backup turned on.'
        ),
        ('Children', 'The app is a general-audience utility and is not directed at children.'),
        ('Changes', 'If this policy changes, the updated version will be published at the same address with a new date.'),
        ('Contact', 'Questions? Use the developer contact email on the app\'s Google Play page.'),
      ],
    );
  }
}

class HowMoodsWorkScreen extends StatelessWidget {
  const HowMoodsWorkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    const explain = {
      Mood.happy: 'Watered today, or more than halfway to its next watering.',
      Mood.content: 'Doing fine, with a few days to go.',
      Mood.thirstySoon: 'Needs water tomorrow.',
      Mood.thirsty: 'Due today, or a little overdue.',
      Mood.wilting: 'Overdue by more than half its watering interval (up to a week).',
    };
    return Scaffold(
      appBar: AppBar(title: const Text('How Leafmood works')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Text(
            'Each plant\'s face follows its watering schedule, so you can tell at a glance who needs you.',
            style: t.textTheme.bodyLarge?.copyWith(height: 1.45),
          ),
          const SizedBox(height: 16),
          for (final m in Mood.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      PlantAvatar(style: PlantStyle.leafy, potColor: const Color(0xFFD9825B), mood: m, size: 72),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.label, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: m.color)),
                            const SizedBox(height: 2),
                            Text(explain[m]!, style: t.textTheme.bodyMedium),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          for (final (icon, title, body) in const [
            (Icons.theater_comedy_rounded, 'Personalities',
                'Each plant has a personality that changes how it talks in its speech bubble and in reminders.'),
            (Icons.spa_rounded, 'Growing up',
                'Every on-time watering earns 2 care points (a late one earns 1). Points make your plant grow from '
                'sprout to young plant to grown, and finally blooming.'),
            (Icons.checkroom_rounded, 'Wardrobe',
                'Care points also unlock accessories: a bow, sunglasses, a scarf, a mustache and a gold star. '
                'They are earned only through care and can never be bought.'),
            (Icons.lightbulb_rounded, 'Smart schedule',
                'If a plant keeps needing water sooner or later than its schedule, Leafmood suggests a better '
                'interval. With seasonal watering on, schedules adjust automatically in summer and winter.'),
            (Icons.luggage_rounded, 'Vacation mode',
                'Enter your travel dates to see which plants will be fine, share a care sheet with a plant-sitter '
                'and pause reminders while you are away.'),
          ])
            Card(
              child: ListTile(
                leading: Icon(icon, color: t.colorScheme.primary),
                title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(body),
              ),
            ),
          const SizedBox(height: 6),
          Text(
            'Tip: watering needs change with the seasons. If the soil is still damp when a reminder comes, '
            'use "Remind me tomorrow" on the plant\'s page.',
            style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _Doc extends StatelessWidget {
  const _Doc({required this.title, required this.intro, required this.sections});
  final String title;
  final String intro;
  final List<(String, String)> sections;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          Text(intro, style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
          for (final (h, b) in sections) ...[
            const SizedBox(height: 20),
            Text(h, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(b, style: t.textTheme.bodyLarge?.copyWith(height: 1.5)),
          ],
        ],
      ),
    );
  }
}
