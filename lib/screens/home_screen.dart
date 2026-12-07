import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../core/mood.dart';
import '../core/smart.dart';
import '../core/theme.dart';
import '../core/voices.dart';
import '../models/plant.dart';
import '../state/app_state.dart';
import '../widgets/decor.dart';
import '../widgets/plant_art.dart';
import 'insights_screen.dart';
import 'plant_form_screen.dart';
import 'plant_screen.dart';
import 'settings_screen.dart';
import 'vacation_screen.dart';

/// App shell: garden, insights and settings tabs with a floating bar.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  void _add() => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlantFormScreen()));

  @override
  Widget build(BuildContext context) {
    final hasPlants = AppScope.of(context).plants.isNotEmpty;
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _tab,
        children: [
          _GardenTab(onAdd: _add),
          const InsightsScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: _FloatingBar(
        index: _tab,
        onTab: (i) => setState(() => _tab = i),
        onAdd: hasPlants ? _add : null,
      ),
    );
  }
}

class _FloatingBar extends StatelessWidget {
  const _FloatingBar({required this.index, required this.onTab, required this.onAdd});
  final int index;
  final ValueChanged<int> onTab;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    const items = [
      (Icons.local_florist_outlined, Icons.local_florist_rounded, 'Garden'),
      (Icons.insights_outlined, Icons.insights_rounded, 'Insights'),
      (Icons.tune_outlined, Icons.tune_rounded, 'Settings'),
    ];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 66,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF222A24) : AppColors.paper,
                  borderRadius: BorderRadius.circular(33),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6B4E2E).withValues(alpha: dark ? 0.4 : 0.16),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Expanded(
                        child: Tooltip(
                          message: items[i].$3,
                          child: Semantics(
                            button: true,
                            selected: i == index,
                            label: items[i].$3,
                            excludeSemantics: true,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(28),
                              onTap: () => onTab(i),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                                decoration: BoxDecoration(
                                  color: i == index ? t.colorScheme.primary.withValues(alpha: 0.12) : Colors.transparent,
                                  borderRadius: BorderRadius.circular(25),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      i == index ? items[i].$2 : items[i].$1,
                                      color: i == index ? t.colorScheme.primary : t.colorScheme.onSurfaceVariant,
                                    ),
                                    if (i == index) ...[
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          items[i].$3,
                                          overflow: TextOverflow.fade,
                                          softWrap: false,
                                          style: TextStyle(color: t.colorScheme.primary, fontWeight: FontWeight.w800),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (onAdd != null) ...[
              const SizedBox(width: 12),
              SizedBox(
                width: 66,
                height: 66,
                child: FloatingActionButton(
                  heroTag: 'add',
                  tooltip: 'Add plant',
                  elevation: 3,
                  onPressed: onAdd,
                  child: const Icon(Icons.add_rounded, size: 32),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GardenTab extends StatefulWidget {
  const _GardenTab({required this.onAdd});
  final VoidCallback onAdd;

  @override
  State<_GardenTab> createState() => _GardenTabState();
}

class _GardenTabState extends State<_GardenTab> {
  Future<void> _water(Plant p) async {
    final state = AppScope.read(context);
    final before = await state.water(p.id);
    if (!mounted || before == null) return;
    final after = state.plantById(p.id)!;
    final grew = after.stage.index > before.stage.index;
    final unlocked = after.unlocked.length > before.unlocked.length;
    final msg = grew
        ? '🌱 ${p.name} grew into a ${after.stage.label.toLowerCase()}!'
        : unlocked
            ? '🎁 ${p.name} unlocked the ${after.unlocked.last.label.toLowerCase()}! Open it to try it on.'
            : '${p.name}: "${thanksLine(after)}"';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        action: SnackBarAction(label: 'Undo', onPressed: () => state.revert([before])),
      ));
  }

  Future<void> _waterAll() async {
    final state = AppScope.read(context);
    final before = await state.waterAllDue();
    if (!mounted || before.isEmpty) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(before.length == 1 ? '1 plant watered 💧' : '${before.length} plants watered 💧'),
        action: SnackBarAction(label: 'Undo', onPressed: () => state.revert(before)),
      ));
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = Theme.of(context);
    final all = state.plants;
    final rooms = {for (final p in all) p.room}.toList()..sort();
    final due = all.where((p) => statusOf(p).isDue).toList()
      ..sort((a, b) => statusOf(a).daysUntilDue.compareTo(statusOf(b).daysUntilDue));

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _greeting(),
                      style: t.textTheme.bodyLarge?.copyWith(color: t.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      'Your garden',
                      style: t.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.5),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Vacation mode',
                style: IconButton.styleFrom(
                  backgroundColor: t.cardTheme.color,
                  foregroundColor: t.colorScheme.primary,
                  fixedSize: const Size(50, 50),
                ),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VacationScreen())),
                icon: const Icon(Icons.luggage_rounded),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (all.isEmpty)
            _EmptyGarden(onAdd: widget.onAdd)
          else ...[
            if (state.settings.hasVacation) ...[
              _VacationBanner(from: state.settings.awayFrom!, to: state.settings.awayTo!),
              const SizedBox(height: 14),
            ],
            _TodayCard(plants: all, due: due, onWaterAll: _waterAll),
            for (final room in rooms) ...[
              const SizedBox(height: 22),
              _RoomShelf(
                room: room,
                plants: all.where((p) => p.room == room).toList()
                  ..sort((a, b) => statusOf(a).daysUntilDue.compareTo(statusOf(b).daysUntilDue)),
                onWater: _water,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _EmptyGarden extends StatelessWidget {
  const _EmptyGarden({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(
      children: [
        const SizedBox(height: 30),
        SizedBox(
          height: 230,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Blob(color: AppColors.leaf.withValues(alpha: 0.22), size: 230, seed: 3),
              const AnimatedPlant(style: PlantStyle.leafy, potColor: Color(0xFFD9825B), mood: Mood.happy, size: 180),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('Your garden is empty', style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text(
          'Add your first plant and it will let you know, with its face, when it needs water.',
          textAlign: TextAlign.center,
          style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant, height: 1.45),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(240, 56)),
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add your first plant'),
        ),
      ],
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.plants, required this.due, required this.onWaterAll});
  final List<Plant> plants;
  final List<Plant> due;
  final VoidCallback onWaterAll;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final n = due.length;
    final happy = plants.length - n;
    final title = n == 0 ? 'Everyone is happy' : (n == 1 ? '1 plant needs water' : '$n plants need water');
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        decoration: const BoxDecoration(gradient: brandGradient),
        child: Stack(
          children: [
            Positioned(right: -40, top: -50, child: Blob(color: Colors.white.withValues(alpha: 0.07), size: 190, seed: 5)),
            Positioned(left: -30, bottom: -60, child: Blob(color: Colors.white.withValues(alpha: 0.05), size: 160, seed: 9)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        n == 0 ? Icons.wb_sunny_rounded : Icons.water_drop_rounded,
                        color: n == 0 ? AppColors.sun : const Color(0xFF9FD3F5),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Today · ${shortDate(DateTime.now())}',
                        style: t.textTheme.labelLarge?.copyWith(color: Colors.white70, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(title, style: t.textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(
                    '$happy of ${plants.length} ${plants.length == 1 ? 'plant feels' : 'plants feel'} good',
                    style: t.textTheme.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.82)),
                  ),
                  if (n > 0) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 64,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: due.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, i) => Container(
                          width: 64,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: PlantAvatar.of(due[i], mood: statusOf(due[i]).mood, size: 56, showDrop: false),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.terracotta,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: onWaterAll,
                      icon: const Icon(Icons.water_drop_rounded),
                      label: Text(n == 1 ? 'Water 1 plant' : 'Water all $n'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomShelf extends StatelessWidget {
  const _RoomShelf({required this.room, required this.plants, required this.onWater});
  final String room;
  final List<Plant> plants;
  final ValueChanged<Plant> onWater;

  static const double _plant = 120;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LeafHeading(
          room,
          trailing: Text(
            '${plants.length} ${plants.length == 1 ? 'plant' : 'plants'}',
            style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
          ),
        ),
        SizedBox(
          height: 222,
          child: Stack(
            children: [
              const Positioned(left: 0, right: 0, top: _plant - 8, child: Shelf(height: 20)),
              ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: plants.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, i) => _ShelfPlant(plant: plants[i], size: _plant, onWater: () => onWater(plants[i])),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ShelfPlant extends StatelessWidget {
  const _ShelfPlant({required this.plant, required this.size, required this.onWater});
  final Plant plant;
  final double size;
  final VoidCallback onWater;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final st = statusOf(plant);
    return SizedBox(
      width: size + 16,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantScreen(plantId: plant.id))),
        child: Column(
          children: [
            SizedBox(
              height: size,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(left: 8, bottom: -6, child: PlantAvatar.of(plant, mood: st.mood, size: size)),
                  if (scheduleTip(plant) != null)
                    const Positioned(
                      left: 4,
                      top: 6,
                      child: Tooltip(
                        message: 'Smart schedule tip',
                        child: Icon(Icons.lightbulb_rounded, size: 20, color: Color(0xFFE0A100)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Text(
              plant.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: st.mood.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      st.shortLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: st.mood.color, fontSize: 11.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                SizedBox(
                  width: 32,
                  height: 32,
                  child: IconButton.filled(
                    padding: EdgeInsets.zero,
                    tooltip: 'Water ${plant.name}',
                    style: IconButton.styleFrom(
                      backgroundColor: st.isDue ? AppColors.water : AppColors.water.withValues(alpha: 0.13),
                      foregroundColor: st.isDue ? Colors.white : AppColors.water,
                    ),
                    onPressed: onWater,
                    icon: const Icon(Icons.water_drop_rounded, size: 17),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _VacationBanner extends StatelessWidget {
  const _VacationBanner({required this.from, required this.to});
  final DateTime from;
  final DateTime to;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final started = daysBetween(from, DateTime.now()) >= 0;
    return Material(
      color: AppColors.water.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VacationScreen())),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
          child: Row(
            children: [
              const Icon(Icons.luggage_rounded, color: AppColors.water),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  started
                      ? 'Vacation mode until ${shortDate(to)}. Reminders are paused.'
                      : 'Vacation planned: ${shortDate(from)} – ${shortDate(to)}',
                  style: t.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
