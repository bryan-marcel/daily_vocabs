import 'package:daily_vocab/data/database.dart';
import 'package:daily_vocab/data/word_repository.dart';
import 'package:daily_vocab/services/daily_words_service.dart';
import 'package:daily_vocab/services/exercise_service.dart';
import 'package:daily_vocab/services/favorites_service.dart';
import 'package:daily_vocab/services/notification_service.dart';
import 'package:daily_vocab/services/progress_service.dart';
import 'package:daily_vocab/services/settings_service.dart';
import 'package:daily_vocab/services/streak_service.dart';
import 'package:daily_vocab/services/tts_service.dart';
import 'package:daily_vocab/services/widget_service.dart';

/// Regroupe tous les services de l'app (utilisé par l'UI et par la tâche de fond).
class AppServices {
  final AppDatabase db;
  final WordRepository repo;
  final SettingsService settings;
  final StreakService streak;
  final ProgressService progress;
  final DailyWordsService daily;
  final ExerciseService exercises;
  final NotificationService notifications;
  final WidgetService widgetService;
  final FavoritesService favorites;

  TtsService? _tts;
  TtsService get tts =>
      _tts ??= TtsService(); // créé seulement si l'UI en a besoin

  AppServices._({
    required this.db,
    required this.repo,
    required this.settings,
    required this.streak,
    required this.progress,
    required this.daily,
    required this.exercises,
    required this.notifications,
    required this.widgetService,
    required this.favorites,
  });

  static Future<AppServices> create() async {
    final db = AppDatabase();
    final repo = WordRepository();
    final settings = SettingsService();
    final streak = StreakService();
    final progress = ProgressService(db, streak: streak);
    await progress.migrateFromPrefs();

    final daily = DailyWordsService(repo, progress, settings);
    final notifications = NotificationService(
      settings: settings,
      streak: streak,
    );
    await notifications.init();

    final favorites = FavoritesService(db);

    return AppServices._(
      db: db,
      repo: repo,
      settings: settings,
      streak: streak,
      progress: progress,
      daily: daily,
      exercises: ExerciseService(repo, progress),
      notifications: notifications,
      widgetService: WidgetService(daily, progress, streak),
      favorites: favorites,
    );
  }

  Future<bool> isNewLearner() async =>
      (await progress.learnedIdsNewestFirst()).isEmpty;

  /// Reprogramme les notifications et met à jour le widget à partir des tirages actuels.
  Future<void> refreshSchedules() async {
    await notifications.scheduleUpcoming(daily);
    await widgetService.refresh();
  }

  /// Enregistre le niveau, refait les tirages à venir, puis notifications + widget.
  Future<void> applyLevelChange(
    LearnerLevel level, {
    bool includeToday = false,
  }) async {
    await settings.setLevel(level);
    await daily.resetUpcoming(includeToday: includeToday);
    await refreshSchedules();
  }

  /// Enregistre les nouvelles heures, puis reprogramme notifications + widget.
  Future<void> applyScheduleChange(DailySchedule schedule) async {
    await settings.setSchedule(schedule);
    await refreshSchedules();
  }

  /// Enregistre le rappel du soir, puis reprogramme les notifications.
  Future<void> applyReminderChange(ReminderSettings reminder) async {
    await settings.setReminder(reminder);
    await notifications.scheduleUpcoming(daily);
  }

  Future<void> dispose() => db.close();
}
