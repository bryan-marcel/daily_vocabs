import 'package:daily_vocab/models/word.dart';

enum ExerciseType {
  wordToMeaning,
  meaningToWord,
  listening,
  fillBlank,
  dictation,
}

class Exercise {
  final ExerciseType type;
  final Word target;
  final List<String> options;
  final int correctIndex;
  final String? sentence;

  const Exercise({
    required this.type,
    required this.target,
    required this.options,
    required this.correctIndex,
    this.sentence,
  });

  bool get isMultipleChoice => type != ExerciseType.dictation;

  String get instruction => switch (type) {
    ExerciseType.wordToMeaning => 'What does this mean?',
    ExerciseType.meaningToWord =>
      target.isIdiom
          ? 'Which idiom matches this meaning?'
          : 'Which word matches this meaning?',
    ExerciseType.listening => 'Listen and choose what you hear',
    ExerciseType.fillBlank => 'Complete the sentence',
    ExerciseType.dictation => 'Listen and write the word',
  };

  bool checkTypes(String input) => _normalize(input) == _normalize(target.word);

  static String _normalize(String s) =>
      s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}

class ExerciseResult {
  final Exercise exercise;
  final bool correct;

  const ExerciseResult(this.exercise, this.correct);
}
