import 'dart:async';

import 'package:daily_vocab/models/word.dart';
import 'package:daily_vocab/screen/exercise_screen.dart';
import 'package:daily_vocab/screen/word_detail_screen.dart';
import 'package:daily_vocab/services/daily_words_service.dart';
import 'package:daily_vocab/services/exercise_service.dart';
import 'package:daily_vocab/services/tts_service.dart';
import 'package:daily_vocab/widgets/word_card.dart';
import 'package:material_ui/material_ui.dart';

class TodayScreen extends StatefulWidget {
  final DailyWordsService dailyService;
  final ExerciseService exerciseService;
  final TtsService tts;

  const TodayScreen({
    super.key,
    required this.dailyService,
    required this.exerciseService,
    required this.tts,
  });

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> with WidgetsBindingObserver {
  DailyWords? _today;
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
      final today = await widget.dailyService.getToday();
      if (!mounted) return;
      setState(() {
        _today = today;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    }
  }

  void _onTick() {
    final today = _today;
    if (today == null) return;
    final now = DateTime.now();
    final unlockJustHappened =
        (!today.isMorningUnlocked(now.subtract(const Duration(minutes: 1))) &&
            today.isMorningUnlocked(now)) ||
        (!today.isAfternoonUnlocked(now.subtract(const Duration(minutes: 1))) &&
            today.isAfternoonUnlocked(now));

    if (!DailyWordsService.isSameDay(now, today.date) || unlockJustHappened) {
      _load(); // recharge (et enregistre les mots débloqués)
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

  void _openPractice() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExerciseScreen(
          exerciseService: widget.exerciseService,
          tts: widget.tts,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Today's words")),
      body: _buildBody(context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openPractice,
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
          Text(
            _formatDate(today.date),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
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
