import 'dart:async';

import 'package:daily_vocab/data/word_repository.dart';
import 'package:daily_vocab/screen/today_screen.dart';
import 'package:daily_vocab/services/daily_words_service.dart';
import 'package:daily_vocab/services/exercise_service.dart';
import 'package:daily_vocab/services/notification_service.dart';
import 'package:daily_vocab/services/tts_service.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final repo = WordRepository();
  final dailyService = DailyWordsService(repo);
  final exerciseService = ExerciseService(repo, dailyService);
  final notifications = NotificationService();
  await notifications.init();

  runApp(
    VocabApp(
      dailyService: dailyService,
      exerciseService: exerciseService,
      tts: TtsService(),
    ),
  );

  // Après runApp : la demande de permission a besoin de l'écran affiché.
  unawaited(_setupNotifications(notifications, dailyService));
}

Future<void>? _setupNotifications(
  NotificationService notifications,
  DailyWordsService dailyService,
) async {
  try {
    await notifications.requestPermission();
    await notifications.scheduleUpcoming(dailyService);
    // await notifications.showTestNow();
  } catch (e, st) {
    debugPrint('Notification setup failed: $e\n$st');
  }
}

class VocabApp extends StatelessWidget {
  final DailyWordsService dailyService;
  final ExerciseService exerciseService;
  final TtsService tts;

  const VocabApp({
    super.key,
    required this.dailyService,
    required this.exerciseService,
    required this.tts,
  });

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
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
        tts: tts,
      ),
    );
  }
}
