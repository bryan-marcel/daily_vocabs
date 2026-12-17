import 'dart:convert';

import 'package:daily_vocab/models/word.dart';
import 'package:daily_vocab/services/daily_words_service.dart';
import 'package:daily_vocab/services/progress_service.dart';
import 'package:daily_vocab/services/streak_service.dart';
import 'package:home_widget/home_widget.dart';
import 'package:flutter/foundation.dart';

/// Prépare les données du widget Android : les tirages des prochains jours + le nombre de révisions.
/// Le nombre de révision et la série de jours.
/// Le code Kotlin choisit lui-même la vague à afficher selon l'heure.
class WidgetService {
  static const String androidProvider = 'VocabWidgetProvider';
  static const String payloadKey = 'vocab_payload';
  static const int daysAhead = 14;

  final DailyWordsService _daily;
  final ProgressService _progress;
  final StreakService _streak;

  WidgetService(this._daily, this._progress, this._streak);

  Future<void> refresh() async {
    try {
      final now = DateTime.now();
      final days = await _daily.getUpcoming(daysAhead, from: now);
      final due = await _progress.dueIds(now: now);
      final streak = await _streak.get(now: now);

      final payload = {
        'reviewsDate': _dateKey(now),
        'reviewsDue': due.length,
        'streak': streak.current,
        'streakLastDay': streak.lastActiveDay ?? '',
        'days': [for (final d in days) _day(d)],
      };

      await HomeWidget.saveWidgetData<String>(payloadKey, jsonEncode(payload));
      await HomeWidget.updateWidget(androidName: androidProvider);
    } catch (e, st) {
      debugPrint('Widget refresh failed: $e\n$st');
    }
  }

  Map<String, dynamic> _day(DailyWords d) => {
    'date': _dateKey(d.date),
    'morningMin': d.morningUnlockAt.hour * 60 + d.morningUnlockAt.minute,
    'afternoonMin': d.afternoonUnlockAt.hour * 60 + d.afternoonUnlockAt.minute,
    'morning': _batch(d.morning, d.morningIdiom),
    'afternoon': _batch(d.afternoon, d.afternoonIdiom),
  };

  Map<String, dynamic> _batch(List<Word> words, Word? idiom) => {
    'words': [
      for (final w in words) {'w': w.word, 'd': w.definition},
    ],
    if (idiom != null) 'idiom': {'w': idiom.word, 'd': idiom.definition},
  };

  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
