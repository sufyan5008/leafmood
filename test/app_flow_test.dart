import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafmood/core/mood.dart';
import 'package:leafmood/main.dart';
import 'package:leafmood/models/plant.dart';
import 'package:leafmood/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Two frames: one to start animations, one to finish them (the plants sway
/// forever, so pumpAndSettle would never return).
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

void main() {
  Future<AppState> start(WidgetTester tester, {bool onboarded = false}) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final state = await AppState.load(); // no reminders in tests
    if (onboarded) await state.completeOnboarding();
    await tester.pumpWidget(LeafmoodApp(state: state));
    await settle(tester);
    return state;
  }

  testWidgets('onboarding → add a plant → water it', (tester) async {
    final state = await start(tester);
    expect(find.text('Get started'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await settle(tester);
    await tester.tap(find.text('Not now'));
    await settle(tester);

    expect(find.text('Your garden is empty'), findsOneWidget);
    await tester.tap(find.text('Add your first plant'));
    await settle(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Fernando');
    await tester.scrollUntilVisible(find.text('2 days ago'), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('2 days ago'));
    await tester.tap(find.text('Add to my garden'));
    await settle(tester);

    expect(state.plants.single.name, 'Fernando');
    expect(find.text('Fernando'), findsOneWidget);
    expect(statusOf(state.plants.single).daysUntilDue, 5); // weekly, watered 2 days ago

    // Water from the card
    await tester.tap(find.byTooltip('Water Fernando'));
    await settle(tester);
    expect(statusOf(state.plants.single).mood, Mood.happy);
    expect(state.plants.single.waterings.length, 2);

    // Open the plant page
    await tester.tap(find.text('Fernando'));
    await settle(tester);
    expect(find.text('Water now'), findsOneWidget);
    expect(find.text('Growth'), findsOneWidget);
  });

  testWidgets('water all due plants', (tester) async {
    final state = await start(tester, onboarded: true);
    final old = DateTime.now().subtract(const Duration(days: 10));
    for (final n in ['Cactus', 'Basil']) {
      await state.addPlant(Plant(
        id: n,
        name: n,
        style: PlantStyle.cactus,
        potColor: 1,
        room: 'Kitchen',
        intervalDays: 3,
        lastWatered: old,
        createdAt: old,
      ));
    }
    await settle(tester);
    expect(find.text('2 plants need water'), findsOneWidget);
    await tester.tap(find.text('Water all 2'));
    await settle(tester);
    expect(state.plants.every((p) => statusOf(p).mood == Mood.happy), isTrue);
    expect(state.plants.every((p) => p.waterings.last.late), isTrue);
    expect(find.text('Everyone is happy'), findsOneWidget);

    // Every screen renders
    await tester.tap(find.byTooltip('Insights'));
    await settle(tester);
    expect(find.text('Garden happiness'), findsOneWidget);
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    expect(find.text('Watering reminders'), findsOneWidget);
  });
}
