import 'dart:async';

import 'package:daily_vocab/app_services.dart';
import 'package:daily_vocab/background/background_tasks.dart';
import 'package:daily_vocab/screen/today_screen.dart';
import 'package:daily_vocab/screens/level_screen.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final services = await AppServices.create();
  // await services.progress.debugMakeAllDue(); // ← décommente pour tester les révisions

  final hasLevel = await services.settings.getLevelOrNull() != null;

  runApp(VocabApp(services: services, showOnboarding: !hasLevel));

  // Après runApp : la demande de permission a besoin de l'écran affiché.
  // Sans niveau choisi, c'est l'écran d'accueil qui programmera les notifications.
  unawaited(_setupNotifications(services, scheduleNow: hasLevel));
  unawaited(_setupBackground());
}

Future<void> _setupNotifications(
  AppServices services, {
  required bool scheduleNow,
}) async {
  try {
    await services.notifications.requestPermission();
    if (scheduleNow) {
      await services.notifications.scheduleUpcoming(services.daily);
    }
  } catch (e, st) {
    debugPrint('Notification setup failed: $e\n$st');
  }
}

Future<void> _setupBackground() async {
  try {
    await registerBackgroundTasks();
    // await runBackgroundRefreshOnce(); // ← décommente pour tester la tâche de fond
  } catch (e, st) {
    debugPrint('Background setup failed: $e\n$st');
  }
}

class VocabApp extends StatelessWidget {
  final AppServices services;
  final bool showOnboarding;

  const VocabApp({
    super.key,
    required this.services,
    required this.showOnboarding,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daily Vocab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: showOnboarding
          ? LevelScreen(services: services, isOnboarding: true)
          : TodayScreen(services: services),
    );
  }
}
