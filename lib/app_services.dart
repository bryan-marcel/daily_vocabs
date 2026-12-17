import 'data/database.dart';
import 'data/word_repository.dart';
import 'services/daily_words_service.dart';
import 'services/exercise_service.dart';
import 'services/notification_service.dart';
import 'services/progress_service.dart';
import 'services/settings_service.dart';
import 'services/tts_service.dart';
import 'services/widget_service.dart';

/// Regroupe tous les services de l'app (utilisé par l'UI et par la tâche de fond).
class AppServices {
  final AppDatabase db;
  final WordRepository repo;
  final SettingsService settings;
  final ProgressService progress;
  final DailyWordsService daily;
  final ExerciseService exercises;
  final NotificationService notifications;
  final WidgetService widgetService;

  TtsService? _tts;
  TtsService get tts =>
      _tts ??= TtsService(); // créé seulement si l'UI en a besoin

  AppServices._({
    required this.db,
    required this.repo,
    required this.settings,
    required this.progress,
    required this.daily,
    required this.exercises,
    required this.notifications,
    required this.widgetService,
  });

  static Future<AppServices> create() async {
    final db = AppDatabase();
    final repo = WordRepository();
    final settings = SettingsService();
    final progress = ProgressService(db);
    await progress.migrateFromPrefs();

    final daily = DailyWordsService(repo, progress, settings);
    final notifications = NotificationService();
    await notifications.init();

    return AppServices._(
      db: db,
      repo: repo,
      settings: settings,
      progress: progress,
      daily: daily,
      exercises: ExerciseService(repo, progress),
      notifications: notifications,
      widgetService: WidgetService(daily, progress),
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

  /// Enregistre les nouvelles heures, puis reprogramme notifications + widget
  Future<void> applyScheduleChange(DailySchedule schedule) async {
    await settings.setSchedule(schedule);
    await refreshSchedules();
  }

  Future<void> dispose() => db.close();
}
