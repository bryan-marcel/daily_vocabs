import 'dart:math';

import 'package:daily_vocab/data/word_repository.dart';
import 'package:daily_vocab/models/word.dart';
import 'package:daily_vocab/services/progress_service.dart';
import 'package:daily_vocab/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DailyWords {
  final DateTime date;
  final List<Word> morning;
  final List<Word> afternoon;
  final Word? morningIdiom;
  final Word? afternoonIdiom;
  final int morningMinutes;
  final int afternoonMinutes;

  const DailyWords({
    required this.date,
    required this.morning,
    required this.afternoon,
    required this.morningMinutes,
    required this.afternoonMinutes,
    this.morningIdiom,
    this.afternoonIdiom,
  });

  DateTime _at(int minutes) =>
      DateTime(date.year, date.month, date.day, minutes ~/ 60, minutes % 60);

  DateTime get morningUnlockAt => _at(morningMinutes);
  DateTime get afternoonUnlockAt => _at(afternoonMinutes);

  bool isMorningUnlocked(DateTime now) => !now.isBefore(morningUnlockAt);
  bool isAfternoonUnlocked(DateTime now) => !now.isBefore(afternoonUnlockAt);

  List<Word> get morningEntries => [...morning, ?morningIdiom];
  List<Word> get afternoonEntries => [...afternoon, ?afternoonIdiom];
}

class DailyWordsService {
  static const int wordsPerBatch = 3;
  static const int idiomsPerDay = 2;

  static const String _seenWordsKey = 'seen_word_ids';
  static const String _seenIdiomsKey = 'seen_idiom_ids';
  static const String _dailyPrefix = 'daily_';

  final WordRepository _repo;
  final ProgressService _progress;
  final SettingsService _settings;

  DailyWordsService(this._repo, this._progress, this._settings);

  // Verrou simple : les opérations s'exécutent l'une après l'autre.
  Future<void> _lock = Future.value();

