import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../core/mood.dart';
import '../core/seasons.dart';
import '../core/smart.dart';
import '../core/theme.dart';
import '../core/voices.dart';
import '../models/plant.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/decor.dart';
import '../widgets/plant_art.dart';
import 'plant_form_screen.dart';

class PlantScreen extends StatefulWidget {
  const PlantScreen({super.key, required this.plantId});
  final String plantId;

  @override
  State<PlantScreen> createState() => _PlantScreenState();
}

class _PlantScreenState extends State<PlantScreen> {
  int _bounce = 0;

  Future<void> _water(Plant p) async {
    final state = AppScope.read(context);
    final before = await state.water(p.id);
    if (!mounted || before == null) return;
    setState(() => _bounce++);
    final after = state.plantById(p.id)!;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('${p.name}: "${thanksLine(after)}"'),
        action: SnackBarAction(label: 'Undo', onPressed: () => state.revert([before])),
      ));
    await _celebrate(before, after);
  }

  /// Shows a little celebration when watering made the plant grow or
  /// unlocked a new accessory.
  Future<void> _celebrate(Plant before, Plant after) async {
    final grew = after.stage.index > before.stage.index;
    final newItems = after.unlocked.where((a) => !before.unlocked.contains(a)).toList();
    if (!grew && newItems.isEmpty) return;
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    final t = Theme.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.celebration_rounded, color: AppColors.sun, size: 36),
        title: Text(grew ? '${after.name} grew!' : 'New accessory unlocked!', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PlantAvatar.of(
              after.copyWith(accessory: newItems.isNotEmpty ? newItems.last : after.accessory),
              mood: Mood.happy,
              size: 150,
              showDrop: false,
            ),
            const SizedBox(height: 8),
            Text(
              grew
                  ? 'Your care paid off: ${after.name} is now a ${after.stage.label.toLowerCase()}.'
                  : '${after.name} earned the ${newItems.last.label.toLowerCase()}.',
              textAlign: TextAlign.center,
              style: t.textTheme.bodyLarge,
            ),
            if (grew && newItems.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Also unlocked: ${newItems.map((a) => a.label).join(', ')}',
                  textAlign: TextAlign.center, style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
            ],
          ],
        ),
        actions: [
          if (newItems.isNotEmpty)
            TextButton(
              onPressed: () {
                AppScope.read(context).setAccessory(after.id, newItems.last);
                Navigator.pop(ctx);
              },
              child: Text('Wear ${newItems.last.label.toLowerCase()}'),
            ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Yay!'),
          ),
        ],
      ),
    );
  }

  Future<void> _snooze(Plant p) async {
    await AppScope.read(context).snooze(p.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('${p.name}: "${snoozeLine(p)}"')));
  }

  Future<void> _delete(Plant p) async {
    final ok = await confirm(
      context,
      title: 'Remove ${p.name}?',
      message: 'This removes the plant and its watering history from this device.',
      action: 'Remove',
    );
    if (!ok || !mounted) return;
    final state = AppScope.read(context);
    final index = state.plants.indexWhere((e) => e.id == p.id);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    await state.deletePlant(p.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('${p.name} removed'),
        action: SnackBarAction(label: 'Undo', onPressed: () => state.restorePlant(p, index)),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = state.plantById(widget.plantId);
    if (p == null) return const Scaffold(body: SizedBox());
    final t = Theme.of(context);
    final st = statusOf(p);
    final history = p.waterings.reversed.toList();
    final tip = scheduleTip(p);
    final hemi = state.settings.hemisphere;
    final season = hemi == Hemisphere.off ? null : seasonOf(DateTime.now(), hemi);

    return Scaffold(
      appBar: AppBar(
        title: Text(p.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantFormScreen(plant: p))),
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (v) {
              if (v == 'delete') _delete(p);
            },
            itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Remove plant'))],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          // Hero with speech bubble
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            decoration: BoxDecoration(
              color: t.cardTheme.color,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [BoxShadow(color: const Color(0xFF6B4E2E).withValues(alpha: 0.10), blurRadius: 18, offset: const Offset(0, 6))],
            ),
            child: Column(
              children: [
                _SpeechBubble(text: moodLine(p, st.mood), personality: p.personality),
                const SizedBox(height: 4),
                SizedBox(
                  height: 220,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Blob(color: st.mood.color.withValues(alpha: 0.16), size: 230, seed: p.id.hashCode % 50),
                      AnimatedPlant(
                        style: p.style,
                        potColor: p.color,
                        mood: st.mood,
                        size: 200,
                        bounceKey: _bounce,
                        stage: p.stage,
                        accessory: p.accessory,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    Pill(label: st.mood.label, color: st.mood.color, icon: Icons.favorite_rounded),
                    Pill(label: p.stage.label, color: AppColors.brand, icon: Icons.spa_rounded),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _QuickInfo(icon: Icons.event_rounded, label: 'Next', value: st.line.replaceFirst('Water ', '')),
                    const SizedBox(width: 8),
                    _QuickInfo(icon: Icons.event_repeat_rounded, label: 'Schedule', value: everyText(p.currentInterval)),
                    const SizedBox(width: 8),
                    _QuickInfo(icon: Icons.meeting_room_outlined, label: 'Room', value: p.room),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.water, foregroundColor: Colors.white),
            onPressed: () => _water(p),
            icon: const Icon(Icons.water_drop_rounded),
            label: const Text('Water now'),
          ),
          if (st.daysUntilDue <= 1 && daysBetween(p.lastWatered, DateTime.now()) != 0) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _snooze(p),
              icon: const Icon(Icons.snooze_rounded),
              label: const Text('Soil still damp? Remind me tomorrow'),
            ),
          ],
          if (tip != null) ...[
            const SizedBox(height: 16),
            _TipCard(plant: p, tip: tip),
          ],
          const SizedBox(height: 20),
          const SectionTitle('Growth'),
          _GrowthCard(plant: p),
          const SizedBox(height: 20),
          SectionTitle('Wardrobe · ${p.unlocked.length - 1} of ${Accessory.values.length - 1} unlocked'),
          _Wardrobe(plant: p),
          const SizedBox(height: 20),
          const SectionTitle('Care'),
          Card(
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.event_repeat_rounded,
                  label: 'Watering',
                  value: everyText(p.intervalDays),
                  sub: season != null && p.currentInterval != p.intervalDays
                      ? '${season.label}: every ${p.currentInterval} days'
                      : null,
                ),
                _InfoRow(icon: Icons.water_drop_outlined, label: 'Last watered', value: _cap(relativeDay(p.lastWatered))),
                _InfoRow(icon: Icons.event_rounded, label: 'Next watering', value: longDate(st.dueDate)),
                _InfoRow(icon: Icons.meeting_room_outlined, label: 'Room', value: p.room),
                _InfoRow(icon: p.personality.icon, label: 'Personality', value: p.personality.label),
                _InfoRow(
                  icon: p.remind ? Icons.notifications_active_outlined : Icons.notifications_off_outlined,
                  label: 'Reminders',
                  value: p.remind ? 'On' : 'Off',
                ),
              ],
            ),
          ),
          if (p.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 20),
            const SectionTitle('Notes'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(p.notes, style: t.textTheme.bodyLarge?.copyWith(height: 1.4)),
              ),
            ),
          ],
          const SizedBox(height: 20),
          SectionTitle('Watering history · ${history.length}'),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < history.length && i < 30; i++)
                  ListTile(
                    dense: true,
                    leading: Icon(Icons.water_drop_rounded, color: history[i].late ? AppColors.sun : AppColors.water),
                    title: Text(longDate(history[i].at), style: const TextStyle(fontWeight: FontWeight.w600)),
                    trailing: Text(
                      i == history.length - 1 ? 'When added' : (history[i].late ? 'A bit late' : 'On time'),
                      style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({required this.text, required this.personality});
  final String text;
  final Personality personality;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final bg = t.brightness == Brightness.dark ? t.colorScheme.surfaceContainerHighest : Colors.white;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 3))],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(personality.icon, size: 18, color: t.colorScheme.primary),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
                ),
              ),
            ],
          ),
        ),
        CustomPaint(size: const Size(18, 9), painter: _TailPainter(bg)),
      ],
    );
  }
}

