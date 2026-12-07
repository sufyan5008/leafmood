import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/reminders.dart';
import 'core/theme.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await Reminders.instance.init();
  final state = await AppState.load(reminders: Reminders.instance);
  // Keep the next two weeks of reminders up to date on every launch.
  state.syncReminders();
  runApp(LeafmoodApp(state: state));
}

class LeafmoodApp extends StatelessWidget {
  const LeafmoodApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          title: 'Leafmood',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: state.settings.themeMode,
          home: state.onboarded ? const HomeScreen() : const OnboardingScreen(),
        ),
      ),
    );
  }
}