  Future<T> _synchronized<T>(Future<T> Function() action) {
    final result = _lock.then((_) => action());
    _lock = result.then((_) {}, onError: (_) {});
    return result;
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// [now] est paramétrable pour tester (ex: simuler 15h).
  Future<DailyWords> getToday({DateTime? now}) {
    final moment = now ?? DateTime.now();
    final today = _startOfDay(moment);
    return _synchronized(() async {
      await (await SharedPreferences.getInstance()).reload();
      final level = await _settings.getLevel();
      final schedule = await _settings.getSchedule();
      final result = await _getOrCreate(today, level, schedule);
      await _cleanupPastSets(today);
      await _recordUnlocked(result, moment);
      return result;
    });
  }

  /// Prépare (ou relit) les tirages de [days] jours à partir d'aujourd'hui.
  Future<List<DailyWords>> getUpcoming(int days, {DateTime? from}) {
    final start = _startOfDay(from ?? DateTime.now());
    return _synchronized(() async {
      await (await SharedPreferences.getInstance()).reload();
      final level = await _settings.getLevel();
      final schedule = await _settings.getSchedule();
      final result = <DailyWords>[];
      for (var i = 0; i < days; i++) {
        result.add(
          await _getOrCreate(
            DateTime(start.year, start.month, start.day + i),
            level,
            schedule,
          ),
        );
      }
      await _cleanupPastSets(start);
      return result;
    });
  }

  /// Efface les tirages des jours à venir (après un changement de niveau) et remet
  /// leurs mots dans la réserve, puisqu'ils n'ont jamais été montrés.
  /// [includeToday] : efface aussi le tirage d'aujourd'hui (nouvel utilisateur).
  Future<void> resetUpcoming({bool includeToday = false, DateTime? now}) {
    final todayKey = _dateKey(_startOfDay(now ?? DateTime.now()));
    return _synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();

      final keys = prefs.getKeys().where((k) {
        if (!k.startsWith(_dailyPrefix)) return false;
        final cmp = k.substring(_dailyPrefix.length).compareTo(todayKey);
        return includeToday ? cmp >= 0 : cmp > 0;
      }).toList();

      final released = <String>{};
      for (final k in keys) {
        released.addAll(prefs.getStringList(k) ?? const <String>[]);
        await prefs.remove(k);
      }

      for (final seenKey in [_seenWordsKey, _seenIdiomsKey]) {
        final seen = prefs.getStringList(seenKey);
        if (seen != null) {
          await prefs.setStringList(
            seenKey,
            seen.where((id) => !released.contains(id)).toList(),
          );
        }
      }
    });
  }

  Future<void> _recordUnlocked(DailyWords day, DateTime now) async {
    final unlocked = <String>[
      if (day.isMorningUnlocked(now)) ...day.morningEntries.map((e) => e.id),
      if (day.isAfternoonUnlocked(now))
        ...day.afternoonEntries.map((e) => e.id),
    ];
    await _progress.addUnlocked(unlocked, now: now);
  }

  Future<DailyWords> _getOrCreate(
    DateTime day,
    LearnerLevel level,
    DailySchedule schedule,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await _repo.getAll();
    final byId = {for (final e in all) e.id: e};
    final words = all.where((e) => e.type == EntryType.word).toList();
    final idioms = all.where((e) => e.type == EntryType.idiom).toList();

    final wordsNeeded = wordsPerBatch * 2;
    final idiomsNeeded = idioms.isEmpty ? 0 : idiomsPerDay;
    final key = '$_dailyPrefix${_dateKey(day)}';

    // Ordre enregistré : 6 mots, puis idiom du matin, puis idiom de l'après-midi.
    final stored = prefs.getStringList(key);
    final List<String> ids;
    if (stored != null &&
        stored.length == wordsNeeded + idiomsNeeded &&
        stored.every(byId.containsKey)) {
      ids = stored;
    } else {
      final seed = day.year * 10000 + day.month * 100 + day.day;
      final pickedWords = await _pick(
        prefs,
        words,
        wordsNeeded,
        seed,
        _seenWordsKey,
        level,
      );
      final pickedIdioms = idiomsNeeded == 0
          ? <String>[]
          : await _pick(
              prefs,
              idioms,
              idiomsNeeded,
              seed + 7919,
              _seenIdiomsKey,
              level,
            );
      ids = [...pickedWords, ...pickedIdioms];
      await prefs.setStringList(key, ids);
    }

    final entries = ids.map((id) => byId[id]!).toList();
    final idiomEntries = entries.sublist(wordsNeeded);
    return DailyWords(
      date: day,
      morning: entries.sublist(0, wordsPerBatch),
      afternoon: entries.sublist(wordsPerBatch, wordsNeeded),
      morningIdiom: idiomEntries.isNotEmpty ? idiomEntries[0] : null,
      afternoonIdiom: idiomEntries.length > 1 ? idiomEntries[1] : null,
      morningMinutes: schedule.morningMinutes,
      afternoonMinutes: schedule.afternoonMinutes,
    );
  }

  /// Tire [needed] entrées non vues, du niveau choisi si possible.
  /// Si le niveau n'a pas assez d'entrées, on prend dans tous les niveaux.
  /// Quand toutes les entrées possibles ont été vues, on recommence un cycle.
  Future<List<String>> _pick(
    SharedPreferences prefs,
    List<Word> source,
    int needed,
    int seed,
    String seenKey,
    LearnerLevel level,
  ) async {
    if (source.length < needed) {
      throw StateError(
        'At least $needed entries are required for $seenKey, found ${source.length}.',
      );
    }

    var candidates = source.where((e) => level.includes(e.level)).toList();
    if (candidates.length < needed) candidates = source;
    final candidateIds = candidates.map((e) => e.id).toSet();

    final seen = (prefs.getStringList(seenKey) ?? const <String>[]).toSet();
    var pool = candidates.where((e) => !seen.contains(e.id)).toList();

    if (pool.length < needed) {
      seen.removeAll(candidateIds); // nouveau cycle pour ce niveau uniquement
      pool = List.of(candidates);
    }

    pool.shuffle(Random(seed));
    final picked = pool.take(needed).map((e) => e.id).toList();

    await prefs.setStringList(seenKey, [...seen, ...picked]);
    return picked;
  }

  /// Supprime uniquement les tirages des jours passés (les jours futurs servent aux notifications).
  Future<void> _cleanupPastSets(DateTime today) async {
    final prefs = await SharedPreferences.getInstance();
    final todayKey = _dateKey(today);
    final pastKeys = prefs
        .getKeys()
        .where(
          (k) =>
              k.startsWith(_dailyPrefix) &&
              k.substring(_dailyPrefix.length).compareTo(todayKey) < 0,
        )
        .toList();
    for (final k in pastKeys) {
      await prefs.remove(k);
    }
  }
}
