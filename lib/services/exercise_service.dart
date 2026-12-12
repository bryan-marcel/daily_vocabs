import 'dart:math';

import 'package:daily_vocab/data/word_repository.dart';
import 'package:daily_vocab/models/exercise.dart';
import 'package:daily_vocab/models/word.dart';
import 'package:daily_vocab/services/progress_service.dart';

class ExerciseService {
  static const int sessionLength = 10;
  static const int maxReviewItems = 20;
  static const int _recentCount =
      8; // en Practice, les 8 derniers débloqués passent en priorité

  final WordRepository _repo;
  final ProgressService _progress;
  final Random _random;

  ExerciseService(this._repo, this._progress, {Random? random})
    : _random = random ?? Random();

  /// Entraînement libre : surtout les mots récents, un mot peut revenir plusieurs fois.
  Future<List<Exercise>> buildPracticeSession({
    int length = sessionLength,
  }) async {
    final all = await _repo.getAll();
    final byId = {for (final e in all) e.id: e};
    final newestFirst = (await _progress.learnedIdsNewestFirst())
        .map((id) => byId[id])
        .whereType<Word>()
        .toList();
    if (newestFirst.isEmpty) return [];

    final recent = newestFirst.take(_recentCount).toList();
    final older = newestFirst.skip(_recentCount).toList()..shuffle(_random);
    final ordered = [...recent, ...older];

    final targets = [
      for (var i = 0; i < length; i++) ordered[i % ordered.length],
    ]..shuffle(_random);
    return _buildAll(targets, all);
  }

  /// Révision : chaque entrée due une seule fois.
  Future<List<Exercise>> buildReviewSession({
    int maxItems = maxReviewItems,
  }) async {
    final all = await _repo.getAll();
    final byId = {for (final e in all) e.id: e};
    final due =
        (await _progress.dueIds())
            .map((id) => byId[id])
            .whereType<Word>()
            .take(maxItems)
            .toList()
          ..shuffle(_random);
    return _buildAll(due, all);
  }

  List<Exercise> _buildAll(List<Word> targets, List<Word> all) {
    final exercises = <Exercise>[];
    ExerciseType? previousType;
    for (final target in targets) {
      final exercise = _build(target, all, avoid: previousType);
      if (exercise != null) {
        exercises.add(exercise);
        previousType = exercise.type;
      }
    }
    return exercises;
  }

  Exercise? _build(Word target, List<Word> all, {ExerciseType? avoid}) {
    final sameType = all
        .where((e) => e.type == target.type && e.id != target.id)
        .toList();
    final canMcq = sameType.length >= 3;

    final types = <ExerciseType>[
      if (canMcq) ...[
        ExerciseType.wordToMeaning,
        ExerciseType.meaningToWord,
        ExerciseType.listening,
      ],
      if (canMcq && _blankSentence(target) != null) ExerciseType.fillBlank,
      if (!target.word.contains(' ')) ExerciseType.dictation,
    ];
    if (types.isEmpty) return null;
    if (types.length > 1 && avoid != null) types.remove(avoid);

    final type = types[_random.nextInt(types.length)];
    switch (type) {
      case ExerciseType.wordToMeaning:
        return _mcq(type, target, sameType, (w) => w.definition);
      case ExerciseType.meaningToWord:
      case ExerciseType.listening:
        return _mcq(type, target, sameType, (w) => w.word);
      case ExerciseType.fillBlank:
        return _mcq(
          type,
          target,
          sameType,
          (w) => w.word,
          sentence: _blankSentence(target),
        );
      case ExerciseType.dictation:
        return Exercise(
          type: type,
          target: target,
          options: const [],
          correctIndex: -1,
        );
    }
  }

  Exercise _mcq(
    ExerciseType type,
    Word target,
    List<Word> others,
    String Function(Word) label, {
    String? sentence,
  }) {
    final answer = label(target);
    final distractors = (List.of(others)..shuffle(_random))
        .map(label)
        .where((l) => l != answer)
        .toSet()
        .take(3)
        .toList();
    final options = [answer, ...distractors]..shuffle(_random);
    return Exercise(
      type: type,
      target: target,
      options: options,
      correctIndex: options.indexOf(answer),
      sentence: sentence,
    );
  }

  /// Remplace le mot (ou l'idiom) dans un exemple par "_____", formes conjuguées comprises.
  String? _blankSentence(Word target) {
    final parts = target.word
        .trim()
        .split(RegExp(r'\s+'))
        .map(RegExp.escape)
        .toList();
    parts[parts.length - 1] = '${parts.last}\\w*';
    final pattern = RegExp('\\b${parts.join(r'\s+')}\\b', caseSensitive: false);

    final candidates = target.examples.where(pattern.hasMatch).toList();
    if (candidates.isEmpty) return null;
    final sentence = candidates[_random.nextInt(candidates.length)];
    return sentence.replaceFirst(pattern, '_____');
  }
}
