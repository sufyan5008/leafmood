import 'dart:async';

import 'package:flutter/material.dart';

import '../core/mood.dart';
import '../core/reminders.dart';
import '../core/theme.dart';
import '../models/plant.dart';
import '../state/app_state.dart';
import '../widgets/decor.dart';
import '../widgets/plant_art.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);

  Future<void> _finish({required bool reminders}) async {
    final state = AppScope.read(context);
    if (reminders) {
      final granted = await Reminders.instance.requestPermission();
      await state.updateSettings(state.settings.copyWith(remindersOn: granted, reminderTime: _time));
    }
    await state.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step = 0);
      },
      child: Scaffold(
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(position: Tween(begin: const Offset(0.05, 0), end: Offset.zero).animate(a), child: c),
            ),
            child: _step == 0
                ? _Welcome(key: const ValueKey(0), onNext: () => setState(() => _step = 1))
                : _RemindersStep(
                    key: const ValueKey(1),
                    time: _time,
                    onBack: () => setState(() => _step = 0),
                    onPickTime: () async {
                      final t = await showTimePicker(context: context, initialTime: _time, helpText: 'Daily reminder time');
                      if (t != null) setState(() => _time = t);
                    },
                    onEnable: () => _finish(reminders: true),
                    onSkip: () => _finish(reminders: false),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Scrollable content with step dots and actions pinned to the bottom.
class _Page extends StatelessWidget {
  const _Page({required this.step, required this.body, required this.actions, this.onBack});
  final int step;
  final Widget body;
  final Widget actions;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 20, 0),
          child: SizedBox(
            height: 48,
            child: Row(
              children: [
                if (onBack != null)
                  IconButton(tooltip: 'Back', onPressed: onBack, icon: const Icon(Icons.arrow_back_rounded))
                else
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: Row(
                      children: [
                        Icon(Icons.eco_rounded, color: t.colorScheme.primary),
                        const SizedBox(width: 6),
                        Text('Leafmood', style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
                const Spacer(),
                Text('${step + 1} / 2',
                    style: t.textTheme.labelLarge?.copyWith(color: t.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
        Expanded(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(24, 4, 24, 12), child: body)),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 2; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == step ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == step ? AppColors.terracotta : t.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              actions,
            ],
          ),
        ),
      ],
    );
  }
}

class _Welcome extends StatefulWidget {
  const _Welcome({super.key, required this.onNext});
  final VoidCallback onNext;

  @override
  State<_Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<_Welcome> {
  static const _cycle = [Mood.happy, Mood.content, Mood.thirsty, Mood.wilting, Mood.happy];
  int _i = 0;
  int _bounce = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 1600), (_) {
      if (!mounted) return;
      setState(() {
        _i = (_i + 1) % _cycle.length;
        if (_i == _cycle.length - 1) _bounce++;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final mood = _cycle[_i];
    return _Page(
      step: 0,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Illustrated shelf scene
          SizedBox(
            height: 270,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(top: 0, child: Blob(color: AppColors.leaf.withValues(alpha: 0.22), size: 250, seed: 7)),
                const Positioned(left: 0, right: 0, bottom: 34, child: Shelf(height: 22)),
                const Positioned(
                  left: 4,
                  bottom: 46,
                  child: PlantAvatar(
                      style: PlantStyle.cactus, potColor: Color(0xFF6C8EAD), mood: Mood.thirsty, size: 104, stage: PlantStage.young),
                ),
                const Positioned(
                  right: 4,
                  bottom: 46,
                  child: PlantAvatar(
                    style: PlantStyle.flower,
                    potColor: Color(0xFFB76E99),
                    mood: Mood.content,
                    size: 104,
                    accessory: Accessory.bow,
                    showDrop: false,
                  ),
                ),
                Positioned(
                  bottom: 40,
                  child: AnimatedPlant(
                    style: PlantStyle.leafy,
                    potColor: const Color(0xFFD9825B),
                    mood: mood,
                    size: 170,
                    bounceKey: _bounce,
                    stage: PlantStage.blooming,
                    accessory: Accessory.sunglasses,
                  ),
                ),
                Positioned(
                  bottom: 0,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      '"${mood.message}"',
                      key: ValueKey(mood),
                      style: t.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic, color: t.colorScheme.onSurfaceVariant),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Plants that tell you when they\'re thirsty.',
            style: t.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, height: 1.15, letterSpacing: -0.5),
          ),
          const SizedBox(height: 18),
          const _Feature(
            color: Color(0xFFD6467F),
            icon: Icons.theater_comedy_rounded,
            title: 'Plants with personality',
            text: 'Each one talks in its own voice, even in reminders.',
          ),
          const _Feature(
            color: AppColors.sun,
            icon: Icons.spa_rounded,
            title: 'Grow them up',
            text: 'Water on time and they bloom and earn new looks.',
          ),
          const _Feature(
            color: AppColors.water,
            icon: Icons.lightbulb_rounded,
            title: 'Smart schedule',
            text: 'Learns each plant\'s needs and plans for your trips.',
          ),
          const _Feature(
            color: AppColors.brand,
            icon: Icons.verified_user_rounded,
            title: 'Private by design',
            text: 'No account, no ads, no internet.',
          ),
        ],
      ),
      actions: FilledButton(
        onPressed: widget.onNext,
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [Text('Get started'), SizedBox(width: 8), Icon(Icons.arrow_forward_rounded, size: 20)],
        ),
      ),
    );
  }
}

class _RemindersStep extends StatelessWidget {
  const _RemindersStep({
    super.key,
    required this.time,
    required this.onBack,
    required this.onPickTime,
    required this.onEnable,
    required this.onSkip,
  });

  final TimeOfDay time;
  final VoidCallback onBack;
  final VoidCallback onPickTime;
  final VoidCallback onEnable;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return _Page(
      step: 1,
      onBack: onBack,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 240,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Blob(color: AppColors.water.withValues(alpha: 0.14), size: 230, seed: 11),
                const PlantAvatar(style: PlantStyle.leafy, potColor: Color(0xFFD9825B), mood: Mood.thirsty, size: 170, showDrop: false),
                Positioned(
                  top: 18,
                  right: 64,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.terracotta,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: AppColors.terracotta.withValues(alpha: 0.4), blurRadius: 14, offset: const Offset(0, 5))],
                    ),
                    child: const Icon(Icons.notifications_active_rounded, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text('Never forget a drink',
              style: t.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.5)),
          const SizedBox(height: 8),
          Text(
            'Get one gentle note on days your plants need water, written in their own voice.',
            style: t.textTheme.bodyLarge?.copyWith(color: t.colorScheme.onSurfaceVariant, height: 1.4),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: AppColors.leaf.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(14)),
                    child: Icon(Icons.eco_rounded, color: t.colorScheme.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Fernando', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                        Text('I am PARCHED, darling. This is a tragedy.',
                            style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(Icons.schedule_rounded),
              title: const Text('Remind me at'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(time.format(context), style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
              onTap: onPickTime,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Android will ask whether Leafmood may send notifications. You can change this any time in Settings.',
            style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant, height: 1.4),
          ),
        ],
      ),
      actions: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: onEnable,
            icon: const Icon(Icons.notifications_active_rounded),
            label: const Text('Turn on reminders'),
          ),
          const SizedBox(height: 6),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(46)),
            onPressed: onSkip,
            child: const Text('Not now'),
          ),
        ],
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.color, required this.icon, required this.title, required this.text});
  final Color color;
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                Text(text, style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
