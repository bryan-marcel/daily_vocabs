import 'package:daily_vocab/models/word.dart';
import 'package:daily_vocab/services/daily_words_service.dart';
import 'package:daily_vocab/services/settings_service.dart';
import 'package:daily_vocab/services/streak_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static const int daysAhead = 14;

  static const String _wordsChannelId = 'daily_words';
  static const String _wordsChannelName = 'Daily words';
  static const String _wordsChannelDescription =
      'Your new words and idioms, morning and afternoon';

  static const String _reminderChannelId = 'daily_reminder';
  static const String _reminderChannelName = 'Daily reminder';
  static const String _reminderChannelDescription =
      "An evening reminder if you haven't studied that day";

  final SettingsService _settings;
  final StreakService _streak;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  NotificationService({
    required this._settings,
    required this._streak,
  });

  Future<void> init() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return false;
  }

  /// Annule tout et reprogramme les mots + les rappels des [daysAhead] prochains jours.
  Future<void> scheduleUpcoming(DailyWordsService dailyService) async {
    await init();
    final now = DateTime.now();
    final days = await dailyService.getUpcoming(
      daysAhead,
      from: now,
    ); // relit aussi les préférences
    final reminder = await _settings.getReminder();
    final streak = await _streak.get(now: now);

    await _plugin.cancelAll();

    var id = 0;
    for (var i = 0; i < days.length; i++) {
      final day = days[i];
      await _scheduleBatch(
        id++,
        day.morningUnlockAt,
        'Your morning words',
        day.morning,
        day.morningIdiom,
        now,
      );
      await _scheduleBatch(
        id++,
        day.afternoonUnlockAt,
        'Your afternoon words',
        day.afternoon,
        day.afternoonIdiom,
        now,
      );

      final isToday = i == 0;
      if (reminder.enabled && !(isToday && streak.activeToday)) {
        // Le nombre de jours n'est connu avec certitude que pour aujourd'hui.
        await _scheduleReminder(
          day.date,
          reminder.minutes,
          streakDays: isToday ? streak.current : 0,
          now: now,
        );
      }
    }
  }

  /// Annule le rappel d'un jour donné (appelé dès que la journée est validée).
  Future<void> cancelReminderFor(DateTime day) async {
    await init();
    await _plugin.cancel(id: _reminderId(day));
  }

  /// Pour tester : affiche une notification de mots immédiatement.
  Future<void> showTestNow() async {
    await init();
    const body = 'resilient · thrive · eager\nIdiom: "break the ice"';
    await _plugin.show(
      id: 9999,
      title: 'Your morning words',
      body: body,
      notificationDetails: _details(body, reminder: false),
    );
  }

  /// Pour tester : affiche le rappel du soir immédiatement.
  Future<void> showReminderTestNow() async {
    await init();
    const body =
        "You haven't studied today yet. Open your words or do a quick review.";
    await _plugin.show(
      id: 9998,
      title: "Don't lose your 5-day streak",
      body: body,
      notificationDetails: _details(body, reminder: true),
    );
  }

  // ---------- Interne ----------

  /// Identifiant unique par date (ex: 17/12/2026 → 361217), pour pouvoir annuler le rappel d'un jour précis.
  static int _reminderId(DateTime day) =>
      100000 + (day.year % 100) * 10000 + day.month * 100 + day.day;

  Future<void> _scheduleBatch(
    int id,
    DateTime at,
    String title,
    List<Word> words,
    Word? idiom,
    DateTime now,
  ) async {
    if (!at.isAfter(now)) return; // heure déjà passée aujourd'hui

    final body = _buildBody(words, idiom);
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      // instant exact, calculé depuis l'heure locale du téléphone
      scheduledDate: tz.TZDateTime.from(at, tz.UTC),
      notificationDetails: _details(body, reminder: false),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> _scheduleReminder(
    DateTime day,
    int minutes, {
    required int streakDays,
    required DateTime now,
  }) async {
    final at = DateTime(
      day.year,
      day.month,
      day.day,
      minutes ~/ 60,
      minutes % 60,
    );
    if (!at.isAfter(now)) return;

    final title = streakDays > 0
        ? "Don't lose your $streakDays-day streak"
        : 'Your English words are waiting';
    final body = streakDays > 0
        ? "You haven't studied today yet. Open your words or do a quick review."
        : "Take two minutes to discover today's words and keep learning.";

    await _plugin.zonedSchedule(
      id: _reminderId(day),
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.UTC),
      notificationDetails: _details(body, reminder: true),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  NotificationDetails _details(String body, {required bool reminder}) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          reminder ? _reminderChannelId : _wordsChannelId,
          reminder ? _reminderChannelName : _wordsChannelName,
          channelDescription: reminder
              ? _reminderChannelDescription
              : _wordsChannelDescription,
          importance: reminder ? Importance.defaultImportance : Importance.high,
          priority: reminder ? Priority.defaultPriority : Priority.high,
          styleInformation: BigTextStyleInformation(body),
        ),
        iOS: const DarwinNotificationDetails(),
      );

  String _buildBody(List<Word> words, Word? idiom) {
    final list = words.map((w) => w.word).join(' · ');
    return idiom == null ? list : '$list\nIdiom: "${idiom.word}"';
  }
}
