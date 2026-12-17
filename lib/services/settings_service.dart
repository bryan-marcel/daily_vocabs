import 'package:shared_preferences/shared_preferences.dart';

enum LearnerLevel {
  beginner(
    'Beginner',
    'A2 – B1',
    'You know basic English and want useful everyday words.',
    {'A1', 'A2', 'B1'},
  ),
  intermediate(
    'Intermediate',
    'B1 – B2',
    'You can have simple conversations and want to sound more natural.',
    {'B1', 'B2'},
  ),
  advanced(
    'Advanced',
    'B2 – C1',
    'You understand most things and want richer, more precise vocabulary.',
    {'B2', 'C1', 'C2'},
  ),
  all(
    'All levels',
    'A2 – C1',
    'A mix of everything, from easy to advanced.',
    <String>{},
  );

  const LearnerLevel(this.label, this.range, this.description, this.cefrLevels);

  final String label;
  final String range;
  final String description;
  final Set<String> cefrLevels; // vide = tous les niveaux

  bool includes(String cefr) => cefrLevels.isEmpty || cefrLevels.contains(cefr);
}

/// Heure de déblocage des deux vagues, en minutes depuis minuit (ex: 6h00 = 360).
class DailySchedule {
  final int morningMinutes;
  final int afternoonMinutes;

  const DailySchedule({
    required this.morningMinutes,
    required this.afternoonMinutes,
  });

  static const DailySchedule defaults = DailySchedule(
    morningMinutes: 6 * 60,
    afternoonMinutes: 13 * 60,
  );
  static const int minGapMinutes = 60;

  bool get isValid =>
      morningMinutes >= 0 &&
      afternoonMinutes < 24 * 60 &&
      afternoonMinutes - morningMinutes >= minGapMinutes;

  bool sameAs(DailySchedule other) =>
      morningMinutes == other.morningMinutes &&
      afternoonMinutes == other.afternoonMinutes;

  DailySchedule copyWith({int? morningMinutes, int? afternoonMinutes}) =>
      DailySchedule(
        morningMinutes: morningMinutes ?? this.morningMinutes,
        afternoonMinutes: afternoonMinutes ?? this.afternoonMinutes,
      );

  static String format(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
}

/// Rappel du soir, envoyé seulement si l'utilisateur n'a rien fait de la journée.
class ReminderSettings {
  final bool enabled;
  final int minutes;

  const ReminderSettings({required this.enabled, required this.minutes});

  static const ReminderSettings defaults = ReminderSettings(
    enabled: true,
    minutes: 20 * 60,
  );

  ReminderSettings copyWith({bool? enabled, int? minutes}) => ReminderSettings(
    enabled: enabled ?? this.enabled,
    minutes: minutes ?? this.minutes,
  );
}

class SettingsService {
  static const String _levelKey = 'learner_level';
  static const String _morningKey = 'schedule_morning_minutes';
  static const String _afternoonKey = 'schedule_afternoon_minutes';
  static const String _reminderEnabledKey = 'reminder_enabled';
  static const String _reminderMinutesKey = 'reminder_minutes';

  static const LearnerLevel defaultLevel = LearnerLevel.intermediate;

  /// null = l'utilisateur n'a jamais choisi (premier lancement).
  Future<LearnerLevel?> getLevelOrNull() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_levelKey);
    return raw == null ? null : LearnerLevel.values.asNameMap()[raw];
  }

  Future<LearnerLevel> getLevel() async =>
      await getLevelOrNull() ?? defaultLevel;

  Future<void> setLevel(LearnerLevel level) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_levelKey, level.name);
  }

  // -------- Horaires ---------------
  Future<DailySchedule> getSchedule() async {
    final prefs = await SharedPreferences.getInstance();
    final schedule = DailySchedule(
      morningMinutes:
          prefs.getInt(_morningKey) ?? DailySchedule.defaults.morningMinutes,
      afternoonMinutes:
          prefs.getInt(_afternoonKey) ??
          DailySchedule.defaults.afternoonMinutes,
    );
    return schedule.isValid ? schedule : DailySchedule.defaults;
  }

  Future<void> setSchedule(DailySchedule schedule) async {
    if (!schedule.isValid) throw ArgumentError('Invalid schedule');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_morningKey, schedule.morningMinutes);
    await prefs.setInt(_afternoonKey, schedule.afternoonMinutes);
  }

  // ------------- Rappel du soir -----------
  Future<ReminderSettings> getReminder() async {
    final prefs = await SharedPreferences.getInstance();
    final minutes =
        prefs.getInt(_reminderMinutesKey) ?? ReminderSettings.defaults.minutes;
    return ReminderSettings(
      enabled:
          prefs.getBool(_reminderEnabledKey) ??
          ReminderSettings.defaults.enabled,
      minutes: (minutes >= 0 && minutes < 24 * 60)
          ? minutes
          : ReminderSettings.defaults.minutes,
    );
  }

  Future<void> setReminder(ReminderSettings reminder) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_reminderEnabledKey, reminder.enabled);
    await prefs.setInt(_reminderMinutesKey, reminder.minutes);
  }
}
