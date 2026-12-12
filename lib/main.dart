import 'dart:async';

import 'package:daily_vocab/data/database.dart';
import 'package:daily_vocab/data/word_repository.dart';
import 'package:daily_vocab/screen/today_screen.dart';
import 'package:daily_vocab/services/daily_words_service.dart';
import 'package:daily_vocab/services/exercise_service.dart';
import 'package:daily_vocab/services/notification_service.dart';
import 'package:daily_vocab/services/progress_service.dart';
import 'package:daily_vocab/services/tts_service.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = AppDatabase();
  final progress = ProgressService(db);
  await progress.migrateFromPrefs();
  // await progress.debugMakeAllDue(); // ← décommente pour tester les révisions

  final repo = WordRepository();
  final dailyService = DailyWordsService(repo, progress);
  final exerciseService = ExerciseService(repo, progress);
  final notifications = NotificationService();
  await notifications.init();

  runApp(
    VocabApp(
      dailyService: dailyService,
      exerciseService: exerciseService,
      progress: progress,
      tts: TtsService(),
    ),
  );

  // Après runApp : la demande de permission a besoin de l'écran affiché.
  unawaited(_setupNotifications(notifications, dailyService));
}

Future<void> _setupNotifications(
  NotificationService notifications,
  DailyWordsService dailyService,
) async {
  try {
    await notifications.requestPermission();
    await notifications.scheduleUpcoming(dailyService);
  } catch (e, st) {
    debugPrint('Notification setup failed: $e\n$st');
  }
}

class VocabApp extends StatelessWidget {
  final DailyWordsService dailyService;
  final ExerciseService exerciseService;
  final ProgressService progress;
  final TtsService tts;

  const VocabApp({
    super.key,
    required this.dailyService,
    required this.exerciseService,
    required this.progress,
    required this.tts,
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
      home: TodayScreen(
        dailyService: dailyService,
        exerciseService: exerciseService,
        progress: progress,
        tts: tts,
      ),
    );
  }
}
