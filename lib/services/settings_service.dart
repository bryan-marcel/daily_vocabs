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

class SettingsService {
  static const String _levelKey = 'learner_level';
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
}
