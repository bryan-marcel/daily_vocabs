import 'dart:developer';

import 'package:daily_vocab/app_services.dart';
import 'package:daily_vocab/models/exercise.dart';
import 'package:daily_vocab/models/word.dart';
import 'package:daily_vocab/screen/word_detail_screen.dart';
import 'package:daily_vocab/services/exercise_service.dart';
import 'package:daily_vocab/services/favorites_service.dart';
import 'package:daily_vocab/services/progress_service.dart';
import 'package:daily_vocab/services/tts_service.dart';
import 'package:material_ui/material_ui.dart';

enum SessionMode { practice, review }

class ExerciseScreen extends StatefulWidget {
  final SessionMode mode;
  final ExerciseService exerciseService;
  final ProgressService progress;
  final TtsService tts;
  final FavoritesService favorites;

  const ExerciseScreen({
    super.key,
    required this.mode,
    required this.exerciseService,
    required this.progress,
    required this.tts,
    required this.favorites,
    AppServices? services,
  });

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  List<Exercise>? _exercises;
  int _index = 0;
  int? _selected; // QCM
  bool? _typedCorrect; // dictée
  final List<ExerciseResult> _results = [];
  final TextEditingController _controller = TextEditingController();

  bool get _isReview => widget.mode == SessionMode.review;
  String get _title => _isReview ? 'Review' : 'Practice';
  bool get _answered => _selected != null || _typedCorrect != null;
  Exercise get _current => _exercises![_index];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    widget.tts.stop();
    super.dispose();
  }

  Future<void> _load() async {
    final exercises = _isReview
        ? await widget.exerciseService.buildReviewSession()
        : await widget.exerciseService.buildPracticeSession();
    if (!mounted) return;
    setState(() {
      _exercises = exercises;
      _index = 0;
      _results.clear();
      _resetAnswer();
    });
    _autoPlay();
  }

  void _resetAnswer() {
    _selected = null;
    _typedCorrect = null;
    _controller.clear();
  }

  void _autoPlay() {
    final exercises = _exercises;
    if (exercises == null || _index >= exercises.length) return;
    final c = exercises[_index];
    if (c.type == ExerciseType.listening || c.type == ExerciseType.dictation) {
      widget.tts.speak(c.target.word);
    }
  }

  Future<void> _record(Exercise c, bool correct) async {
    try {
      await widget.progress.recordAnswer(
        entryId: c.target.id,
        correct: correct,
        exerciseType: c.type.name,
      );
    } catch (e) {
      debugPrint('recordAnswer failed: $e');
    }
  }

  void _choose(int i) {
    if (_answered) return;
    final c = _current;
    final correct = i == c.correctIndex;
    setState(() {
      _selected = i;
      _results.add(ExerciseResult(c, correct));
    });
    widget.tts.speak(c.target.word);
    _record(c, correct);
  }

  void _submitTyped() {
    if (_answered || _controller.text.trim().isEmpty) return;
    final c = _current;
    final correct = c.checkTypes(_controller.text);
    setState(() {
      _typedCorrect = correct;
      _results.add(ExerciseResult(c, correct));
    });
    if (!correct) widget.tts.speak(c.target.word);
    _record(c, correct);
  }

  void _next() {
    setState(() {
      _index++;
      _resetAnswer();
    });
    _autoPlay();
  }

  void _openDetail(Word word) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WordDetailScreen(
          word: word,
          tts: widget.tts,
          favorites: widget.favorites,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final exercises = _exercises;
    if (exercises == null) {
      return Scaffold(
        appBar: AppBar(title: Text(_title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (exercises.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(_title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _isReview ? 'Nothing to review right now.\nCome back tomorrow!' : 'No words unlocked yet.\nCome back when your first words are available!',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    if (_index >= exercises.length) return _buildResults(context);
    return _buildQuestion(context, exercises);
  }

  // ---------- Question ----------

  Widget _buildQuestion(BuildContext context, List<Exercise> exercises) {
    final theme = Theme.of(context);
    final c = _current;

    return Scaffold(
      appBar: AppBar(
        title: Text('$_title  ${_index + 1}/${exercises.length}'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(value: _index / exercises.length),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(c.instruction, style: theme.textTheme.titleMedium),
              const SizedBox(height: 16),
              _buildPrompt(context, c),
              const SizedBox(height: 20),
              Expanded(
                child: c.isMultipleChoice
                    ? _buildOptions(c)
                    : _buildDictationInput(),
              ),
              if (_answered) _buildFeedback(context, c, exercises.length),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrompt(BuildContext context, Exercise c) {
    final theme = Theme.of(context);
    switch (c.type) {
      case ExerciseType.wordToMeaning:
        return Row(
          children: [
            Expanded(
              child: Text(
                c.target.word,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton.filledTonal(
              icon: const Icon(Icons.volume_up),
              onPressed: () => widget.tts.speak(c.target.word),
            ),
          ],
        );
      case ExerciseType.meaningToWord:
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              c.target.definition,
              style: theme.textTheme.titleMedium,
            ),
          ),
        );
      case ExerciseType.fillBlank:
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              c.sentence ?? '',
              style: theme.textTheme.titleMedium?.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        );
      case ExerciseType.listening:
      case ExerciseType.dictation:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filled(
              iconSize: 40,
              padding: const EdgeInsets.all(20),
              icon: const Icon(Icons.volume_up),
              tooltip: 'Play',
              onPressed: () => widget.tts.speak(c.target.word),
            ),
            const SizedBox(width: 16),
            IconButton.filledTonal(
              iconSize: 28,
              padding: const EdgeInsets.all(14),
              icon: const Icon(Icons.slow_motion_video),
              tooltip: 'Slow',
              onPressed: () => widget.tts.speak(c.target.word, slow: true),
            ),
          ],
        );
    }
  }

  Widget _buildOptions(Exercise c) {
    return ListView.separated(
      itemCount: c.options.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        Color? background;
        Color? foreground;
        if (_answered) {
          if (i == c.correctIndex) {
            background = Colors.green.shade100;
            foreground = Colors.green.shade900;
          } else if (i == _selected) {
            background = Colors.red.shade100;
            foreground = Colors.red.shade900;
          }
        }
        return OutlinedButton(
          style: OutlinedButton.styleFrom(
            backgroundColor: background,
            foregroundColor: foreground,
            padding: const EdgeInsets.all(16),
            alignment: Alignment.centerLeft,
          ),
          onPressed: () => _choose(i),
          child: Text(c.options[i], style: const TextStyle(fontSize: 16)),
        );
      },
    );
  }

  Widget _buildDictationInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          enabled: !_answered,
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Type the word',
          ),
          onSubmitted: (_) => _submitTyped(),
        ),
        const SizedBox(height: 12),
        if (!_answered)
          FilledButton(onPressed: _submitTyped, child: const Text('Check')),
      ],
    );
  }

  Widget _buildFeedback(BuildContext context, Exercise c, int total) {
    final correct = _results.last.correct;
    final color = correct ? Colors.green.shade900 : Colors.red.shade900;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: correct ? Colors.green.shade50 : Colors.red.shade50,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  correct ? 'Correct!' : 'Not quite',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${c.target.word} — ${c.target.definition}',
                  style: const TextStyle(color: Colors.black87),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _next,
          child: Text(_index == total - 1 ? 'See results' : 'Next'),
        ),
      ],
    );
  }

  // ---------- Résultats ----------

  Widget _buildResults(BuildContext context) {
    final theme = Theme.of(context);
    final score = _results.where((r) => r.correct).length;
    final total = _results.length;
    final ratio = total == 0 ? 0.0 : score / total;
    final message = ratio == 1
        ? 'Perfect!'
        : ratio >= 0.7
        ? 'Great job!'
        : ratio >= 0.4
        ? 'Good effort, keep practicing!'
        : "Don't give up, review these words!";

    final shown = <String>{};
    final mistakes = [
      for (final r in _results)
        if (!r.correct && shown.add(r.exercise.target.id)) r.exercise.target,
    ];

    return Scaffold(
      appBar: AppBar(title: Text('$_title results')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            '$score / $total',
            textAlign: TextAlign.center,
            style: theme.textTheme.displayMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          if (_isReview && mistakes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Missed words will come back tomorrow.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 24),
          if (mistakes.isNotEmpty) ...[
            Text('Review these', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final w in mistakes)
              Card(
                child: ListTile(
                  title: Text(
                    w.word,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(w.definition),
                  trailing: IconButton(
                    icon: const Icon(Icons.volume_up),
                    onPressed: () => widget.tts.speak(w.word),
                  ),
                  onTap: () => _openDetail(w),
                ),
              ),
            const SizedBox(height: 24),
          ],
          if (!_isReview) ...[
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Practice again'),
            ),
            const SizedBox(height: 8),
          ],
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("Back to today's words"),
          ),
        ],
      ),
    );
  }
}
