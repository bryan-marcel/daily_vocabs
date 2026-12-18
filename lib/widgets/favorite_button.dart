import 'package:daily_vocab/services/favorites_service.dart';
import 'package:daily_vocab/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class FavoriteButton extends StatefulWidget {
  final FavoritesService favorites;
  final String entryId;
  final Color? color;
  final double size;

  const FavoriteButton({
    super.key,
    required this.favorites,
    required this.entryId,
    this.color,
    this.size = 24,
  });

  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton> {
  late Stream<Set<String>> _ids;

  @override
  void initState() {
    super.initState();
    _ids = widget.favorites.watchIds();
  }

  @override
  void didUpdateWidget(covariant FavoriteButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.favorites != widget.favorites) {
      _ids = widget.favorites.watchIds();
    }
  }

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    final idle = widget.color ?? Theme.of(context).colorScheme.onSurfaceVariant;

    return StreamBuilder<Set<String>>(
      stream: _ids,
      builder: (context, snap) {
        final isFav = snap.data?.contains(widget.entryId) ?? false;
        return IconButton(
          tooltip: isFav ? 'Remove from favorites' : 'Add to favorites',
          onPressed: () {
            HapticFeedback.lightImpact();
            widget.favorites.toggle(widget.entryId);
          },
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Icon(
              isFav ? Icons.favorite : Icons.favorite_border,
              key: ValueKey(isFav),
              size: widget.size,
              color: isFav ? MelyColors.coral : idle,
            ),
          ),
        );
      },
    );
  }
}
