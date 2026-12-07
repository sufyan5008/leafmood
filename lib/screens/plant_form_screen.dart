import 'package:flutter/material.dart';

import '../core/dates.dart';
import '../core/mood.dart';
import '../core/voices.dart';
import '../models/plant.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/plant_art.dart';

class PlantFormScreen extends StatefulWidget {
  const PlantFormScreen({super.key, this.plant});
  final Plant? plant;

  @override
  State<PlantFormScreen> createState() => _PlantFormScreenState();
}

class _PlantFormScreenState extends State<PlantFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(text: widget.plant?.name ?? '');
  late final TextEditingController _notes = TextEditingController(text: widget.plant?.notes ?? '');
  late PlantStyle _style = widget.plant?.style ?? PlantStyle.leafy;
  late int _pot = widget.plant?.potColor ?? 0;
  late String _room = widget.plant?.room ?? kRooms.first;
  late int _interval = widget.plant?.intervalDays ?? 7;
  late DateTime _last = widget.plant?.lastWatered ?? DateTime.now();
  late bool _remind = widget.plant?.remind ?? true;
  late Personality _personality = widget.plant?.personality ?? Personality.cheerful;

  bool get _isEdit => widget.plant != null;

  static const _presets = [(1, 'Daily'), (3, '3 days'), (7, 'Weekly'), (14, '2 weeks'), (30, 'Monthly')];

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.read(context);
    final name = _name.text.trim();
    if (_isEdit) {
      final old = widget.plant!;
      // Changing "last watered" while editing rewrites the latest record.
      var history = old.waterings;
      if (daysBetween(old.lastWatered, _last) != 0 && history.isNotEmpty) {
        history = [...history.sublist(0, history.length - 1), Watering(_last, late: history.last.late)];
      }
      await state.updatePlant(old.copyWith(
        name: name,
        style: _style,
        potColor: _pot,
        room: _room,
        intervalDays: _interval,
        lastWatered: _last,
        notes: _notes.text.trim(),
        remind: _remind,
        personality: _personality,
        clearSnooze: true,
        waterings: history,
      ));
    } else {
      await state.addPlant(Plant(
        id: AppState.newId(),
        name: name,
        style: _style,
        potColor: _pot,
        room: _room,
        intervalDays: _interval,
        lastWatered: _last,
        createdAt: DateTime.now(),
        notes: _notes.text.trim(),
        remind: _remind,
        personality: _personality,
      ));
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _customRoom() async {
    final c = TextEditingController();
    final room = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add a place'),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 24,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'e.g. Window sill'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx, c.text),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (room != null && room.trim().isNotEmpty) setState(() => _room = room.trim());
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _last.isAfter(now) ? now : _last,
      firstDate: addDays(now, -120),
      lastDate: now,
      helpText: 'When did you last water it?',
    );
    if (d != null) setState(() => _last = DateTime(d.year, d.month, d.day, 9));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final rooms = {...kRooms, ...AppScope.of(context).plants.map((p) => p.room), _room}.toList();
    final preview = Plant(
      id: 'preview',
      name: '',
      style: _style,
      potColor: _pot,
      room: _room,
      intervalDays: _interval,
      lastWatered: _last,
      createdAt: DateTime.now(),
    );
    final mood = statusOf(preview).mood;
    final daysAgo = daysBetween(_last, DateTime.now());

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit plant' : 'New plant')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
          children: [
            Container(
              height: 190,
              decoration: BoxDecoration(color: mood.color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(24)),
              child: Center(
                child: AnimatedPlant(
                  style: _style,
                  potColor: kPotColors[_pot],
                  mood: mood,
                  size: 170,
                  stage: widget.plant?.stage ?? PlantStage.grown,
                  accessory: widget.plant?.accessory ?? Accessory.none,
                ),
              ),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              maxLength: 24,
              decoration: const InputDecoration(
                labelText: 'Name',
                hintText: 'e.g. Fernando the fern',
                prefixIcon: Icon(Icons.badge_outlined),
                counterText: '',
              ),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Give your plant a name' : null,
            ),
            const SizedBox(height: 18),
            const SectionTitle('Personality'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final pe in Personality.values)
                  ChoiceChip(
                    avatar: Icon(pe.icon, size: 18),
                    label: Text(pe.label),
                    selected: pe == _personality,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _personality = pe),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Container(
                key: ValueKey(_personality),
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: t.colorScheme.primaryContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(Icons.chat_bubble_rounded, size: 18, color: t.colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '"${kVoices[_personality]!.sample}"  ·  "${kVoices[_personality]!.reminder.first}"',
                        style: t.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const SectionTitle('Plant type'),
            SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: PlantStyle.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final s = PlantStyle.values[i];
                  final sel = s == _style;
                  return Semantics(
                    button: true,
                    selected: sel,
                    label: s.label,
                    child: GestureDetector(
                      onTap: () => setState(() => _style = s),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 84,
                        decoration: BoxDecoration(
                          color: sel ? t.colorScheme.primaryContainer : t.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: sel ? t.colorScheme.primary : Colors.transparent, width: 2),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            PlantAvatar(style: s, potColor: kPotColors[_pot], mood: Mood.happy, size: 62),
                            Text(s.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            const SectionTitle('Pot colour'),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (var i = 0; i < kPotColors.length; i++)
                  Semantics(
                    button: true,
                    selected: i == _pot,
                    label: 'Pot colour ${i + 1}',
                    child: GestureDetector(
                      onTap: () => setState(() => _pot = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: kPotColors[i],
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: i == _pot ? t.colorScheme.primary : t.colorScheme.outlineVariant,
                            width: i == _pot ? 3 : 1,
                          ),
                        ),
                        child: i == _pot
                            ? Icon(Icons.check_rounded,
                                color: kPotColors[i].computeLuminance() < 0.4 ? Colors.white : Colors.black87, size: 20)
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const SectionTitle('Where is it?'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in rooms)
                  ChoiceChip(label: Text(r), selected: r == _room, showCheckmark: false, onSelected: (_) => setState(() => _room = r)),
                ActionChip(avatar: const Icon(Icons.add_rounded, size: 18), label: const Text('Other'), onPressed: _customRoom),
              ],
            ),
            const SizedBox(height: 18),
            SectionTitle('Water it · ${everyText(_interval).toLowerCase()}'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (d, label) in _presets)
                  ChoiceChip(label: Text(label), selected: _interval == d, showCheckmark: false, onSelected: (_) => setState(() => _interval = d)),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
              decoration: BoxDecoration(color: t.inputDecorationTheme.fillColor, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const Icon(Icons.tune_rounded),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('Custom (days)')),
                  IconButton.filledTonal(
                    tooltip: 'Fewer days',
                    onPressed: _interval > 1 ? () => setState(() => _interval--) : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text('$_interval',
                        textAlign: TextAlign.center, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'More days',
                    onPressed: _interval < 90 ? () => setState(() => _interval++) : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const SectionTitle('Last watered'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (d, label) in [(0, 'Today'), (1, 'Yesterday'), (2, '2 days ago')])
                  ChoiceChip(
                    label: Text(label),
                    selected: daysAgo == d,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _last = addDays(DateTime.now(), -d).add(const Duration(hours: 9))),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.calendar_month_rounded, size: 18),
                  label: Text(daysAgo > 2 ? shortDate(_last) : 'Pick a date'),
                  onPressed: _pickDate,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.notifications_active_outlined),
                title: const Text('Remind me'),
                subtitle: const Text('Include this plant in watering reminders'),
                value: _remind,
                onChanged: (v) => setState(() => _remind = v),
              ),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'Light, soil, where you bought it…',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check_rounded),
            label: Text(_isEdit ? 'Save changes' : 'Add to my garden'),
          ),
        ),
      ),
    );
  }
}
