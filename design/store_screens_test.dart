import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafmood/core/dates.dart';
import 'package:leafmood/main.dart';
import 'package:leafmood/models/plant.dart';
import 'package:leafmood/screens/plant_form_screen.dart';
import 'package:leafmood/screens/plant_screen.dart';
import 'package:leafmood/screens/vacation_screen.dart';
import 'package:leafmood/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

const d = '/Users/hashmi/Development/flutter/bin/cache/artifacts/material_fonts';
Future<void> lf(String fam, List<String> fs) async {
  final l = FontLoader(fam);
  for (final f in fs) { l.addFont(Future.value(ByteData.sublistView(File('$d/$f').readAsBytesSync()))); }
  await l.load();
}
Future<void> settle(WidgetTester t, [int ms = 900]) async { await t.pump(); await t.pump(Duration(milliseconds: ms)); }

void main() {
  testWidgets('store screens', (tester) async {
    await lf('Roboto', ['Roboto-Regular.ttf','Roboto-Medium.ttf','Roboto-Bold.ttf','Roboto-Black.ttf']);
    await lf('MaterialIcons', ['MaterialIcons-Regular.otf']);
    tester.view.physicalSize = const Size(1080, 2254); tester.view.devicePixelRatio = 2.75;
    SharedPreferences.setMockInitialValues({});
    final s = await AppState.load();
    await s.completeOnboarding();
    final now = DateTime.now();
    DateTime at(int ago) => addDays(now, -ago).add(const Duration(hours: 9));
    List<Watering> hist(int n, int every, int lastAgo, {int late = 0}) =>
        [for (var i = n; i >= 0; i--) Watering(at(lastAgo + i * every), late: i < late && i > 0)];
    Future<void> add(String n, PlantStyle st, int pot, String room, int every, List<Watering> h, Personality pe, Accessory a,
        {int snoozes = 0, String notes = ''}) async {
      await s.addPlant(Plant(id: n, name: n, style: st, potColor: pot, room: room, intervalDays: every,
          lastWatered: h.last.at, createdAt: h.first.at, personality: pe, notes: notes));
      final p = s.plantById(n)!;
      await s.updatePlant(p.copyWith(waterings: h, lastWatered: h.last.at, snoozeCount: snoozes, accessory: a));
    }
    await add('Fernando', PlantStyle.leafy, 0, 'Living room', 7, hist(6, 9, 8), Personality.dramatic, Accessory.sunglasses, snoozes: 2);
    await add('Rosie', PlantStyle.flower, 4, 'Balcony', 3, hist(20, 3, 1), Personality.poet, Accessory.star);
    await add('Spike', PlantStyle.cactus, 2, 'Office', 14, hist(3, 14, 15), Personality.grumpy, Accessory.none);
    await add('Sly', PlantStyle.snake, 1, 'Bedroom', 10, hist(8, 10, 3), Personality.chill, Accessory.bow);
    await add('Pebble', PlantStyle.succulent, 3, 'Kitchen', 12, hist(9, 12, 0), Personality.shy, Accessory.scarf);
    await add('Ivy', PlantStyle.trailing, 6, 'Living room', 5, hist(13, 5, 4), Personality.cheerful, Accessory.mustache);
    await add('Mint', PlantStyle.leafy, 7, 'Kitchen', 3, hist(3, 3, 3, late: 2), Personality.cheerful, Accessory.none);

    debugDisableShadows = false; // real soft shadows, like on a phone
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTouch;
    await tester.pumpWidget(LeafmoodApp(state: s)); await settle(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    Future<void> shot(String n) => expectLater(find.byType(MaterialApp), matchesGoldenFile('raw_screens/$n.png'));

    await shot('01_home');

    nav.push(MaterialPageRoute(builder: (_) => const PlantScreen(plantId: 'Fernando'))); await settle(tester);
    await shot('02_personality');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -470)); await settle(tester);
    await shot('05_smart_tip');
    nav.pop(); await settle(tester);

    nav.push(MaterialPageRoute(builder: (_) => const PlantScreen(plantId: 'Rosie'))); await settle(tester);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -440)); await settle(tester);
    await shot('03_growth');
    nav.pop(); await settle(tester);

    nav.push(MaterialPageRoute(builder: (_) => const PlantScreen(plantId: 'Mint'))); await settle(tester);
    await tester.tap(find.text('Water now')); await tester.pump(); await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 400)); await tester.pump(const Duration(milliseconds: 400));
    await shot('04_celebrate');
    await tester.tap(find.text('Yay!')); await settle(tester);
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last)).clearSnackBars();
    nav.pop(); await settle(tester);

    await s.startVacation(addDays(now, 3), addDays(now, 13));
    nav.push(MaterialPageRoute(builder: (_) => const VacationScreen())); await settle(tester);
    await shot('06_vacation');
    nav.pop(); await settle(tester);
    await s.endVacation();

    nav.push(MaterialPageRoute(builder: (_) => const PlantFormScreen())); await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Spike Jr.');
    await tester.tap(find.text('Grumpy')); await settle(tester);
    FocusManager.instance.primaryFocus?.unfocus(); await settle(tester);
    await tester.tap(find.text('Cactus')); await settle(tester);
    await shot('07_personality_pick');
    nav.pop(); await settle(tester);

    await s.updateSettings(s.settings.copyWith(themeMode: ThemeMode.dark)); await settle(tester);
    await shot('08_dark');
    debugDisableShadows = true;
  });
}
