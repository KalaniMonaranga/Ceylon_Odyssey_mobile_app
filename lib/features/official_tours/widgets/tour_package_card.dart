import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../destinations/data/destination_repository.dart';
import '../models/tour_package.dart';
import 'tour_package_artwork.dart';

class TourPackageCard extends StatelessWidget {
  const TourPackageCard({
    required this.package,
    required this.destinations,
    super.key,
  });

  final TourPackage package;
  final DestinationRepository destinations;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => context.push('/tours/${Uri.encodeComponent(package.id)}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              TourPackageArtwork(
                package: package,
                destinations: destinations,
                height: 168,
              ),
              Positioned(
                right: AppSpacing.medium,
                bottom: AppSpacing.medium,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    child: Text(
                      '${package.durationDays} ${package.durationDays == 1 ? 'day' : 'days'} · ${package.nights} ${package.nights == 1 ? 'night' : 'nights'}',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.medium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  package.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (package.summary.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xSmall),
                  Text(
                    package.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (package.destinationIds.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.small),
                  Text(
                    package.destinationIds
                        .map((id) => destinations.findById(id)?.name ?? id)
                        .join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                  ),
                ],
                if (package.pricing != null) ...[
                  const SizedBox(height: AppSpacing.medium),
                  Text(
                    'Sample price · ${formatUsdCents(package.pricing!.samplePricePerTravellerCents)} / traveller',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

String formatUsdCents(int cents) =>
    'USD ${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';
