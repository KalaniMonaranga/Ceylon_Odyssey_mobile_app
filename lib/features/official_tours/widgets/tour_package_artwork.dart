import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../destinations/data/destination_repository.dart';
import '../../destinations/widgets/destination_image.dart';
import '../models/tour_package.dart';

class TourPackageArtwork extends StatelessWidget {
  const TourPackageArtwork({
    required this.package,
    required this.destinations,
    this.height = 164,
    super.key,
  });

  final TourPackage package;
  final DestinationRepository destinations;
  final double height;

  @override
  Widget build(BuildContext context) {
    final preferred = switch (package.id) {
      'demo-grand-sri-lanka-discovery' => 'galle',
      'demo-tropical-beaches-sri-lanka' => 'mirissa',
      'demo-hill-country-escape' => 'ella',
      'demo-complete-sri-lanka-experience' => 'kandy',
      _ => null,
    };
    final destination = [
      if (package.destinationIds.contains(preferred)) preferred!,
      ...package.destinationIds,
    ].map(destinations.findById).whereType().firstOrNull;
    if (destination != null) {
      return SizedBox(
        height: height,
        width: double.infinity,
        child: DestinationImage(
          assetPath: destination.imageAsset,
          label: destination.name,
        ),
      );
    }

    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ColoredBox(
        color: colors.secondaryContainer,
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.medium),
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: 0.86),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.travel_explore_outlined,
              size: 36,
              color: colors.secondary,
            ),
          ),
        ),
      ),
    );
  }
}
