import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/word.dart';
import 'daily_words_service.dart';

class NotificationService {
  static const int daysAhead = 14;

  static const String _channelId = 'daily_words';
  static const String _channelName = 'Daily words';
  static const String _channelDescription =
      'Your new words and idioms, morning and afternoon';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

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

  /// Annule tout et reprogramme les notifications des [daysAhead] prochains jours.
  Future<void> scheduleUpcoming(DailyWordsService dailyService) async {
    await init();
    final now = DateTime.now();
    final days = await dailyService.getUpcoming(daysAhead, from: now);

    await _plugin.cancelAll();

    var id = 0;
    for (final day in days) {
      await _scheduleBatch(
        id++,
        day.morningUnlockAt,
        '☀️ Your morning words',
        day.morning,
        day.morningIdiom,
        now,
      );
      await _scheduleBatch(
        id++,
        day.afternoonUnlockAt,
        '🌤️ Your afternoon words',
        day.afternoon,
        day.afternoonIdiom,
        now,
      );
    }
  }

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
      notificationDetails: _details(body),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// Pour tester : affiche une notification immédiatement.
  Future<void> showTestNow() async {
    await init();
    const body = 'resilient · thrive · eager\nIdiom: "break the ice"';
    await _plugin.show(
      id: 9999,
      title: '☀️ Your morning words',
      body: body,
      notificationDetails: _details(body),
    );
  }

  NotificationDetails _details(String body) => NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(body),
    ),
    iOS: const DarwinNotificationDetails(),
  );

  String _buildBody(List<Word> words, Word? idiom) {
    final list = words.map((w) => w.word).join(' · ');
    return idiom == null ? list : '$list\nIdiom: "${idiom.word}"';
  }
}
