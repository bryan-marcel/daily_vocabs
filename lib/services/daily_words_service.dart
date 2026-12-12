import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/word_repository.dart';
import '../models/word.dart';

class DailyWords {
  final DateTime date;
  final List<Word> morning;
  final List<Word> afternoon;
  final Word? morningIdiom;
  final Word? afternoonIdiom;

  const DailyWords({
    required this.date,
    required this.morning,
    required this.afternoon,
    this.morningIdiom,
    this.afternoonIdiom,
  });

  DateTime get morningUnlockAt => DateTime(
    date.year,
    date.month,
    date.day,
    DailyWordsService.morningHour,
    DailyWordsService.morningMinute,
  );
  DateTime get afternoonUnlockAt => DateTime(
    date.year,
    date.month,
    date.day,
    DailyWordsService.afternoonHour,
    DailyWordsService.afternoonMinute,
  );

  bool isMorningUnlocked(DateTime now) => !now.isBefore(morningUnlockAt);
  bool isAfternoonUnlocked(DateTime now) => !now.isBefore(afternoonUnlockAt);

  List<Word> get morningEntries => [
    ...morning,
    if (morningIdiom != null) morningIdiom!,
  ];
  List<Word> get afternoonEntries => [
    ...afternoon,
    if (afternoonIdiom != null) afternoonIdiom!,
  ];
}

class DailyWordsService {
  static const int morningHour = 6;
  static const int morningMinute = 0;
  static const int afternoonHour = 13;
  static const int afternoonMinute = 0;
  static const int wordsPerBatch = 3;
  static const int idiomsPerDay = 2;

  static const String _seenWordsKey = 'seen_word_ids';
  static const String _seenIdiomsKey = 'seen_idiom_ids';
  static const String _learnedKey = 'learned_ids';
  static const String _dailyPrefix = 'daily_';

  final WordRepository _repo;
  DailyWordsService(this._repo);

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
      final result = await _getOrCreate(today);
      await _cleanupPastSets(today);
      await _recordUnlocked(result, moment);
      return result;
    });
  }

  /// Prépare (ou relit) les tirages de [days] jours à partir d'aujourd'hui.
  Future<List<DailyWords>> getUpcoming(int days, {DateTime? from}) {
    final start = _startOfDay(from ?? DateTime.now());
    return _synchronized(() async {
      final result = <DailyWords>[];
      for (var i = 0; i < days; i++) {
        result.add(
          await _getOrCreate(DateTime(start.year, start.month, start.day + i)),
        );
      }
      await _cleanupPastSets(start);
      return result;
    });
  }

  /// Ids des mots et idioms déjà débloqués, du plus ancien au plus récent.
  Future<List<String>> getLearnedIds() => _synchronized(() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_learnedKey) ?? <String>[];
  });

  Future<void> _recordUnlocked(DailyWords day, DateTime now) async {
    final unlocked = <String>[
      if (day.isMorningUnlocked(now)) ...day.morningEntries.map((e) => e.id),
      if (day.isAfternoonUnlocked(now))
        ...day.afternoonEntries.map((e) => e.id),
    ];
    if (unlocked.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final learned = prefs.getStringList(_learnedKey) ?? <String>[];
    final known = learned.toSet();
    final toAdd = unlocked.where((id) => !known.contains(id)).toList();
    if (toAdd.isEmpty) return;
    await prefs.setStringList(_learnedKey, [...learned, ...toAdd]);
  }

  Future<DailyWords> _getOrCreate(DateTime day) async {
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
      );
      final pickedIdioms = idiomsNeeded == 0
          ? <String>[]
          : await _pick(
              prefs,
              idioms,
              idiomsNeeded,
              seed + 7919,
              _seenIdiomsKey,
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
    );
  }

  /// Tire [needed] entrées non vues ; recommence un cycle quand tout a été vu.
  Future<List<String>> _pick(
    SharedPreferences prefs,
    List<Word> source,
    int needed,
    int seed,
    String seenKey,
  ) async {
    if (source.length < needed) {
      throw StateError(
        'At least $needed entries are required for $seenKey, found ${source.length}.',
      );
    }

    var seen = (prefs.getStringList(seenKey) ?? const <String>[]).toSet();
    var pool = source.where((e) => !seen.contains(e.id)).toList();

    if (pool.length < needed) {
      seen = <String>{};
      pool = List.of(source);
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
