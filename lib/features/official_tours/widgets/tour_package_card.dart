import '../../../core/holiday.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../destinations/data/destination_repository.dart';
import '../models/tour_package.dart';
import '../models/tour_pricing.dart';
import 'tour_package_artwork.dart';

class TourPackageCard extends ConsumerWidget {
  const TourPackageCard({
    required this.package,
    required this.destinations,
    super.key,
  });

  final TourPackage package;
  final DestinationRepository destinations;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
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
              Positioned(right: 8, top: 8, child: SaveTour(package.id)),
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
              if (package.contentLabel case final label?)
                Positioned(
                  left: AppSpacing.medium,
                  top: AppSpacing.medium,
                  child: TourContentLabel(label: label),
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
                if (package.categoryIds.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xSmall),
                  Text(
                    'Categories · ${package.categoryIds.take(2).map((id) => id.replaceAll('-', ' ')).join(' · ')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Theme.of(context).colorScheme.secondary,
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
                ...[
                  const SizedBox(height: AppSpacing.medium),
                  Text(
                    package.pricing == null
                        ? 'Price on request'
                        : '${package.pricing!.provenance == TourPriceProvenance.illustrativeSample ? 'Sample ' : ''}${money(package.pricing!.samplePricePerTravellerCents, currency(ref))} / person',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
                if (currency(ref) != "USD") const Text("Demo exchange rate"),
                FilledButton.tonal(
                  onPressed: () => context.push("/tours/${package.id}"),
                  child: const Text("View itinerary"),
                ),
                if (package.pricing?.lkrPricing case final lkr?) ...[
                  const SizedBox(height: AppSpacing.xSmall),
                  Text(
                    'LKR ${formatLkrMinorUnits(lkr.amountMinorUnits)} / traveller',
                    style: Theme.of(context).textTheme.bodySmall,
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

class TourContentLabel extends StatelessWidget {
  const TourContentLabel({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.tertiaryContainer,
      borderRadius: BorderRadius.circular(AppRadii.medium),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: 18,
            color: Theme.of(context).colorScheme.onTertiaryContainer,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.onTertiaryContainer,
            ),
          ),
        ],
      ),
    ),
  );
}

String formatUsdCents(int cents) =>
    'USD ${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';

String formatLkrMinorUnits(int minorUnits) =>
    '${minorUnits ~/ 100}.${(minorUnits % 100).toString().padLeft(2, '0')}';
