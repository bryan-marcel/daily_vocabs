import 'dart:ui';

import 'package:daily_vocab/data/database.dart';
import 'package:daily_vocab/data/word_repository.dart';
import 'package:daily_vocab/services/daily_words_service.dart';
import 'package:daily_vocab/services/notification_service.dart';
import 'package:daily_vocab/services/progress_service.dart';
import 'package:daily_vocab/services/widget_service.dart';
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

    final db = AppDatabase();
    try {
      final progress = ProgressService(db);
      final repo = WordRepository();
      final daily = DailyWordsService(repo, progress);

      final notifications = NotificationService();
      await notifications.init();
      await notifications.scheduleUpcoming(daily);

      await WidgetService(daily, progress).refresh();
      return true;
    } catch (e, st) {
      debugPrint('Background refresh failed: $e\n$st');
      return false;
    } finally {
      await db.close();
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

/// Pour tester : lance la tâche une fois, tout de suite
Future<void> runBackgroundRefreshOnce() async {
  await Workmanager().registerOneOffTask(
    'daily_refresh_test',
    dailyRefreshTask,
  );
}
