import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/favourite_icon_button.dart';
import '../models/destination.dart';
import 'destination_image.dart';

class DestinationCard extends StatelessWidget {
  const DestinationCard({
    required this.destination,
    required this.onTap,
    this.isFavourite = false,
    this.onFavouriteTap,
    this.favouritesEnabled = true,
    this.width = 208,
    this.imageHeight = 132,
    super.key,
  });

  final Destination destination;
  final VoidCallback onTap;
  final bool isFavourite;
  final VoidCallback? onFavouriteTap;
  final bool favouritesEnabled;
  final double width;
  final double imageHeight;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: imageHeight,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DestinationImage(
                    assetPath: destination.imageAsset,
                    label: destination.name,
                  ),
                  if (onFavouriteTap != null)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: FavouriteIconButton(
                        isFavourite: isFavourite,
                        enabled: favouritesEnabled,
                        filled: true,
                        onPressed: onFavouriteTap!,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    destination.name,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    destination.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
