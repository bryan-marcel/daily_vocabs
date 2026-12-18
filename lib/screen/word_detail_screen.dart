import 'package:daily_vocab/models/word.dart';
import 'package:daily_vocab/services/favorites_service.dart';
import 'package:daily_vocab/services/tts_service.dart';
import 'package:daily_vocab/widgets/favorite_button.dart';
import 'package:daily_vocab/widgets/word_card.dart';
import 'package:material_ui/material_ui.dart';

class WordDetailScreen extends StatelessWidget {
  final Word word;
  final TtsService tts;
  final FavoritesService favorites;

  const WordDetailScreen({
    super.key,
    required this.word,
    required this.tts,
    required this.favorites,
  });

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(word.word),
        actions: [
          FavoriteButton(favorites: favorites, entryId: word.id),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  word.word,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              LevelBadge(level: word.level),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            word.partOfSpeech,
            style: theme.textTheme.titleMedium?.copyWith(
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 20),
          _PronunciationRow(
            label: 'Us',
            ipa: word.ipaUs,
            onNormal: () => tts.speak(word.word, accent: Accent.us),
            onSlow: () => tts.speak(word.word, accent: Accent.us, slow: true),
          ),
          _PronunciationRow(
            label: 'UK',
            ipa: word.ipaUk,
            onNormal: () => tts.speak(word.word, accent: Accent.uk),
            onSlow: () => tts.speak(word.word, accent: Accent.uk, slow: true),
          ),
          const SizedBox(height: 24),
          Text(
            word.isIdiom ? 'Meaning' : 'Definition',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(word.definition, style: theme.textTheme.bodyLarge),
          if (word.note != null) ...[
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Text(word.note!, style: theme.textTheme.bodyMedium),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          Text('Examples', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final example in word.examples)
            Card(
              child: ListTile(
                title: Text(
                  example,
                  style: const TextStyle(fontStyle: FontStyle.italic),
                ),
                trailing: IconButton(
                  onPressed: () => tts.speak(example),
                  icon: const Icon(Icons.volume_up),
                  tooltip: 'Listen',
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PronunciationRow extends StatelessWidget {
  final String label;
  final String? ipa;
  final VoidCallback onNormal;
  final VoidCallback onSlow;

  const _PronunciationRow({
    required this.label,
    required this.ipa,
    required this.onNormal,
    required this.onSlow,
  });

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(label, style: theme.textTheme.labelLarge),
          ),
          Expanded(
            child: Text(
              ipa ?? 'Listen to the phrase',
              style: theme.textTheme.titleMedium,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.volume_up),
            tooltip: 'Listen',
            onPressed: onNormal,
          ),
          IconButton(
            icon: const Icon(Icons.slow_motion_video),
            tooltip: 'Slow',
            onPressed: onSlow,
          ),
        ],
      ),
    );
  }
}
