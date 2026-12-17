import 'package:shared_preferences/shared_preferences.dart';

class StreakInfo {
  final int current;
  final int best;
  final String? lastActiveDay;
  final bool activeToday;

  const StreakInfo({
    required this.current,
    required this.best,
    required this.lastActiveDay,
    required this.activeToday,
  });
}

/// Série de jours consécutifs avec au moins une activité (mots vus ou exercice).
class StreakService {
  static const String _lastDayKey = 'streak_last_day';
  static const String _currentKey = 'streak_current';
  static const String _bestKey = 'streak_best';

  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static String _yesterdayKey(DateTime d) =>
      _key(DateTime(d.year, d.month, d.day - 1));

  Future<StreakInfo> get({DateTime? now}) async {
    final moment = now ?? DateTime.now();
    final prefs = await SharedPreferences.getInstance();

    final last = prefs.getString(_lastDayKey);
    final current = prefs.getInt(_currentKey) ?? 0;
    final best = prefs.getInt(_bestKey) ?? 0;
    final todayKey = _key(moment);

    // La série est encore "vivante" si le dernier jour actif est aujourd'hui ou hier.
    final alive = last == todayKey || last == _yesterdayKey(moment);
    return StreakInfo(current: alive ? current : 0, best: best, lastActiveDay: last, activeToday: last == todayKey);
  }

  /// Marge aujourd'hui comme actif. sans effet si c'est déjà fait aujourd'hui.
  Future<void> markActive({DateTime? now}) async {
    final moment = now ?? DateTime.now();
    final prefs = await SharedPreferences.getInstance();

    final todayKey = _key(moment);
    final last = prefs.getString(_lastDayKey);
    if (last == todayKey) return;

    final current = prefs.getInt(_currentKey) ?? 0;
    final next = last == _yesterdayKey(moment) ? current + 1 : 1;
    final best = prefs.getInt(_bestKey) ?? 0;

    await prefs.setInt(_currentKey, next);
    await prefs.setString(_lastDayKey, todayKey);
    if (next > best) await prefs.setInt(_bestKey, next);
  }
}