class _TailPainter extends CustomPainter {
  _TailPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _TailPainter old) => old.color != color;
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.plant, required this.tip});
  final Plant plant;
  final ScheduleTip tip;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final state = AppScope.read(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.sun.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.sun.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb_rounded, color: Color(0xFFC98A00)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Smart tip: water every ${tip.suggested} days?',
                  style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('${tip.reason} ${plant.name} might be happier on a ${tip.suggested}-day schedule '
              '(now ${plant.intervalDays}).', style: t.textTheme.bodyMedium?.copyWith(height: 1.35)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                  onPressed: () => state.dismissTip(plant.id, tip.suggested),
                  child: Text('Keep ${plant.intervalDays} days'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                  onPressed: () async {
                    await state.applyTip(plant.id, tip.suggested);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${plant.name} will now be watered every ${tip.suggested} days')),
                      );
                    }
                  },
                  child: Text('Use ${tip.suggested} days'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GrowthCard extends StatelessWidget {
  const _GrowthCard({required this.plant});
  final Plant plant;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final stage = plant.stage;
    final next = stage.next;
    final pts = plant.carePoints;
    final progress = next == null ? 1.0 : ((pts - stage.points) / (next.points - stage.points)).clamp(0.0, 1.0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                for (final s in PlantStage.values) ...[
                  Expanded(
                    child: Column(
                      children: [
                        Opacity(
                          opacity: s.index <= stage.index ? 1 : 0.35,
                          child: PlantAvatar(
                            style: plant.style,
                            potColor: plant.color,
                            mood: Mood.happy,
                            stage: s,
                            size: 58,
                            showDrop: false,
                          ),
                        ),
                        Text(
                          s.label.split(' ').first,
                          style: t.textTheme.labelSmall?.copyWith(
                            fontWeight: s == stage ? FontWeight.w800 : FontWeight.w500,
                            color: s == stage ? AppColors.brand : t.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: AppColors.brand.withValues(alpha: 0.14),
                valueColor: const AlwaysStoppedAnimation(AppColors.brand),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              next == null
                  ? '$pts care points · fully grown and blooming!'
                  : '$pts care ${pts == 1 ? 'point' : 'points'} · ${next.points - pts} more to become ${next.label.toLowerCase()}',
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
            Text(
              'On-time watering earns 2 points, a late one earns 1.',
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _Wardrobe extends StatelessWidget {
  const _Wardrobe({required this.plant});
  final Plant plant;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final state = AppScope.read(context);
    return SizedBox(
      height: 118,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: Accessory.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final a = Accessory.values[i];
          final open = plant.carePoints >= a.points;
          final worn = plant.accessory == a;
          return Semantics(
            button: open,
            selected: worn,
            label: open ? a.label : '${a.label}, locked',
            child: GestureDetector(
              onTap: open
                  ? () => state.setAccessory(plant.id, a)
                  : () => ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(
                      content: Text('${a.label} unlocks at ${a.points} care points (${plant.name} has ${plant.carePoints}).'),
                    )),
              child: Container(
                width: 88,
                decoration: BoxDecoration(
                  color: worn ? t.colorScheme.primaryContainer : t.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: worn ? t.colorScheme.primary : Colors.transparent, width: 2),
                ),
                child: Stack(
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Opacity(
                          opacity: open ? 1 : 0.3,
                          child: PlantAvatar(
                            style: plant.style,
                            potColor: plant.color,
                            mood: Mood.happy,
                            stage: plant.stage,
                            accessory: a,
                            size: 70,
                            showDrop: false,
                          ),
                        ),
                        Text(
                          open ? a.label : '${a.points} pts',
                          style: t.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    if (!open)
                      const Positioned(top: 6, right: 6, child: Icon(Icons.lock_rounded, size: 16)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value, this.sub});
  final IconData icon;
  final String label;
  final String value;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return ListTile(
      leading: Icon(icon, color: t.colorScheme.primary),
      title: Text(label),
      subtitle: sub == null ? null : Text(sub!),
      trailing: Text(value, style: t.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
    );
  }
}

class _QuickInfo extends StatelessWidget {
  const _QuickInfo({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: t.inputDecorationTheme.fillColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: t.colorScheme.primary),
            const SizedBox(height: 4),
            Text(label, style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
            Text(
              value[0].toUpperCase() + value.substring(1),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
