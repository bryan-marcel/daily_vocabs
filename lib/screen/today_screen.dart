import 'dart:async';

import 'package:daily_vocab/models/word.dart';
import 'package:daily_vocab/screen/exercise_screen.dart';
import 'package:daily_vocab/screen/word_detail_screen.dart';
import 'package:daily_vocab/services/daily_words_service.dart';
import 'package:daily_vocab/services/exercise_service.dart';
import 'package:daily_vocab/services/progress_service.dart';
import 'package:daily_vocab/services/tts_service.dart';
import 'package:daily_vocab/services/widget_service.dart';
import 'package:daily_vocab/widgets/word_card.dart';
import 'package:material_ui/material_ui.dart';

class TodayScreen extends StatefulWidget {
  final DailyWordsService dailyService;
  final ExerciseService exerciseService;
  final ProgressService progress;
  final WidgetService widgetService;
  final TtsService tts;

  const TodayScreen({
    super.key,
    required this.dailyService,
    required this.exerciseService,
    required this.progress,
    required this.widgetService,
    required this.tts,
  });

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> with WidgetsBindingObserver {
  DailyWords? _today;
  int _dueCount = 0;
  int _learnedCount = 0;
  int _masteredCount = 0;
  Object? _error;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) => _onTick());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    try {
      final today = await widget.dailyService
          .getToday(); // enregistre aussi les mots débloqués
      final due = await widget.progress.dueIds();
      final boxes = await widget.progress.countByBox();
      if (!mounted) return;
      setState(() {
        _today = today;
        _dueCount = due.length;
        _learnedCount = boxes.values.fold(0, (a, b) => a + b);
        _masteredCount = boxes[ProgressService.maxBox] ?? 0;
        _error = null;
      });
      widget.widgetService.refresh();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    }
  }

  void _onTick() {
    final today = _today;
    if (today == null) return;
    final now = DateTime.now();
    final oneMinuteAgo = now.subtract(const Duration(minutes: 1));
    final unlockJustHappened =
        (!today.isMorningUnlocked(oneMinuteAgo) &&
            today.isMorningUnlocked(now)) ||
        (!today.isAfternoonUnlocked(oneMinuteAgo) &&
            today.isAfternoonUnlocked(now));

    if (!DailyWordsService.isSameDay(now, today.date) || unlockJustHappened) {
      _load();
    } else {
      setState(() {}); // rafraîchit le compte à rebours
    }
  }

  void _openDetail(Word word) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WordDetailScreen(word: word, tts: widget.tts),
      ),
    );
  }

  Future<void> _openSession(SessionMode mode) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExerciseScreen(
          mode: mode,
          exerciseService: widget.exerciseService,
          progress: widget.progress,
          tts: widget.tts,
        ),
      ),
    );
    _load(); // met à jour le nombre de révisions et les stats
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Today's words")),
      body: _buildBody(context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openSession(SessionMode.practice),
        icon: const Icon(Icons.quiz_outlined),
        label: const Text('Practice'),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Text(
          'Something went wrong:\n$_error',
          textAlign: TextAlign.center,
        ),
      );
    }
    final today = _today;
    if (today == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final now = DateTime.now();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          16,
          16,
          16,
          96,
        ), // place pour le bouton Practice
        children: [
          Text(_formatDate(today.date), style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Learned: $_learnedCount  ·  Mastered: $_masteredCount',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          if (_dueCount > 0) ...[
            _ReviewBanner(
              dueCount: _dueCount,
              onStart: () => _openSession(SessionMode.review),
            ),
            const SizedBox(height: 16),
          ],
          _section(
            context,
            title: 'Morning',
            icon: Icons.wb_sunny_outlined,
            words: today.morning,
            idiom: today.morningIdiom,
            unlocked: today.isMorningUnlocked(now),
            unlockAt: today.morningUnlockAt,
            now: now,
          ),
          const SizedBox(height: 24),
          _section(
            context,
            title: 'Afternoon',
            icon: Icons.wb_twilight_outlined,
            words: today.afternoon,
            idiom: today.afternoonIdiom,
            unlocked: today.isAfternoonUnlocked(now),
            unlockAt: today.afternoonUnlockAt,
            now: now,
          ),
        ],
      ),
    );
  }

  Widget _section(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<Word> words,
    required Word? idiom,
    required bool unlocked,
    required DateTime unlockAt,
    required DateTime now,
  }) {
    final theme = Theme.of(context);
    final header = Row(
      children: [
        Icon(icon),
        const SizedBox(width: 8),
        Text(title, style: theme.textTheme.titleLarge),
      ],
    );

    final lockedLabel = idiom == null
        ? '${words.length} new words'
        : '${words.length} new words + 1 idiom';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        const SizedBox(height: 8),
        if (!unlocked)
          _LockedCard(unlockAt: unlockAt, now: now, label: lockedLabel)
        else ...[
          for (final w in words)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: WordCard(
                word: w,
                onSpeak: () => widget.tts.speak(w.word),
                onTap: () => _openDetail(w),
              ),
            ),
          if (idiom != null) ...[
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.format_quote,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Idiom',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            WordCard(
              word: idiom,
              onSpeak: () => widget.tts.speak(idiom.word),
              onTap: () => _openDetail(idiom),
            ),
          ],
        ],
      ],
    );
  }

  String _formatDate(DateTime d) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${days[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}';
  }
}

class _ReviewBanner extends StatelessWidget {
  final int dueCount;
  final VoidCallback onStart;

  const _ReviewBanner({required this.dueCount, required this.onStart});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.replay, color: scheme.onPrimaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$dueCount ${dueCount == 1 ? 'word' : 'words'} to review',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Keep them in your memory',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton(onPressed: onStart, child: const Text('Review')),
          ],
        ),
      ),
    );
  }
}

class _LockedCard extends StatelessWidget {
  final DateTime unlockAt;
  final DateTime now;
  final String label;

  const _LockedCard({
    required this.unlockAt,
    required this.now,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final remaining = unlockAt.difference(now);
    final hours = remaining.inHours;
    final minutes = remaining.inMinutes.remainder(60);
    final time =
        '${unlockAt.hour.toString().padLeft(2, '0')}:${unlockAt.minute.toString().padLeft(2, '0')}';
    final countdown = hours > 0
        ? 'Unlocks in ${hours}h ${minutes}min'
        : 'Unlocks in ${(remaining.inSeconds / 60).ceil()} min';

    return Card(
      child: ListTile(
        leading: const Icon(Icons.lock_outline),
        title: Text('$label at $time'),
        subtitle: Text(countdown),
      ),
    );
  }
}
