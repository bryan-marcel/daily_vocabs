import 'package:daily_vocab/models/word.dart';
import 'package:daily_vocab/services/favorites_service.dart';
import 'package:daily_vocab/widgets/favorite_button.dart';
import 'package:material_ui/material_ui.dart';

class WordCard extends StatelessWidget {
  final Word word;
  final FavoritesService favorites;
  final VoidCallback onSpeak;
  final VoidCallback onTap;

  const WordCard({
    super.key,
    required this.word,
    required this.favorites,
    required this.onSpeak,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    final theme = Theme.of(context);
    final subtitle = word.ipaUs == null
        ? word.partOfSpeech
        : '${word.partOfSpeech} • ${word.ipaUs}';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          word.word,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  LevelBadge(level: word.level),
                  FavoriteButton(favorites: favorites, entryId: word.id),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: onSpeak,
                    icon: const Icon(Icons.volume_up),
                    tooltip: 'Listen',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(word.definition, style: theme.textTheme.bodyLarge),
            ],
          ),
        ),
      ),
    );
  }
}

class LevelBadge extends StatelessWidget {
  final String level;
  const LevelBadge({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        level,
        style: TextStyle(
          color: scheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
