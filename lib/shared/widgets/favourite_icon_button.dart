import 'package:material_ui/material_ui.dart';

class FavouriteIconButton extends StatelessWidget {
  const FavouriteIconButton({
    required this.isFavourite,
    required this.onPressed,
    this.enabled = true,
    this.filled = false,
    super.key,
  });

  final bool isFavourite;
  final VoidCallback onPressed;
  final bool enabled;
  final bool filled;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: isFavourite ? 'Remove from favourites' : 'Add to favourites',
    onPressed: enabled ? onPressed : null,
    style: IconButton.styleFrom(
      backgroundColor: filled ? Colors.white.withValues(alpha: 0.94) : null,
      foregroundColor: filled
          ? (isFavourite ? const Color(0xFFB3261E) : const Color(0xFF102A43))
          : (isFavourite ? Theme.of(context).colorScheme.error : null),
    ),
    icon: Icon(isFavourite ? Icons.favorite : Icons.favorite_border),
  );
}
