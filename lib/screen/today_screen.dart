import 'dart:async';

import 'package:daily_vocab/app_services.dart';
import 'package:daily_vocab/models/word.dart';
import 'package:daily_vocab/screen/exercise_screen.dart';
import 'package:daily_vocab/screen/word_detail_screen.dart';
import 'package:daily_vocab/screens/settings_screen.dart';
import 'package:daily_vocab/services/daily_words_service.dart';
import 'package:daily_vocab/services/progress_service.dart';
import 'package:daily_vocab/services/settings_service.dart';
import 'package:daily_vocab/services/streak_service.dart';
import 'package:daily_vocab/widgets/floating_nav_bar.dart';
import 'package:daily_vocab/widgets/word_card.dart';
import 'package:material_ui/material_ui.dart';

class TodayScreen extends StatefulWidget {
  final AppServices services;

  const TodayScreen({super.key, required this.services});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> with WidgetsBindingObserver {
  DailyWords? _today;
  LearnerLevel _level = SettingsService.defaultLevel;
  int _dueCount = 0;
  int _learnedCount = 0;
  int _masteredCount = 0;
  Object? _error;
  Timer? _ticker;
  StreakInfo? _streak;

  AppServices get _s => widget.services;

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
      final before = await _s.streak.get();
      final today = await _s.daily
          .getToday(); // enregistre aussi les mots débloqués
      final streak = await _s.streak.get();
      final level = await _s.settings.getLevel();
      final due = await _s.progress.dueIds();
      final boxes = await _s.progress.countByBox();
      if (!mounted) return;

      final previous = _streak?.current ?? before.current;
      setState(() {
        _today = today;
        _streak = streak;
        _level = level;
        _dueCount = due.length;
        _learnedCount = boxes.values.fold(0, (a, b) => a + b);
        _masteredCount = boxes[ProgressService.maxBox] ?? 0;
        _error = null;
      });

      if (streak.current > previous) _showStreakMessage(streak.current);
      if (streak.activeToday) {
        _s.notifications.cancelReminderFor(
          DateTime.now(),
        ); // journée validée : pas de rappel ce soir
      }
      _s.widgetService.refresh(); // sans await : ne bloque pas l'écran
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    }
  }

  void _showStreakMessage(int days) {
    final text = switch (days) {
      1 => 'Day 1! Come back tomorrow to build your streak.',
      7 => '7-day streak! One full week, well done!',
      30 => '30-day streak! A whole month of English!',
      100 => '100-day streak! Incredible!',
      _ => '$days-day streak! Keep it up.',
    };
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.whatshot, color: Colors.orange.shade300),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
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
        builder: (_) => WordDetailScreen(
          word: word,
          tts: widget.services.tts,
          favorites: widget.services.favorites,
        ),
      ),
    );
  }

  Future<void> _openSession(SessionMode mode) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExerciseScreen(
          mode: mode,
          exerciseService: _s.exercises,
          progress: _s.progress,
          tts: _s.tts,
          favorites: _s.favorites,
        ),
      ),
    );
    _load(); // met à jour le nombre de révisions et les stats
  }

  Future<void> _openSettings() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => SettingsScreen(services: _s)));

    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Today's words"),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: _openSettings,
          ),
        ],
      ),
      body: _buildBody(context),
      // floatingActionButton: FloatingActionButton.extended(
      //   onPressed: () => _openSession(SessionMode.practice),
      //   icon: const Icon(Icons.quiz_outlined),
      //   label: const Text('Practice'),
      // ),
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
          8,
          16,
          kNavBarClearance,
        ), // place pour le bouton Practice
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _formatDate(today.date),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (_streak != null) _StreakChip(streak: _streak!),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${_level.label}  ·  Learned: $_learnedCount  ·  Mastered: $_masteredCount',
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
                favorites: widget.services.favorites,
                onSpeak: () => _s.tts.speak(w.word),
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
              favorites: widget.services.favorites,
              onSpeak: () => _s.tts.speak(idiom.word),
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

class _StreakChip extends StatelessWidget {
  final StreakInfo streak;

  const _StreakChip({required this.streak});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = streak.activeToday;

    return Tooltip(
      message: active
          ? 'Current streak: ${streak.current} days  ·  Best: ${streak.best}'
          : 'Learn something today to keep your streak!  ·  Best: ${streak.best}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? Colors.orange.shade100
              : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: active ? 1 : 0.4,
              child: Icon(
                Icons.whatshot,
                size: 18,
                color: active
                    ? Colors.orange.shade800
                    : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '${streak.current}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: active
                    ? Colors.orange.shade900
                    : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
