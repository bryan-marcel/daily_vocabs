import 'package:daily_vocab/app_services.dart';
import 'package:daily_vocab/models/word.dart';
import 'package:daily_vocab/screen/word_detail_screen.dart';
import 'package:daily_vocab/theme/app_theme.dart';
import 'package:daily_vocab/widgets/favorite_button.dart';
import 'package:daily_vocab/widgets/floating_nav_bar.dart';
import 'package:material_ui/material_ui.dart';

enum _Filter { all, words, idioms, favorites }

extension on _Filter {
  String get label => switch (this) {
    _Filter.all => 'All',
    _Filter.words => 'Words',
    _Filter.idioms => 'Idioms',
    _Filter.favorites => 'Favorites',
  };
}

class LibraryScreen extends StatefulWidget {
  final AppServices services;

  const LibraryScreen({super.key, required this.services});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late final Stream<Set<String>> _favIds;
  final _search = TextEditingController();

  List<Word> _learned = [];
  bool _loading = true;
  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    _favIds = widget.services.favorites.watchIds();
    _search.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final ids = await widget.services.progress.learnedIdsNewestFirst();
    final words = <Word>[];
    for (final id in ids) {
      final w = await widget.services.repo.byId(id);
      if (w != null) words.add(w);
    }
    if (!mounted) return;
    setState(() {
      _learned = words;
      _loading = false;
    });
  }

  List<Word> _visible(Set<String> favs) {
    final q = _search.text.trim().toLowerCase();
    return _learned.where((w) {
      final typeOk = switch (_filter) {
        _Filter.all => true,
        _Filter.words => w.type != EntryType.idiom,
        _Filter.idioms => w.type == EntryType.idiom,
        _Filter.favorites => favs.contains(w.id),
      };
      if (!typeOk) return false;
      if (q.isEmpty) return true;
      return w.word.toLowerCase().contains(q) ||
          w.definition.toLowerCase().contains(q);
    }).toList();
  }

  void _openWord(Word w) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WordDetailScreen(
          word: w,
          tts: widget.services.tts,
          favorites: widget.services.favorites,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Library')),
      body: StreamBuilder<Set<String>>(
        stream: _favIds,
        builder: (context, snap) {
          final favs = snap.data ?? <String>{};
          final items = _visible(favs);

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search your words',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: _search.clear,
                            ),
                      filled: true,
                      fillColor: s.surfaceContainerLowest,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide(color: s.outlineVariant),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide(color: s.outlineVariant),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide(color: s.primary, width: 1.5),
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 56,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    children: [
                      for (final f in _Filter.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              f == _Filter.favorites
                                  ? '${f.label} (${favs.length})'
                                  : f.label,
                            ),
                            avatar: f == _Filter.favorites
                                ? Icon(
                                    Icons.favorite,
                                    size: 16,
                                    color: MelyColors.coral,
                                  )
                                : null,
                            selected: _filter == f,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (_loading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyState(
                    filter: _filter,
                    searching: _search.text.isNotEmpty,
                  ),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      '${items.length} ${items.length == 1 ? 'entry' : 'entries'}',
                      style: t.labelMedium?.copyWith(color: s.onSurfaceVariant),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    0,
                    20,
                    kNavBarClearance,
                  ),
                  sliver: SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => _LibraryTile(
                      word: items[i],
                      services: widget.services,
                      onTap: () => _openWord(items[i]),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _LibraryTile extends StatelessWidget {
  final Word word;
  final AppServices services;
  final VoidCallback onTap;

  const _LibraryTile({
    required this.word,
    required this.services,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final isIdiom = word.type == EntryType.idiom;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 6, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(word.word, style: AppTheme.word(context, size: 20)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _Tag(text: isIdiom ? 'idiom' : word.partOfSpeech),
                        const SizedBox(width: 6),
                        _Tag(text: word.level, accent: true),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      word.definition,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodyMedium?.copyWith(color: s.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              FavoriteButton(favorites: services.favorites, entryId: word.id),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final bool accent;

  const _Tag({required this.text, this.accent = false});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: accent ? s.primaryContainer : s.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: accent ? s.onPrimaryContainer : s.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final _Filter filter;
  final bool searching;

  const _EmptyState({required this.filter, required this.searching});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    final (icon, title, body) = searching
        ? (
            Icons.search_off_rounded,
            'No match',
            'Try another word or check the spelling.',
          )
        : filter == _Filter.favorites
        ? (
            Icons.favorite_border,
            'Save words you love',
            'Tap the heart on any word to keep it here.',
          )
        : (
            Icons.auto_stories_outlined,
            'Your library grows daily',
            'Every word you unlock lands here.',
          );

    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 0, 40, kNavBarClearance),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: s.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 32, color: s.primary),
          ),
          const SizedBox(height: 16),
          Text(title, style: t.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(
            body,
            style: t.bodyMedium?.copyWith(color: s.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
