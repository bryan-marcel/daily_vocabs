import 'dart:ui';

import 'package:daily_vocab/app_services.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

const String dailyRefreshTask = 'dailyRefresh';
const String _dailyRefreshUniqueName = 'daily_refresh';

/// Point d'entrée de la tâche de fond (tourne dans un isolate séparé, sans l'UI).
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();

    AppServices? services;
    try {
      services = await AppServices.create();

      // Niveau pas encore choisi : l'écran d'accueil s'occupera de tout.
      if (await services.settings.getLevelOrNull() == null) return true;

      await services.refreshSchedules();
      return true;
    } catch (e, st) {
      debugPrint('Background refresh failed: $e\n$st');
      return false;
    } finally {
      await services?.dispose();
    }
  });
}

Future<void> registerBackgroundTasks() async {
  await Workmanager().initialize(callbackDispatcher);
  await Workmanager().registerPeriodicTask(
    _dailyRefreshUniqueName,
    dailyRefreshTask,
    frequency: const Duration(hours: 6),
  );
}

/// Pour tester : lance la tâche une fois, tout de suite.
Future<void> runBackgroundRefreshOnce() async {
  await Workmanager().registerOneOffTask(
    'daily_refresh_test',
    dailyRefreshTask,
  );
}
