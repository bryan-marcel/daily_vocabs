import 'package:daily_vocab/app_services.dart';
import 'package:daily_vocab/screen/exercise_screen.dart';
import 'package:daily_vocab/widgets/floating_nav_bar.dart';
import 'package:material_ui/material_ui.dart';

class PracticeScreen extends StatelessWidget {
  final AppServices services;

  const PracticeScreen({super.key, required this.services});

  void _open(BuildContext context, SessionMode mode) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExerciseScreen(
          mode: mode,
          exerciseService: services.exercises,
          progress: services.progress,
          tts: services.tts,
          favorites: services.favorites,
          services: services,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Practice')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, kNavBarClearance),
        children: [
          const _PracticeTile(
            icon: Icons.style_outlined,
            title: 'Flashcards',
            subtitle: 'Flip, remember, swipe',
            badge: 'Soon',
          ),
          const SizedBox(height: 12),
          _PracticeTile(
            icon: Icons.quiz_outlined,
            title: 'Quizzes',
            subtitle: '10 questions on your recent words',
            onTap: () => _open(context, SessionMode.practice),
          ),
          const SizedBox(height: 12),
          _PracticeTile(
            icon: Icons.replay_rounded,
            title: 'Review',
            subtitle: 'Words that are due today',
            onTap: () => _open(context, SessionMode.review),
          ),
        ],
      ),
    );
  }
}

class _PracticeTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback? onTap;

  const _PracticeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final enabled = onTap != null;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: enabled ? s.primaryContainer : s.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  color: enabled ? s.primary : s.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: t.bodyMedium?.copyWith(color: s.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: s.secondaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    badge!,
                    style: t.labelSmall?.copyWith(
                      color: s.onSecondaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                Icon(Icons.chevron_right_rounded, color: s.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
