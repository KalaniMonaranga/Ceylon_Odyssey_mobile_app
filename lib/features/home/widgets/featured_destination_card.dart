import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/favourite_icon_button.dart';
import '../../destinations/models/destination.dart';
import '../../destinations/widgets/destination_image.dart';

class FeaturedDestinationCard extends StatelessWidget {
  const FeaturedDestinationCard({
    required this.destination,
    required this.onExplore,
    required this.isFavourite,
    required this.favouritesEnabled,
    required this.onFavouriteTap,
    super.key,
  });

  final Destination destination;
  final VoidCallback onExplore;
  final bool isFavourite;
  final bool favouritesEnabled;
  final VoidCallback onFavouriteTap;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: SizedBox(
      height: 264,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DestinationImage(
            assetPath: destination.imageAsset,
            label: destination.name,
            alignment: Alignment.center,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xD9001628)],
                stops: [0.28, 1],
              ),
            ),
          ),
          Positioned(
            top: 16,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'FEATURED DESTINATION',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF102A43),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: FavouriteIconButton(
              isFavourite: isFavourite,
              enabled: favouritesEnabled,
              filled: true,
              onPressed: onFavouriteTap,
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 20,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        destination.name,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              height: 1.1,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        destination.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.tonalIcon(
                        onPressed: onExplore,
                        icon: const Icon(Icons.explore_outlined),
                        label: const Text('Explore'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF102A43),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
